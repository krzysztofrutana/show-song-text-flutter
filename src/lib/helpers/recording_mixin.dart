import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

/// Only one recording may run at a time in the whole app - several widgets
/// (e.g. the song edit screen and its recordings section) offer recording.
bool _isAnyRecordingActive = false;

mixin RecordingMixin<T extends StatefulWidget> on State<T> {
  bool isRecording = false;
  int recordingElapsedSec = 0;
  AudioRecorder? _recorder;
  Timer? _recordingTimer;
  String? _recordingSongId;
  String? _recordingPath;

  /// Stops the current recording without saving it and removes the
  /// unfinished file. Call it from `dispose`.
  void cancelRecording() {
    _recordingTimer?.cancel();
    _recordingTimer = null;

    final recorder = _recorder;
    final path = _recordingPath;
    _recorder = null;
    _recordingPath = null;
    _recordingSongId = null;
    isRecording = false;

    if (recorder != null) {
      _isAnyRecordingActive = false;
      recorder
          .cancel()
          .catchError((_) {})
          .whenComplete(recorder.dispose)
          .whenComplete(() => FileHelper.tryDelete(path));
    }
  }

  Future<void> startRecording(String songId) async {
    if (_recorder != null || _isAnyRecordingActive) return;
    _isAnyRecordingActive = true;

    final recorder = AudioRecorder();
    try {
      if (!await recorder.hasPermission()) {
        await recorder.dispose();
        _isAnyRecordingActive = false;
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final recordingsDir = Directory('${dir.path}/recordings');
      if (!await recordingsDir.exists()) {
        await recordingsDir.create(recursive: true);
      }

      final path = '${recordingsDir.path}/${const Uuid().v8()}.m4a';
      await recorder.start(const RecordConfig(), path: path);

      if (!mounted) {
        await recorder.cancel();
        await recorder.dispose();
        await FileHelper.tryDelete(path);
        _isAnyRecordingActive = false;
        return;
      }

      _recorder = recorder;
      _recordingPath = path;
      _recordingSongId = songId;
    } catch (e) {
      await recorder.dispose();
      _isAnyRecordingActive = false;
      if (mounted) _showRecordingError();
      return;
    }

    recordingElapsedSec = 0;
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      recordingElapsedSec++;
      if (mounted) setState(() {});
    });
    setState(() => isRecording = true);
  }

  /// Stops and saves the recording. It is always assigned to the song the
  /// recording was started for.
  Future<void> stopRecording([String? songId]) async {
    final recorder = _recorder;
    if (recorder == null) return;

    final targetSongId = _recordingSongId ?? songId;
    final recordingsRepository = context.read<RecordingsRepository>();
    _recorder = null;
    _recordingPath = null;
    _recordingSongId = null;
    _recordingTimer?.cancel();
    _recordingTimer = null;

    try {
      final path = await recorder.stop();

      if (path == null || targetSongId == null || !await File(path).exists()) {
        if (mounted) _showRecordingError();
        return;
      }

      final durationMs = await _getFileDuration(path);

      final recording = Recording(
        uuid: const Uuid().v8(),
        songUuid: targetSongId,
        filePath: path,
        durationMs: durationMs,
        createdAt: DateTime.now(),
      );

      await recordingsRepository.addRecording(recording);
    } catch (e) {
      if (mounted) _showRecordingError();
    } finally {
      await recorder.dispose();
      _isAnyRecordingActive = false;
      isRecording = false;
      if (mounted) setState(() {});
    }
  }

  void _showRecordingError() {
    UIHelper.showErrorSnackBar(
      context,
      AppLocalizations.of(context)!.recordingSaveError,
    );
  }

  Future<int> _getFileDuration(String path) async {
    final player = AudioPlayer();
    try {
      final duration = await player.setAudioSource(AudioSource.file(path));
      return duration?.inMilliseconds ?? 0;
    } catch (_) {
      return 0;
    } finally {
      await player.dispose();
    }
  }

  Widget buildRecordingProgressIndicator() {
    final minutes = (recordingElapsedSec ~/ 60).toString().padLeft(2, '0');
    final seconds = (recordingElapsedSec % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        const LinearProgressIndicator(),
        const SizedBox(height: 4),
        Text('$minutes:$seconds', style: const TextStyle(color: Colors.red)),
      ],
    );
  }
}
