part of 'presentation_bloc.dart';

sealed class PresentationEvent {}

class PlaylistPresentation extends PresentationEvent {
  PlaylistPresentation({required this.playlist});
  final Playlist playlist;
}

class SongPresentation extends PresentationEvent {
  SongPresentation({required this.song});
  final Song song;
}

class SongsPresentation extends PresentationEvent {
  SongsPresentation({required this.songs});
  final List<Song> songs;
}

/// Presents stored songs in the given order. An id may repeat (e.g. an
/// encore); ids of songs that no longer exist are skipped.
class SongIdsPresentation extends PresentationEvent {
  SongIdsPresentation({required this.songIds});
  final List<String> songIds;
}

class ClearPresentationStore extends PresentationEvent {}
