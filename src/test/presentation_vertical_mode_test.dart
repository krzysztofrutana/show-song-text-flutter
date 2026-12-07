import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fullscreen/flutter_fullscreen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/presentation/bloc/presentation_bloc.dart';
import 'package:pomocnik_wokalisty/modules/presentation/views/presentation_view.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/server_cubit/server_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/songs_helper.dart';

class MockPresentationBloc
    extends MockBloc<PresentationEvent, PresentationState>
    implements PresentationBloc {}

class MockServerCubit extends MockCubit<ServerState> implements ServerCubit {}

class SharedPreferencesMock extends Mock implements SharedPreferences {}

class RecordingServiceMock extends Mock implements RecordingService {}

class FullScreenHelperMock extends Mock implements FullScreenHelper {}

class WakelockHelperMock extends Mock implements WakelockHelper {}

class InterstitialAdServiceMock extends Mock implements InterstitialAdService {}

late InterstitialAdServiceMock ads;

class FullScreenListenerFake extends Fake implements FullScreenListener {}

void main() {
  setUp(() => ads = InterstitialAdServiceMock());

  setUpAll(() async {
    registerFallbackValue(FullScreenListenerFake());
    LocalStorage.instance = SharedPreferencesMock();
    FullScreenHelper.instance = FullScreenHelperMock();
    WakelockHelper.instance = WakelockHelperMock();
  });

  group("PresentationVerticalMode single song", () {
    late PresentationBloc presentationBlock;
    late ServerCubit serverCubit;

    setUp(() {
      final mockPrefs = LocalStorage.instance;
      when(() => mockPrefs.getInt(any())).thenReturn(15);
      when(() => mockPrefs.getString(any())).thenReturn('vertical');

      presentationBlock = MockPresentationBloc();
      serverCubit = MockServerCubit();
      final song = SongsHelper.songHappysad30Raz;
      when(
        () => presentationBlock.state,
      ).thenReturn(PresentationActive(songs: [song]));
      when(() => serverCubit.state).thenReturn(const ServerState());

      when(() => FullScreenHelper.instance.addListener(any())).thenAnswer((
        invocation,
      ) {
        final listener =
            invocation.positionalArguments[0] as FullScreenListener;
        Future.delayed(
          Duration.zero,
          () =>
              listener.onFullScreenChanged(true, SystemUiMode.immersiveSticky),
        );
      });
      when(
        () => FullScreenHelper.instance.setFullScreen(any()),
      ).thenAnswer((_) async {});
      when(
        () => FullScreenHelper.instance.removeListener(any()),
      ).thenReturn(null);
    });

    testWidgets('shows PageView with full song text', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(1080, 1920);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            RepositoryProvider<SharedPreferences>.value(
              value: LocalStorage.instance,
            ),
            RepositoryProvider<RecordingService>.value(
              value: RecordingServiceMock(),
            ),
            RepositoryProvider<InterstitialAdService>.value(value: ads),
            BlocProvider.value(value: presentationBlock),
            BlocProvider.value(value: serverCubit),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PresentationView(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(PageView), findsOneWidget);
      expect(find.textContaining('30 raz'), findsWidgets);

      tester.view.resetPhysicalSize();
      debugDefaultTargetPlatformOverride = null;
    });
    testWidgets('shows songs that arrive after the screen opened', (
      tester,
    ) async {
      whenListen(
        presentationBlock,
        Stream<PresentationState>.fromIterable([
          PresentationActive(songs: [SongsHelper.songHappysad30Raz]),
        ]),
        initialState: PresentationInitial(),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            RepositoryProvider<SharedPreferences>.value(
              value: LocalStorage.instance,
            ),
            RepositoryProvider<RecordingService>.value(
              value: RecordingServiceMock(),
            ),
            RepositoryProvider<InterstitialAdService>.value(value: ads),
            BlocProvider.value(value: presentationBlock),
            BlocProvider.value(value: serverCubit),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PresentationView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PageView), findsOneWidget);
      expect(find.textContaining('30 raz'), findsWidgets);
    });
  });

  group("PresentationVerticalMode multiple songs", () {
    late PresentationBloc presentationBlock;
    late ServerCubit serverCubit;

    setUp(() {
      final mockPrefs = LocalStorage.instance;
      when(() => mockPrefs.getInt(any())).thenReturn(15);
      when(() => mockPrefs.getString(any())).thenReturn('vertical');

      presentationBlock = MockPresentationBloc();
      serverCubit = MockServerCubit();
      final songs = [
        SongsHelper.songHappysad30Raz,
        SongsHelper.songHappysadDlugaDrogaWDol,
      ];
      when(
        () => presentationBlock.state,
      ).thenReturn(PresentationActive(songs: songs));
      when(() => serverCubit.state).thenReturn(const ServerState());

      when(() => FullScreenHelper.instance.addListener(any())).thenAnswer((
        invocation,
      ) {
        final listener =
            invocation.positionalArguments[0] as FullScreenListener;
        Future.delayed(
          Duration.zero,
          () =>
              listener.onFullScreenChanged(true, SystemUiMode.immersiveSticky),
        );
      });
      when(
        () => FullScreenHelper.instance.setFullScreen(any()),
      ).thenAnswer((_) async {});
      when(
        () => FullScreenHelper.instance.removeListener(any()),
      ).thenReturn(null);
    });

    testWidgets('shows PageView with first song visible', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(1080, 1920);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            RepositoryProvider<SharedPreferences>.value(
              value: LocalStorage.instance,
            ),
            RepositoryProvider<RecordingService>.value(
              value: RecordingServiceMock(),
            ),
            RepositoryProvider<InterstitialAdService>.value(value: ads),
            BlocProvider.value(value: presentationBlock),
            BlocProvider.value(value: serverCubit),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PresentationView(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(PageView), findsOneWidget);
      expect(find.textContaining('30 raz'), findsWidgets);

      tester.view.resetPhysicalSize();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a pedal scrolls the song, then moves to the next one', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            RepositoryProvider<SharedPreferences>.value(
              value: LocalStorage.instance,
            ),
            RepositoryProvider<RecordingService>.value(
              value: RecordingServiceMock(),
            ),
            RepositoryProvider<InterstitialAdService>.value(value: ads),
            BlocProvider.value(value: presentationBlock),
            BlocProvider.value(value: serverCubit),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PresentationView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      ScrollPosition songPosition() => tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(PageView),
                  matching: find.byType(Scrollable),
                )
                .at(1),
          )
          .position;

      expect(songPosition().maxScrollExtent, greaterThan(0));
      expect(songPosition().pixels, 0);

      // Down scrolls within the song, the title stays.
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(songPosition().pixels, greaterThan(0));
      expect(find.text('1/2'), findsOneWidget);

      // Up at the beginning of the first song stays on it.
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
        await tester.pumpAndSettle(const Duration(milliseconds: 300));
      }
      expect(songPosition().pixels, 0);
      expect(find.text('1/2'), findsOneWidget);

      // Pressing down until the end moves to the next song.
      for (var i = 0; i < 30 && find.text('1/2').evaluate().isNotEmpty; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle(const Duration(milliseconds: 300));
      }
      expect(find.text('2/2'), findsOneWidget);
    });
  });
}
