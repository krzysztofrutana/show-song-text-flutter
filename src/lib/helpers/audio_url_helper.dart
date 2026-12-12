class AudioUrlHelper {
  static final _videoId = RegExp(r'^[0-9A-Za-z_-]{11}$');

  static const _youtubeHosts = {
    'youtube.com',
    'm.youtube.com',
    'music.youtube.com',
    'youtube-nocookie.com',
  };

  /// Path prefixes followed by the video id, e.g. `/shorts/<id>`.
  static const _idPaths = {'shorts', 'live', 'embed', 'v'};

  static bool isYoutubeUrl(String url) => youtubeVideoId(url) != null;

  /// Whether the app can play [url]: a YouTube video or an `https` link.
  /// Plain `http` is blocked by Android's network security config.
  static bool isPlayableLink(String url) {
    if (isYoutubeUrl(url)) return true;
    final uri = Uri.tryParse(url.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  /// The id of the YouTube video [url] points to, or `null` when it is not a
  /// YouTube video link. Handles watch, youtu.be, Shorts, live and embed
  /// links, with or without the scheme and with extra query parameters (e.g.
  /// `?si=` added by the share button).
  static String? youtubeVideoId(String url) {
    var text = url.trim();
    if (text.isEmpty) return null;
    if (!text.contains('://')) text = 'https://$text';

    final uri = Uri.tryParse(text);
    if (uri == null) return null;

    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

    String? id;
    if (host == 'youtu.be') {
      id = segments.firstOrNull;
    } else if (_youtubeHosts.contains(host) && segments.isNotEmpty) {
      if (segments.first == 'watch') {
        id = uri.queryParameters['v'];
      } else if (_idPaths.contains(segments.first) && segments.length > 1) {
        id = segments[1];
      }
    }

    return id != null && _videoId.hasMatch(id) ? id : null;
  }
}
