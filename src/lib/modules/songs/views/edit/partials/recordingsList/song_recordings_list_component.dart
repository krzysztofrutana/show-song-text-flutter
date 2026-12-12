import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/action_bar.dart';
import 'package:pomocnik_wokalisty/helpers/recording_playback_mixin.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/recordings/cubit/recording_cubit.dart';
import 'package:pomocnik_wokalisty/modules/recordings/widgets/recording_widgets.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';

/// Recordings of a song with playback, deletion and a record button.
///
/// Records through the [RecordingCubit] provided by the screen, so it shares
/// the recording state with the screen's own record button.
class SongRecordingsListComponent extends StatefulWidget {
  const SongRecordingsListComponent({super.key, required this.songId});
  final String songId;

  @override
  State<SongRecordingsListComponent> createState() =>
      _SongRecordingsListComponentState();
}

class _SongRecordingsListComponentState
    extends State<SongRecordingsListComponent>
    with RecordingPlaybackMixin {
  late final Stream<List<Recording>> _recordings = context
      .read<RecordingsRepository>()
      .watchBySongUuid(widget.songId);

  @override
  void dispose() {
    disposePlayback();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return InputDecorator(
      decoration: InputDecoration(
        labelText: loc.recordings,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(0)),
      ),
      child: StreamBuilder<List<Recording>>(
        stream: _recordings,
        builder: (context, snapshot) {
          final recordings = snapshot.data ?? const <Recording>[];
          return BlocBuilder<RecordingCubit, RecordingState>(
            buildWhen: (previous, current) =>
                previous.isRecording != current.isRecording,
            builder: (context, recordingState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasPlaybackPlayer)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: buildPlaybackBar(),
                  ),
                if (recordingState.isRecording)
                  _buildStopRecording(loc)
                else ...[
                  if (recordings.isNotEmpty) _buildList(recordings),
                  _buildRecordButton(
                    recordings.isEmpty ? loc.addFirstRecording : loc.record,
                    padding: recordings.isEmpty
                        ? const EdgeInsets.symmetric(vertical: 16)
                        : EdgeInsets.zero,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStopRecording(AppLocalizations loc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          const RecordingProgressIndicator(),
          const SizedBox(height: 8),
          ActionBarButton(
            onPressed: () => context.read<RecordingCubit>().stop(),
            icon: const Icon(Icons.stop_circle_outlined),
            label: loc.stopRecording,
            destructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildRecordButton(String label, {required EdgeInsets padding}) {
    return Padding(
      padding: padding,
      child: ActionBarButton(
        onPressed: () => context.read<RecordingCubit>().start(widget.songId),
        icon: const Icon(Icons.mic),
        label: label,
      ),
    );
  }

  Widget _buildList(List<Recording> recordings) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: recordings.length,
      itemBuilder: (ctx, i) {
        final rec = recordings[i];
        final isCurrent = currentRecording?.uuid == rec.uuid;
        return ListTile(
          leading: IconButton(
            tooltip: isCurrent
                ? AppLocalizations.of(context)!.stop
                : AppLocalizations.of(context)!.play,
            icon: Icon(isCurrent ? Icons.stop : Icons.play_arrow),
            onPressed: () => isCurrent ? stopPlayback() : playRecording(rec),
          ),
          title: Text(formatRecordingDate(rec.createdAt)),
          subtitle: Text(formatRecordingDuration(rec.durationMs)),
          trailing: IconButton(
            tooltip: AppLocalizations.of(context)!.delete,
            icon: Icon(
              Icons.delete,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => deleteRecording(rec),
          ),
          contentPadding: const EdgeInsets.only(),
        );
      },
    );
  }
}
