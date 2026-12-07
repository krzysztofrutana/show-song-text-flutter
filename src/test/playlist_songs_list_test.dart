import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/cubit/playlist_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/partials/playlist_songs_list_component.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

class MockSongsRepository extends Mock implements SongsRepository {}

void main() {
  const a = Song(uuid: 'a', title: 'Alpha', author: 'X', text: '');
  const b = Song(uuid: 'b', title: 'Beta', author: 'Y', text: '');

  testWidgets('reorders a playlist that has a song twice', (tester) async {
    final playlists = MockPlaylistsRepository();
    when(() => playlists.getPlaylist('p')).thenReturn(
      const Playlist(uuid: 'p', name: 'P', songsIds: ['a', 'b', 'a']),
    );
    final songs = MockSongsRepository();
    when(() => songs.getAllSongs()).thenReturn([a, b]);
    final cubit = PlaylistEditCubit(playlistsRepository: playlists)
      ..initForm('p');
    addTearDown(cubit.close);

    await tester.pumpWidget(
      RepositoryProvider<SongsRepository>.value(
        value: songs,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CustomScrollView(
              slivers: [PlaylistSongsListComponent(playlistEditCubit: cubit)],
            ),
          ),
        ),
      ),
    );

    expect(find.text('1. Alpha'), findsOneWidget);
    expect(find.text('3. Alpha'), findsOneWidget);

    // Drag the first entry below the second one.
    final handle = find.byIcon(Icons.drag_indicator).first;
    final rowHeight = tester.getSize(find.byType(ListTile).first).height;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 15; i++) {
      await gesture.moveBy(Offset(0, rowHeight * 0.1));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(cubit.state.songsIds, ['b', 'a', 'a']);
    expect(find.text('1. Beta'), findsOneWidget);
  });
}
