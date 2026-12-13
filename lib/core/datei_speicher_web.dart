// Web-Implementierung des plattformuebergreifenden Textspeichers.
//
// Nutzt ausschliesslich `dart:js_interop` und `dart:js_interop_unsafe`
// (kein `package:flutter`, kein `dart:html`) fuer `window.localStorage` bzw.
// `window.sessionStorage` (bei `sessionOnly: true`) mit statischer
// In-Memory-Rueckfall-Map, falls der Browser-Speicher wirft.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

final Map<String, String> _localFallback = <String, String>{};
final Map<String, String> _sessionFallback = <String, String>{};

Map<String, String> _fallback(bool sessionOnly) =>
    sessionOnly ? _sessionFallback : _localFallback;

JSObject? _storage(bool sessionOnly) {
  try {
    final win = globalContext['window'];
    if (win.isUndefinedOrNull) return null;
    final prop = sessionOnly ? 'sessionStorage' : 'localStorage';
    final storage = (win as JSObject)[prop];
    if (storage.isUndefinedOrNull) return null;
    return storage as JSObject;
  } catch (_) {
    return null;
  }
}

/// Liest Text unter [schluessel] aus dem Browser-Storage oder Fallback.
Future<String?> liesText(String schluessel, {bool sessionOnly = false}) async {
  final fb = _fallback(sessionOnly);
  final fbWert = fb[schluessel];
  if (fbWert != null) {
    final sauber = fbWert.trim();
    return sauber.isEmpty ? null : sauber;
  }
  try {
    final storage = _storage(sessionOnly);
    if (storage != null) {
      final raw = storage.callMethod<JSAny?>('getItem'.toJS, schluessel.toJS);
      if (raw.isUndefinedOrNull) return null;
      final sauber = (raw as JSString).toDart.trim();
      return sauber.isEmpty ? null : sauber;
    }
  } catch (_) {}
  return null;
}

/// Schreibt [inhalt] unter [schluessel] in den Browser-Storage oder Fallback.
Future<void> schreibText(
  String schluessel,
  String inhalt, {
  bool sessionOnly = false,
}) async {
  final fb = _fallback(sessionOnly);
  try {
    final storage = _storage(sessionOnly);
    if (storage != null) {
      storage.callMethod<JSAny?>('setItem'.toJS, schluessel.toJS, inhalt.toJS);
      fb.remove(schluessel);
      return;
    }
  } catch (_) {}
  fb[schluessel] = inhalt;
}

/// Entfernt [schluessel] aus dem Browser-Storage und dem Fallback.
Future<void> loeschText(String schluessel, {bool sessionOnly = false}) async {
  _fallback(sessionOnly).remove(schluessel);
  try {
    _storage(sessionOnly)?.callMethod<JSAny?>(
      'removeItem'.toJS,
      schluessel.toJS,
    );
  } catch (_) {}
}
