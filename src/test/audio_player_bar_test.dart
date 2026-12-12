import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/presentation/widgets/audio_player_bar.dart';

import 'helpers/test_app.dart';

class MockAudioPlayer extends Mock implements AudioPlayer {}

void main() {
  late MockAudioPlayer player;
  late StreamController<PlayerState> states;

  setUp(() {
    player = MockAudioPlayer();
    states = StreamController<PlayerState>.broadcast();
    when(() => player.playerStateStream).thenAnswer((_) => states.stream);
    when(
      () => player.positionStream,
    ).thenAnswer((_) => Stream.value(const Duration(seconds: 20)));
    when(
      () => player.durationStream,
    ).thenAnswer((_) => Stream.value(const Duration(seconds: 20)));
    when(() => player.play()).thenAnswer((_) async {});
    when(() => player.pause()).thenAnswer((_) async {});
    when(() => player.seek(any())).thenAnswer((_) async {});
  });

  tearDown(() => states.close());

  testWidgets('a finished track shows Play and plays from the start', (
    tester,
  ) async {
    await tester.pumpApp(Scaffold(body: AudioPlayerBar(player: player)));
    states.add(PlayerState(true, ProcessingState.completed));
    await tester.pump();

    expect(find.byTooltip('Play'), findsOneWidget);

    await tester.tap(find.byTooltip('Play'));
    await tester.pump();

    verifyInOrder([() => player.seek(Duration.zero), () => player.play()]);
    verifyNever(() => player.pause());
  });

  testWidgets('a playing track shows Pause and pauses', (tester) async {
    await tester.pumpApp(Scaffold(body: AudioPlayerBar(player: player)));
    states.add(PlayerState(true, ProcessingState.ready));
    await tester.pump();

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();

    verify(() => player.pause()).called(1);
    verifyNever(() => player.seek(any()));
  });
}
