import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/app_settings.dart';
import 'package:pomocnik_wokalisty/helpers/duration_format.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/recordings/cubit/recording_cubit.dart';

/// Progress bar with the elapsed time, shown only while recording.
class RecordingProgressIndicator extends StatelessWidget {
  const RecordingProgressIndicator({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RecordingCubit, RecordingState>(
      buildWhen: (previous, current) =>
          previous.isRecording != current.isRecording ||
          previous.elapsed != current.elapsed,
      builder: (context, state) {
        if (!state.isRecording) return const SizedBox.shrink();

        return Padding(
          padding: padding,
          child: Column(
            children: [
              const LinearProgressIndicator(),
              const SizedBox(height: 4),
              Text(
                formatDuration(state.elapsed),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Shows an error when starting or saving a recording fails.
class RecordingErrorListener extends StatelessWidget {
  const RecordingErrorListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<RecordingCubit, RecordingState>(
      listenWhen: (previous, current) =>
          (!previous.failed && current.failed) ||
          (!previous.permissionDenied && current.permissionDenied) ||
          (!previous.isRecording && current.isRecording),
      listener: (context, state) {
        final localizations = AppLocalizations.of(context)!;
        if (state.isRecording) {
          // A take started - an earlier "no microphone" message is no longer
          // true.
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          return;
        }
        if (state.permissionDenied) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(localizations.microphonePermissionDenied),
                // With an action a SnackBar stays until it is tapped - this
                // one would hang over the screen for good.
                persist: false,
                duration: const Duration(seconds: 6),
                action: SnackBarAction(
                  label: localizations.openSettings,
                  onPressed: AppSettings.open,
                ),
              ),
            );
          return;
        }
        UIHelper.showErrorSnackBar(context, localizations.recordingSaveError);
      },
      child: child,
    );
  }
}

/// Asks what to do with a running take before the screen is left: save it,
/// discard it or stay. Returns whether the screen may be left - right away
/// when nothing is being recorded.
Future<bool> confirmLeavingRecording(
  BuildContext context,
  RecordingCubit cubit,
) async {
  if (!cubit.state.isRecording) return true;

  final localizations = AppLocalizations.of(context)!;
  final action = await showDialog<_RecordingExitAction>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(localizations.recordingInProgress),
      content: Text(localizations.saveRecordingBeforeLeaving),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(_RecordingExitAction.discard),
          child: Text(localizations.discard),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_RecordingExitAction.save),
          child: Text(localizations.save),
        ),
      ],
    ),
  );

  switch (action) {
    case null:
      return false;
    case _RecordingExitAction.discard:
      // Closing the cubit with the screen discards the take.
      return true;
    case _RecordingExitAction.save:
      await cubit.stop();
      // A take that could not be saved is reported - stay on the screen.
      return !cubit.state.failed;
  }
}

enum _RecordingExitAction { save, discard }
