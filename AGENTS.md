# AGENTS.md

## Project Overview
Flutter mobile app "Pomocnik Wokalisty" (Singer Assistant). Source code lives in `src/`.
- **Version:** see `version:` in `src/pubspec.yaml`
- **SDK:** `dart: ^3.12.0` per `src/pubspec.yaml`

## Commands (all from src/ directory)
```bash
cd src
flutter pub get          # Install dependencies
flutter analyze          # Lint & static analysis
flutter test             # Run all tests
flutter test <file>      # Run single test file
flutter test --exclude-tags online --coverage && dart run tool/check_coverage.dart 75  # Coverage gate as in CI
flutter test integration_test --no-uninstall -d <device>  # The user flows (test/flows) on a device/emulator - without --no-uninstall Flutter uninstalls the app afterwards, with its data
flutter run              # Run on device/emulator
flutter build apk        # Build Android APK
```

## CI/CD (GitHub Actions)
- Triggers: push/PR to `master` or `develop`
- Flutter is pinned in the workflow (`flutter-version`) - bump it there on purpose
- Pipeline: `pub get` → generated code check (`gen-l10n` + `build_runner`, then `git diff --exit-code`) → `dart format --set-exit-if-changed` → `analyze` → `test --coverage` → coverage gate (`tool/check_coverage.dart`, minimum 75% of hand-written lines; raise it as coverage grows, never lower it to pass) → `flutter build apk --debug`
- Working directory: `src/`

