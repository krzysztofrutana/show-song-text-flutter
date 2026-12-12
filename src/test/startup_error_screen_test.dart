import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/modules/startup_error_screen.dart';

void main() {
  testWidgets('explains the failure and starts again on request', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    var retries = 0;

    await tester.pumpWidget(StartupErrorApp(onRetry: () async => retries++));
    await tester.pumpAndSettle();

    expect(find.text('The app could not start'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(retries, 1);
  });
}
