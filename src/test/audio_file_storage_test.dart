import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

import 'helpers/mocks.dart';

class SongFake extends Fake implements Song {}

extension<T> on Stream<T> {
  Stream<T> followedBy(Stream<T> next) async* {
    yield* this;
    yield* next;
  }
}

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

  test('leaves stored files as they are', () async {
    final stored = await storage.store('s1', picked.path);

    expect(await storage.store('s1', stored), stored);
  });

  test('writes a picked document from its byte stream', () async {
    final stored = await storage.storeStream(
      's1',
      Stream.fromIterable([
        [1, 2],
        [3],
      ]),
      fileName: 'Song.MP3',
    );

    expect(stored, startsWith('${storageDir.path}/s1-'));
    expect(stored, endsWith('.MP3'));
    expect(await File(stored).readAsBytes(), [1, 2, 3]);
  });

  test('drops an odd extension of a picked document', () async {
    final stored = await storage.storeStream(
      's1',
      Stream.value([1]),
      fileName: 'song.mp3 (copy)',
    );

    expect(stored.split('/').last, isNot(contains('.')));
  });

  test('a failed stream leaves no partial file', () async {
    final data = Stream<List<int>>.fromIterable([
      [1],
    ]).followedBy(Stream.error(const FileSystemException('read failed')));

    await expectLater(
      storage.storeStream('s1', data, fileName: 'song.mp3'),
      throwsA(isA<FileSystemException>()),
    );
    expect(storageDir.listSync(), isEmpty);
  });

  test('a copy keeps the original name for the song form', () async {
    final stored = await storage.store(
      '20261201-1001-8601-a001-64d1f2a88e3f',
      picked.path,
    );

    expect(stored, endsWith('-song.mp3'));
    expect(AudioFileStorage.displayName(stored), 'song.mp3');
  });

  test('names from other apps are made safe', () async {
    final stored = await storage.storeStream(
      's1',
      Stream.value([1]),
      fileName: '../Żółta łódź: wersja 2?.mp3',
    );

    expect(stored.split('/').last, endsWith('-Żółta łódź_ wersja 2_.mp3'));
  });

  test('displayName leaves other paths as they are', () {
    expect(AudioFileStorage.displayName('/music/old.mp3'), 'old.mp3');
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
