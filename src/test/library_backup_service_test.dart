import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/services/library_backup_service.dart';

class FakeSongsRepository extends Fake implements SongsRepository {
  final songs = <String, Song>{};

  @override
  List<Song> getAllSongs() => songs.values.toList();

  @override
  Song? getSong(String uuid) => songs[uuid];

  @override
  Future<void> addSong(Song song) async => songs[song.uuid] = song;

  @override
  Future<void> updateSong(Song song) async => songs[song.uuid] = song;

  @override
  Future<void> putSongs(Iterable<Song> list) async {
    for (final song in list) {
      songs[song.uuid] = song;
    }
  }
}

class FakePlaylistsRepository extends Fake implements PlaylistsRepository {
  final playlists = <String, Playlist>{};

  @override
  List<Playlist> getAllPlaylists() => playlists.values.toList();

  @override
  Playlist? getPlaylist(String uuid) => playlists[uuid];

  @override
  Future<void> addPlaylist(Playlist playlist) async =>
      playlists[playlist.uuid] = playlist;

  @override
  Future<void> updatePlaylist(Playlist playlist) async =>
      playlists[playlist.uuid] = playlist;

  @override
  Future<void> putPlaylists(Iterable<Playlist> list) async {
    for (final playlist in list) {
      playlists[playlist.uuid] = playlist;
    }
  }
}

void main() {
  late FakeSongsRepository songs;
  late FakePlaylistsRepository playlists;
  late LibraryBackupService service;

  const song = Song(
    uuid: 's1',
    title: 'Żółw',
    author: 'Zespół',
    text: 'Tekst\nlinia',
    audioUrl: 'https://youtu.be/dQw4w9WgXcQ',
    audioFilePath: '/device/only.mp3',
  );
  const playlist = Playlist(uuid: 'p1', name: 'Koncert', songsIds: ['s1']);

  LibraryBackupService serviceFor(
    FakeSongsRepository songs,
    FakePlaylistsRepository playlists,
  ) => LibraryBackupService(
    songsRepository: songs,
    playlistsRepository: playlists,
    now: () => DateTime(2026, 12, 7),
  );

  setUp(() {
    songs = FakeSongsRepository();
    playlists = FakePlaylistsRepository();
    service = serviceFor(songs, playlists);
  });

  test('a backup restores the library on another device', () async {
    songs.songs['s1'] = song;
    playlists.playlists['p1'] = playlist;
    final json = service.exportJson();

    final newSongs = FakeSongsRepository();
    final newPlaylists = FakePlaylistsRepository();
    final result = await serviceFor(newSongs, newPlaylists).importJson(json);

    expect(result.songsAdded, 1);
    expect(result.playlistsAdded, 1);
    final restored = newSongs.songs['s1']!;
    expect(restored.title, 'Żółw');
    expect(restored.text, 'Tekst\nlinia');
    expect(restored.audioUrl, song.audioUrl);
    // Device paths are not part of a backup.
    expect(restored.audioFilePath, isNull);
    expect(newPlaylists.playlists['p1'], playlist);
  });

  test('the export does not contain device paths', () {
    songs.songs['s1'] = song;
    expect(service.exportJson(), isNot(contains('/device/only.mp3')));
    expect(service.fileName(), 'pomocnik-wokalisty-2026-12-07.json');
  });

  test('an item with the same id is updated, keeping local audio', () async {
    songs.songs['s1'] = song;
    final json = jsonEncode({
      'format': LibraryBackupService.format,
      'version': 1,
      'songs': [
        {
          'uuid': 's1',
          'title': 'Żółw',
          'author': 'Zespół',
          'text': 'Nowy tekst',
          'audioUrl': song.audioUrl,
        },
      ],
      'playlists': [],
    });

    final result = await service.importJson(json);

    expect(result.songsUpdated, 1);
    expect(songs.songs['s1']!.text, 'Nowy tekst');
    expect(songs.songs['s1']!.audioFilePath, '/device/only.mp3');
  });

  test('a song with the same title is not duplicated', () async {
    songs.songs['local'] = const Song(
      uuid: 'local',
      title: 'żółw ',
      author: 'A',
      text: 'x',
    );
    final json = jsonEncode({
      'format': LibraryBackupService.format,
      'version': 1,
      'songs': [
        {'uuid': 'other', 'title': 'Żółw', 'author': 'A', 'text': 'y'},
      ],
      'playlists': [
        {
          'uuid': 'p9',
          'name': 'Nowa',
          'songsIds': ['other', 'missing'],
        },
      ],
    });

    final result = await service.importJson(json);

    expect(songs.songs.keys, ['local']);
    expect(result.skipped, 1);
    // The playlist points to the song already in the library.
    expect(playlists.playlists['p9']!.songsIds, ['local']);
  });

  test('a playlist with a taken name is skipped', () async {
    playlists.playlists['mine'] = const Playlist(
      uuid: 'mine',
      name: 'Koncert',
      songsIds: [],
    );
    final json = jsonEncode({
      'format': LibraryBackupService.format,
      'version': 1,
      'songs': [],
      'playlists': [
        {'uuid': 'p1', 'name': 'koncert', 'songsIds': []},
      ],
    });

    final result = await service.importJson(json);

    expect(result.skipped, 1);
    expect(playlists.playlists.keys, ['mine']);
  });

  test('other files are rejected', () async {
    for (final json in [
      'not json',
      '{"format": "something else"}',
      '{"format": "${LibraryBackupService.format}", "version": 99}',
      '{"format": "${LibraryBackupService.format}", "version": 1, '
          '"songs": [{"uuid": 1}]}',
    ]) {
      await expectLater(
        service.importJson(json),
        throwsA(isA<InvalidBackupException>()),
        reason: json,
      );
    }
    expect(songs.songs, isEmpty);
  });

  test(
    'a damaged entry rejects the whole file before anything is written',
    () async {
      final json = jsonEncode({
        'format': LibraryBackupService.format,
        'version': 1,
        'songs': [
          {'uuid': 'ok', 'title': 'Fine', 'author': 'A', 'text': 'x'},
          {'uuid': 'x' * 300, 'title': 'Too long id', 'text': 'x'},
          {'uuid': 'empty', 'title': '  ', 'text': 'x'},
        ],
      });

      await expectLater(
        service.importJson(json),
        throwsA(isA<InvalidBackupException>()),
      );
      expect(songs.songs, isEmpty);
    },
  );

  test('an update never gives a song the title of another one', () async {
    songs.songs['s1'] = song;
    songs.songs['s2'] = const Song(
      uuid: 's2',
      title: 'Taken',
      author: 'A',
      text: 'x',
    );
    final json = jsonEncode({
      'format': LibraryBackupService.format,
      'version': 1,
      'songs': [
        {'uuid': 's1', 'title': 'taken ', 'author': 'A', 'text': 'y'},
      ],
    });

    final result = await service.importJson(json);

    expect(result.skipped, 1);
    expect(songs.songs['s1']!.title, song.title);
  });

  test('only web audio links are imported', () async {
    final json = jsonEncode({
      'format': LibraryBackupService.format,
      'version': 1,
      'songs': [
        {
          'uuid': 'a',
          'title': 'Local',
          'text': 'x',
          'audioUrl': 'file:///sdcard/secret.mp3',
        },
        {
          'uuid': 'b',
          'title': 'Web',
          'text': 'x',
          'audioUrl': 'https://example.com/a.mp3',
        },
      ],
    });

    await service.importJson(json);

    expect(songs.songs['a']!.audioUrl, isNull);
    expect(songs.songs['b']!.audioUrl, 'https://example.com/a.mp3');
  });
}
