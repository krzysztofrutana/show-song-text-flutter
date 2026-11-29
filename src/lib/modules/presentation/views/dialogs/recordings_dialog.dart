import 'package:flutter/material.dart';
import 'package:pomocnik_wokalisty/helpers/recording_playback_mixin.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

class RecordingsDialog extends StatefulWidget {
  const RecordingsDialog({super.key, required this.songUuid});

  final String songUuid;

  @override
  State<RecordingsDialog> createState() => _RecordingsDialogState();
}

class _RecordingsDialogState extends State<RecordingsDialog>
    with RecordingPlaybackMixin {
  @override
  void dispose() {
    disposePlayback();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final recordings = recordingsRepository.getBySongUuid(widget.songUuid);

    return AlertDialog(
      title: Text(loc.recordings),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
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
                      onTap: () =>
                          isCurrent ? stopPlayback() : playRecording(rec),
                      title: Text(
                        formatRecordingDate(rec.createdAt),
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        formatRecordingDuration(rec.durationMs),
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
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
}
