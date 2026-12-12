import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/adapters.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';

class MockBox extends Mock implements Box<Playlist> {}

class PlaylistFake extends Fake implements Playlist {}

void main() {
  setUpAll(() {
    registerFallbackValue(PlaylistFake());
  });

  group('PlaylistsRepository', () {
    late MockBox mockBox;
    late PlaylistsRepository playlistsRepository;

    final testPlaylist = const Playlist(
      uuid: '1',
      name: 'Test Playlist',
      songsIds: ['s1', 's2'],
    );

    setUp(() {
      mockBox = MockBox();
      playlistsRepository = PlaylistsRepository(box: mockBox);
    });

    test('getAllPlaylists returns list of playlists from box', () {
      when(() => mockBox.values).thenReturn([testPlaylist]);

      final result = playlistsRepository.getAllPlaylists();

      expect(result, [testPlaylist]);
      verify(() => mockBox.values).called(1);
    });

    test('addPlaylist puts playlist into box using uuid as key', () async {
      when(() => mockBox.put(any(), any())).thenAnswer((_) async => {});

      await playlistsRepository.addPlaylist(testPlaylist);

      verify(() => mockBox.put(testPlaylist.uuid, testPlaylist)).called(1);
    });

    test('deletePlaylist deletes playlist from box using uuid', () async {
      when(() => mockBox.delete(any())).thenAnswer((_) async => {});

      await playlistsRepository.deletePlaylist('1');

      verify(() => mockBox.delete('1')).called(1);
    });

    test('updatePlaylist puts updated playlist into box', () async {
      when(() => mockBox.put(any(), any())).thenAnswer((_) async => {});

      await playlistsRepository.updatePlaylist(testPlaylist);

      verify(() => mockBox.put(testPlaylist.uuid, testPlaylist)).called(1);
    });

    test('addSongs appends songs, keeping duplicates', () async {
      when(() => mockBox.get('1')).thenReturn(testPlaylist);
      when(() => mockBox.put(any(), any())).thenAnswer((_) async {});

      await playlistsRepository.addSongs('1', ['s3', 's1']);

      verify(
        () => mockBox.put(
          '1',
          testPlaylist.copyWith(songsIds: ['s1', 's2', 's3', 's1']),
        ),
      ).called(1);
    });

    test('removeSongAt removes only the entry at the given position', () async {
      const playlist = Playlist(
        uuid: '1',
        name: 'Encore',
        songsIds: ['s1', 's2', 's1'],
      );
      when(() => mockBox.get('1')).thenReturn(playlist);
      when(() => mockBox.put(any(), any())).thenAnswer((_) async {});

      await playlistsRepository.removeSongAt('1', 2);

      verify(
        () => mockBox.put('1', playlist.copyWith(songsIds: ['s1', 's2'])),
      ).called(1);
    });

    test('removeSongAt ignores a position out of range', () async {
      when(() => mockBox.get('1')).thenReturn(testPlaylist);

      await playlistsRepository.removeSongAt('1', 5);

      verifyNever(() => mockBox.put(any(), any()));
    });
  });
}
