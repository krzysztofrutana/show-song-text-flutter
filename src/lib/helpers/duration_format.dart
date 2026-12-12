/// `mm:ss`, or `h:mm:ss` from an hour up - a long rehearsal must not show
/// as a few minutes.
String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final mm = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final ss = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}
