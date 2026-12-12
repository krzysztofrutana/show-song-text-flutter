import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';

void main() {
  const id = 'dQw4w9WgXcQ';

  test('reads the video id from every kind of YouTube link', () {
    for (final url in [
      'https://www.youtube.com/watch?v=$id',
      'https://www.youtube.com/watch?feature=share&v=$id&t=10',
      'https://m.youtube.com/watch?v=$id',
      'https://music.youtube.com/watch?v=$id&si=abc',
      'https://youtu.be/$id',
      'https://youtu.be/$id?si=abcdef',
      'https://www.youtube.com/shorts/$id',
      'https://youtube.com/shorts/$id?si=abcdef',
      'https://www.youtube.com/live/$id?feature=share',
      'https://www.youtube.com/embed/$id',
      'https://www.youtube-nocookie.com/embed/$id',
      'youtube.com/watch?v=$id',
      '  youtu.be/$id  ',
    ]) {
      expect(AudioUrlHelper.youtubeVideoId(url), id, reason: url);
      expect(AudioUrlHelper.isYoutubeUrl(url), isTrue, reason: url);
    }
  });

  test('other links are not YouTube videos', () {
    for (final url in [
      '',
      'https://example.com/song.mp3',
      'https://www.youtube.com/',
      'https://www.youtube.com/@channel',
      'https://www.youtube.com/playlist?list=PL123',
      'https://www.youtube.com/watch?v=short',
      'https://notyoutube.com/watch?v=$id',
      'https://youtube.com.evil.example/watch?v=$id',
    ]) {
      expect(AudioUrlHelper.youtubeVideoId(url), isNull, reason: url);
    }
  });

  test('only YouTube and https links can be played', () {
    expect(AudioUrlHelper.isPlayableLink('youtu.be/dQw4w9WgXcQ'), isTrue);
    expect(AudioUrlHelper.isPlayableLink('https://example.com/a.mp3'), isTrue);
    expect(AudioUrlHelper.isPlayableLink('http://example.com/a.mp3'), isFalse);
    expect(AudioUrlHelper.isPlayableLink('example.com/a.mp3'), isFalse);
    expect(AudioUrlHelper.isPlayableLink('file:///sdcard/a.mp3'), isFalse);
  });
}
