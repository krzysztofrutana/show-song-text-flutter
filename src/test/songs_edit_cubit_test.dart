import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/cubit/songs_edit_cubit.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class MockSongDeletionService extends Mock implements SongDeletionService {}

class MockAudioDownloadService extends Mock implements AudioDownloadService {}

class SongFake extends Fake implements Song {}

void main() {
  setUpAll(() => registerFallbackValue(SongFake()));

  late MockSongsRepository repository;
  late MockAudioDownloadService downloadService;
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
    existingFiles
      ..clear()
      ..add(songWithUrl.audioCachePath!);
    cubit = SongsEditCubit(
      songsRepository: repository,
      songDeletionService: MockSongDeletionService(),
      audioDownloadService: downloadService,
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
          return true;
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

    test('downloadAudio clears the progress when the download fails', () async {
      when(
        () => downloadService.downloadAudio(any()),
      ).thenThrow(Exception('network'));

      await expectLater(cubit.downloadAudio(), throwsException);
      expect(cubit.state.isDownloadingAudio, isFalse);
    });
  });
}
