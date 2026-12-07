import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

class MockRecordingsRepository extends Mock implements RecordingsRepository {}

class MockAudioFileStorage extends Mock implements AudioFileStorage {}

class PlaylistFake extends Fake implements Playlist {}

void main() {
  setUpAll(() => registerFallbackValue(PlaylistFake()));

  test('removes the song from playlists, recordings and storage', () async {
    final songs = MockSongsRepository();
    final playlists = MockPlaylistsRepository();
    final recordings = MockRecordingsRepository();

    const playlist = Playlist(uuid: 'p', name: 'P', songsIds: ['1', '2', '1']);
    const other = Playlist(uuid: 'o', name: 'O', songsIds: ['2']);

    when(() => playlists.getAllPlaylists()).thenReturn([playlist, other]);
    when(() => playlists.updatePlaylist(any())).thenAnswer((_) async {});
    when(() => recordings.getBySongUuid('1')).thenReturn([
      Recording(
        uuid: 'r',
        songUuid: '1',
        filePath: '/non/existing/file.m4a',
        durationMs: 1,
        createdAt: DateTime(2026),
      ),
    ]);
    when(() => recordings.deleteBySongUuid('1')).thenAnswer((_) async {});
    when(() => songs.getSong('1')).thenReturn(
      const Song(
        uuid: '1',
        title: 't',
        author: 'a',
        text: 'x',
        audioCachePath: '/non/existing/cache.m4a',
        audioFilePath: '/docs/audio/1-1.mp3',
      ),
    );
    when(() => songs.deleteSong('1')).thenAnswer((_) async {});
    final fileStorage = MockAudioFileStorage();
    when(() => fileStorage.deleteIfStored(any())).thenAnswer((_) async {});

    await SongDeletionService(
      songsRepository: songs,
      playlistsRepository: playlists,
      recordingsRepository: recordings,
      audioFileStorage: fileStorage,
    ).deleteSong('1');

    final updated =
        verify(() => playlists.updatePlaylist(captureAny())).captured.single
            as Playlist;
    expect(updated.uuid, 'p');
    expect(updated.songsIds, ['2']);
    verify(() => recordings.deleteBySongUuid('1')).called(1);
    verify(() => songs.deleteSong('1')).called(1);
    verify(() => fileStorage.deleteIfStored('/docs/audio/1-1.mp3')).called(1);
  });
}
