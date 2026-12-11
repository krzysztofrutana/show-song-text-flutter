import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class SongFake extends Fake implements Song {}

void main() {
  setUpAll(() => registerFallbackValue(SongFake()));

  late Directory root;
  late Directory storageDir;
  late AudioFileStorage storage;
  late File picked;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('audio_storage_test');
    storageDir = Directory('${root.path}/audio');
    storage = AudioFileStorage(directory: () async => storageDir);
    picked = File('${root.path}/cache/song.mp3');
    await picked.create(recursive: true);
    await picked.writeAsBytes([7, 7]);
  });

  tearDown(() => root.delete(recursive: true));

  test('copies a picked file into its folder', () async {
    final stored = await storage.store('s1', picked.path);

    expect(stored, startsWith('${storageDir.path}/s1-'));
    expect(stored, endsWith('.mp3'));
    expect(await File(stored).readAsBytes(), [7, 7]);
    expect(await storage.isStored(stored), isTrue);
  });

  test('leaves stored files and content URIs as they are', () async {
    final stored = await storage.store('s1', picked.path);

    expect(await storage.store('s1', stored), stored);
    expect(
      await storage.store('s1', 'content://media/audio/1'),
      'content://media/audio/1',
    );
  });

  test('deletes only its own files', () async {
    final stored = await storage.store('s1', picked.path);

    await storage.deleteIfStored(stored);
    await storage.deleteIfStored(picked.path);

    expect(File(stored).existsSync(), isFalse);
    expect(picked.existsSync(), isTrue);
  });

  test('migrate moves picked files of saved songs', () async {
    final repository = MockSongsRepository();
    final song = Song(
      uuid: 's1',
      title: 'T',
      author: 'A',
      text: 'x',
      audioFilePath: picked.path,
    );
    const missing = Song(
      uuid: 's2',
      title: 'T',
      author: 'A',
      text: 'x',
      audioFilePath: '/gone/file.mp3',
    );
    when(() => repository.getAllSongs()).thenReturn([song, missing]);
    when(() => repository.getSong('s1')).thenReturn(song);
    when(() => repository.updateSong(any())).thenAnswer((_) async {});

    await storage.migrate(repository);

    final updated =
        verify(() => repository.updateSong(captureAny())).captured.single
            as Song;
    expect(updated.uuid, 's1');
    expect(await storage.isStored(updated.audioFilePath!), isTrue);
  });

  test('migrate does not bring back a song deleted meanwhile', () async {
    final repository = MockSongsRepository();
    final song = Song(
      uuid: 's1',
      title: 'T',
      author: 'A',
      text: 'x',
      audioFilePath: picked.path,
    );
    when(() => repository.getAllSongs()).thenReturn([song]);
    when(() => repository.getSong('s1')).thenReturn(null);

    await storage.migrate(repository);

    verifyNever(() => repository.updateSong(any()));
  });
}
