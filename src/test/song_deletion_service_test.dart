import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/hive_registrar.g.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

class MockAudioFileStorage extends Mock implements AudioFileStorage {}

/// Runs against real repositories over in-memory Hive boxes.
void main() {
  late Box<Song> songBox;
  late Box<Playlist> playlistBox;
  late Box<Recording> recordingBox;
  late MockAudioFileStorage fileStorage;
  late SongDeletionService service;
  late Directory dir;
  var boxNumber = 0;

  setUpAll(Hive.registerAdapters);

  setUp(() async {
    boxNumber++;
    songBox = await Hive.openBox('songs$boxNumber', bytes: Uint8List(0));
    playlistBox = await Hive.openBox(
      'playlists$boxNumber',
      bytes: Uint8List(0),
    );
    recordingBox = await Hive.openBox(
      'recordings$boxNumber',
      bytes: Uint8List(0),
    );
    dir = await Directory.systemTemp.createTemp('deletion_test');
    fileStorage = MockAudioFileStorage();
    when(() => fileStorage.deleteIfStored(any())).thenAnswer((_) async {});
    service = SongDeletionService(
      songsRepository: SongsRepository(box: songBox),
      playlistsRepository: PlaylistsRepository(box: playlistBox),
      recordingsRepository: RecordingsRepository(box: recordingBox),
      audioFileStorage: fileStorage,
    );
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  Song song(String id, {String? cache, String? file}) => Song(
    uuid: id,
    title: 't$id',
    author: 'a',
    text: 'x',
    audioCachePath: cache,
    audioFilePath: file,
  );

  test('removes songs from playlists, recordings and storage', () async {
    final cache = File('${dir.path}/cache.m4a')..writeAsBytesSync([1]);
    final take = File('${dir.path}/take.m4a')..writeAsBytesSync([1]);
    await songBox.putAll({
      '1': song('1', cache: cache.path, file: '/docs/audio/1.mp3'),
      '2': song('2'),
      '3': song('3'),
    });
    await playlistBox.putAll({
      'p': const Playlist(uuid: 'p', name: 'P', songsIds: ['1', '2', '1', '3']),
      'o': const Playlist(uuid: 'o', name: 'O', songsIds: ['2']),
    });
    await recordingBox.put(
      'r',
      Recording(
        uuid: 'r',
        songUuid: '1',
        filePath: take.path,
        durationMs: 1,
        createdAt: DateTime(2026),
      ),
    );

    await service.deleteSongs(['1', '3']);

    expect(songBox.keys, ['2']);
    expect(playlistBox.get('p')!.songsIds, ['2']);
    expect(playlistBox.get('o')!.songsIds, ['2']);
    expect(recordingBox.isEmpty, isTrue);
    expect(cache.existsSync(), isFalse);
    expect(take.existsSync(), isFalse);
    verify(() => fileStorage.deleteIfStored('/docs/audio/1.mp3')).called(1);
  });

  test('a bulk delete updates a watched list once', () async {
    await songBox.putAll({for (var i = 0; i < 20; i++) '$i': song('$i')});
    final updates = <int>[];
    final subscription = SongsRepository(
      box: songBox,
    ).watchAllSongs().listen((songs) => updates.add(songs.length));
    await Future<void>.delayed(Duration.zero);

    await service.deleteSongs([for (var i = 0; i < 10; i++) '$i']);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await subscription.cancel();

    expect(updates, [20, 10]);
  });
}
