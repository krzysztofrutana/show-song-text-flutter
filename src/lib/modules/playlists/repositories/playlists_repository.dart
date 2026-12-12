import 'package:hive_ce_flutter/adapters.dart';
import 'package:pomocnik_wokalisty/helpers/box_watch.dart';
import 'package:pomocnik_wokalisty/helpers/data_collections.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/playlistsList/models/playlist_include_song_model.dart';

class PlaylistsRepository {
  PlaylistsRepository({Box<Playlist>? box})
    : _box = box ?? DataCollections.playlists();

  final Box<Playlist> _box;

  List<Playlist> getAllPlaylists() {
    return _box.values.toList();
  }

  /// All playlists, re-emitted after every change.
  Stream<List<Playlist>> watchAllPlaylists() =>
      _box.watchQuery(getAllPlaylists);

  /// Playlist entries of [songId], re-emitted after every change.
  Stream<List<PlaylistIncludeSongModel>> watchBySongId(String songId) =>
      _box.watchQuery(() => getBySongId(songId));

  List<PlaylistIncludeSongModel> getBySongId(String songId) {
    final result = <PlaylistIncludeSongModel>[];
    for (final playlist in _box.values) {
      for (var i = 0; i < playlist.songsIds.length; i++) {
        if (playlist.songsIds[i] == songId) {
          result.add(PlaylistIncludeSongModel(playlist: playlist, position: i));
        }
      }
    }
    return result;
  }

  Future<void> addPlaylist(Playlist playlist) async {
    await _box.put(playlist.uuid, playlist);
  }

  Future<void> deletePlaylist(String uuid) async {
    await _box.delete(uuid);
  }

  /// Stores many playlists in one write.
  Future<void> putPlaylists(Iterable<Playlist> playlists) async {
    if (playlists.isEmpty) return;
    await _box.putAll({
      for (final playlist in playlists) playlist.uuid: playlist,
    });
  }

  /// Deletes many playlists in one write.
  Future<void> deletePlaylists(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await _box.deleteAll(uuids);
  }

  Future<void> updatePlaylist(Playlist playlist) async {
    await _box.put(playlist.uuid, playlist);
  }

  Playlist? getPlaylist(String uuid) {
    return _box.get(uuid);
  }

  /// Appends [songIds] to the playlist. A song may appear in a playlist more
  /// than once (e.g. an encore).
  Future<void> addSongs(String playlistId, List<String> songIds) async {
    final playlist = getPlaylist(playlistId);
    if (playlist == null) return;
    await updatePlaylist(
      playlist.copyWith(songsIds: [...playlist.songsIds, ...songIds]),
    );
  }

  /// Removes the song entry at [position] of the playlist.
  Future<void> removeSongAt(String playlistId, int position) async {
    final playlist = getPlaylist(playlistId);
    if (playlist == null ||
        position < 0 ||
        position >= playlist.songsIds.length) {
      return;
    }
    await updatePlaylist(
      playlist.copyWith(
        songsIds: List<String>.of(playlist.songsIds)..removeAt(position),
      ),
    );
  }
}
