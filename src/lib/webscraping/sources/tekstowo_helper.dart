import 'package:flutter/foundation.dart';
import 'package:html/dom.dart';
import 'package:pomocnik_wokalisty/helpers/search_text.dart';
import 'package:pomocnik_wokalisty/webscraping/helpers/html_page_loader.dart';
import 'package:pomocnik_wokalisty/webscraping/helpers/text_helper.dart';
import 'package:pomocnik_wokalisty/webscraping/models/search_result_model.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';

class TekstowoHelper {
  static const String _baseUrl = 'https://www.tekstowo.pl';

  /// Loads the pages. Tests replace it.
  @visibleForTesting
  static HtmlPageLoader loader = HtmlPageLoader();
  // Note: the query must not end with ".html" - tekstowo.pl redirects
  // single-word queries with that suffix to an empty advanced-search page.
  static String _searchUrl(String encodedQuery) =>
      '$_baseUrl/szukaj?search-query=$encodedQuery';

  static Future<SearchResultModel> searchByArtistAndTitle(
    SongToFindModel songToFind,
    bool useLinkFromObject,
  ) {
    final artist = songToFind.normalizedArtist;
    final title = songToFind.normalizedTitle;

    if (artist == null || artist.isEmpty || title == null || title.isEmpty) {
      return Future.value(
        SearchResultModel(
          song: songToFind,
          state: ResultState.invalidRequestData,
        ),
      );
    }

    return _searchSongs(
      songToFind,
      _searchUrl('$artist+-+$title'),
      foundState: ResultState.artistsToChooseFinded,
      notFoundState: ResultState.cannotFindAnyArtists,
    );
  }

  static Future<SearchResultModel> searchByArtist(SongToFindModel songToFind) {
    final artist = songToFind.normalizedArtist;

    if (artist == null || artist.isEmpty) {
      return Future.value(
        SearchResultModel(
          song: songToFind,
          state: ResultState.invalidRequestData,
        ),
      );
    }

    return _searchSongs(
      songToFind,
      _searchUrl(artist),
      foundState: ResultState.artistsToChooseFinded,
      notFoundState: ResultState.cannotFindAnyArtists,
    );
  }

  static Future<SearchResultModel> searchByTitle(SongToFindModel songToFind) {
    final title = songToFind.normalizedTitle;

    if (title == null || title.isEmpty) {
      return Future.value(
        SearchResultModel(
          song: songToFind,
          state: ResultState.invalidRequestData,
        ),
      );
    }

    return _searchSongs(
      songToFind,
      _searchUrl(title),
      foundState: ResultState.songsToChooseFinded,
      notFoundState: ResultState.cannotFindAnySongs,
    );
  }

  static Future<SearchResultModel> _searchSongs(
    SongToFindModel songToFind,
    String url, {
    required ResultState foundState,
    required ResultState notFoundState,
  }) async {
    final Document parser;
    try {
      parser = await loader.load(url);
    } on PageLoadException {
      return SearchResultModel(
        song: songToFind,
        state: ResultState.connectionError,
      );
    }

    if (validateIfToManyResultsOnPage(parser)) {
      return SearchResultModel(
        song: songToFind,
        state: ResultState.toManyArtistOnList,
      );
    }

    final findedSongs = rankByMatch(
      await getSongsListFromHtmlDocument(url, parser),
      artist: songToFind.artist,
      title: songToFind.title,
    );

    if (findedSongs.isNotEmpty) {
      return SearchResultModel(song: songToFind, state: foundState)
        ..songsToChoose = findedSongs;
    }

    return SearchResultModel(song: songToFind, state: notFoundState);
  }

  static Future<SearchResultModel> searchTextByLink(
    SongToFindModel songToFind,
    bool useLinkFromObject,
  ) async {
    final link = songToFind.linkToSong;

    if (!useLinkFromObject || link == null || link.isEmpty) {
      return SearchResultModel(
        song: songToFind,
        state: ResultState.invalidRequestData,
      );
    }

    final Document parser;
    try {
      parser = await loader.load(_absoluteUrl(link));
    } on PageLoadException {
      return SearchResultModel(
        song: songToFind,
        state: ResultState.connectionError,
      );
    }

    var text = parser.querySelector("#songText > .inner-text")?.text;

    if (text == null || text.trim().isEmpty) {
      return SearchResultModel(
        song: songToFind,
        state: ResultState.cannotFindText,
      );
    }

    text = TextHelper.deleteStartAndEndEmptyLines(text);

    return SearchResultModel(song: songToFind, state: ResultState.textFinded)
      ..text = text;
  }

