/// Reads the creation time stored in the app's IDs (`Uuid().v8()`).
///
/// v8 from the `uuid` package stores the time (UTC) as decimal digits, but a
/// random digit is placed before the seconds. Plain string comparison is
/// therefore correct only to the minute; comparing the decoded time keeps the
/// right order down to the millisecond.
class UuidTimestampHelper {
  /// The creation time, or `null` when [uuid] is not a v8 ID of this format.
  static DateTime? extract(String uuid) {
    final hex = uuid.replaceAll('-', '');
    if (hex.length != 32 || hex[12] != '8') return null;

    // Layout (hex chars): 0-3 year, 4-5 month, 6-7 day, 8-9 hour,
    // 10-11 minute, 12 version, 13 random, 14-15 second, 16 variant,
    // 17-19 milliseconds. Every field holds decimal digits.
    int? digits(int start, int end) =>
        int.tryParse(hex.substring(start, end), radix: 10);

    final year = digits(0, 4);
    final month = digits(4, 6);
    final day = digits(6, 8);
    final hour = digits(8, 10);
    final minute = digits(10, 12);
    final second = digits(14, 16);
    final millisecond = digits(17, 20);

    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null ||
        second == null ||
        millisecond == null) {
      return null;
    }

    return DateTime.utc(year, month, day, hour, minute, second, millisecond);
  }

  /// Oldest first, or newest first when [descending]. IDs without a
  /// timestamp are treated as the oldest; equal times fall back to the ID,
  /// so the order is stable.
  static int compareByCreation(String a, String b, {bool descending = false}) {
    final timeA = extract(a);
    final timeB = extract(b);

    final int result;
    if (timeA == null || timeB == null) {
      result = timeA == timeB ? a.compareTo(b) : (timeA == null ? -1 : 1);
    } else {
      final byTime = timeA.compareTo(timeB);
      result = byTime != 0 ? byTime : a.compareTo(b);
    }

    return descending ? -result : result;
  }

  /// Sorts [items] by the creation time in their IDs, like
  /// [compareByCreation], decoding every ID once instead of in every
  /// comparison.
  static List<T> sortedByCreation<T>(
    Iterable<T> items,
    String Function(T item) id, {
    bool descending = false,
  }) {
    final keyed = [
      for (final item in items)
        (item: item, id: id(item), time: extract(id(item))),
    ];
    keyed.sort((a, b) {
      final timeA = a.time;
      final timeB = b.time;
      final int result;
      if (timeA == null || timeB == null) {
        result = timeA == timeB
            ? a.id.compareTo(b.id)
            : (timeA == null ? -1 : 1);
      } else {
        final byTime = timeA.compareTo(timeB);
        result = byTime != 0 ? byTime : a.id.compareTo(b.id);
      }
      return descending ? -result : result;
    });
    return [for (final entry in keyed) entry.item];
  }
}
