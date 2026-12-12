import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/modules/recordings/cubit/recording_cubit.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';

class MockRecordingService extends Mock implements RecordingService {}

void main() {
  late MockRecordingService service;

  RecordingCubit buildCubit() => RecordingCubit(
    recordingService: service,
    tick: const Duration(milliseconds: 10),
  );

  setUp(() {
    service = MockRecordingService();
    when(() => service.start(any())).thenAnswer((_) async => true);
    when(() => service.stop()).thenAnswer((_) async => null);
    when(() => service.cancel()).thenAnswer((_) async {});
  });

  blocTest<RecordingCubit, RecordingState>(
    'start switches to recording for the song',
    build: buildCubit,
    act: (cubit) => cubit.start('song-1'),
    expect: () => [
      const RecordingState(status: RecordingStatus.recording, songId: 'song-1'),
    ],
  );

  test('elapsed time grows while recording', () async {
    final cubit = buildCubit();
    await cubit.start('song-1');
    await Future<void>.delayed(const Duration(milliseconds: 35));

    expect(cubit.state.elapsed, greaterThan(Duration.zero));
    await cubit.close();
  });

  blocTest<RecordingCubit, RecordingState>(
    'start does nothing while another recording runs',
    setUp: () =>
        when(() => service.start(any())).thenAnswer((_) async => false),
    build: buildCubit,
    act: (cubit) => cubit.start('song-1'),
    expect: () => <RecordingState>[],
  );

  blocTest<RecordingCubit, RecordingState>(
    'a denied microphone permission is reported',
    setUp: () => when(
      () => service.start(any()),
    ).thenThrow(const RecordingPermissionException()),
    build: buildCubit,
    act: (cubit) => cubit.start('song-1'),
    expect: () => [const RecordingState(permissionDenied: true)],
  );

  blocTest<RecordingCubit, RecordingState>(
    'a failed start is reported',
    setUp: () => when(
      () => service.start(any()),
    ).thenThrow(const RecordingException('recorder error')),
    build: buildCubit,
    act: (cubit) => cubit.start('song-1'),
    expect: () => [const RecordingState(failed: true)],
  );

  blocTest<RecordingCubit, RecordingState>(
    'stop saves the take and returns to idle',
    build: buildCubit,
    seed: () =>
        const RecordingState(status: RecordingStatus.recording, songId: 's'),
    act: (cubit) => cubit.stop(),
    expect: () => [const RecordingState()],
    verify: (_) => verify(() => service.stop()).called(1),
  );

  blocTest<RecordingCubit, RecordingState>(
    'a failed save is reported',
    setUp: () => when(
      () => service.stop(),
    ).thenThrow(const RecordingException('no file')),
    build: buildCubit,
    seed: () =>
        const RecordingState(status: RecordingStatus.recording, songId: 's'),
    act: (cubit) => cubit.stop(),
    expect: () => [const RecordingState(failed: true)],
  );

  test('closing while recording discards the take', () async {
    final cubit = buildCubit();
    await cubit.start('song-1');

    await cubit.close();

    verify(() => service.cancel()).called(1);
  });

  test('closing when idle leaves the service alone', () async {
    final cubit = buildCubit();

    await cubit.close();

    verifyNever(() => service.cancel());
  });

  group('screen stays on while recording', () {
    late List<bool> wakelockCalls;
    late WakelockHelper wakelock;

    setUp(() {
      wakelockCalls = [];
      wakelock = WakelockHelper(setWakelock: wakelockCalls.add);
    });

    RecordingCubit cubitWithWakelock() => RecordingCubit(
      recordingService: service,
      tick: const Duration(days: 1),
      wakelock: wakelock,
    );

    test('from start until stop', () async {
      final cubit = cubitWithWakelock();
      await cubit.start('song-1');
      expect(wakelockCalls, [true]);

      await cubit.stop();
      expect(wakelockCalls, [true, false]);
      await cubit.close();
      expect(wakelockCalls, [true, false]);
    });

    test('until the screen with a running recording is left', () async {
      final cubit = cubitWithWakelock();
      await cubit.start('song-1');

      await cubit.close();
      expect(wakelockCalls, [true, false]);
    });

    test('not when recording could not start', () async {
      when(() => service.start(any())).thenAnswer((_) async => false);
      final cubit = cubitWithWakelock();
      await cubit.start('song-1');
      await cubit.close();

      expect(wakelockCalls, isEmpty);
    });

    test('a presentation keeps the screen on after a recording ends', () async {
      wakelock.enable(); // The presentation.
      final cubit = cubitWithWakelock();
      await cubit.start('song-1');
      await cubit.stop();
      await cubit.close();

      expect(wakelockCalls, [true]);
      wakelock.disable();
      expect(wakelockCalls, [true, false]);
    });
  });
}
