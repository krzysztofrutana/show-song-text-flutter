class TextHelper {
  static String normalizeTextWithoutPolishSpecialChar(String text) {
    return text.replaceAll("ł", "l").replaceAll("Ł", "L");
  }

  static String decodeFromUri(String text) {
    return text.replaceAll("&amp;", "&").replaceAll("&#039;", "'");
  }

  /// Removes blank lines from the start and the end of [text], keeping the
  /// empty lines between stanzas untouched.
  static String deleteStartAndEndEmptyLines(String text) {
    final lines = text
        .replaceAll('\\n', '\n')
        .replaceAll('\r\n', '\n')
        .split('\n');

    var start = 0;
    while (start < lines.length && lines[start].trim().isEmpty) {
      start++;
    }

    var end = lines.length;
    while (end > start && lines[end - 1].trim().isEmpty) {
      end--;
    }

    return lines.sublist(start, end).join('\n');
  }
}
