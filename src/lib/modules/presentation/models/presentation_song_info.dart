import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';

/// A single page of the presentation - one song shown as scrollable text.
class PresentationSongInfo {
  const PresentationSongInfo({
    required this.songNumber,
    required this.totalSongsCount,
    required this.song,
  });

  final int songNumber;
  final int totalSongsCount;
  final Song song;

  String get title => song.title;

  String get pageText => song.text.trim();

  bool get nextSongExist => songNumber < totalSongsCount;

  bool get previousSongExist => songNumber > 1;
}
