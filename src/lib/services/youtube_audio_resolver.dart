import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// A YouTube audio stream that can be played or downloaded.
class YoutubeAudio {
  const YoutubeAudio({required this.url, required this.totalBytes});

  final Uri url;
  final int totalBytes;
}

/// Asks YouTube for the audio of a video as the given client.
typedef YoutubeAudioLoader =
    Future<YoutubeAudio> Function(String videoId, YoutubeApiClient client);

/// Thrown when YouTube gives a link but refuses to serve the whole stream.
class YoutubeStreamBlockedException implements Exception {
  const YoutubeStreamBlockedException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'YoutubeStreamBlockedException: HTTP $statusCode';
}

/// Finds a working audio stream of a YouTube video, for both playing and
/// downloading.
///
/// YouTube blocks its API clients one by one, without a notice and often only
/// for some videos, so several are tried until one gives a stream that is
/// really served.
class YoutubeAudioResolver {
  YoutubeAudioResolver({
    YoutubeAudioLoader? loader,
    http.Client Function()? httpClient,
    this.clientTimeout = const Duration(seconds: 15),
  }) : _load = loader ?? _loadFromYoutube,
       _httpClient = httpClient ?? http.Client.new;

  final YoutubeAudioLoader _load;
  final http.Client Function() _httpClient;

  /// How long one client may take before the next one is tried.
  final Duration clientTimeout;

  /// The visionOS app - not in `youtube_explode_dart` 3.1.0. The values come
  /// from yt-dlp (`yt_dlp/extractor/youtube/_base.py`, `visionos`); look there
  /// for current ones when YouTube links stop working.
  static const visionOs = YoutubeApiClient({
    'context': {
      'client': {
        'clientName': 'VISIONOS',
        'clientVersion': '1.02',
        'deviceMake': 'Apple',
        'deviceModel': 'RealityDevice17,1',
        'userAgent':
            'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 '
            'Safari/605.1.15',
        'osName': 'visionOS',
        'osVersion': '26.5.23O471',
        'hl': 'en',
        'timeZone': 'UTC',
        'utcOffsetMinutes': 0,
      },
    },
  }, 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false');

  /// In the order they are tried. Since December 2026 the others work only
  /// for some videos; they stay for the ones visionOS does not have (e.g.
  /// videos made for kids).
  static final List<YoutubeApiClient> clients = [
    visionOs,
    YoutubeApiClient.androidSdkless,
    YoutubeApiClient.androidVr,
    YoutubeApiClient.ios,
  ];

  /// Throws the error of the first client when none of them works, and a
  /// [SocketException] at once when there is no connection.
  Future<YoutubeAudio> resolve(String videoId) async {
    Object? firstError;
    StackTrace? firstStackTrace;
    for (final client in clients) {
      try {
        final audio = await _load(videoId, client).timeout(clientTimeout);
        await _checkServedToTheEnd(audio);
        return audio;
      } on SocketException {
        rethrow;
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }
    Error.throwWithStackTrace(firstError!, firstStackTrace!);
  }

  /// A blocked stream still serves its beginning and answers 403 further on,
  /// so only the last bytes tell whether it works.
  Future<void> _checkServedToTheEnd(YoutubeAudio audio) async {
    final last = audio.totalBytes - 1;
    final first = last < 1000 ? 0 : last - 1000;
    final client = _httpClient();
    try {
      final response = await client
          .get(audio.url, headers: {'Range': 'bytes=$first-$last'})
          .timeout(clientTimeout);
      if (response.statusCode != 206 && response.statusCode != 200) {
        throw YoutubeStreamBlockedException(response.statusCode);
      }
    } finally {
      client.close();
    }
  }

  static Future<YoutubeAudio> _loadFromYoutube(
    String videoId,
    YoutubeApiClient client,
  ) async {
    final yt = YoutubeExplode();
    try {
      final manifest = await yt.videos.streams.getManifest(
        videoId,
        ytClients: [client],
      );
      final audio = manifest.audioOnly.withHighestBitrate();
      return YoutubeAudio(url: audio.url, totalBytes: audio.size.totalBytes);
    } finally {
      yt.close();
    }
  }
}
