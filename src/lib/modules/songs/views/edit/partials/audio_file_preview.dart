import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/presentation/widgets/audio_player_bar.dart';

/// Plays the audio file picked for a song, to check it before saving. Give
/// it a key with the path, so another file starts with a new player.
class AudioFilePreview extends StatefulWidget {
  const AudioFilePreview({
    super.key,
    required this.filePath,
    this.playerFactory = AudioPlayer.new,
  });

  final String filePath;
  final AudioPlayer Function() playerFactory;

  @override
  State<AudioFilePreview> createState() => _AudioFilePreviewState();
}

class _AudioFilePreviewState extends State<AudioFilePreview> {
  AudioPlayer? _player;
  bool _isLoading = false;

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  /// The file is loaded only when Play is pressed.
  Future<void> _start() async {
    setState(() => _isLoading = true);
    final player = widget.playerFactory();
    try {
      await player.setFilePath(widget.filePath);
    } catch (error, stackTrace) {
      ErrorReporting.report(error, stackTrace);
      await player.dispose();
      if (!mounted) return;
      setState(() => _isLoading = false);
      UIHelper.showErrorSnackBar(
        context,
        AppLocalizations.of(context)!.cannotPlayAudioFile,
      );
      return;
    }
    if (!mounted) {
      await player.dispose();
      return;
    }
    setState(() {
      _player = player;
      _isLoading = false;
    });
    // Completes only when playback stops - not awaited.
    unawaited(player.play());
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    if (player != null) return AudioPlayerBar(player: player);

    return IconButton(
      tooltip: AppLocalizations.of(context)!.play,
      icon: const Icon(Icons.play_arrow),
      onPressed: _isLoading ? null : _start,
    );
  }
}
