import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pomocnik_wokalisty/webscraping/helpers/html_page_loader.dart';
import 'package:pomocnik_wokalisty/webscraping/models/search_result_model.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';
import 'package:pomocnik_wokalisty/webscraping/sources/tekstowo_helper.dart';

/// A page in the shape of tekstowo.pl search results.
const _searchPage = '''
<html><body><div class="content">
  <div class="box-przeboje"><div class="flex-group">
    <a href="/piosenka,happysad,dluga_droga_w_dol.html"
       title="Happysad - Długa droga w dół">Happysad - Długa droga w dół</a>
  </div></div>
</div></body></html>
''';

const _songPage = '''
<html><body><div id="songText"><div class="inner-text">

Pierwsza linia
Druga linia

</div></div></body></html>
''';

void main() {
  late HtmlPageLoader originalLoader;

  setUp(() => originalLoader = TekstowoHelper.loader);
  tearDown(() => TekstowoHelper.loader = originalLoader);

  void serve(Future<http.Response> Function(http.Request) handler) {
    TekstowoHelper.loader = HtmlPageLoader(
      httpClient: () => MockClient(handler),
      timeout: const Duration(milliseconds: 100),
    );
  }

  http.Response page(String html) => http.Response.bytes(
    // No charset in the header - the page must still be read as UTF-8.
    utf8.encode(html),
    200,
    headers: {'content-type': 'text/html'},
  );

  test('lists the songs found', () async {
    serve((_) async => page(_searchPage));

    final result = await TekstowoHelper.searchByTitle(
      SongToFindModel(null, 'Długa droga w dół'),
    );

    expect(result.state, ResultState.songsToChooseFinded);
    final song = result.songsToChoose.single;
    expect(song.artist, 'Happysad');
    expect(song.title, 'Długa droga w dół');
    expect(song.link, 'piosenka,happysad,dluga_droga_w_dol.html');
  });

  test('reads the song text', () async {
    serve((_) async => page(_songPage));

    final result = await TekstowoHelper.searchTextByLink(
      SongToFindModel('Happysad', 'Długa droga w dół')
        ..linkToSong = 'piosenka,happysad,dluga_droga_w_dol.html',
      true,
    );

    expect(result.state, ResultState.textFinded);
    expect(result.text, 'Pierwsza linia\nDruga linia');
  });

  test('an HTTP error is a connection error, not "nothing found"', () async {
    serve((_) async => http.Response('', 503));

    final result = await TekstowoHelper.searchByTitle(
      SongToFindModel(null, 'Tytuł'),
    );

    expect(result.state, ResultState.connectionError);
  });

  test('a server that does not answer is a connection error', () async {
    serve((_) => Completer<http.Response>().future);

    final result = await TekstowoHelper.searchByArtist(
      SongToFindModel('Happysad', null),
    );

    expect(result.state, ResultState.connectionError);
  });

  test('the searched song comes first, then same title, then artist', () {
    FindedSongModel song(String artist, String title) => FindedSongModel(
      fullName: '$artist - $title',
      title: title,
      artist: artist,
      link: '$artist/$title',
    );
    final ranked = TekstowoHelper.rankByMatch(
      [
        song('Dr. Huckenbush', 'Autobiografia'),
        song('Perfect', 'Ale pięknie jest'),
        song('Perfect', 'Autobiografia'),
        song('Liroy', 'Autobiografia'),
        song('Ed Sheeran', 'Perfect'),
      ],
      artist: 'perfect',
      title: 'autobiografia ',
    );

    expect(ranked.map((s) => s.fullName), [
      'Perfect - Autobiografia',
      'Dr. Huckenbush - Autobiografia',
      'Liroy - Autobiografia',
      'Perfect - Ale pięknie jest',
      'Ed Sheeran - Perfect',
    ]);
  });
}
