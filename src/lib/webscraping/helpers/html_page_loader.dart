import 'dart:async';
import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

/// Thrown when a page cannot be loaded: no connection, an HTTP error or no
/// answer within the time limit.
class PageLoadException implements Exception {
  const PageLoadException(this.url, this.cause);

  final String url;
  final Object cause;

  @override
  String toString() => 'PageLoadException($url): $cause';
}

/// Downloads and parses HTML pages.
class HtmlPageLoader {
  HtmlPageLoader({
    http.Client Function()? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _httpClient = httpClient ?? http.Client.new;

  final http.Client Function() _httpClient;

  /// Limit for the whole request - a hanging connection must not keep the
  /// search spinner going forever.
  final Duration timeout;

  /// Throws [PageLoadException] when the page cannot be loaded.
  Future<Document> load(String url) async {
    final client = _httpClient();
    try {
      final response = await client.get(Uri.parse(url)).timeout(timeout);
      if (response.statusCode != 200) {
        throw PageLoadException(url, 'HTTP ${response.statusCode}');
      }
      // The scraped sites are UTF-8; without a charset in the header http
      // would decode the page as Latin-1 and break Polish letters.
      return html_parser.parse(
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
    } on PageLoadException {
      rethrow;
    } catch (e) {
      throw PageLoadException(url, e);
    } finally {
      client.close();
    }
  }
}
