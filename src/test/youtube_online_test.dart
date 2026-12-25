@Tags(['online'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/youtube_audio_resolver.dart';

import 'helpers/mocks.dart';

/// Downloads whole videos from YouTube the way the app does. Several videos,
/// because YouTube blocks clients only for some of them.
void main() {
  setUpAll(
    () => registerFallbackValue(
      const Song(uuid: '', title: '', author: '', text: ''),
    ),
  );

  for (final url in [
    'https://www.youtube.com/watch?v=uteGVgn4Hkc',
    'https://m.youtube.com/watch?v=kJQP7kiw5Fk',
    'https://youtu.be/dQw4w9WgXcQ',
  ]) {
    test('downloads $url', () async {
      final directory = await Directory.systemTemp.createTemp('youtube_test');
      addTearDown(() => directory.delete(recursive: true));
      final song = Song(
        uuid: 's1',
        title: 'T',
        author: 'A',
        text: 'x',
        audioUrl: url,
      );
      final repository = MockSongsRepository();
      when(() => repository.getSong('s1')).thenReturn(song);
      when(() => repository.updateSong(any())).thenAnswer((_) async {});

      final cached = await AudioDownloadService(
        songsRepository: repository,
        youtubeAudioResolver: YoutubeAudioResolver(),
        cacheDirectory: () async => directory,
      ).downloadAudio(song);

      expect(await File(cached!.path).length(), greaterThan(1024 * 1024));
    }, timeout: const Timeout(Duration(seconds: 90)));
  }
}
