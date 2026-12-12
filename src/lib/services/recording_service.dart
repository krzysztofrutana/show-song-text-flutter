import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/services/recording_foreground_service.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

/// Thrown when a recording cannot be started or saved.
class RecordingException implements Exception {
  const RecordingException(this.cause);

  final Object cause;

  @override
  String toString() => 'RecordingException: $cause';
}

/// Thrown when the user did not allow the app to use the microphone.
class RecordingPermissionException implements Exception {
  const RecordingPermissionException();

  @override
  String toString() => 'RecordingPermissionException';
}

/// Records takes of songs and stores them as [Recording]s.
///
/// Registered as a singleton, so only one recording can run at a time in the
/// whole app - several screens offer recording.
class RecordingService {
  RecordingService({
    required this._recordingsRepository,
    AudioRecorder Function()? recorderFactory,
    Future<Directory> Function()? recordingsDirectory,
    Future<int> Function(String path)? durationReader,
    this._foregroundService = const RecordingForegroundService(),
  }) : _recorderFactory = recorderFactory ?? AudioRecorder.new,
       _recordingsDirectory = recordingsDirectory ?? _defaultDirectory,
       _durationReader = durationReader ?? _readDuration;

  final RecordingsRepository _recordingsRepository;
  final AudioRecorder Function() _recorderFactory;
  final Future<Directory> Function() _recordingsDirectory;
  final Future<int> Function(String path) _durationReader;
  final RecordingForegroundService _foregroundService;

  AudioRecorder? _recorder;
  String? _path;
  String? _songId;

  /// Set while [start] is in progress, so a second tap cannot start twice.
  bool _starting = false;

  bool get isRecording => _recorder != null;

  /// Song the running recording belongs to.
  String? get recordingSongId => _songId;

  /// Starts recording a take of [songId].
  ///
  /// Returns `false` when another recording is running. Throws
  /// [RecordingPermissionException] when the microphone permission was
  /// denied and [RecordingException] when the recorder fails.
  Future<bool> start(String songId) async {
    if (_recorder != null || _starting) return false;
    _starting = true;

    final recorder = _recorderFactory();
    try {
      if (!await recorder.hasPermission()) {
        await recorder.dispose();
        throw const RecordingPermissionException();
      }

      final dir = await _recordingsDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final path = '${dir.path}/${const Uuid().v8()}.m4a';
      await recorder.start(const RecordConfig(), path: path);
      await _foregroundService.start();

      _recorder = recorder;
      _path = path;
      _songId = songId;
      return true;
    } on RecordingPermissionException {
      rethrow;
    } catch (e) {
      await recorder.dispose();
      throw RecordingException(e);
    } finally {
      _starting = false;
    }
  }

  /// Stops the running recording and saves it for the song it was started
  /// for. Returns `null` when nothing was being recorded. Throws
  /// [RecordingException] when the take cannot be saved.
  Future<Recording?> stop() async {
    final recorder = _recorder;
    final songId = _songId;
    if (recorder == null || songId == null) return null;
    _clear();
    await _foregroundService.stop();

    try {
      final path = await recorder.stop();
      if (path == null || !await File(path).exists()) {
        throw const RecordingException('No file was recorded');
      }

      final recording = Recording(
        uuid: const Uuid().v8(),
        songUuid: songId,
        filePath: path,
        durationMs: await _durationReader(path),
        createdAt: DateTime.now(),
      );
      await _recordingsRepository.addRecording(recording);
      return recording;
    } on RecordingException {
      rethrow;
    } catch (e) {
      throw RecordingException(e);
    } finally {
      await recorder.dispose();
    }
  }

  /// Stops the running recording without saving it and removes the
  /// unfinished file.
  Future<void> cancel() async {
    final recorder = _recorder;
    final path = _path;
    if (recorder == null) return;
    _clear();
    await _foregroundService.stop();

    try {
      await recorder.cancel();
    } catch (_) {
      // The file is removed below anyway.
    } finally {
      await recorder.dispose();
      await FileHelper.tryDelete(path);
    }
  }

  /// Deletes a stored recording together with its file.
  Future<void> delete(Recording recording) async {
    await FileHelper.tryDelete(recording.filePath);
    await _recordingsRepository.deleteRecording(recording.uuid);
  }

  void _clear() {
    _recorder = null;
    _path = null;
    _songId = null;
  }

  static Future<Directory> _defaultDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    return Directory('${documents.path}/recordings');
  }

  static Future<int> _readDuration(String path) async {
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
}
