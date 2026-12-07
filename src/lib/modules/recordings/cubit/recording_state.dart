part of 'recording_cubit.dart';

enum RecordingStatus { idle, recording }

class RecordingState extends Equatable {
  const RecordingState({
    this.status = RecordingStatus.idle,
    this.songId,
    this.elapsed = Duration.zero,
    this.failed = false,
  });

  final RecordingStatus status;

  /// Song the running recording belongs to.
  final String? songId;
  final Duration elapsed;

  /// The last start or save failed - the screen shows an error.
  final bool failed;

  bool get isRecording => status == RecordingStatus.recording;

  RecordingState copyWith({Duration? elapsed, bool? failed}) {
    return RecordingState(
      status: status,
      songId: songId,
      elapsed: elapsed ?? this.elapsed,
      failed: failed ?? this.failed,
    );
  }

  @override
  List<Object?> get props => [status, songId, elapsed, failed];
}
