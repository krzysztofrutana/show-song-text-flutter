import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/app_localizations_delegates.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

void main() {
  // Material widgets come from material_ui - with the delegates generated
  // by gen-l10n they found no MaterialLocalizations in Polish, and opening
  // the drawer broke the app.
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('Material widgets work in ${locale.languageCode}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            appBar: AppBar(),
            drawer: const Drawer(child: Text('drawer')),
            body: const TextField(),
          ),
        ),
      );

      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('drawer'), findsOneWidget);
      final context = tester.element(find.text('drawer'));
      expect(MaterialLocalizations.of(context), isNotNull);
    });
  }
}
