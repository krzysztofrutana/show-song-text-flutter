import 'package:flutter/material.dart';
import 'package:pomocnik_wokalisty/helpers/recording_mixin.dart';
import 'package:pomocnik_wokalisty/helpers/recording_playback_mixin.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

class SongRecordingsListComponent extends StatefulWidget {
  const SongRecordingsListComponent({super.key, required this.songId});
  final String songId;

  @override
  State<SongRecordingsListComponent> createState() =>
      _SongRecordingsListComponentState();
}

class _SongRecordingsListComponentState
    extends State<SongRecordingsListComponent>
    with RecordingMixin, RecordingPlaybackMixin {
  @override
  void dispose() {
    disposePlayback();
    cancelRecording();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final recordings = recordingsRepository.getBySongUuid(widget.songId);
    final hasRecordings = recordings.isNotEmpty;

    return InputDecorator(
      decoration: InputDecoration(
        labelText: loc.recordings,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasPlaybackPlayer)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: buildPlaybackBar(),
            ),
          if (isRecording)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  buildRecordingProgressIndicator(),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => stopRecording(widget.songId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(
                        context,
                      ).scaffoldBackgroundColor,
                      foregroundColor: Colors.red,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.stop_circle_outlined,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          loc.stopRecording,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (!hasRecordings)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: ElevatedButton(
                  onPressed: () => startRecording(widget.songId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.mic),
                      const SizedBox(height: 4),
                      Text(loc.addFirstRecording),
                    ],
                  ),
                ),
              ),
            if (hasRecordings)
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recordings.length,
                itemBuilder: (ctx, i) {
                  final rec = recordings[i];
                  final isCurrent = currentRecording?.uuid == rec.uuid;
                  return ListTile(
                    leading: IconButton(
                      icon: Icon(isCurrent ? Icons.stop : Icons.play_arrow),
                      onPressed: () =>
                          isCurrent ? stopPlayback() : playRecording(rec),
                    ),
                    title: Text(formatRecordingDate(rec.createdAt)),
                    subtitle: Text(formatRecordingDuration(rec.durationMs)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => deleteRecording(rec),
                    ),
                    contentPadding: const EdgeInsets.only(),
                  );
                },
              ),
            if (hasRecordings)
              ElevatedButton(
                onPressed: () => startRecording(widget.songId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  elevation: 0,
                  shape: const RoundedRectangleBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.mic),
                    const SizedBox(height: 4),
                    Text(loc.record),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
