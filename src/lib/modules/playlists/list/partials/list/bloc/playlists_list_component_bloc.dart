import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/helpers/search_text.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:stream_transform/stream_transform.dart';

part 'playlists_list_component_event.dart';
part 'playlists_list_component_state.dart';

class PlaylistsListComponentBloc
    extends Bloc<PlaylistsListComponentEvent, PlaylistsListComponentState> {
  PlaylistsListComponentBloc({required this._playlistsRepository})
    : super(const PlaylistsListComponentInitialState()) {
    // Restartable: a repeated load replaces the previous subscription.
    on<LoadPlaylistsEvent>(
      _onLoadPlaylists,
      transformer: (events, mapper) => events.switchMap(mapper),
    );
    on<SearchPlaylistsEvent>(_onSearchPlaylists);
    on<ChoosePlaylistChangeEvent>(_onChoosePlaylistChange);
    on<SelectPlaylistEvent>(_onSelectPlaylist);
    on<UnselectPlaylistEvent>(_onUnselectPlaylist);
    on<RemoveSelectedPlaylistsEvent>(_onRemoveSelectedPlaylists);
    on<ClearSelectedPlaylists>(_onClearSelectedPlaylists);
  }

  final PlaylistsRepository _playlistsRepository;

  /// Latest snapshot of all stored playlists - search works on it.
  List<Playlist> _allPlaylists = const [];

  /// Subscribes to the stored playlists - the list follows every change in
  /// the repository, so no manual reload is needed after a write.
  Future<void> _onLoadPlaylists(
    LoadPlaylistsEvent event,
    Emitter<PlaylistsListComponentState> emit,
  ) async {
    // Coming back to the page keeps the list on screen - no spinner while
    // the subscription starts again.
    if (state.status != PlaylistsListStatus.success) {
      emit(state.copyWith(status: PlaylistsListStatus.loading));
    }
    await emit.forEach<List<Playlist>>(
      _playlistsRepository.watchAllPlaylists(),
      onData: (playlists) {
        _allPlaylists = playlists;
        return state.copyWith(
          status: PlaylistsListStatus.success,
          data: _filterPlaylists(playlists, state.searchQuery),
        );
      },
      onError: (error, stackTrace) {
        // Reaches the BlocObserver, which reports it.
        addError(error, stackTrace);
        return state.copyWith(status: PlaylistsListStatus.error);
      },
    );
  }

  void _onSearchPlaylists(
    SearchPlaylistsEvent event,
    Emitter<PlaylistsListComponentState> emit,
  ) {
    emit(
      state.copyWith(
        searchQuery: event.query,
        data: _filterPlaylists(_allPlaylists, event.query),
      ),
    );
  }

  List<Playlist> _filterPlaylists(List<Playlist> playlists, String query) {
    if (query.isEmpty) return playlists;
    return playlists
        .where((playlist) => matchesSearch(query, [playlist.name]))
        .toList();
  }

  void _onChoosePlaylistChange(
    ChoosePlaylistChangeEvent event,
    Emitter<PlaylistsListComponentState> emit,
  ) {
    emit(state.copyWith(choosePlaylists: event.value));
  }

  void _onSelectPlaylist(
    SelectPlaylistEvent event,
    Emitter<PlaylistsListComponentState> emit,
  ) {
    final updatedSelected = List<String>.from(state.selectedPlaylists);
    if (!updatedSelected.contains(event.playlist.uuid)) {
      updatedSelected.add(event.playlist.uuid);
    }
    emit(state.copyWith(selectedPlaylists: updatedSelected));
  }

  void _onUnselectPlaylist(
    UnselectPlaylistEvent event,
    Emitter<PlaylistsListComponentState> emit,
  ) {
    final updatedSelected = List<String>.from(state.selectedPlaylists)
      ..remove(event.playlist.uuid);
    emit(state.copyWith(selectedPlaylists: updatedSelected));
  }

  Future<void> _onRemoveSelectedPlaylists(
    RemoveSelectedPlaylistsEvent event,
    Emitter<PlaylistsListComponentState> emit,
  ) async {
    try {
      await _playlistsRepository.deletePlaylists(state.selectedPlaylists);
    } catch (error, stackTrace) {
      final done = event.done;
      if (done == null) rethrow;
      done.completeError(error, stackTrace);
      return;
    }
    emit(state.copyWith(selectedPlaylists: [], choosePlaylists: false));
    event.done?.complete();
  }

  void _onClearSelectedPlaylists(
    ClearSelectedPlaylists event,
    Emitter<PlaylistsListComponentState> emit,
  ) {
    emit(state.copyWith(selectedPlaylists: [], choosePlaylists: false));
  }
}
