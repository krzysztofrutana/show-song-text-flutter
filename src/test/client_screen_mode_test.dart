import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:encoder/encoder.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/modules/client_screen_mode/cubit/client_screen_mode_cubit.dart';
import 'package:pomocnik_wokalisty/modules/client_screen_mode/views/client_screen_mode.dart';
import 'package:pomocnik_wokalisty/modules/presentation/models/send_to_client_model.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/client_cubit/client_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/test_app.dart';

class MockClientCubit extends MockCubit<ClientState> implements ClientCubit {}

class MockClientScreenModeCubit extends MockCubit<ClientScreenModeState>
    implements ClientScreenModeCubit {}

class WakelockHelperMock extends Mock implements WakelockHelper {}

class InterstitialAdServiceMock extends Mock implements InterstitialAdService {}

void main() {
  group('ClientScreenMode', () {
    late MockClientCubit mockClientCubit;
    late MockClientScreenModeCubit mockClientScreenModeCubit;

    /// Pumps the client screen with its dependencies.
    Future<void> pumpClient(
      WidgetTester tester, {
      ClientScreenModeCubit? screenCubit,
      InterstitialAdService? ads,
    }) => tester.pumpApp(
      ClientScreenMode(cubit: mockClientCubit),
      providers: [
        RepositoryProvider<SharedPreferences>.value(
          value: LocalStorage.instance,
        ),
        RepositoryProvider<InterstitialAdService>.value(
          value: ads ?? InterstitialAdService(),
        ),
        BlocProvider<ClientScreenModeCubit>.value(
          value: screenCubit ?? mockClientScreenModeCubit,
        ),
      ],
    );

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();

      SharedPreferences.setMockInitialValues({'fontSize': 20});
      await LocalStorage.init();

      const windowManagerChannel = MethodChannel('window_manager');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(windowManagerChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'isFullScreen') {
              return false;
            }
            return null;
          });

      await FullScreenHelper.init();
      WakelockHelper.instance = WakelockHelperMock();
    });

    setUp(() {
      mockClientCubit = MockClientCubit();
      mockClientScreenModeCubit = MockClientScreenModeCubit();

      when(() => mockClientCubit.state).thenReturn(
        const ClientState(
          isConnected: true,
          ip: '127.0.0.1',
          connectionStarted: false,
          connectionError: false,
        ),
      );
      when(
        () => mockClientCubit.dataStream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => mockClientCubit.stop()).thenAnswer((_) async {});
      when(
        () => mockClientScreenModeCubit.state,
      ).thenReturn(const ClientScreenModeState(text: 'Test Song Text'));
    });

    testWidgets('shows song text when connected', (tester) async {
      await pumpClient(tester);

      await tester.pumpAndSettle();

      expect(find.text('Test Song Text'), findsOneWidget);
    });

    testWidgets('shows connection dialog when disconnected', (tester) async {
      when(() => mockClientCubit.state).thenReturn(
        const ClientState(
          isConnected: false,
          ip: '',
          connectionStarted: false,
          connectionError: false,
        ),
      );

      await pumpClient(tester);

      await tester.pumpAndSettle();

      expect(find.text('Connection to the server'), findsOneWidget);
    });
    Future<void> pumpScreen(WidgetTester tester) async {
      await pumpClient(tester);
      await tester.pumpAndSettle();
    }

    testWidgets('keeps the screen awake for any connection path', (
      tester,
    ) async {
      clearInteractions(WakelockHelper.instance);

      await pumpScreen(tester);

      verify(() => WakelockHelper.instance.enable()).called(1);
    });

    testWidgets('cancel in the IP dialog discards the typed address', (
      tester,
    ) async {
      when(() => mockClientCubit.state).thenReturn(
        const ClientState(
          isConnected: false,
          ip: '',
          connectionStarted: false,
          connectionError: false,
        ),
      );

      await pumpScreen(tester);

      await tester.enterText(find.byType(TextFormField), '192.168.1.20');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(() => mockClientCubit.setIp(any()));
      verifyNever(() => mockClientCubit.startConnection());

      // Opening the dialog again starts from the saved (empty) address.
      await tester.tap(find.byIcon(Icons.link));
      await tester.pumpAndSettle();
      expect(find.text('192.168.1.20'), findsNothing);
    });

    testWidgets('confirming the IP dialog connects to the typed address', (
      tester,
    ) async {
      when(() => mockClientCubit.state).thenReturn(
        const ClientState(
          isConnected: false,
          ip: '',
          connectionStarted: false,
          connectionError: false,
        ),
      );
      when(() => mockClientCubit.startConnection()).thenAnswer((_) async {});

      await pumpScreen(tester);

      await tester.enterText(find.byType(TextFormField), ' 192.168.1.20 ');
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();

      verify(() => mockClientCubit.setIp('192.168.1.20')).called(1);
      verify(() => mockClientCubit.startConnection()).called(1);
    });

    testWidgets('does not ask for the IP when already connected', (
      tester,
    ) async {
      await pumpScreen(tester);

      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('rejects an address that is not an IP', (tester) async {
      when(() => mockClientCubit.state).thenReturn(
        const ClientState(
          isConnected: false,
          ip: '',
          connectionStarted: false,
          connectionError: false,
        ),
      );

      await pumpScreen(tester);

      await tester.enterText(find.byType(TextFormField), '192,168,1,20');
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();

      expect(find.textContaining('not a valid IP address'), findsOneWidget);
      verifyNever(() => mockClientCubit.startConnection());
    });

    testWidgets('a new text starts from the top', (tester) async {
      final data = StreamController<String>.broadcast();
      addTearDown(data.close);
      when(() => mockClientCubit.dataStream).thenAnswer((_) => data.stream);
      final screenCubit = ClientScreenModeCubit();
      addTearDown(screenCubit.close);

      String line(String text) => Encoder.encodeString(
        SendToClientModel(text: text, title: 'T').toMessage(),
      );

      await pumpClient(tester, screenCubit: screenCubit);
      await tester.pumpAndSettle();

      data.add(line(List.filled(200, 'first song line').join('\n')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      ScrollPosition position() =>
          tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(position().pixels, greaterThan(0));

      data.add(line(List.filled(200, 'second song line').join('\n')));
      await tester.pumpAndSettle();

      expect(position().pixels, 0);
    });

    testWidgets('a lost and regained connection keeps the reading position', (
      tester,
    ) async {
      const connected = ClientState(
        isConnected: true,
        ip: '127.0.0.1',
        connectionStarted: false,
        connectionError: false,
      );
      final states = StreamController<ClientState>.broadcast();
      addTearDown(states.close);
      whenListen(mockClientCubit, states.stream, initialState: connected);
      final data = StreamController<String>.broadcast();
      addTearDown(data.close);
      when(() => mockClientCubit.dataStream).thenAnswer((_) => data.stream);
      final screenCubit = ClientScreenModeCubit();
      addTearDown(screenCubit.close);
      final song = Encoder.encodeString(
        SendToClientModel(
          text: List.filled(200, 'song line').join('\n'),
          title: 'T',
        ).toMessage(),
      );

      await pumpClient(tester, screenCubit: screenCubit);
      await tester.pumpAndSettle();
      data.add(song);
      await tester.pumpAndSettle();
      ScrollPosition position() =>
          tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position().jumpTo(700);

      states.add(connected.copyWith(isConnected: false, reconnecting: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(position().pixels, 700);

      // The server repeats its last text to a client that comes back.
      states.add(connected);
      data.add(song);
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(position().pixels, 700);
    });

    testWidgets('a pedal scrolls the text and never presses Back', (
      tester,
    ) async {
      final screenCubit = ClientScreenModeCubit()
        ..setText(List.filled(300, 'song line').join('\n'));
      addTearDown(screenCubit.close);
      await pumpClient(tester, screenCubit: screenCubit);
      await tester.pumpAndSettle();

      double pixels() => tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle(const Duration(milliseconds: 300));
      }

      for (final (forward, back) in [
        (LogicalKeyboardKey.pageDown, LogicalKeyboardKey.pageUp),
        (LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.arrowUp),
        (LogicalKeyboardKey.space, LogicalKeyboardKey.pageUp),
      ]) {
        await press(forward);
        expect(pixels(), greaterThan(0), reason: '$forward');
        await press(back);
        expect(pixels(), 0, reason: '$back');
      }
      // Songs are changed by the presenter - these do nothing.
      for (final key in [
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowLeft,
      ]) {
        await press(key);
        expect(pixels(), 0, reason: '$key');
      }
      // At the beginning there is nothing to scroll back to.
      await press(LogicalKeyboardKey.arrowUp);
      await press(LogicalKeyboardKey.space);
      expect(find.byType(ClientScreenMode), findsOneWidget);
    });

    testWidgets('shows an ad only after leaving, never on connecting', (
      tester,
    ) async {
      final ads = InterstitialAdServiceMock();
      when(() => mockClientCubit.state).thenReturn(
        const ClientState(
          isConnected: false,
          ip: '',
          connectionStarted: false,
          connectionError: false,
        ),
      );
      when(() => mockClientCubit.startConnection()).thenAnswer((_) async {});

      await pumpClient(tester, ads: ads);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '192.168.1.20');
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      verifyNever(() => ads.maybeShow());

      await tester.pumpWidget(const SizedBox());
      verify(() => ads.maybeShow()).called(1);
    });
  });

  group('isValidIpv4', () {
    test('accepts IPv4 addresses', () {
      expect(isValidIpv4('192.168.1.10'), isTrue);
      expect(isValidIpv4('10.0.0.1'), isTrue);
    });

    test('rejects anything else', () {
      for (final value in [
        '',
        '192.168.1',
        '192,168,1,10',
        '192.168.1.256',
        '192.168.01.1',
        'http://192.168.1.10',
        '1.2.3.4.5',
      ]) {
        expect(isValidIpv4(value), isFalse, reason: value);
      }
    });
  });
}
