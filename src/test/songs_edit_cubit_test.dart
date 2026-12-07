import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/cubit/songs_edit_cubit.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class MockSongDeletionService extends Mock implements SongDeletionService {}

class SongFake extends Fake implements Song {}

void main() {
  setUpAll(() => registerFallbackValue(SongFake()));

  late MockSongsRepository repository;
  late SongsEditCubit cubit;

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
    cubit = SongsEditCubit(
      songsRepository: repository,
      songDeletionService: MockSongDeletionService(),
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
    )..initForm('1');

    await deletingCubit.delete();

    verify(() => deletionService.deleteSong('1')).called(1);
    await deletingCubit.close();
  });
}
