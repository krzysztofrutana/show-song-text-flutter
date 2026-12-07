import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class SongFake extends Fake implements Song {}

void main() {
  setUpAll(() => registerFallbackValue(SongFake()));

  late Directory cacheDir;
  late MockSongsRepository repository;

  const song = Song(
    uuid: 's1',
    title: 'T',
    author: 'A',
    text: 'x',
    audioUrl: 'https://example.com/song.mp3',
  );

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('audio_cache_test');
    repository = MockSongsRepository();
    when(() => repository.getSong('s1')).thenReturn(song);
    when(() => repository.updateSong(any())).thenAnswer((_) async {});
  });

  tearDown(() => cacheDir.delete(recursive: true));

  AudioDownloadService service(MockClient client) => AudioDownloadService(
    songsRepository: repository,
    httpClient: () => client,
    cacheDirectory: () async => cacheDir,
    responseTimeout: const Duration(milliseconds: 100),
  );

  test('stores a downloaded audio file in the cache', () async {
    final client = MockClient(
      (_) async => http.Response.bytes(
        [1, 2, 3],
        200,
        headers: {'content-type': 'audio/mpeg'},
      ),
    );

    expect(await service(client).downloadAudio(song), isTrue);

    final saved =
        verify(() => repository.updateSong(captureAny())).captured.single
            as Song;
    expect(saved.audioCachedUrl, song.audioUrl);
    expect(await File(saved.audioCachePath!).readAsBytes(), [1, 2, 3]);
  });

  test('a web page is not saved as audio', () async {
    final client = MockClient(
      (_) async => http.Response(
        '<html></html>',
        200,
        headers: {'content-type': 'text/html; charset=utf-8'},
      ),
    );

    await expectLater(
      service(client).downloadAudio(song),
      throwsA(isA<NotAudioException>()),
    );
    verifyNever(() => repository.updateSong(any()));
    expect(cacheDir.listSync(), isEmpty);
  });

  test('gives up when the server does not answer', () async {
    final client = MockClient((_) => Completer<http.Response>().future);

    await expectLater(
      service(client).downloadAudio(song),
      throwsA(isA<TimeoutException>()),
    );
    expect(cacheDir.listSync(), isEmpty);
  });

  test('looksLikeAudio', () {
    expect(AudioDownloadService.looksLikeAudio('audio/mpeg'), isTrue);
    expect(AudioDownloadService.looksLikeAudio('audio/mp4; x=1'), isTrue);
    expect(
      AudioDownloadService.looksLikeAudio('application/octet-stream'),
      isTrue,
    );
    expect(AudioDownloadService.looksLikeAudio(''), isTrue);
    expect(AudioDownloadService.looksLikeAudio('text/html'), isFalse);
    expect(AudioDownloadService.looksLikeAudio('application/json'), isFalse);
  });
}
