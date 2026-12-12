import 'package:hive_ce_flutter/adapters.dart';
import 'package:pomocnik_wokalisty/helpers/box_watch.dart';
import 'package:pomocnik_wokalisty/helpers/data_collections.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';

class SongsRepository {
  SongsRepository({Box<Song>? box}) : _box = box ?? DataCollections.songs();

  final Box<Song> _box;

  List<Song> getAllSongs() {
    return _box.values.toList();
  }

  /// All songs, re-emitted after every change.
  Stream<List<Song>> watchAllSongs() => _box.watchQuery(getAllSongs);

  Future<void> addSong(Song song) async {
    await _box.put(song.uuid, song);
  }

  Future<void> deleteSong(String uuid) async {
    await _box.delete(uuid);
  }

  /// Stores many songs in one write - watchers get one update, not one per
  /// song.
  Future<void> putSongs(Iterable<Song> songs) async {
    if (songs.isEmpty) return;
    await _box.putAll({for (final song in songs) song.uuid: song});
  }

  /// Deletes many songs in one write.
  Future<void> deleteSongs(Iterable<String> uuids) async {
    if (uuids.isEmpty) return;
    await _box.deleteAll(uuids);
  }

  Future<void> updateSong(Song song) async {
    await _box.put(song.uuid, song);
  }

  Song? getSong(String uuid) {
    return _box.get(uuid);
  }
}
