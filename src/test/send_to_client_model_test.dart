import 'dart:convert';

import 'package:encoder/encoder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/modules/presentation/models/send_to_client_model.dart';

/// Encodes [json] the way `Server.send` puts a message on the wire.
String wire(Map<String, dynamic> json) =>
    Encoder.encodeString(jsonEncode(json));

void main() {
  group('SendToClientModel', () {
    test('survives the round trip over the wire', () {
      const model = SendToClientModel(text: 'Za siódmą górą', title: 'Tytuł');

      final decoded = SendToClientModel.tryDecode(
        Encoder.encodeString(model.toMessage()),
      );

      expect(decoded, model);
    });

    test('writes the protocol version and the message type', () {
      final json = const SendToClientModel(text: 't', title: 'x').toJson();

      expect(json['v'], SendToClientModel.protocolVersion);
      expect(json['type'], SendToClientModel.textType);
    });

    test('reads messages from presenters released before versioning', () {
      final decoded = SendToClientModel.tryDecode(
        wire({'text': 'old text', 'title': 'old title'}),
      );

      expect(decoded?.text, 'old text');
      expect(decoded?.title, 'old title');
      expect(decoded?.version, 1);
    });

    test('ignores fields added by newer versions', () {
      final decoded = SendToClientModel.tryDecode(
        wire({
          'v': 2,
          'type': 'text',
          'text': 't',
          'title': 'x',
          'fontSize': 40,
        }),
      );

      expect(decoded?.text, 't');
    });

    test('skips message types it does not know', () {
      expect(
        SendToClientModel.tryDecode(wire({'v': 2, 'type': 'scroll'})),
        isNull,
      );
    });

    test('returns null for malformed lines', () {
      expect(SendToClientModel.tryDecode('%%%'), isNull);
      expect(SendToClientModel.tryDecode('bm90IGpzb24='), isNull);
      expect(
        SendToClientModel.tryDecode(wire({'text': 42, 'title': 'x'})),
        isNull,
      );
    });
  });
}
