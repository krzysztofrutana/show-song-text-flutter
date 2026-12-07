import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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
    'start does nothing when the service refuses (busy or no permission)',
    setUp: () =>
        when(() => service.start(any())).thenAnswer((_) async => false),
    build: buildCubit,
    act: (cubit) => cubit.start('song-1'),
    expect: () => <RecordingState>[],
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
}
