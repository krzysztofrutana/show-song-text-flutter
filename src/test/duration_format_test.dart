import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/duration_format.dart';

void main() {
  test('minutes and seconds below an hour', () {
    expect(formatDuration(const Duration(seconds: 5)), '00:05');
    expect(formatDuration(const Duration(minutes: 59, seconds: 59)), '59:59');
  });

  test('hours from an hour up', () {
    expect(formatDuration(const Duration(hours: 1, minutes: 2)), '1:02:00');
  });
}