## Architecture
- **Entry point:** `src/lib/main.dart`
- **Init order:** `ErrorReporting.install()` → `DataCollections.initCollections()` (Hive) → `LocalStorage.init()` (SharedPrefs) → `di.init()` (GetIt) → `AudioFileStorage.migrate` (in the background) → `FullScreenHelper.init()` → `WakelockHelper.init()`. When any step throws, `main` shows `StartupErrorApp` with "Try again" (a retry resets GetIt) instead of a launch screen forever. The Mobile Ads SDK is initialized later in `InitializeScreen` via `AdMobInitializationHelper`, only after the UMP consent flow (Android only)
- **DI:** GetIt container (`src/lib/injection_container.dart`) holds services and repositories only. It is read solely by the composition root - `main.dart` and `AppDependencies` (`src/lib/app_dependencies.dart`), which exposes them with `RepositoryProvider` and creates the app-wide blocs. Blocs used by one screen or dialog (search, add playlist, client screen, edit forms) are created by that screen, not globally. Blocs, cubits and services take dependencies as required constructor parameters; widgets use `context.read<T>()`. Do not call `sl` anywhere else
- **State:** flutter_bloc (Cubits/Blocs)
- **Storage:** Hive (local DB), SharedPreferences
- **Reactive data:** repositories expose `watch*` streams (`Box.watchQuery` in `src/lib/helpers/box_watch.dart`); list blocs subscribe with `emit.forEach`, so screens never reload lists by hand after a write
- **Recording:** `RecordingService` (`src/lib/services/`, a DI singleton - one recording at a time in the whole app) owns the recorder and saves takes; screens drive it through a `RecordingCubit` (`src/lib/modules/recordings/`), which discards an unfinished take when the screen closes (screens ask first with `confirmLeavingRecording`). While a take runs, `RecordingService` keeps the app in the foreground through `RecordingForegroundService` (Dart wrapper in `src/lib/services/`, Android service of type `microphone` in `MainActivity`'s package) - otherwise Android records silence when the screen is off. A denied microphone throws `RecordingPermissionException`; `AppSettings.open()` opens the app's system settings
- **Errors:** `ErrorReporting.install()` in `main` routes framework, async and bloc errors to one reporter (logs only for now - plug a crash reporting service into `install(reporter: ...)`). Show users localized messages, never `e.toString()`; report the original error with `ErrorReporting.report`. For saves and deletes in screens use `UIHelper.runGuarded` (reports, shows "could not save / delete", returns success) and leave the screen or confirm only after it succeeded
- **Navigation:** `go_router` (`src/lib/app_router.dart`). Open screens with `context.push(AppRoutes.x)`; do not add `MaterialPageRoute`s. Dialogs still use `showDialog` / `Navigator.pop`. The drawer pages inside Home (songs, playlists, settings, help) are switched by `NavigationDrawerBloc`, not by routes. Widget tests that navigate need `MaterialApp.router` with a test `GoRouter`
- **Modules:** `src/lib/modules/` (songs, playlists, presentation, etc.)
- **Tests:** `src/test/` (unit & widget tests)

## Key Dependencies
- `flutter_bloc` - state management
- `get_it` - dependency injection
- `hive_ce_flutter` - local database
- `google_mobile_ads` - ads (Android only)
- `mocktail` / `bloc_test` - testing

## Generated Code
Run after modifying `.dart` files with annotations:
```bash
cd src && flutter pub run build_runner build --delete-conflicting-outputs
```
Generates: Hive adapters (`src/lib/hive_registrar.g.dart`). l10n files (`src/lib/l10n/generated/`) come from `flutter gen-l10n` (also run by `flutter pub get` / `flutter run`)
- `hive_registrar.g.dart` is generated but **checked in** (see its "Check in to version control" comment)

## Localization
- ARB files: `src/lib/l10n/`
- Template: `app_pl.arb` (Polish)
- Generated: `src/lib/l10n/generated/`
- App name localized via `flutter_app_name_localization`: "Singer assistant" (en) / "Pomocnik wokalisty" (pl)

## Testing Notes
- User flows live once, in `test/flows/app_flows.dart`, and run twice: in `test/app_flow_test.dart` (widget test - `flutter test` and the CI, platform plugins faked) and in `integration_test/app_test.dart` (emulator/device - `flutter test integration_test --no-uninstall -d <device id>`, real plugins; without `--no-uninstall` the app and its stored data are removed after the run). Both start the real app through `FlowHarness` (`test/flows/flow_harness.dart`): real repositories, services, blocs, router and screens, an in-memory database and mocked preferences (a device run never touches its stored data), files in a temp folder. Only what needs a person or the network is replaced: the recorder, the file dialogs (`FakeFilePicker`), interstitial ads and tekstowo.pl. Add a flow there for every new user-facing feature and run it on the emulator before pushing - the CI cannot
- In flows: find widgets by what the user sees (texts, tooltips); after steps that touch files (recording, saving audio, deleting, importing) call `_settleIo` - a widget test runs in fake time, where file operations do not finish on their own; while a take is recorded use `pump(duration)`, not `pumpAndSettle` (the timer ticks every second)
- Services that wrap platform plugins (`NetworkMonitor`, `RecordingService`, `InterstitialAdService`) are injected, so tests can replace them (`di.sl.allowReassignment = true` in flow tests)
- Tests use `mocktail` for mocking; `bloc_test` for bloc/cubit tests
- Repository tests mock Hive `Box<Song>` / `Box<Playlist>` directly (box passed as constructor param)
- Bloc/cubit tests pass mocks to constructors. Widget tests pump screens with `tester.pumpApp(home, providers: [...])` or `testRouterApp(router, providers: [...])` from `test/helpers/test_app.dart` (localizations, English locale, providers placed above `MaterialApp` - a route pushed during the test sees only providers above the navigator). Shared mocks live in `test/helpers/mocks.dart`
- See `test/helpers/songs_helper.dart` for reusable `Song` test fixtures
- SharedPreferences keys live in `src/lib/helpers/prefs_keys.dart`
- IDs are generated with `Uuid().v8()` (keep it - stored data uses this format). Sort by creation with `UuidTimestampHelper.compareByCreation` (decodes the time from v8 IDs to the millisecond), not by plain string comparison

## UI
- Material comes from `material_ui`, so packages that import `package:flutter/material.dart` (e.g. `flutter_markdown_plus`) do not see the app's theme or localizations - pass them colors explicitly, and use `appLocalizationsDelegates` instead of the generated `AppLocalizations.localizationsDelegates`
- Theme lives in `src/lib/modules/theme/app_theme.dart` (`AppTheme.light()/dark()`, white / dark gray surfaces with the logo red as the accent - do not take surfaces from the seed, they turn cream). Do not hardcode `Colors.*`: use `colorScheme` roles (e.g. `error` for delete/stop) or `AppColors.of(context)` (`brand`, `accent`, `success`). The QR code keeps a white background on purpose
- Wrap list/form screen bodies in `ReadableWidth` so they do not stretch on tablets; presentation screens use the full width

## Presentation
- Only vertical scrolling exists (one page per song). The horizontal "fit to screen" mode was removed on purpose - do not reintroduce it
- Font size from settings is applied once; the system text scale is applied by `Text` itself (same on presenter and client)
- Keys / page turner pedals: Down, PageDown and Space scroll the song by 80 % of the screen and move to the next song at its end; Up and PageUp scroll back and move to the previous song at its beginning; a held key only scrolls, it never changes the song; Left / Right switch songs. On the client screen the same keys scroll its own text, Left / Right do nothing (the presenter changes songs) - but the screen must take every pedal key, or the focus moves to Back and Space leaves it. The keys and the step live in `lib/helpers/page_turner.dart`

## Platform Notes
- Android: Mobile Ads initialized in `InitializeScreen` after the consent flow
- Ads in screens: the `AdBanner` widget (`src/lib/ads/ad_banner.dart`) and `InterstitialAdService` (DI singleton - one preloaded ad and one counter for the whole app; call `maybeShow()` at an ad opportunity, it shows every 3rd time)
- Interstitial opportunities are only where an ad does not get in the way: leaving a presentation or the client screen, a finished recording in song edit, a downloaded audio file and a found lyrics text. Never when a presentation or the client screen starts or while it runs (an audience may see the screen), and not for recording in the presentation
- `AdHelper` returns Google's test ad units in debug/profile builds and production units only in release (`kReleaseMode`) - never hardcode production IDs elsewhere
- `async_preferences` is used only to read the UMP key `IABTCF_gdprApplies` from native SharedPreferences (the `shared_preferences` plugin prefixes keys with `flutter.` and cannot see it)
- VS Code debug configs in `.vscode/launch.json`
- The launcher icon is adaptive (red background, symbol, monochrome version for themed icons): sources in `src/assets/images/launcher/`, settings in `pubspec.yaml`, generated with `dart run flutter_launcher_icons`. The drawer and the launch screen keep the round logo - `launch_background.xml` uses `@mipmap/launch_logo`, never `@mipmap/ic_launcher` (an adaptive icon in a `<bitmap>` crashes the app on start)
- Release builds run R8, debug builds (and the CI) do not - after changing Android dependencies start a release build on an emulator. Keep rules live in `src/android/app/proguard-rules.pro`

## Library Backup
- `LibraryBackupService` (`src/lib/services/library_backup_service.dart`) exports songs and playlists to JSON (`format: pomocnik-wokalisty-library`, `version`) and merges a backup back; started from the drawer (`LibraryBackupActions`)
- A backup has texts and audio links only - no audio files, caches or recordings (their paths are device-specific). Bump `version` only for changes an older app would misread; older apps reject newer versions

## Web Scraping
- `TekstowoService` (`src/lib/webscraping/sources/`) scrapes Polish lyrics from tekstowo.pl
- Requires network connectivity; errors surface to user via UI
- Pages are loaded by `HtmlPageLoader` (`http` + `package:html`, 15 s timeout, UTF-8). A failed load throws `PageLoadException` and shows as a connection error, not as "nothing found". Offline parser tests: `test/tekstowo_helper_test.dart`
- Search URLs must not end with `.html` - tekstowo.pl redirects such single-word queries to an empty advanced-search page
- `test/tekstowo_online_test.dart` (like `test/youtube_online_test.dart`) is tagged `online` and excluded in CI (`flutter test --exclude-tags online`); run it locally with `flutter test --tags online`

## YouTube Audio
- **Switched off** with `FeatureFlags.audioLinks` (`src/lib/helpers/feature_flags.dart`): the song editor offers only a file from the device (with a preview, `AudioFilePreview`) and the presentation plays only that file. Do not turn it on without the owner's decision - YouTube's terms and the Google Play policies are the reason
- Playing and downloading both get the stream from `YoutubeAudioResolver` (`src/lib/services/`) - do not call `YoutubeExplode` elsewhere. YouTube blocks its API clients one by one and per video, so the resolver tries several (`clients`) and accepts a stream only when its last bytes are served (a blocked one serves the beginning, then 403)
- When YouTube links stop working, compare `visionOs` with yt-dlp's `_base.py` and `_DEFAULT_JSLESS_CLIENTS` (`_video.py`), and check for a newer `youtube_explode_dart`
- Run `flutter test --tags online test/youtube_online_test.dart` before every release - the CI skips it. Keep the videos in it: one popular video may work while most are blocked

## LAN Networking
- `src/lib/socket_connection/` has socket server (`Server`) & client (`Client`) services for presentation mode
- Uses `network_info_plus`, `connectivity_plus` for device discovery
- Server and client can be tried on emulators, although each one is behind its own NAT (the server listens only on its Wi-Fi address, `10.0.2.16`). With the server started in emulator A: `adb -s <A> shell "nc -s 127.0.0.1 -p 55556 -L nc 10.0.2.16 55555"` (keep it running) and `adb -s <A> forward tcp:55555 tcp:55556`; clients in other emulators connect to `10.0.2.2`. Afterwards run `adb -s <A> forward --remove tcp:55555` - it holds the port that `test/socket_connection_test.dart` needs
- A page turner pedal can be simulated on an emulator: `adb shell "hid -"` registers a virtual HID keyboard from JSON commands on its standard input (`"bus": "bluetooth"`, a keyboard report descriptor, then `report` commands; leave ~1.5 s after `register`). Android and the app see it as a real Bluetooth keyboard
- While emulators run as clients through that port forward, stop the app on them before `flutter test` - they reconnect to the server of `test/socket_connection_test.dart`
