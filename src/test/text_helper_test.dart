import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/webscraping/helpers/text_helper.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';

void main() {
  group('TextHelper.deleteStartAndEndEmptyLines', () {
    test('keeps empty lines between stanzas', () {
      expect(TextHelper.deleteStartAndEndEmptyLines('a\n\nb\n'), 'a\n\nb');
    });

    test('removes leading and trailing blank lines', () {
      expect(
        TextHelper.deleteStartAndEndEmptyLines('\n  \nline 1\n\nline 2\n \n\n'),
        'line 1\n\nline 2',
      );
    });

    test('handles escaped new lines and CRLF', () {
      expect(TextHelper.deleteStartAndEndEmptyLines(r'a\nb'), 'a\nb');
      expect(
        TextHelper.deleteStartAndEndEmptyLines('a\r\n\r\nb\r\n'),
        'a\n\nb',
      );
    });

    test('returns empty string for blank text', () {
      expect(TextHelper.deleteStartAndEndEmptyLines('\n \n'), '');
    });
  });

  group('SongToFindModel', () {
    test('encodes query components', () {
      final model = SongToFindModel('AC/DC & Co', 'Długa droga + w dół');
      expect(model.normalizedArtist, 'AC%2FDC+%26+Co');
      expect(
        model.normalizedTitle,
        Uri.encodeQueryComponent('Dluga droga + w dól'),
      );
    });

    test('empty values are null', () {
      final model = SongToFindModel('  ', null);
      expect(model.normalizedArtist, isNull);
      expect(model.normalizedTitle, isNull);
    });
  });
}
