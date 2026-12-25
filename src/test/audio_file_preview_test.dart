import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/presentation/widgets/audio_player_bar.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/audio_file_preview.dart';

import 'helpers/test_app.dart';

class MockAudioPlayer extends Mock implements AudioPlayer {}

void main() {
  late MockAudioPlayer player;

  setUp(() {
    player = MockAudioPlayer();
    when(
      () => player.playerStateStream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => player.positionStream).thenAnswer((_) => const Stream.empty());
    when(() => player.durationStream).thenAnswer((_) => const Stream.empty());
    when(() => player.play()).thenAnswer((_) async {});
    when(() => player.dispose()).thenAnswer((_) async {});
  });

  Future<void> pumpPreview(WidgetTester tester) => tester.pumpApp(
    Scaffold(
      body: AudioFilePreview(
        filePath: '/music/song.mp3',
        playerFactory: () => player,
      ),
    ),
  );

  testWidgets('plays the file on Play and stops when it is closed', (
    tester,
  ) async {
    when(() => player.setFilePath(any())).thenAnswer((_) async => null);
    await pumpPreview(tester);
    verifyNever(() => player.setFilePath(any()));

    await tester.tap(find.byTooltip('Play'));
    await tester.pump();

    verify(() => player.setFilePath('/music/song.mp3')).called(1);
    verify(() => player.play()).called(1);
    expect(find.byType(AudioPlayerBar), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    verify(() => player.dispose()).called(1);
  });

  testWidgets('says when the file cannot be played', (tester) async {
    when(() => player.setFilePath(any())).thenThrow(Exception('bad file'));
    await pumpPreview(tester);

    await tester.tap(find.byTooltip('Play'));
    await tester.pump();

    expect(find.text('This audio file cannot be played'), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget);
    verify(() => player.dispose()).called(1);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
