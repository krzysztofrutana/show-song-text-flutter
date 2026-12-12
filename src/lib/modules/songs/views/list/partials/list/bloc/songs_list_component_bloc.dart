import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/helpers/name_compare.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/helpers/search_text.dart';
import 'package:pomocnik_wokalisty/helpers/uuid_timestamp_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stream_transform/stream_transform.dart';

part 'songs_list_component_event.dart';
part 'songs_list_component_state.dart';

class SongsListComponentBloc
    extends Bloc<SongsListComponentEvent, SongsListComponentState> {
  SongsListComponentBloc({
    required this._songsRepository,
    required this._songDeletionService,
    required this._prefs,
  }) : super(
         SongsListComponentState(
           data: const [],
           chooseSongs: false,
           selectedSongs: const [],
           sortOption: _getSavedSortOption(_prefs),
         ),
       ) {
    // Restartable: a repeated load replaces the previous subscription.
    on<LoadSongsEvent>(
      _onLoadSongs,
      transformer: (events, mapper) => events.switchMap(mapper),
    );
    on<SearchSongsEvent>(
      _onSearchSongs,
      transformer: (events, mapper) =>
          events.debounce(const Duration(milliseconds: 300)).switchMap(mapper),
    );
    on<ChooseSongChangeEvent>(_onChooseSongChange);
    on<SelectSongEvent>(_onSelectSong);
    on<UnselectSongEvent>(_onUnselectSong);
    on<RemoveSelectedSongsEvent>(_onRemoveSelectedSongs);
    on<ClearSelectedSongs>(_onClearSelectedSongs);
    on<ChangeSortEvent>(_onChangeSort);
  }

  final SongsRepository _songsRepository;
  final SongDeletionService _songDeletionService;
  final SharedPreferences _prefs;

  /// Latest snapshot of all stored songs - search and sort work on it.
  List<Song> _allSongs = const [];

  static SongsSortOption _getSavedSortOption(SharedPreferences prefs) {
    final sortOptionIndex = prefs.getInt(PrefsKeys.songsSortOption) ?? 0;
    if (sortOptionIndex >= 0 &&
        sortOptionIndex < SongsSortOption.values.length) {
      return SongsSortOption.values[sortOptionIndex];
    }
    return SongsSortOption.latest;
  }

  /// Subscribes to the stored songs - the list follows every change in the
  /// repository, so no manual reload is needed after a write.
  Future<void> _onLoadSongs(
    LoadSongsEvent event,
    Emitter<SongsListComponentState> emit,
  ) async {
    // Coming back to the page keeps the list on screen - no spinner while
    // the subscription starts again.
    if (state.status != SongsListStatus.success) {
      emit(state.copyWith(status: SongsListStatus.loading));
    }
    await emit.forEach<List<Song>>(
      _songsRepository.watchAllSongs(),
      onData: (songs) {
        _allSongs = songs;
        return state.copyWith(
          status: SongsListStatus.success,
          data: _visibleSongs(state.searchQuery, state.sortOption),
        );
      },
      onError: (error, stackTrace) {
        // Reaches the BlocObserver, which reports it.
        addError(error, stackTrace);
        return state.copyWith(status: SongsListStatus.error);
      },
    );
  }

  void _onSearchSongs(
    SearchSongsEvent event,
    Emitter<SongsListComponentState> emit,
  ) {
    emit(
      state.copyWith(
        searchQuery: event.query,
        data: _visibleSongs(event.query, state.sortOption),
      ),
    );
  }

  List<Song> _visibleSongs(String query, SongsSortOption sortOption) =>
      _sortSongs(_filterSongs(_allSongs, query), sortOption);

  /// The lyrics are searched only from this many letters - a shorter query
  /// would match nearly every song.
  static const minLyricsQueryLength = 3;

  /// Finds the query in the title and the author - and in the lyrics for
  /// longer queries - ignoring letter case and diacritics.
  List<Song> _filterSongs(List<Song> songs, String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return songs;
    final searchLyrics = trimmed.length >= minLyricsQueryLength;
    return songs
        .where(
          (song) => matchesSearch(trimmed, [
            song.title,
            song.author,
            if (searchLyrics) song.text,
          ]),
        )
        .toList();
  }

  List<Song> _sortSongs(List<Song> songs, SongsSortOption sortOption) {
    final sortedSongs = List<Song>.from(songs);
    switch (sortOption) {
      case SongsSortOption.latest:
        return UuidTimestampHelper.sortedByCreation(
          songs,
          (song) => song.uuid,
          descending: true,
        );
      case SongsSortOption.oldest:
        return UuidTimestampHelper.sortedByCreation(songs, (song) => song.uuid);
      case SongsSortOption.artistAndTitle:
        // Keys computed once per song, not in every comparison.
        final keys = {
          for (final song in songs)
            song.uuid:
                '${nameSortKey(song.author)}\u0000'
                '${nameSortKey(song.title)}',
        };
        sortedSongs.sort((a, b) => keys[a.uuid]!.compareTo(keys[b.uuid]!));
        break;
      case SongsSortOption.title:
        final keys = {
          for (final song in songs) song.uuid: nameSortKey(song.title),
        };
        sortedSongs.sort((a, b) => keys[a.uuid]!.compareTo(keys[b.uuid]!));
        break;
    }
    return sortedSongs;
  }

  void _onChangeSort(
    ChangeSortEvent event,
    Emitter<SongsListComponentState> emit,
  ) {
    _prefs.setInt(PrefsKeys.songsSortOption, event.sortOption.index);
    final sortedSongs = _sortSongs(state.data, event.sortOption);
    emit(state.copyWith(sortOption: event.sortOption, data: sortedSongs));
  }

  void _onChooseSongChange(
    ChooseSongChangeEvent event,
    Emitter<SongsListComponentState> emit,
  ) {
    emit(state.copyWith(chooseSongs: event.value));
  }

  void _onSelectSong(
    SelectSongEvent event,
    Emitter<SongsListComponentState> emit,
  ) {
    final updatedSelected = List<String>.from(state.selectedSongs);
    if (!updatedSelected.contains(event.song.uuid)) {
      updatedSelected.add(event.song.uuid);
    }
    emit(state.copyWith(selectedSongs: updatedSelected));
  }

  void _onUnselectSong(
    UnselectSongEvent event,
    Emitter<SongsListComponentState> emit,
  ) {
    final updatedSelected = List<String>.from(state.selectedSongs)
      ..remove(event.song.uuid);
    emit(state.copyWith(selectedSongs: updatedSelected));
  }

  Future<void> _onRemoveSelectedSongs(
    RemoveSelectedSongsEvent event,
    Emitter<SongsListComponentState> emit,
  ) async {
    try {
      await _songDeletionService.deleteSongs(state.selectedSongs);
    } catch (error, stackTrace) {
      final done = event.done;
      if (done == null) rethrow;
      done.completeError(error, stackTrace);
      return;
    }
    emit(state.copyWith(selectedSongs: [], chooseSongs: false));
    event.done?.complete();
  }

  void _onClearSelectedSongs(
    ClearSelectedSongs event,
    Emitter<SongsListComponentState> emit,
  ) {
    emit(state.copyWith(selectedSongs: [], chooseSongs: false));
  }
}
