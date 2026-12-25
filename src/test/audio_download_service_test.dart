import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/youtube_audio_resolver.dart';

import 'helpers/mocks.dart';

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
    youtubeAudioResolver: YoutubeAudioResolver(
      loader: (_, _) async => YoutubeAudio(
        url: Uri.parse('https://media.example.com/audio'),
        totalBytes: 600 * 1024,
      ),
      httpClient: () => client,
    ),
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

    final cached = await service(client).downloadAudio(song);

    expect(cached?.url, song.audioUrl);
    final saved =
        verify(() => repository.updateSong(captureAny())).captured.single
            as Song;
    expect(saved.audioCachedUrl, song.audioUrl);
    expect(await File(saved.audioCachePath!).readAsBytes(), [1, 2, 3]);
  });

  test('downloads a YouTube video in ranges', () async {
    const url = 'https://m.youtube.com/watch?v=uteGVgn4Hkc';
    final youtubeSong = song.copyWith(audioUrl: url);
    when(() => repository.getSong('s1')).thenReturn(youtubeSong);
    final source = List.generate(600 * 1024, (i) => i % 251);
    final client = MockClient((request) async {
      final range = RegExp(
        r'bytes=(\d+)-(\d+)',
      ).firstMatch(request.headers['Range']!)!;
      return http.Response.bytes(
        source.sublist(int.parse(range[1]!), int.parse(range[2]!) + 1),
        206,
      );
    });

    final cached = await service(client).downloadAudio(youtubeSong);

    expect(await File(cached!.path).readAsBytes(), source);
  });

  test('replaces the previous cache of the saved URL', () async {
    final old = File('${cacheDir.path}/old.m4a')..writeAsBytesSync([9]);
    when(
      () => repository.getSong('s1'),
    ).thenReturn(song.copyWith(audioCachePath: old.path));
    final client = MockClient((_) async => http.Response.bytes([1], 200));

    final cached = await service(client).downloadAudio(song);

    expect(cached!.path, isNot(old.path));
    expect(old.existsSync(), isFalse);
  });

  test('leaves the saved song alone for a URL it does not have', () async {
    final saved = File('${cacheDir.path}/saved.m4a')..writeAsBytesSync([9]);
    when(
      () => repository.getSong('s1'),
    ).thenReturn(song.copyWith(audioCachePath: saved.path));
    final client = MockClient((_) async => http.Response.bytes([1], 200));

    final cached = await service(
      client,
    ).downloadAudio(song.copyWith(audioUrl: 'https://example.com/typed.mp3'));

    expect(await File(cached!.path).readAsBytes(), [1]);
    expect(saved.existsSync(), isTrue);
    verifyNever(() => repository.updateSong(any()));
  });

  test('does not bring back a song deleted during the download', () async {
    when(() => repository.getSong('s1')).thenReturn(null);
    final client = MockClient((_) async => http.Response.bytes([1], 200));

    expect(await service(client).downloadAudio(song), isNull);
    verifyNever(() => repository.updateSong(any()));
    expect(cacheDir.listSync(), isEmpty);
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
