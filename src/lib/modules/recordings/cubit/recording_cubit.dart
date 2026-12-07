import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';

part 'recording_state.dart';

/// Drives the record button of a screen.
///
/// The actual recorder lives in [RecordingService]; this cubit only tracks
/// whether the screen is recording and for how long. A recording started
/// here is discarded when the cubit is closed (the screen is left).
class RecordingCubit extends Cubit<RecordingState> {
  RecordingCubit({
    required this._recordingService,
    this._tick = const Duration(seconds: 1),
  }) : super(const RecordingState());

  final RecordingService _recordingService;
  final Duration _tick;
  Timer? _timer;

  Future<void> start(String songId) async {
    if (state.isRecording) return;
    if (state.failed) emit(state.copyWith(failed: false));

    final bool started;
    try {
      started = await _recordingService.start(songId);
    } on RecordingException {
      if (!isClosed) emit(state.copyWith(failed: true));
      return;
    }
    if (!started) return;

    if (isClosed) {
      await _recordingService.cancel();
      return;
    }

    emit(RecordingState(status: RecordingStatus.recording, songId: songId));
    _timer = Timer.periodic(_tick, (_) {
      emit(state.copyWith(elapsed: state.elapsed + _tick));
    });
  }

  /// Stops and saves the take. It always belongs to the song it was started
  /// for.
  Future<void> stop() async {
    if (!state.isRecording) return;
    _stopTimer();

    try {
      await _recordingService.stop();
      if (!isClosed) emit(const RecordingState());
    } on RecordingException {
      if (!isClosed) emit(const RecordingState(failed: true));
    }
  }

  Future<void> toggle(String songId) =>
      state.isRecording ? stop() : start(songId);

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Future<void> close() async {
    _stopTimer();
    if (state.isRecording) {
      await _recordingService.cancel();
    }
    return super.close();
  }
}
