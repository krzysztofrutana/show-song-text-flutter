part of 'recording_cubit.dart';

enum RecordingStatus { idle, recording }

class RecordingState extends Equatable {
  const RecordingState({
    this.status = RecordingStatus.idle,
    this.songId,
    this.elapsed = Duration.zero,
    this.failed = false,
    this.permissionDenied = false,
  });

  final RecordingStatus status;

  /// Song the running recording belongs to.
  final String? songId;
  final Duration elapsed;

  /// The last start or save failed - the screen shows an error.
  final bool failed;

  /// The last start failed because the microphone is not allowed.
  final bool permissionDenied;

  bool get isRecording => status == RecordingStatus.recording;

  RecordingState copyWith({
    Duration? elapsed,
    bool? failed,
    bool? permissionDenied,
  }) {
    return RecordingState(
      status: status,
      songId: songId,
      elapsed: elapsed ?? this.elapsed,
      failed: failed ?? this.failed,
      permissionDenied: permissionDenied ?? this.permissionDenied,
    );
  }

  @override
  List<Object?> get props => [
    status,
    songId,
    elapsed,
    failed,
    permissionDenied,
  ];
}
