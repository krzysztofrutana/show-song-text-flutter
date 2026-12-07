import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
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

        final minutes = state.elapsed.inMinutes.toString().padLeft(2, '0');
        final seconds = (state.elapsed.inSeconds % 60).toString().padLeft(
          2,
          '0',
        );
        return Padding(
          padding: padding,
          child: Column(
            children: [
              const LinearProgressIndicator(),
              const SizedBox(height: 4),
              Text(
                '$minutes:$seconds',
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
      listenWhen: (previous, current) => !previous.failed && current.failed,
      listener: (context, state) => UIHelper.showErrorSnackBar(
        context,
        AppLocalizations.of(context)!.recordingSaveError,
      ),
      child: child,
    );
  }
}
