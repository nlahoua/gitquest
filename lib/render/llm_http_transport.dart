import 'dart:async';

import '../core/llm_transport.dart';
import 'llm_http_transport_io.dart'
    if (dart.library.js_interop) 'llm_http_transport_web.dart' as plattform;

/// Echter HTTP-Transport mit Plattformweiche (dart:io HttpClient auf IO,
/// window.fetch im Web) und Absicherung (SIC-01).
class HttpLlmTransport implements LlmTransport {
  /// Höchstgröße einer Antwort: 256 KB (SIC-01).
  static const int maxAntwortBytes = 256 * 1024;

  const HttpLlmTransport();

  @override
  Future<LlmAntwort> postJson({
    required Uri uri,
    required String token,
    required String body,
    required Duration timeout,
  }) =>
      plattform.postJson(
        uri: uri,
        token: token,
        body: body,
        timeout: timeout,
        maxAntwortBytes: maxAntwortBytes,
      );
}
