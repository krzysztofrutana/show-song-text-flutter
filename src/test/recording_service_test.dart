import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/services/recording_foreground_service.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';
import 'package:record/record.dart';

class MockAudioRecorder extends Mock implements AudioRecorder {}

class MockRecordingsRepository extends Mock implements RecordingsRepository {}

class RecordConfigFake extends Fake implements RecordConfig {}

class RecordingFake extends Fake implements Recording {}

/// Records whether the app is kept in the foreground.
class FakeForegroundService implements RecordingForegroundService {
  bool running = false;

  @override
  Future<void> start() async => running = true;

  @override
  Future<void> stop() async => running = false;
}

void main() {
  setUpAll(() {
    registerFallbackValue(RecordConfigFake());
    registerFallbackValue(RecordingFake());
  });

  late Directory dir;
  late MockAudioRecorder recorder;
  late MockRecordingsRepository repository;
  late RecordingService service;
  late String? startedPath;
  late FakeForegroundService foreground;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('recordings_test');
    recorder = MockAudioRecorder();
    repository = MockRecordingsRepository();
    startedPath = null;
    foreground = FakeForegroundService();

    when(() => recorder.hasPermission()).thenAnswer((_) async => true);
    when(() => recorder.dispose()).thenAnswer((_) async {});
    when(() => recorder.cancel()).thenAnswer((_) async {});
    when(() => recorder.start(any(), path: any(named: 'path'))).thenAnswer((
      invocation,
    ) async {
      startedPath = invocation.namedArguments[#path] as String;
      await File(startedPath!).writeAsString('audio');
    });
    when(() => recorder.stop()).thenAnswer((_) async => startedPath);
    when(() => repository.addRecording(any())).thenAnswer((_) async {});
    when(() => repository.deleteRecording(any())).thenAnswer((_) async {});

    service = RecordingService(
      recordingsRepository: repository,
      recorderFactory: () => recorder,
      recordingsDirectory: () async => dir,
      durationReader: (_) async => 1234,
      foregroundService: foreground,
    );
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('start throws when the microphone permission is denied', () async {
    when(() => recorder.hasPermission()).thenAnswer((_) async => false);

    await expectLater(
      service.start('song'),
      throwsA(isA<RecordingPermissionException>()),
    );
    expect(service.isRecording, isFalse);
    verify(() => recorder.dispose()).called(1);
  });

  test('only one recording can run at a time', () async {
    expect(await service.start('song-1'), isTrue);
    expect(await service.start('song-2'), isFalse);
    expect(service.recordingSongId, 'song-1');
  });

  test('stop saves the take for the song it was started for', () async {
    await service.start('song-1');

    final recording = await service.stop();

    expect(recording, isNotNull);
    expect(recording!.songUuid, 'song-1');
    expect(recording.filePath, startedPath);
    expect(recording.durationMs, 1234);
    verify(() => repository.addRecording(recording)).called(1);
    verify(() => recorder.dispose()).called(1);
    expect(service.isRecording, isFalse);
  });

  test('stop throws and frees the recorder when no file was written', () async {
    await service.start('song-1');
    when(() => recorder.stop()).thenAnswer((_) async => null);

    await expectLater(service.stop(), throwsA(isA<RecordingException>()));
    verifyNever(() => repository.addRecording(any()));
    expect(service.isRecording, isFalse);
    expect(await service.start('song-2'), isTrue);
  });

  test('cancel removes the unfinished file', () async {
    await service.start('song-1');
    final path = startedPath!;

    await service.cancel();

    expect(File(path).existsSync(), isFalse);
    expect(service.isRecording, isFalse);
    verifyNever(() => repository.addRecording(any()));
  });

  test('keeps the app in the foreground only while recording', () async {
    await service.start('song-1');
    expect(foreground.running, isTrue);
    await service.stop();
    expect(foreground.running, isFalse);

    await service.start('song-1');
    await service.cancel();
    expect(foreground.running, isFalse);
  });

  test('does not hold the foreground when the permission is denied', () async {
    when(() => recorder.hasPermission()).thenAnswer((_) async => false);
    await expectLater(service.start('song-1'), throwsException);
    expect(foreground.running, isFalse);
  });

  test('delete removes the file and the stored recording', () async {
    final file = File('${dir.path}/take.m4a')..writeAsStringSync('audio');
    final recording = Recording(
      uuid: 'r1',
      songUuid: 'song-1',
      filePath: file.path,
      durationMs: 0,
      createdAt: DateTime(2026),
    );

    await service.delete(recording);

    expect(file.existsSync(), isFalse);
    verify(() => repository.deleteRecording('r1')).called(1);
  });
}
