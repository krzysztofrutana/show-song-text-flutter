import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/initialization_helper.dart';
import 'package:pomocnik_wokalisty/modules/initialize_screen.dart';

import 'helpers/test_app.dart';

class MockConsent extends Mock implements AdMobInitializationHelper {}

class MockInterstitialAdService extends Mock implements InterstitialAdService {}

void main() {
  testWidgets('opens the app even when the consent flow fails', (tester) async {
    final reported = <Object>[];
    final previousFlutterHandler = FlutterError.onError;
    final previousObserver = Bloc.observer;
    addTearDown(() {
      FlutterError.onError = previousFlutterHandler;
      Bloc.observer = previousObserver;
    });
    ErrorReporting.install(
      reporter: (error, _, {required fatal}) => reported.add(error),
    );
    final consent = MockConsent();
    when(() => consent.initialize()).thenThrow(Exception('UMP failed'));
    final ads = MockInterstitialAdService();

    final router = GoRouter(
      initialLocation: '/init',
      routes: [
        GoRoute(
          path: '/init',
          builder: (_, _) => InitializeScreen(consent: consent),
        ),
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
      ],
    );

    await tester.pumpWidget(
      testRouterApp(
        router,
        providers: [
          RepositoryProvider<InterstitialAdService>.value(value: ads),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(reported, hasLength(1));
    verifyNever(() => ads.preload());
  });

  testWidgets('opens the app without waiting for the consent flow', (
    tester,
  ) async {
    final consent = MockConsent();
    final pending = Completer<FormError?>();
    when(() => consent.initialize()).thenAnswer((_) => pending.future);
    final ads = MockInterstitialAdService();
    when(() => ads.preload()).thenAnswer((_) async {});

    final router = GoRouter(
      initialLocation: '/init',
      routes: [
        GoRoute(
          path: '/init',
          builder: (_, _) => InitializeScreen(consent: consent),
        ),
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
      ],
    );

    await tester.pumpWidget(
      testRouterApp(
        router,
        providers: [
          RepositoryProvider<InterstitialAdService>.value(value: ads),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    verifyNever(() => ads.preload());

    pending.complete(null);
    await tester.pumpAndSettle();
    verify(() => ads.preload()).called(1);
  });
}
