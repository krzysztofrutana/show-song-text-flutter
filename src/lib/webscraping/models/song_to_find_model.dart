import 'package:pomocnik_wokalisty/webscraping/helpers/text_helper.dart';

class SongToFindModel {
  SongToFindModel(this.artist, this.title) {
    normalizedArtist = _normalize(artist);
    normalizedTitle = _normalize(title);
  }

  String? fullSongName;
  String? artist;
  String? title;
  String? normalizedArtist;
  String? normalizedTitle;
  String? linkToSong;

  static String? _normalize(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;

    return Uri.encodeQueryComponent(
      TextHelper.normalizeTextWithoutPolishSpecialChar(trimmed),
    );
  }
}
