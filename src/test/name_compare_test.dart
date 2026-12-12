import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/name_compare.dart';

void main() {
  test('names sort in Polish alphabetical order', () {
    final names = ['Żal', 'zima', 'Łąka', 'lato', 'Źródło', 'ćma', 'Cisza']
      ..sort(compareNames);

    expect(names, ['Cisza', 'ćma', 'lato', 'Łąka', 'zima', 'Źródło', 'Żal']);
  });

  test('other accents sort with their base letter', () {
    expect(compareNames('Café', 'Cafe'), 0);
    expect(compareNames('Beyoncé', 'Bob'), lessThan(0));
  });
}
