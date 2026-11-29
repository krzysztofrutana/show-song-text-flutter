import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/injection_container.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class AudioDownloadService {
  AudioDownloadService({SongsRepository? songsRepository})
    : _songsRepository = songsRepository ?? sl<SongsRepository>();

  final SongsRepository _songsRepository;

  static const _chunkSize = 512 * 1024;
  static const _userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.6778.135 Mobile Safari/537.36';

  /// Downloads the song's audio URL to the local cache and stores the cache
  /// path in the song. Returns `false` when the song has no audio URL.
  Future<bool> downloadAudio(Song song) async {
    final sourceUrl = song.audioUrl;
    if (sourceUrl == null || sourceUrl.isEmpty) return false;

    final dir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${dir.path}/yt_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    final cachePath = '${cacheDir.path}/${song.uuid}.m4a';
    // Download to a temporary file so a failed download never replaces (or
    // leaves behind) a broken cache file.
    final tempPath = '$cachePath.part';

    try {
      if (AudioUrlHelper.isYoutubeUrl(sourceUrl)) {
        await _downloadFromYoutube(sourceUrl, tempPath);
      } else {
        await _downloadDirectly(sourceUrl, tempPath);
      }
      await File(tempPath).rename(cachePath);
    } catch (_) {
      await FileHelper.tryDelete(tempPath);
      rethrow;
    }

    // Re-read the song - it may have been edited while downloading.
    final current = _songsRepository.getSong(song.uuid) ?? song;
    await _songsRepository.updateSong(
      current.copyWith(audioCachePath: cachePath, audioCachedUrl: sourceUrl),
    );
    return true;
  }

  Future<void> _downloadFromYoutube(String url, String path) async {
    final yt = YoutubeExplode();
    final client = http.Client();
    try {
      final manifest = await yt.videos.streams.getManifest(
        url,
        ytClients: [YoutubeApiClient.androidVr],
      );
      final audio = manifest.audioOnly.withHighestBitrate();
      final total = audio.size.totalBytes;

      final sink = File(path).openWrite();
      try {
        var offset = 0;
        while (offset < total) {
          final end = (offset + _chunkSize - 1).clamp(0, total - 1);
          final request = http.Request('GET', audio.url)
            ..headers['User-Agent'] = _userAgent
            ..headers['Cookie'] = 'CONSENT=YES+cb'
            ..headers['Range'] = 'bytes=$offset-$end';

          final response = await client.send(request);
          if (response.statusCode != 206 && response.statusCode != 200) {
            throw HttpException(
              'Chunk download failed: HTTP ${response.statusCode}',
              uri: audio.url,
            );
          }
          await sink.addStream(response.stream);
          offset = end + 1;
        }
      } finally {
        await sink.close();
      }
    } finally {
      client.close();
      yt.close();
    }
  }

  Future<void> _downloadDirectly(String url, String path) async {
    final client = http.Client();
    try {
      final response = await client.send(http.Request('GET', Uri.parse(url)));
      if (response.statusCode != 200) {
        throw HttpException(
          'Download failed: HTTP ${response.statusCode}',
          uri: Uri.parse(url),
        );
      }
      await response.stream.pipe(File(path).openWrite());
    } finally {
      client.close();
    }
  }
}
