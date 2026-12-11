import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/playlists/list/partials/list/bloc/playlists_list_component_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

void main() {
  late MockPlaylistsRepository repository;

  const rock = Playlist(uuid: 'p1', name: 'Rock classics', songsIds: []);
  const pop = Playlist(uuid: 'p2', name: 'Pop', songsIds: []);

  setUp(() {
    repository = MockPlaylistsRepository();
    when(
      () => repository.watchAllPlaylists(),
    ).thenAnswer((_) => Stream.value(const [rock, pop]));
    when(() => repository.deletePlaylist(any())).thenAnswer((_) async {});
  });

  PlaylistsListComponentBloc build() =>
      PlaylistsListComponentBloc(playlistsRepository: repository);

  blocTest<PlaylistsListComponentBloc, PlaylistsListComponentState>(
    'loads the stored playlists',
    build: build,
    act: (bloc) => bloc.add(LoadPlaylistsEvent()),
    skip: 1, // loading
    expect: () => [
      const PlaylistsListComponentState(
        status: PlaylistsListStatus.success,
        data: [rock, pop],
        choosePlaylists: false,
        selectedPlaylists: [],
      ),
    ],
  );

  blocTest<PlaylistsListComponentBloc, PlaylistsListComponentState>(
    'search filters by name, ignoring case',
    build: build,
    act: (bloc) async {
      bloc.add(LoadPlaylistsEvent());
      await Future<void>.delayed(Duration.zero);
      bloc.add(SearchPlaylistsEvent('ROCK'));
    },
    skip: 2,
    expect: () => [
      const PlaylistsListComponentState(
        status: PlaylistsListStatus.success,
        data: [rock],
        choosePlaylists: false,
        selectedPlaylists: [],
        searchQuery: 'ROCK',
      ),
    ],
  );

  blocTest<PlaylistsListComponentBloc, PlaylistsListComponentState>(
    'removing selected playlists deletes them and leaves selection mode',
    build: build,
    seed: () => const PlaylistsListComponentState(
      data: [rock, pop],
      choosePlaylists: true,
      selectedPlaylists: ['p1', 'p2'],
    ),
    act: (bloc) => bloc.add(RemoveSelectedPlaylistsEvent()),
    expect: () => [
      const PlaylistsListComponentState(
        data: [rock, pop],
        choosePlaylists: false,
        selectedPlaylists: [],
      ),
    ],
    verify: (_) {
      verify(() => repository.deletePlaylist('p1')).called(1);
      verify(() => repository.deletePlaylist('p2')).called(1);
    },
  );

  test(
    'a failed removal is passed to the screen and keeps the selection',
    () async {
      when(
        () => repository.deletePlaylist(any()),
      ).thenThrow(Exception('disk full'));
      final bloc = build()
        ..emit(
          const PlaylistsListComponentState(
            data: [rock, pop],
            choosePlaylists: true,
            selectedPlaylists: ['p1'],
          ),
        );
      final done = Completer<void>();

      bloc.add(RemoveSelectedPlaylistsEvent(done: done));

      await expectLater(done.future, throwsException);
      expect(bloc.state.selectedPlaylists, ['p1']);
      await bloc.close();
    },
  );
}
