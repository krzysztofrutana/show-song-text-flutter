import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/helpers/name_compare.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:uuid/uuid.dart';

part 'add_playlist_event.dart';
part 'add_playlist_state.dart';

class AddPlaylistBloc extends Bloc<AddPlaylistEvent, AddPlaylistState> {
  AddPlaylistBloc({required this._playlistsRepository})
    : super(AddPlaylistInitial()) {
    on<PlaylistAddNameChange>(_onNameChange);
    on<PlaylistSetSelectedSongs>(_onSetSelectedSongs);
    on<AddPlaylistReset>(_onReset);
    on<AddPlaylistUpdateAutovalidateMode>(_onUpdateAutovalidateMode);
  }

  final PlaylistsRepository _playlistsRepository;

  void _onUpdateAutovalidateMode(
    AddPlaylistUpdateAutovalidateMode event,
    Emitter<AddPlaylistState> emit,
  ) {
    emit(state.copyWith(autovalidateMode: event.autovalidateMode));
  }

  void _onNameChange(
    PlaylistAddNameChange event,
    Emitter<AddPlaylistState> emit,
  ) {
    emit(state.copyWith(playlist: state.playlist.copyWith(name: event.name)));
  }

  void _onSetSelectedSongs(
    PlaylistSetSelectedSongs event,
    Emitter<AddPlaylistState> emit,
  ) {
    emit(
      state.copyWith(
        playlist: state.playlist.copyWith(songsIds: event.songsIds),
      ),
    );
  }

  /// Stores the new playlist and returns its id. Awaited by the dialog -
  /// the playlist opens only once it is stored.
  Future<String> save() async {
    final playlist = state.playlist;
    await _playlistsRepository.addPlaylist(
      playlist.copyWith(name: playlist.name.trim()),
    );
    return playlist.uuid;
  }

  /// Playlist names must be unique.
  bool isNameTaken(String name) => _playlistsRepository.getAllPlaylists().any(
    (playlist) => isSameName(playlist.name, name),
  );

  void _onReset(AddPlaylistReset event, Emitter<AddPlaylistState> emit) {
    emit(AddPlaylistInitial());
  }
}
