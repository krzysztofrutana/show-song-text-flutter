import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/playlist_edit.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/cubit/songs_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/songs_edit.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

class MockRecordingService extends Mock implements RecordingService {}

void main() {
  Widget app(Widget home) => RepositoryProvider<RecordingService>.value(
    value: MockRecordingService(),
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );

  testWidgets('a deleted song opens a message, not an empty form', (
    tester,
  ) async {
    final songs = MockSongsRepository();
    when(() => songs.getSong('gone')).thenReturn(null);
    final cubit = SongsEditCubit(
      songsRepository: songs,
      songDeletionService: SongDeletionServiceFake(),
      audioDownloadService: AudioDownloadServiceFake(),
      audioFileStorage: AudioFileStorageFake(),
    );

    await tester.pumpWidget(app(SongsEdit(songId: 'gone', cubit: cubit)));

    expect(find.textContaining('This song does not exist'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('a deleted playlist opens a message, not an empty form', (
    tester,
  ) async {
    final playlists = MockPlaylistsRepository();
    when(() => playlists.getPlaylist('gone')).thenReturn(null);

    await tester.pumpWidget(
      RepositoryProvider<PlaylistsRepository>.value(
        value: playlists,
        child: app(const PlaylistEdit(playlistId: 'gone')),
      ),
    );

    expect(find.textContaining('This playlist does not exist'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });
}

class SongDeletionServiceFake extends Fake implements SongDeletionService {}

class AudioDownloadServiceFake extends Fake implements AudioDownloadService {}

class AudioFileStorageFake extends Fake implements AudioFileStorage {}
