import 'package:chaleno/chaleno.dart';
import 'package:pomocnik_wokalisty/webscraping/helpers/text_helper.dart';
import 'package:pomocnik_wokalisty/webscraping/models/search_result_model.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';

class TekstowoHelper {
  static const String _baseUrl = 'https://www.tekstowo.pl';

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
    Parser? parser;

    try {
      parser = await Chaleno().load(url);
    } catch (e) {
      return SearchResultModel(
        song: songToFind,
        state: ResultState.connectionError,
      );
    }

    if (parser == null) {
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

    final findedSongs = await getSongsListFromHtmlDocument(url, parser);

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

    Parser? parser;
    try {
      parser = await Chaleno().load(_absoluteUrl(link));
    } catch (e) {
      return SearchResultModel(
        song: songToFind,
        state: ResultState.connectionError,
      );
    }

    var text = parser?.querySelector("#songText > .inner-text").text;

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
    Parser parser,
  ) async {
    final pageLinks = <String>[url];

    final pageItems = parser.querySelectorAll(".content > .card .page-item");
    for (final pageItem in pageItems.skip(1)) {
      // Elements with tabindex are "next"/"previous" buttons, not pages.
      if (pageItem.html?.contains('tabindex=') ?? false) continue;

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

    final findedSongs = <FindedSongModel>[];
    for (final pageLink in pageLinks) {
      try {
        final pageParser = pageLink == url
            ? parser
            : await Chaleno().load(pageLink);
        if (pageParser == null) continue;
        findedSongs.addAll(getSongsFromCurrentPage(pageParser));
      } catch (e) {
        continue;
      }
    }

    return findedSongs;
  }

  static List<FindedSongModel> getSongsFromCurrentPage(Parser parser) {
    final result = <FindedSongModel>[];

    final anchors = parser.querySelectorAll(".box-przeboje > .flex-group a");

    for (final anchor in anchors) {
      final href = anchor.href;
      final rawName = anchor.title ?? anchor.text;
      if (href == null || href.isEmpty || rawName == null) continue;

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

  static bool validateIfToManyResultsOnPage(Parser parser) {
    return parser.getElementsByClassName("page-item disbled").isNotEmpty;
  }

  static String? _firstHref(Result element) {
    final html = element.html;
    if (html == null) return null;
    final match = RegExp(r'href="([^"]*)"').firstMatch(html);
    return match?.group(1)?.replaceAll('&amp;', '&');
  }

  static String _absoluteUrl(String link) {
    if (link.startsWith('http')) return link;
    return link.startsWith('/') ? '$_baseUrl$link' : '$_baseUrl/$link';
  }
}
