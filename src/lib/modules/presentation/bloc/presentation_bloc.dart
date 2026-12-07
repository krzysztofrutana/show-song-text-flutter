import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';

part 'presentation_event.dart';
part 'presentation_state.dart';

class PresentationBloc extends Bloc<PresentationEvent, PresentationState> {
  PresentationBloc({
    required this._songsRepository,
    required this._playlistsRepository,
  }) : super(PresentationInitial()) {
    on<ClearPresentationStore>((_, emit) => emit(PresentationInitial()));
    on<SongPresentation>(
      (event, emit) => emit(PresentationActive(songs: [event.song])),
    );
    on<SongsPresentation>(
      (event, emit) => emit(PresentationActive(songs: event.songs)),
    );
    on<SongIdsPresentation>(
      (event, emit) =>
          emit(PresentationActive(songs: _songsByIds(event.songIds))),
    );
    on<PlaylistPresentation>(_onPlaylistPresentation);
  }

  final SongsRepository _songsRepository;
  final PlaylistsRepository _playlistsRepository;

  void _onPlaylistPresentation(
    PlaylistPresentation event,
    Emitter<PresentationState> emit,
  ) {
    // Re-read the playlist - the passed one may be outdated.
    if (_playlistsRepository.getPlaylist(event.playlist.uuid)
        case final playlist?) {
      emit(PresentationActive(songs: _songsByIds(playlist.songsIds)));
    }
  }

  List<Song> _songsByIds(List<String> songIds) {
    final songsById = {
      for (final song in _songsRepository.getAllSongs()) song.uuid: song,
    };
    return [for (final id in songIds) ?songsById[id]];
  }
}
