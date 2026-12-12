import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/uuid_timestamp_helper.dart';
import 'package:uuid/data.dart';
import 'package:uuid/uuid.dart';

void main() {
  const uuid = Uuid();

  String v8At(DateTime time, {int randomByte = 0xff}) =>
      uuid.v8(config: V8Options(time, List<int>.filled(16, randomByte)));

  group('UuidTimestampHelper.extract', () {
    test('decodes v8 IDs to the millisecond', () {
      final time = DateTime.utc(2025, 3, 7, 21, 5, 9, 987);
      expect(UuidTimestampHelper.extract(v8At(time)), time);
    });

    test('returns null for IDs without this timestamp', () {
      expect(UuidTimestampHelper.extract(uuid.v4()), isNull);
      expect(UuidTimestampHelper.extract('not-a-uuid'), isNull);
    });
  });

  group('UuidTimestampHelper.compareByCreation', () {
    test('orders v8 IDs within the same minute by seconds', () {
      // The v8 layout has a random digit before the seconds, so plain string
      // comparison can order these two wrongly.
      final earlier = v8At(DateTime.utc(2026, 1, 1, 12, 0, 10, 1));
      final later = v8At(
        DateTime.utc(2026, 1, 1, 12, 0, 50, 1),
        randomByte: 0x00,
      );

      expect(earlier.compareTo(later), greaterThan(0)); // string order: wrong
      expect(
        UuidTimestampHelper.compareByCreation(earlier, later),
        lessThan(0),
      );
      expect(
        UuidTimestampHelper.compareByCreation(earlier, later, descending: true),
        greaterThan(0),
      );
    });

    test('IDs without a timestamp are treated as the oldest', () {
      final legacy = uuid.v4();
      final timed = v8At(DateTime.utc(2026));

      expect(UuidTimestampHelper.compareByCreation(legacy, timed), lessThan(0));
      expect(
        UuidTimestampHelper.compareByCreation(timed, legacy),
        greaterThan(0),
      );
    });
  });

  test('sortedByCreation orders like compareByCreation', () {
    final ids = [
      for (var i = 0; i < 30; i++) const Uuid().v8(),
      'legacy-id',
      'another-legacy',
    ]..shuffle();
    final expected = List.of(ids)
      ..sort((a, b) => UuidTimestampHelper.compareByCreation(a, b));

    expect(UuidTimestampHelper.sortedByCreation(ids, (id) => id), expected);
    expect(
      UuidTimestampHelper.sortedByCreation(ids, (id) => id, descending: true),
      expected.reversed.toList(),
    );
  });
}
