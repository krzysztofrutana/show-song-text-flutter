class AudioUrlHelper {
  static bool isYoutubeUrl(String url) {
    return url.contains('youtube.com/watch') ||
        url.contains('youtu.be/') ||
        url.contains('m.youtube.com');
  }
}
