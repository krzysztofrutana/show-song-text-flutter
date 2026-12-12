import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/ads/ad_banner.dart';

void main() {
  test('waits longer after every failure and then gives up', () {
    final schedule = BannerRetrySchedule(
      delays: const [Duration(seconds: 1), Duration(seconds: 2)],
    );

    expect(schedule.next(), const Duration(seconds: 1));
    expect(schedule.next(), const Duration(seconds: 2));
    expect(schedule.next(), isNull);
    expect(schedule.next(), isNull);
  });

  test('starts again after a loaded ad or a new width', () {
    final schedule = BannerRetrySchedule(
      delays: const [Duration(seconds: 1), Duration(seconds: 2)],
    );
    schedule
      ..next()
      ..next()
      ..reset();

    expect(schedule.next(), const Duration(seconds: 1));
  });

  test('the default schedule retries for about a quarter of an hour', () {
    final schedule = BannerRetrySchedule();
    var total = Duration.zero;
    for (Duration? delay; (delay = schedule.next()) != null;) {
      total += delay!;
    }

    expect(total, const Duration(minutes: 13, seconds: 30));
  });
}
