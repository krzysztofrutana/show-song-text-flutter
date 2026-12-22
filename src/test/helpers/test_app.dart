/// The app shell for widget tests: localizations, an English locale and the
/// providers a screen reads.
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/app_localizations_delegates.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:provider/single_child_widget.dart';

/// A [MaterialApp] showing [home].
///
/// [providers] (repositories and blocs) are placed above the app, so routes
/// and dialogs pushed during the test see them too.
Widget testApp(
  Widget home, {
  List<SingleChildWidget> providers = const [],
  Locale locale = const Locale('en'),
  ThemeData? theme,
  ThemeData? darkTheme,
  ThemeMode? themeMode,
}) => _provide(
  providers,
  MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    theme: theme,
    darkTheme: darkTheme,
    themeMode: themeMode,
    home: home,
  ),
);

/// Like [testApp], for tests that navigate with [router].
Widget testRouterApp(
  GoRouter router, {
  List<SingleChildWidget> providers = const [],
  Locale locale = const Locale('en'),
}) => _provide(
  providers,
  MaterialApp.router(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    routerConfig: router,
  ),
);

Widget _provide(List<SingleChildWidget> providers, Widget app) =>
    providers.isEmpty
    ? app
    : MultiRepositoryProvider(providers: providers, child: app);

extension PumpTestApp on WidgetTester {
  /// Pumps [testApp] with [home].
  Future<void> pumpApp(
    Widget home, {
    List<SingleChildWidget> providers = const [],
    Locale locale = const Locale('en'),
  }) => pumpWidget(testApp(home, providers: providers, locale: locale));
}
