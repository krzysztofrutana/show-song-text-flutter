/// Text prepared for searching: lower case without diacritics, so that
/// "zolw" finds "Żółw" and "beyonce" finds "Beyoncé".
String foldForSearch(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_folded[char] ?? char);
  }
  return buffer.toString();
}

/// Whether [query] occurs in any of [fields], ignoring letter case and
/// diacritics. An empty query matches everything.
bool matchesSearch(String query, Iterable<String> fields) {
  final folded = foldForSearch(query.trim());
  if (folded.isEmpty) return true;
  return fields.any((field) => foldForSearch(field).contains(folded));
}

const _folded = {
  // Polish
  'ą': 'a', 'ć': 'c', 'ę': 'e', 'ł': 'l', 'ń': 'n', 'ó': 'o', 'ś': 's',
  'ź': 'z', 'ż': 'z',
  // Other common Latin letters in song titles and names
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'æ': 'ae',
  'ç': 'c', 'č': 'c', 'ď': 'd', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
  'ě': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ñ': 'n', 'ň': 'n',
  'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ő': 'o', 'œ': 'oe',
  'ř': 'r', 'š': 's', 'ß': 'ss', 'ť': 't', 'ù': 'u', 'ú': 'u', 'û': 'u',
  'ü': 'u', 'ů': 'u', 'ű': 'u', 'ý': 'y', 'ÿ': 'y', 'ž': 'z',
};
