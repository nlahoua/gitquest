// Web-Implementierung des HTTP-Transports via `window.fetch` (dart:js_interop).

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import '../core/llm_transport.dart';

class _WebHttpException implements Exception {
  final String message;
  const _WebHttpException(this.message);

  @override
  String toString() => 'HttpException: $message';
}

/// Sendet JSON per `window.fetch` mit 256-KB-Limit, Gesamt-Timeout
/// und Token-Maskierung (SIC-01).
Future<LlmAntwort> postJson({
  required Uri uri,
  required String token,
  required String body,
  required Duration timeout,
  required int maxAntwortBytes,
}) async {
  final abortCtor = globalContext['AbortController'] as JSFunction;
  final controller = abortCtor.callAsConstructor<JSObject>();
  var zeitAbgelaufen = false;
  final timer = Timer(timeout, () {
    zeitAbgelaufen = true;
    try {
      controller.callMethod<JSAny?>('abort'.toJS);
    } catch (_) {}
  });

  try {
    return await _sendeUndLese(
      uri: uri,
      token: token,
      body: body,
      controller: controller,
      maxAntwortBytes: maxAntwortBytes,
    ).timeout(timeout);
  } catch (e) {
    final bereinigt = _bereinigeFehler(e, token);
    if (zeitAbgelaufen || e is TimeoutException) {
      throw TimeoutException(
          'Zeitlimit von ${timeout.inSeconds}s überschritten ($bereinigt)');
    }
    throw _WebHttpException(bereinigt);
  } finally {
    timer.cancel();
  }
}

Future<LlmAntwort> _sendeUndLese({
  required Uri uri,
  required String token,
  required String body,
  required JSObject controller,
  required int maxAntwortBytes,
}) async {
  final init = <String, Object?>{
    'method': 'POST',
    'headers': <String, Object?>{
      'Content-Type': 'application/json',
      // Das Token geht NUR in diesen Header — nirgends sonst hin.
      'Authorization': 'Bearer $token',
    },
    'body': body,
  }.jsify() as JSObject;

  final signal = controller['signal'];
  if (!signal.isUndefinedOrNull) {
    init['signal'] = signal;
  }

  final winAny = globalContext['window'];
  final target =
      winAny.isUndefinedOrNull ? globalContext : (winAny as JSObject);
  final resp = await target
      .callMethod<JSPromise<JSObject>>('fetch'.toJS, uri.toString().toJS, init)
      .toDart;

  final status = (resp['status'] as JSNumber).toDartInt;
  final respBody = resp['body'];

  if (respBody.isUndefinedOrNull) {
    final buf = await resp
        .callMethod<JSPromise<JSArrayBuffer>>('arrayBuffer'.toJS)
        .toDart;
    final byteBuf = buf.toDart;
    if (byteBuf.lengthInBytes > maxAntwortBytes) {
      throw _WebHttpException(
        'Antwort überschreitet das Limit von ${maxAntwortBytes ~/ 1024} KB.',
      );
    }
    return LlmAntwort(
      statusCode: status,
      body: utf8.decode(byteBuf.asUint8List()),
    );
  }

  final reader = (respBody as JSObject).callMethod<JSObject>('getReader'.toJS);
  final bytes = <int>[];
  try {
    while (true) {
      final chunk =
          await reader.callMethod<JSPromise<JSObject>>('read'.toJS).toDart;
      final doneVal = chunk['done'];
      final done = !doneVal.isUndefinedOrNull && (doneVal as JSBoolean).toDart;
      if (done) break;

      final dataVal = chunk['value'];
      if (!dataVal.isUndefinedOrNull) {
        final dartBytes = (dataVal as JSUint8Array).toDart;
        if (bytes.length + dartBytes.length > maxAntwortBytes) {
          try {
            await reader.callMethod<JSPromise<JSAny?>>('cancel'.toJS).toDart;
          } catch (_) {}
          try {
            controller.callMethod<JSAny?>('abort'.toJS);
          } catch (_) {}
          throw _WebHttpException(
            'Antwort überschreitet das Limit von ${maxAntwortBytes ~/ 1024} KB.',
          );
        }
        bytes.addAll(dartBytes);
      }
    }
  } catch (e) {
    try {
      await reader.callMethod<JSPromise<JSAny?>>('cancel'.toJS).toDart;
    } catch (_) {}
    rethrow;
  }

  return LlmAntwort(
    statusCode: status,
    body: utf8.decode(bytes),
  );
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
