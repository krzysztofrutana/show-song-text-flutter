import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

/// Deletes a song together with everything that belongs to it: its entries in
/// playlists, recordings (with files) and the cached audio download.
class SongDeletionService {
  SongDeletionService({
    required this._songsRepository,
    required this._playlistsRepository,
    required this._recordingsRepository,
    required this._audioFileStorage,
  });

  final SongsRepository _songsRepository;
  final PlaylistsRepository _playlistsRepository;
  final RecordingsRepository _recordingsRepository;
  final AudioFileStorage _audioFileStorage;

  /// Deletes songs with everything that belongs to them: their entries in
  /// playlists, their recordings and their audio files. Each box is written
  /// once, so the lists update once, not once per song.
  Future<void> deleteSongs(Iterable<String> songUuids) async {
    final ids = songUuids.toSet();
    if (ids.isEmpty) return;

    await _playlistsRepository.putPlaylists([
      for (final playlist in _playlistsRepository.getAllPlaylists())
        if (playlist.songsIds.any(ids.contains))
          playlist.copyWith(
            songsIds: playlist.songsIds
                .where((id) => !ids.contains(id))
                .toList(),
          ),
    ]);

    for (final id in ids) {
      for (final recording in _recordingsRepository.getBySongUuid(id)) {
        await FileHelper.tryDelete(recording.filePath);
      }
    }
    await _recordingsRepository.deleteBySongUuids(ids);

    for (final id in ids) {
      final song = _songsRepository.getSong(id);
      await FileHelper.tryDelete(song?.audioCachePath);
      await _audioFileStorage.deleteIfStored(song?.audioFilePath);
    }

    await _songsRepository.deleteSongs(ids);
  }

  Future<void> deleteSong(String songUuid) => deleteSongs([songUuid]);
}
