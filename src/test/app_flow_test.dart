import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fullscreen/flutter_fullscreen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/app_dependencies.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/data_collections.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/hive_registrar.g.dart';
import 'package:pomocnik_wokalisty/injection_container.dart' as di;
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/home.dart';
import 'package:pomocnik_wokalisty/modules/navigations/drawer/bloc/navigation_drawer_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/presentation/views/presentation_view.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/songs_edit.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/network_monitor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FullScreenHelperMock extends Mock implements FullScreenHelper {}

class WakelockHelperMock extends Mock implements WakelockHelper {}

class FullScreenListenerFake extends Fake implements FullScreenListener {}

class FakeNetworkMonitor implements NetworkMonitor {
  @override
  Stream<void> get changes => const Stream.empty();
}

/// Runs the real app - real repositories (in-memory Hive boxes), blocs,
/// router and screens - through a user flow. Only platform plugins are
/// replaced.
void main() {
  setUpAll(() async {
    registerFallbackValue(FullScreenListenerFake());

    Hive.registerAdapters();
    await Hive.openBox<Song>(DataCollections.songsKey, bytes: Uint8List(0));
    await Hive.openBox<Playlist>(
      DataCollections.playlistsKey,
      bytes: Uint8List(0),
    );
    await Hive.openBox<Recording>(
      DataCollections.recordingsKey,
      bytes: Uint8List(0),
    );

    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    await di.init();
    di.sl.allowReassignment = true;
    di.sl.registerSingleton<NetworkMonitor>(FakeNetworkMonitor());

    final fullScreen = FullScreenHelperMock();
    when(() => fullScreen.setFullScreen(any())).thenReturn(null);
    when(() => fullScreen.addListener(any())).thenReturn(null);
    when(() => fullScreen.removeListener(any())).thenReturn(null);
    FullScreenHelper.instance = fullScreen;
    WakelockHelper.instance = WakelockHelperMock();
  });

  tearDownAll(Hive.close);

  testWidgets('a new song shows up in the list and can be presented', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppDependencies(
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          routerConfig: createAppRouter(initialLocation: AppRoutes.home),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // An empty list invites to add the first song.
    expect(find.text('Add your first song'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Author'),
      'Kult',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Arahja',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Text'),
      'Do ciebie, Arahja',
    );
    await tester.tap(find.byIcon(Icons.save));
    await tester.pumpAndSettle();

    // Saving opens the song for editing.
    expect(find.byType(SongsEdit), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // The list follows the repository - no manual reload.
    expect(find.text('Arahja'), findsOneWidget);

    await tester.tap(find.byTooltip('Presentation').first);
    await tester.pumpAndSettle();

    expect(find.byType(PresentationView), findsOneWidget);
    expect(find.textContaining('Do ciebie, Arahja'), findsWidgets);
  });

  testWidgets('a new playlist opens for editing and shows up in the list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppDependencies(
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          routerConfig: createAppRouter(initialLocation: AppRoutes.home),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Switch to the playlists page from the drawer.
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    // The open page is highlighted.
    ListTile drawerTile(String title) =>
        tester.widget(find.widgetWithText(ListTile, title).last);
    expect(drawerTile('Songs list').selected, isTrue);
    expect(drawerTile('Playlists').selected, isFalse);
    await tester.tap(find.text('Playlists').last);
    await tester.pumpAndSettle();

    expect(find.text('Add your first playlist'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();

    expect(find.text('Adding a playlist'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Name'),
      'Koncert',
    );
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    // Creating a playlist opens it for editing.
    expect(find.text('Edit playlist'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('Koncert'), findsOneWidget);
  });

  testWidgets('Back returns to the song list before offering to leave', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppDependencies(
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          routerConfig: createAppRouter(initialLocation: AppRoutes.home),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final drawer = tester
        .element(find.byType(Home))
        .read<NavigationDrawerBloc>();

    drawer.add(NavigateToEvent(NavigationPage.help));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(drawer.state.navigationPage, NavigationPage.songsList);
    expect(find.text('Exit the application'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Exit the application'), findsOneWidget);
  });
}
