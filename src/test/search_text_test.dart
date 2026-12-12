import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/search_text.dart';

void main() {
  test('foldForSearch removes case and diacritics', () {
    expect(foldForSearch('Żółć Gęślą Jaźń'), 'zolc gesla jazn');
    expect(foldForSearch('Beyoncé Mötley Straße'), 'beyonce motley strasse');
  });

  test('matchesSearch', () {
    expect(matchesSearch('ZOLW', ['Mały żółw']), isTrue);
    expect(matchesSearch('  ', ['anything']), isTrue);
    expect(matchesSearch('kot', ['Mały żółw', 'pies']), isFalse);
  });

  test('the remembered folded text matches a fresh one', () {
    const lyrics = 'Żółta łódź płynie po Wiśle';
    expect(foldedForSearch(lyrics), foldForSearch(lyrics));
    expect(foldedForSearch(lyrics), 'zolta lodz plynie po wisle');
    expect(foldForSearch('Plain ASCII'), 'plain ascii');
  });
}
