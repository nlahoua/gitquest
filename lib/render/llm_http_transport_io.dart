// IO-Implementierung des HTTP-Transports auf Basis von dart:io (HttpClient).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/llm_transport.dart';

/// Sendet JSON per `dart:io` [HttpClient] mit 256-KB-Limit, Gesamt-Timeout
/// und Token-Maskierung (SIC-01).
Future<LlmAntwort> postJson({
  required Uri uri,
  required String token,
  required String body,
  required Duration timeout,
  required int maxAntwortBytes,
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    return await _sendeUndLese(
      client: client,
      uri: uri,
      token: token,
      body: body,
      maxAntwortBytes: maxAntwortBytes,
    ).timeout(timeout);
  } catch (e) {
    final bereinigt = _bereinigeFehler(e, token);
    if (e is TimeoutException) {
      throw TimeoutException(
          'Zeitlimit von ${timeout.inSeconds}s überschritten ($bereinigt)');
    }
    throw HttpException(bereinigt, uri: uri);
  } finally {
    client.close(force: true);
  }
}

Future<LlmAntwort> _sendeUndLese({
  required HttpClient client,
  required Uri uri,
  required String token,
  required String body,
  required int maxAntwortBytes,
}) async {
  final req = await client.postUrl(uri);
  req.headers.contentType = ContentType.json;
  // Das Token geht NUR in diesen Header — nirgends sonst hin.
  req.headers.set('Authorization', 'Bearer $token');
  req.write(body);

  final resp = await req.close();

  // SIC-01: Antwort lesen mit 256 KB Begrenzung
  final bytes = <int>[];
  await for (final chunk in resp) {
    bytes.addAll(chunk);
    if (bytes.length > maxAntwortBytes) {
      throw HttpException(
        'Antwort überschreitet das Limit von ${maxAntwortBytes ~/ 1024} KB.',
        uri: uri,
      );
    }
  }

  final antwortBody = utf8.decode(bytes);
  return LlmAntwort(statusCode: resp.statusCode, body: antwortBody);
}

/// SIC-01: Maskiert Tokens und Autorisierungs-Header in Fehlermeldungen.
String _bereinigeFehler(Object e, String token) {
  var text = e.toString();
  if (token.isNotEmpty) {
    text = text.replaceAll(token, '[REDACTED]');
  }
  text = text.replaceAll(
    RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
    'Bearer [REDACTED]',
  );
  return text;
}
