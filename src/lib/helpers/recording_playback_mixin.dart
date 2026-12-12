import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/duration_format.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/presentation/widgets/audio_player_bar.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';

/// Playback and deletion of recordings for widgets that list them.
mixin RecordingPlaybackMixin<T extends StatefulWidget> on State<T> {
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
    final localizations = AppLocalizations.of(context)!;
    final confirmed = await UIHelper.showConfirmDialog(
      context: context,
      title: localizations.deleteRecording,
      content: localizations.deleteRecordingDescription(
        formatRecordingDate(recording.createdAt),
      ),
      confirmLabel: localizations.delete,
    );
    if (confirmed != true || !mounted) return;

    if (currentRecording?.uuid == recording.uuid) {
      stopPlayback(rebuild: false);
    }
    // The lists follow the repository, so they refresh by themselves.
    final service = context.read<RecordingService>();
    await UIHelper.runGuarded(
      context,
      () => service.delete(recording),
      kind: GuardedAction.delete,
    );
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

  String formatRecordingDuration(int durationMs) =>
      formatDuration(Duration(milliseconds: durationMs));

  /// Call from `dispose`.
  void disposePlayback() => stopPlayback(rebuild: false);
}
