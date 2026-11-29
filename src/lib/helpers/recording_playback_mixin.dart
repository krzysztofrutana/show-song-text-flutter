import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_audio/just_audio.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/injection_container.dart';
import 'package:pomocnik_wokalisty/modules/presentation/widgets/audio_player_bar.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';

/// Shared playback/deletion logic for lists of recordings.
mixin RecordingPlaybackMixin<T extends StatefulWidget> on State<T> {
  final recordingsRepository = sl<RecordingsRepository>();
  AudioPlayer? _playbackPlayer;
  Recording? currentRecording;
  StreamSubscription<PlayerState>? _completionSub;

  bool get hasPlaybackPlayer => _playbackPlayer != null;

  Future<void> playRecording(Recording recording) async {
    stopPlayback(rebuild: false);

    final player = AudioPlayer();
    _playbackPlayer = player;
    setState(() => currentRecording = recording);

    _completionSub = player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        stopPlayback();
      }
    });

    try {
      await player.setAudioSource(AudioSource.file(recording.filePath));
      if (identical(_playbackPlayer, player)) {
        await player.play();
      }
    } catch (e) {
      debugPrint('Cannot play recording: $e');
      if (identical(_playbackPlayer, player)) stopPlayback();
    }
  }

  void stopPlayback({bool rebuild = true}) {
    _completionSub?.cancel();
    _completionSub = null;
    final player = _playbackPlayer;
    _playbackPlayer = null;
    currentRecording = null;
    player?.stop();
    player?.dispose();
    if (rebuild && mounted) setState(() {});
  }

  Future<void> deleteRecording(Recording recording) async {
    if (currentRecording?.uuid == recording.uuid) {
      stopPlayback(rebuild: false);
    }
    await FileHelper.tryDelete(recording.filePath);
    await recordingsRepository.deleteRecording(recording.uuid);
    if (mounted) setState(() {});
  }

  Widget buildPlaybackBar() {
    final player = _playbackPlayer;
    if (player == null) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: AudioPlayerBar(key: ObjectKey(player), player: player),
    );
  }

  String formatRecordingDate(DateTime date) =>
      DateFormat('yyyy-MM-dd HH:mm').format(date);

  String formatRecordingDuration(int durationMs) {
    final d = Duration(milliseconds: durationMs);
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  /// Call from `dispose`.
  void disposePlayback() => stopPlayback(rebuild: false);
}
