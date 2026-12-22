import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// An audio file downloaded to the local cache from [url].
class CachedAudio {
  const CachedAudio({required this.path, required this.url});

  final String path;
  final String url;
}

/// Thrown when the link does not lead to an audio file (e.g. a web page).
class NotAudioException implements Exception {
  const NotAudioException(this.contentType);

  final String contentType;

  @override
  String toString() => 'NotAudioException: $contentType';
}

class AudioDownloadService {
  AudioDownloadService({
    required this._songsRepository,
    http.Client Function()? httpClient,
    Future<Directory> Function()? cacheDirectory,
    this.responseTimeout = const Duration(seconds: 15),
    this.idleTimeout = const Duration(seconds: 30),
  }) : _httpClient = httpClient ?? http.Client.new,
       _cacheDirectory = cacheDirectory ?? _defaultCacheDirectory;

  final SongsRepository _songsRepository;
  final http.Client Function() _httpClient;
  final Future<Directory> Function() _cacheDirectory;

  /// How long to wait for the server to answer a request.
  final Duration responseTimeout;

  /// How long a download may receive no data before it is given up.
  final Duration idleTimeout;

  static const _chunkSize = 512 * 1024;
  static const _userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.6778.135 Mobile Safari/537.36';

  /// Downloads the song's audio URL to the local cache. Returns `null` when
  /// the song has no audio URL or was deleted during the download.
  ///
  /// When the saved song still has this URL, the download is stored in it
  /// (replacing its previous cache). Otherwise - the URL was only typed in the
  /// form - the saved song is left alone and the caller owns the returned file.
  /// Throws [NotAudioException] when the link leads to something else than
  /// audio, and network errors (including [TimeoutException]).
  Future<CachedAudio?> downloadAudio(Song song) async {
    final sourceUrl = song.audioUrl;
    if (sourceUrl == null || sourceUrl.isEmpty) return null;

    final cacheDir = await _cacheDirectory();
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    // A new name for every download - it never overwrites a cache another
    // URL of the song (or a player) still uses.
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final cachePath = '${cacheDir.path}/${song.uuid}-$stamp.m4a';
    // Download to a temporary file so a failed download never leaves behind
    // a broken cache file.
    final tempPath = '$cachePath.part';

    try {
      if (AudioUrlHelper.youtubeVideoId(sourceUrl) case final videoId?) {
        await _downloadFromYoutube(videoId, tempPath);
      } else {
        await _downloadDirectly(sourceUrl, tempPath);
      }
      await File(tempPath).rename(cachePath);
    } catch (_) {
      await FileHelper.tryDelete(tempPath);
      rethrow;
    }

    // Re-read the song - it may have been edited or deleted meanwhile.
    final current = _songsRepository.getSong(song.uuid);
    if (current == null) {
      await FileHelper.tryDelete(cachePath);
      return null;
    }
    final cached = CachedAudio(path: cachePath, url: sourceUrl);
    if (current.audioUrl == sourceUrl) {
      await _songsRepository.updateSong(
        current.copyWith(audioCachePath: cachePath, audioCachedUrl: sourceUrl),
      );
      if (current.audioCachePath != cachePath) {
        await FileHelper.tryDelete(current.audioCachePath);
      }
    }
    return cached;
  }

  Future<void> _downloadFromYoutube(String videoId, String path) async {
    final yt = YoutubeExplode();
    final client = _httpClient();
    try {
      // The library's own client order (with its fallback) - a single
      // forced client stops working whenever YouTube blocks it (androidVr
      // became "unplayable" for every video in December 2026).
      final manifest = await yt.videos.streams
          .getManifest(videoId)
          .timeout(responseTimeout * 2);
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

          final response = await client.send(request).timeout(responseTimeout);
          if (response.statusCode != 206 && response.statusCode != 200) {
            throw HttpException(
              'Chunk download failed: HTTP ${response.statusCode}',
              uri: audio.url,
            );
          }
          await sink.addStream(response.stream.timeout(idleTimeout));
          // 200 means the server ignored the range and sent the whole file -
          // asking for the next range would append it again.
          if (response.statusCode == 200) break;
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
    final uri = Uri.parse(url);
    final client = _httpClient();
    try {
      final response = await client
          .send(http.Request('GET', uri))
          .timeout(responseTimeout);
      if (response.statusCode != 200) {
        throw HttpException(
          'Download failed: HTTP ${response.statusCode}',
          uri: uri,
        );
      }
      final contentType = response.headers['content-type'] ?? '';
      if (!looksLikeAudio(contentType)) {
        throw NotAudioException(contentType);
      }
      await response.stream.timeout(idleTimeout).pipe(File(path).openWrite());
    } finally {
      client.close();
    }
  }

  /// Whether a response with this `Content-Type` may hold audio. Servers
  /// often send audio files as a generic binary type or without a type, but
  /// a page (HTML, JSON, text) is never audio.
  static bool looksLikeAudio(String contentType) {
    final type = contentType.split(';').first.trim().toLowerCase();
    if (type.isEmpty) return true;
    return type.startsWith('audio/') ||
        type.startsWith('video/') ||
        type == 'application/octet-stream' ||
        type == 'binary/octet-stream' ||
        type == 'application/ogg';
  }

  static Future<Directory> _defaultCacheDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    return Directory('${dir.path}/yt_cache');
  }
}
