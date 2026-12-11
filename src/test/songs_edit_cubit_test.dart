import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/cubit/songs_edit_cubit.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class MockSongDeletionService extends Mock implements SongDeletionService {}

class MockAudioDownloadService extends Mock implements AudioDownloadService {}

class MockAudioFileStorage extends Mock implements AudioFileStorage {}

class SongFake extends Fake implements Song {}

void main() {
  setUpAll(() => registerFallbackValue(SongFake()));

  late MockSongsRepository repository;
  late MockAudioDownloadService downloadService;
  late MockAudioFileStorage fileStorage;
  late SongsEditCubit cubit;

  /// Cache files that "exist" on disk.
  final existingFiles = <String>{};

  const songWithUrl = Song(
    uuid: '1',
    title: 'Title',
    author: 'Author',
    text: 'Text',
    audioUrl: 'https://example.com/a.mp3',
    audioCachePath: '/non/existing/cache.m4a',
    audioCachedUrl: 'https://example.com/a.mp3',
  );

  setUp(() {
    repository = MockSongsRepository();
    when(() => repository.getSong('1')).thenReturn(songWithUrl);
    when(() => repository.updateSong(any())).thenAnswer((_) async {});
    downloadService = MockAudioDownloadService();
    fileStorage = MockAudioFileStorage();
    // A picked file is "copied" to stored/<name>.
    when(() => fileStorage.store(any(), any())).thenAnswer(
      (i) async => (i.positionalArguments[1] as String).startsWith('stored/')
          ? i.positionalArguments[1] as String
          : 'stored/${(i.positionalArguments[1] as String).split('/').last}',
    );
    when(() => fileStorage.deleteIfStored(any())).thenAnswer((_) async {});
    existingFiles
      ..clear()
      ..add(songWithUrl.audioCachePath!);
    cubit = SongsEditCubit(
      songsRepository: repository,
      songDeletionService: MockSongDeletionService(),
      audioDownloadService: downloadService,
      audioFileStorage: fileStorage,
      fileExists: existingFiles.contains,
    )..initForm('1');
  });

  tearDown(() => cubit.close());

  Song savedSong() =>
      verify(() => repository.updateSong(captureAny())).captured.single as Song;

  test('clearing the audio URL removes it', () {
    cubit.updateAudioUrl('');
    expect(cubit.state.audioUrl, isNull);
    expect(cubit.isModified, isTrue);
  });

  test('clearing the audio file removes it', () {
    cubit.updateAudioUrl(null);
    cubit.updateAudioFilePath('/music/song.mp3');
    expect(cubit.state.audioFilePath, '/music/song.mp3');

    cubit.updateAudioFilePath(null);
    expect(cubit.state.audioFilePath, isNull);
  });

  test('save keeps the cache when the URL did not change', () async {
    cubit.updateTitle('New title');
    await cubit.save();

    final song = savedSong();
    expect(song.title, 'New title');
    expect(song.audioCachePath, songWithUrl.audioCachePath);
    expect(song.hasValidAudioCache, isTrue);
  });

  test('save drops the stale cache when the URL changed', () async {
    cubit.updateAudioUrl('https://example.com/other.mp3');
    await cubit.save();

    final song = savedSong();
    expect(song.audioUrl, 'https://example.com/other.mp3');
    expect(song.audioCachePath, isNull);
    expect(song.audioCachedUrl, isNull);
  });

  test('save drops the cache when the URL was removed', () async {
    cubit.updateAudioUrl('');
    await cubit.save();

    final song = savedSong();
    expect(song.audioUrl, isNull);
    expect(song.audioCachePath, isNull);
  });

  test('delete uses the deletion service', () async {
    final deletionService = MockSongDeletionService();
    when(() => deletionService.deleteSong('1')).thenAnswer((_) async {});
    final deletingCubit = SongsEditCubit(
      songsRepository: repository,
      songDeletionService: deletionService,
      audioDownloadService: downloadService,
      audioFileStorage: fileStorage,
    )..initForm('1');

    await deletingCubit.delete();

    verify(() => deletionService.deleteSong('1')).called(1);
    await deletingCubit.close();
  });

  group('audio cache', () {
    test('is reported for the saved URL when the file exists', () {
      expect(cubit.state.isAudioCached, isTrue);
    });

    test('is not reported when the cache file is gone', () {
      existingFiles.clear();
      cubit.initForm('1');
      expect(cubit.state.isAudioCached, isFalse);
    });

    test('follows the typed URL', () {
      cubit.updateAudioUrl('https://example.com/other.mp3');
      expect(cubit.state.isAudioCached, isFalse);

      cubit.updateAudioUrl(songWithUrl.audioUrl);
      expect(cubit.state.isAudioCached, isTrue);
    });

    test(
      'downloadAudio downloads the typed URL and refreshes the state',
      () async {
        const newUrl = 'https://example.com/other.mp3';
        const cachePath = '/cache/other.m4a';
        cubit.updateAudioUrl(newUrl);
        when(() => downloadService.downloadAudio(any())).thenAnswer((
          invocation,
        ) async {
          // The service stores the cache in the saved song.
          when(() => repository.getSong('1')).thenReturn(
            songWithUrl.copyWith(
              audioCachePath: cachePath,
              audioCachedUrl: newUrl,
            ),
          );
          existingFiles.add(cachePath);
          return const CachedAudio(path: cachePath, url: newUrl);
        });

        final states = <SongsEditState>[];
        final subscription = cubit.stream.listen(states.add);
        final success = await cubit.downloadAudio();
        await subscription.cancel();

        expect(success, isTrue);
        final downloaded =
            verify(
                  () => downloadService.downloadAudio(captureAny()),
                ).captured.single
                as Song;
        expect(downloaded.audioUrl, newUrl);
        expect(states.first.isDownloadingAudio, isTrue);
        expect(cubit.state.isDownloadingAudio, isFalse);
        expect(cubit.state.isAudioCached, isTrue);
      },
    );

    test('a download of a typed URL is kept until the song is saved', () async {
      const newUrl = 'https://example.com/other.mp3';
      const cachePath = '/cache/other.m4a';
      cubit.updateAudioUrl(newUrl);
      // The saved song has another URL, so the service does not store it.
      when(() => downloadService.downloadAudio(any())).thenAnswer((_) async {
        existingFiles.add(cachePath);
        return const CachedAudio(path: cachePath, url: newUrl);
      });

      expect(await cubit.downloadAudio(), isTrue);
      expect(cubit.state.isAudioCached, isTrue);

      await cubit.save();

      final song = savedSong();
      expect(song.audioUrl, newUrl);
      expect(song.audioCachePath, cachePath);
      expect(song.audioCachedUrl, newUrl);
    });

    test('downloadAudio clears the progress when the download fails', () async {
      when(
        () => downloadService.downloadAudio(any()),
      ).thenThrow(Exception('network'));

      await expectLater(cubit.downloadAudio(), throwsException);
      expect(cubit.state.isDownloadingAudio, isFalse);
    });
  });

  test('save keeps a picked file in the app folder', () async {
    cubit.updateAudioUrl('');
    cubit.updateAudioFilePath('/cache/file_picker/song.mp3');
    await cubit.save();

    expect(savedSong().audioFilePath, 'stored/song.mp3');
    expect(cubit.state.audioFilePath, 'stored/song.mp3');
    expect(cubit.isModified, isFalse);
  });

  test('save removes the stored file that was replaced', () async {
    when(() => repository.getSong('1')).thenReturn(
      const Song(
        uuid: '1',
        title: 'Title',
        author: 'Author',
        text: 'Text',
        audioFilePath: 'stored/old.mp3',
      ),
    );
    cubit.initForm('1');

    cubit.updateAudioFilePath('/cache/file_picker/new.mp3');
    await cubit.save();

    verify(() => fileStorage.deleteIfStored('stored/old.mp3')).called(1);
  });

  test('save keeps the stored file that did not change', () async {
    when(() => repository.getSong('1')).thenReturn(
      const Song(
        uuid: '1',
        title: 'Title',
        author: 'Author',
        text: 'Text',
        audioFilePath: 'stored/old.mp3',
      ),
    );
    cubit.initForm('1');

    cubit.updateTitle('New title');
    await cubit.save();

    verifyNever(() => fileStorage.deleteIfStored(any()));
  });

  test('isTitleTaken ignores the edited song and letter case', () {
    when(() => repository.getAllSongs()).thenReturn([
      songWithUrl,
      const Song(uuid: '2', title: 'Other', author: 'A', text: 'x'),
    ]);

    expect(cubit.isTitleTaken('title'), isFalse);
    expect(cubit.isTitleTaken(' other '), isTrue);
  });

  test('a failed save keeps the files of the saved song', () async {
    final dir = await Directory.systemTemp.createTemp('songs_edit_test');
    addTearDown(() => dir.delete(recursive: true));
    final cache = File('${dir.path}/cache.m4a')..writeAsBytesSync([1]);
    when(
      () => repository.getSong('1'),
    ).thenReturn(songWithUrl.copyWith(audioCachePath: cache.path));
    when(() => repository.updateSong(any())).thenThrow(Exception('disk full'));
    existingFiles.add(cache.path);
    cubit.initForm('1');

    cubit.updateAudioUrl('https://example.com/other.mp3');
    await expectLater(cubit.save(), throwsException);

    expect(cache.existsSync(), isTrue);
    expect(cubit.isModified, isTrue);
  });

  test('save trims the title and author', () async {
    cubit.updateTitle('  Title ');
    cubit.updateAuthor(' Author  ');
    await cubit.save();

    final song = savedSong();
    expect(song.title, 'Title');
    expect(song.author, 'Author');
  });
}
