import 'dart:convert';

import 'package:encoder/encoder.dart';
import 'package:equatable/equatable.dart';

/// A message the presenter sends to the connected screens over the LAN.
///
/// Wire format: one line per message - the JSON below, encoded with
/// `Encoder.encodeString`:
///
/// ```json
/// {"v": 1, "type": "text", "title": "...", "text": "..."}
/// ```
///
/// Compatibility rules:
/// * Messages without `v` / `type` come from presenters released before the
///   protocol was versioned and are read as version 1, type `text`.
/// * New fields may be added without changing [protocolVersion] - readers
///   ignore fields they do not know.
/// * Messages of a [type] a reader does not know are skipped, so new kinds
///   of messages can be added without breaking older screens.
/// * Bump [protocolVersion] only for changes an older reader would
///   misinterpret.
class SendToClientModel extends Equatable {
  const SendToClientModel({
    required this.text,
    required this.title,
    this.version = protocolVersion,
  });

  /// Version written by this app.
  static const int protocolVersion = 1;

  /// The only message type so far - the current song text.
  static const String textType = 'text';

  final String text;
  final String title;

  /// Protocol version the message was written with.
  final int version;

  /// Reads a message from its JSON form. Returns `null` for message types
  /// this app does not know.
  static SendToClientModel? fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? textType;
    if (type != textType) return null;

    return SendToClientModel(
      text: json['text'] as String? ?? '',
      title: json['title'] as String? ?? '',
      version: json['v'] as int? ?? 1,
    );
  }

  /// Decodes one received line. Returns `null` when the line is malformed or
  /// holds a message type this app does not know.
  static SendToClientModel? tryDecode(String line) {
    try {
      final json = jsonDecode(Encoder.decodeString(line));
      return json is Map<String, dynamic> ? fromJson(json) : null;
    } catch (_) {
      // Bad percent/base64/UTF-8/JSON encoding or a field of a wrong type -
      // a broken message must never break the screen.
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
    'v': version,
    'type': textType,
    'title': title,
    'text': text,
  };

  /// The JSON form, ready for `Server.send` (which encodes it for the wire).
  String toMessage() => jsonEncode(toJson());

  @override
  List<Object?> get props => [text, title, version];
}
