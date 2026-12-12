import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/recording_playback_mixin.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';

class RecordingsDialog extends StatefulWidget {
  const RecordingsDialog({super.key, required this.songUuid});

  final String songUuid;

  @override
  State<RecordingsDialog> createState() => _RecordingsDialogState();
}

class _RecordingsDialogState extends State<RecordingsDialog>
    with RecordingPlaybackMixin {
  late final Stream<List<Recording>> _recordings = context
      .read<RecordingsRepository>()
      .watchBySongUuid(widget.songUuid);

  @override
  void dispose() {
    disposePlayback();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(loc.recordings),
      content: SizedBox(
        width: double.maxFinite,
        child: StreamBuilder<List<Recording>>(
          stream: _recordings,
          builder: (context, snapshot) =>
              _buildContent(loc, snapshot.data ?? const []),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.exit),
        ),
      ],
    );
  }

  Widget _buildContent(AppLocalizations loc, List<Recording> recordings) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasPlaybackPlayer) ...[buildPlaybackBar(), const Divider()],
        if (recordings.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(loc.noRecordings),
          )
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: recordings.length,
              itemBuilder: (ctx, i) {
                final rec = recordings[i];
                final isCurrent = currentRecording?.uuid == rec.uuid;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isCurrent ? Icons.stop : Icons.play_arrow,
                    size: 20,
                  ),
                  onTap: () => isCurrent ? stopPlayback() : playRecording(rec),
                  title: Text(
                    formatRecordingDate(rec.createdAt),
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: Text(
                    formatRecordingDuration(rec.durationMs),
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: IconButton(
                    tooltip: AppLocalizations.of(context)!.delete,
                    icon: Icon(
                      Icons.delete,
                      color: Theme.of(context).colorScheme.error,
                      size: 20,
                    ),
                    onPressed: () => deleteRecording(rec),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
