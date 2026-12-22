import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/duration_format.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

class AudioPlayerBar extends StatefulWidget {
  const AudioPlayerBar({
    super.key,
    required this.player,
    this.showPlayButton = true,
  });

  final AudioPlayer player;
  final bool showPlayButton;

  @override
  State<AudioPlayerBar> createState() => _AudioPlayerBarState();
}

class _AudioPlayerBarState extends State<AudioPlayerBar> {
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;
  bool _completed = false;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant AudioPlayerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.player, widget.player)) {
      _unsubscribe();
      _position = Duration.zero;
      _duration = Duration.zero;
      _playing = false;
      _completed = false;
      _subscribe();
    }
  }

  @override
  void dispose() {
    _unsubscribe();
    super.dispose();
  }

  void _subscribe() {
    final player = widget.player;
    _subscriptions.addAll([
      player.positionStream.listen((pos) => _update(() => _position = pos)),
      player.durationStream.listen(
        (dur) => _update(() => _duration = dur ?? Duration.zero),
      ),
      player.playerStateStream.listen(
        (state) => _update(() {
          _completed = state.processingState == ProcessingState.completed;
          // A finished track stays "playing" in just_audio - show Play.
          _playing = state.playing && !_completed;
        }),
      ),
    ]);
  }

  void _unsubscribe() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  void _update(VoidCallback change) {
    if (mounted) setState(change);
  }

  @override
  Widget build(BuildContext context) {
    final durationMs = _duration.inMilliseconds;
    final progress = durationMs > 0
        ? (_position.inMilliseconds / durationMs).clamp(0.0, 1.0)
        : 0.0;

    return Row(
      children: [
        if (widget.showPlayButton)
          IconButton(
            tooltip: _playing
                ? AppLocalizations.of(context)!.pause
                : AppLocalizations.of(context)!.play,
            icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            onPressed: () {
              final player = widget.player;
              if (_playing) {
                player.pause();
              } else if (_completed) {
                // Play again from the start.
                player.seek(Duration.zero).then((_) => player.play());
              } else {
                player.play();
              }
            },
          ),
        Text(
          '${formatDuration(_position)} / ${formatDuration(_duration)}',
          style: const TextStyle(fontSize: 12),
        ),
        Expanded(
          child: Slider(
            value: progress,
            // The default inactive track (secondaryContainer) is nearly the
            // color of the recordings' playback panel - the track vanished.
            inactiveColor: Theme.of(
              context,
            ).colorScheme.onSurfaceVariant.withValues(alpha: 0.38),
            onChanged: durationMs > 0
                ? (value) => widget.player.seek(
                    Duration(milliseconds: (value * durationMs).round()),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
