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

  Future<void> deleteSongs(Iterable<String> songUuids) async {
    for (final uuid in List<String>.of(songUuids)) {
      await deleteSong(uuid);
    }
  }

  Future<void> deleteSong(String songUuid) async {
    for (final playlist in _playlistsRepository.getAllPlaylists()) {
      if (!playlist.songsIds.contains(songUuid)) continue;
      await _playlistsRepository.updatePlaylist(
        playlist.copyWith(
          songsIds: playlist.songsIds.where((id) => id != songUuid).toList(),
        ),
      );
    }

    for (final recording in _recordingsRepository.getBySongUuid(songUuid)) {
      await FileHelper.tryDelete(recording.filePath);
    }
    await _recordingsRepository.deleteBySongUuid(songUuid);

    final song = _songsRepository.getSong(songUuid);
    await FileHelper.tryDelete(song?.audioCachePath);
    await _audioFileStorage.deleteIfStored(song?.audioFilePath);

    await _songsRepository.deleteSong(songUuid);
  }
}
