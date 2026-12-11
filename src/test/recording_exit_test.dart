import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/recordings/cubit/recording_cubit.dart';
import 'package:pomocnik_wokalisty/modules/recordings/widgets/recording_widgets.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';

class MockRecordingService extends Mock implements RecordingService {}

void main() {
  late MockRecordingService service;
  late RecordingCubit cubit;
  bool? mayLeave;

  setUp(() {
    service = MockRecordingService();
    when(() => service.start(any())).thenAnswer((_) async => true);
    when(() => service.stop()).thenAnswer((_) async => null);
    when(() => service.cancel()).thenAnswer((_) async {});
    cubit = RecordingCubit(recordingService: service);
    mayLeave = null;
  });

  tearDown(() => cubit.close());

  Future<void> askToLeave(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                mayLeave = await confirmLeavingRecording(context, cubit),
            child: const Text('leave'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('leave'));
    await tester.pumpAndSettle();
  }

  testWidgets('leaves without asking when nothing is recorded', (tester) async {
    await askToLeave(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(mayLeave, isTrue);
  });

  testWidgets('saves a running take before leaving', (tester) async {
    await tester.runAsync(() => cubit.start('song-1'));
    await askToLeave(tester);

    expect(find.text('Recording in progress'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(() => service.stop()).called(1);
    expect(mayLeave, isTrue);
  });

  testWidgets('stays on the screen when cancelled', (tester) async {
    await tester.runAsync(() => cubit.start('song-1'));
    await askToLeave(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    verifyNever(() => service.stop());
    expect(mayLeave, isFalse);
    expect(cubit.state.isRecording, isTrue);
  });

  testWidgets('discarding leaves without saving', (tester) async {
    await tester.runAsync(() => cubit.start('song-1'));
    await askToLeave(tester);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    verifyNever(() => service.stop());
    expect(mayLeave, isTrue);
  });
}
