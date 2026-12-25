import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pomocnik_wokalisty/services/youtube_audio_resolver.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() {
  final clients = YoutubeAudioResolver.clients;

  /// The stream of each client has the client's index in its path.
  YoutubeAudio audioOf(YoutubeApiClient client) => YoutubeAudio(
    url: Uri.parse('https://media.example.com/${clients.indexOf(client)}'),
    totalBytes: 5000,
  );

  YoutubeAudioResolver resolver(
    YoutubeAudioLoader loader, {
    int Function(http.Request request)? status,
  }) => YoutubeAudioResolver(
    loader: loader,
    httpClient: () => MockClient(
      (request) async => http.Response('', status?.call(request) ?? 206),
    ),
    clientTimeout: const Duration(milliseconds: 50),
  );

  test('uses visionOS first', () async {
    final asked = <YoutubeApiClient>[];
    final audio = await resolver((_, client) async {
      asked.add(client);
      return audioOf(client);
    }).resolve('id');

    expect(asked, [YoutubeAudioResolver.visionOs]);
    expect(audio.url.path, '/0');
  });

  test('skips a stream that is served only at its beginning', () async {
    final ranges = <String?>[];
    final audio = await resolver(
      (_, client) async => audioOf(client),
      status: (request) {
        ranges.add(request.headers['Range']);
        return request.url.path == '/0' ? 403 : 206;
      },
    ).resolve('id');

    expect(audio.url.path, '/1');
    expect(ranges, everyElement('bytes=3999-4999'));
  });

  test('skips clients that fail or do not answer', () async {
    final audio = await resolver((_, client) {
      return switch (clients.indexOf(client)) {
        0 => throw VideoUnavailableException('unavailable'),
        1 => Completer<YoutubeAudio>().future,
        _ => Future.value(audioOf(client)),
      };
    }).resolve('id');

    expect(audio.url.path, '/2');
  });

  test('throws the first error when no client works', () async {
    var asked = 0;
    await expectLater(
      resolver((_, _) async => throw StateError('${asked++}')).resolve('id'),
      throwsA(isA<StateError>().having((e) => e.message, 'message', '0')),
    );
    expect(asked, clients.length);
  });

  test('does not try other clients without a connection', () async {
    var asked = 0;
    await expectLater(
      resolver((_, _) async {
        asked++;
        throw const SocketException('offline');
      }).resolve('id'),
      throwsA(isA<SocketException>()),
    );
    expect(asked, 1);
  });
}
