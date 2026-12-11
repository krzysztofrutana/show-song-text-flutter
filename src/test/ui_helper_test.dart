import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

void main() {
  Future<bool> run(
    WidgetTester tester,
    Future<void> Function() action, {
    GuardedAction kind = GuardedAction.save,
  }) async {
    late bool result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await UIHelper.runGuarded(
                context,
                action,
                kind: kind,
              ),
              child: const Text('run'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('run'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('runGuarded reports success quietly', (tester) async {
    expect(await run(tester, () async {}), isTrue);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('runGuarded tells the user when a save fails', (tester) async {
    expect(await run(tester, () async => throw Exception('disk')), isFalse);
    expect(find.text('Could not save the changes'), findsOneWidget);
  });

  testWidgets('runGuarded tells the user when a delete fails', (tester) async {
    final ok = await run(
      tester,
      () async => throw Exception('disk'),
      kind: GuardedAction.delete,
    );
    expect(ok, isFalse);
    expect(find.text('Could not delete'), findsOneWidget);
  });
}