  static Future<List<FindedSongModel>> getSongsListFromHtmlDocument(
    String url,
    Document parser,
  ) async {
    final pageLinks = <String>[url];

    final pageItems = parser.querySelectorAll(".content > .card .page-item");
    for (final pageItem in pageItems.skip(1)) {
      // Elements with tabindex are "next"/"previous" buttons, not pages.
      if (pageItem.outerHtml.contains('tabindex=')) continue;

      final href = _firstHref(pageItem);
      if (href == null || href.isEmpty) continue;

      final pageUrl = _absoluteUrl(href);
      if (!pageLinks.contains(pageUrl)) {
        pageLinks.add(pageUrl);
      }
    }

    if (pageLinks.length == 1) {
      return getSongsFromCurrentPage(parser);
    }

    // All result pages at once - one after another took seconds.
    final pages = await Future.wait([
      for (final pageLink in pageLinks)
        pageLink == url ? Future<Document?>.value(parser) : _tryLoad(pageLink),
    ]);

    return [
      for (final page in pages)
        if (page != null) ...getSongsFromCurrentPage(page),
    ];
  }

  /// The page, or `null` when it cannot be loaded - the songs of the
  /// pages that did load are still shown.
  static Future<Document?> _tryLoad(String url) async {
    try {
      return await loader.load(url);
    } on PageLoadException {
      return null;
    }
  }

  static List<FindedSongModel> getSongsFromCurrentPage(Document parser) {
    final result = <FindedSongModel>[];

    final anchors = parser.querySelectorAll(".box-przeboje > .flex-group a");

    for (final anchor in anchors) {
      final href = anchor.attributes['href'];
      final rawName = anchor.attributes['title'] ?? anchor.text;
      if (href == null || href.isEmpty) continue;

      final songName = TextHelper.decodeFromUri(rawName.trim());
      if (songName.isEmpty) continue;

      // Format is "artist - title"; the title itself may contain " - ".
      final separatorIndex = songName.indexOf(' - ');
      final artist = separatorIndex == -1
          ? null
          : songName.substring(0, separatorIndex).trim();
      final title = separatorIndex == -1
          ? songName
          : songName.substring(separatorIndex + 3).trim();

      result.add(
        FindedSongModel(
          fullName: songName,
          title: title,
          artist: artist,
          link: href.startsWith('/') ? href.substring(1) : href,
        ),
      );
    }
    return result;
  }

  /// [songs] with the ones matching the searched [artist] and [title] first:
  /// both, then the title, then the artist; otherwise in the site's order.
  /// The site lists results alphabetically, so the wanted song could be far
  /// down the list.
  static List<FindedSongModel> rankByMatch(
    List<FindedSongModel> songs, {
    String? artist,
    String? title,
  }) {
    final wantedArtist = foldForSearch(artist?.trim() ?? '');
    final wantedTitle = foldForSearch(title?.trim() ?? '');
    int rank(FindedSongModel song) {
      final sameTitle =
          wantedTitle.isNotEmpty && foldForSearch(song.title) == wantedTitle;
      final sameArtist =
          wantedArtist.isNotEmpty &&
          foldForSearch(song.artist ?? '') == wantedArtist;
      if (sameTitle && sameArtist) return 0;
      if (sameTitle) return 1;
      if (sameArtist) return 2;
      return 3;
    }

    final ranks = [for (final song in songs) rank(song)];
    final order = List<int>.generate(songs.length, (i) => i)
      // Stable - equal ranks keep the site's order.
      ..sort((a, b) {
        final byRank = ranks[a].compareTo(ranks[b]);
        return byRank != 0 ? byRank : a.compareTo(b);
      });
    return [for (final i in order) songs[i]];
  }

  static bool validateIfToManyResultsOnPage(Document parser) {
    return parser.getElementsByClassName("page-item disbled").isNotEmpty;
  }

  static String? _firstHref(Element element) {
    final match = RegExp(r'href="([^"]*)"').firstMatch(element.outerHtml);
    return match?.group(1)?.replaceAll('&amp;', '&');
  }

  static String _absoluteUrl(String link) {
    if (link.startsWith('http')) return link;
    return link.startsWith('/') ? '$_baseUrl$link' : '$_baseUrl/$link';
  }
}
