import 'package:pomocnik_wokalisty/helpers/search_text.dart';

/// Names (song titles, playlist names) are the same when they differ only in
/// letter case or surrounding spaces - "Rock " and "rock" would be
/// indistinguishable in a list.
bool isSameName(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();

/// A key that orders names the Polish way, ignoring letter case: "ą" right
/// after "a", "ł" after "l", "ż" after "ź" after "z" - plain string
/// comparison puts them after "z". Other accented letters sort with their
/// base letter.
String nameSortKey(String name) {
  final buffer = StringBuffer();
  for (final rune in name.trim().toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    final polish = _polishLetters[char];
    if (polish != null) {
      buffer
        ..write(polish.$1)
        ..write(polish.$2);
    } else {
      buffer
        ..write(foldForSearch(char))
        ..write('0');
    }
  }
  return buffer.toString();
}

/// Orders names the Polish way, see [nameSortKey].
int compareNames(String a, String b) =>
    nameSortKey(a).compareTo(nameSortKey(b));

/// Polish letters with diacritics: base letter and rank after it.
const _polishLetters = {
  'ą': ('a', '1'),
  'ć': ('c', '1'),
  'ę': ('e', '1'),
  'ł': ('l', '1'),
  'ń': ('n', '1'),
  'ó': ('o', '1'),
  'ś': ('s', '1'),
  'ź': ('z', '1'),
  'ż': ('z', '2'),
};
