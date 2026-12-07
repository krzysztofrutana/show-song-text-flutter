import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/app_dependencies.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/data_collections.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/hive_registrar.g.dart';
import 'package:pomocnik_wokalisty/injection_container.dart' as di;
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/presentation/views/presentation_view.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';

/// End-to-end test on a real device or emulator, with the real plugins
/// (full screen, wakelock, network). The database is kept in memory, so the
/// test never touches data stored on the device.
///
/// Run: `flutter test integration_test -d <device id>`
/// (the CI has no device, so it runs the same flow in `test/app_flow_test.dart`).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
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
    await LocalStorage.init();
    await di.init();
    await FullScreenHelper.init();
    WakelockHelper.init();
  });

  testWidgets('add a song and present it', (tester) async {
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

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Arahja'), findsOneWidget);

    await tester.tap(find.byTooltip('Presentation').first);
    await tester.pumpAndSettle();

    expect(find.byType(PresentationView), findsOneWidget);
    expect(find.textContaining('Do ciebie, Arahja'), findsWidgets);

    // Leave the presentation, so full screen and wakelock are released.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
  });
}
