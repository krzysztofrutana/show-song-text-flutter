import 'package:bloc_test/bloc_test.dart';
import 'package:encoder/encoder.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fullscreen/flutter_fullscreen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/presentation/bloc/presentation_bloc.dart';
import 'package:pomocnik_wokalisty/modules/presentation/models/send_to_client_model.dart';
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

  setUpAll(() {
    registerFallbackValue(FullScreenListenerFake());
    // The helpers are `late final` - they can be set only once per file.
    FullScreenHelper.instance = FullScreenHelperMock();
    WakelockHelper.instance = WakelockHelperMock();
  });

  group("PresentationScreen", () {
    late PresentationBloc presentationBlock;
    late ServerCubit serverCubit;
    late SharedPreferences prefs;

    setUp(() async {
      prefs = SharedPreferencesMock();
      when(() => prefs.getInt(any())).thenReturn(15);
      when(() => prefs.getString(any())).thenReturn(null);
      presentationBlock = MockPresentationBloc();
      serverCubit = MockServerCubit();

      when(() => FullScreenHelper.instance.addListener(any())).thenAnswer((
        invocation,
      ) {
        final listener =
            invocation.positionalArguments[0] as FullScreenListener;
        // Trigger fullscreen change after a small delay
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

    testWidgets('BasePresentationView shows PageView and content', (
      tester,
    ) async {
      final song = SongsHelper.songHappysad30Raz;
      when(
        () => presentationBlock.state,
      ).thenReturn(PresentationActive(songs: [song]));
      when(() => serverCubit.state).thenReturn(const ServerState());

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(1080, 1920);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            RepositoryProvider<SharedPreferences>.value(value: prefs),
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

      // Pump a few frames for the post-frame initialization
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(PageView), findsOneWidget);
      expect(find.textContaining('30 raz'), findsWidgets); // Title or text

      tester.view.resetPhysicalSize();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('clears the connected screens when it ends', (tester) async {
      when(
        () => presentationBlock.state,
      ).thenReturn(PresentationActive(songs: [SongsHelper.songHappysad30Raz]));
      when(
        () => serverCubit.state,
      ).thenReturn(const ServerState(serverStarted: true));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            RepositoryProvider<SharedPreferences>.value(value: prefs),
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

      verifyNever(() => ads.maybeShow());
      await tester.pumpWidget(const SizedBox());

      // An ad may come only when the presentation is over.
      verify(() => ads.maybeShow()).called(1);
      final sent = verify(
        () => serverCubit.send(captureAny()),
      ).captured.cast<String>();
      expect(
        SendToClientModel.tryDecode(Encoder.encodeString(sent.last)),
        const SendToClientModel(text: '', title: ''),
      );
    });
  });
}
