import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/webscraping/models/search_result_model.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';
import 'package:pomocnik_wokalisty/webscraping/sources/tekstowo_service.dart';

part 'song_search_state.dart';

class SongSearchCubit extends Cubit<SongSearchState> {
  SongSearchCubit({required this._tekstowoService})
    : super(SongSearchStateInitial());

  final TekstowoService _tekstowoService;

  /// Search results arrive after the network call - the dialog may have been
  /// closed by then, so a late result is dropped instead of throwing.
  @override
  void emit(SongSearchState state) {
    if (isClosed) return;
    super.emit(state);
  }

  void initSearch(SongToFindModel songToFind) {
    emit(
      state.copyWith(
        song: songToFind,
        status: ResultState.searchStarted,
        songsToChoose: [],
        artistToChoose: [],
      ),
    );
  }

  void setChoosenSong(FindedSongModel choosenSong) {
    emit(state.copyWith(choosenSong: choosenSong));
  }

  Future<bool> searchByArtists() async {
    try {
      final searchResult = await _tekstowoService.searchByArtist(state.song!);

      if (resultHasError(searchResult)) {
        processError(searchResult);
        return false;
      }

      final songs = searchResult.songsToChoose;
      _sortSongs(songs);

      emit(
        state.copyWith(
          status: ResultState.chooseSongFromList,
          songsToChoose: songs,
        ),
      );

      return true;
    } catch (ex) {
      emit(
        state.copyWith(
          status: ResultState.unexpectedError,
          artistToChoose: [],
          songsToChoose: [],
        ),
      );

      return false;
    }
  }

  Future<bool> searchSongByArtistAndTitle() async {
    try {
      final searchResult = await _tekstowoService.searchByArtistAndTitle(
        state.song!,
        false,
      );

      if (resultHasError(searchResult)) {
        processError(searchResult);
        return false;
      }

      final songs = searchResult.songsToChoose;
      _sortSongs(songs);

      emit(
        state.copyWith(
          status: ResultState.chooseSongFromList,
          songsToChoose: songs,
        ),
      );

      return true;
    } catch (ex) {
      emit(
        state.copyWith(
          status: ResultState.unexpectedError,
          artistToChoose: [],
          songsToChoose: [],
        ),
      );

      return false;
    }
  }

  Future<bool> searchSongByTitle() async {
    try {
      final searchSongResult = await _tekstowoService.searchByTitle(
        state.song!,
      );

      if (resultHasError(searchSongResult)) {
        processError(searchSongResult);
        return false;
      }

      final songs = searchSongResult.songsToChoose;
      _sortSongs(songs);

      emit(
        state.copyWith(
          status: ResultState.chooseSongFromList,
          songsToChoose: songs,
        ),
      );

      return true;
    } catch (ex) {
      emit(
        state.copyWith(
          status: ResultState.unexpectedError,
          artistToChoose: [],
          songsToChoose: [],
        ),
      );

      return false;
    }
  }

  void _sortSongs(List<FindedSongModel> songs) {
    songs.sort((a, b) {
      final artistCompare = (a.artist ?? '').toLowerCase().compareTo(
        (b.artist ?? '').toLowerCase(),
      );
      if (artistCompare != 0) return artistCompare;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
  }

  bool resultHasError(SearchResultModel searchResult) {
    final errorsStatuses = [
      ResultState.toManyArtistOnList,
      ResultState.cannotFindAnyArtists,
      ResultState.cannotFindAnySongs,
      ResultState.cannotFindText,
      ResultState.connectionError,
      ResultState.invalidRequestData,
    ];

    if (errorsStatuses.contains(searchResult.state)) {
      return true;
    }

    return false;
  }

  Future<bool> searchByChoosenSong() async {
    try {
      final songToFind = SongToFindModel(
        state.choosenSong!.artist,
        state.choosenSong!.title,
      );
      songToFind.linkToSong = state.choosenSong!.link;

      final textResult = await _tekstowoService.searchTextByLink(
        songToFind,
        true,
      );

      if (resultHasError(textResult)) {
        processError(textResult);
        return false;
      }

      emit(
        state.copyWith(
          status: ResultState.textFinded,
          findedText: textResult.text,
        ),
      );

      return true;
    } catch (ex) {
      emit(
        state.copyWith(
          status: ResultState.unexpectedError,
          artistToChoose: [],
          songsToChoose: [],
        ),
      );

      return false;
    }
  }

  void backToSongsList() {
    emit(state.copyWith(status: ResultState.chooseSongFromList));
  }

  void backToText() {
    if (state.findedText != null) {
      emit(state.copyWith(status: ResultState.textFinded));
    }
  }

  void processError(SearchResultModel searchResult) {
    emit(
      state.copyWith(
        status: searchResult.state,
        artistToChoose: [],
        songsToChoose: [],
      ),
    );
  }

  void clear() {
    emit(SongSearchStateInitial());
  }
}
