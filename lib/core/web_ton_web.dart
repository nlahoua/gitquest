// Web-Audio-Synthesizer ueber `dart:js_interop` und `dart:js_interop_unsafe`.
//
// Erzeugt dezente UI-Klangimpulse direkt im Browser ohne externe Audio-Dateien
// und ohne `dart:html`. Falls der Browser Autoplay vor der ersten Geste blockiert
// oder kein `AudioContext` verfuegbar ist, wird der Fehler still abgefangen.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

JSObject? _audioCtx;

JSObject? _holeAudioContext() {
  if (_audioCtx != null) return _audioCtx;
  try {
    final ctorAny = globalContext['AudioContext'];
    final fallbackAny = ctorAny.isUndefinedOrNull
        ? globalContext['webkitAudioContext']
        : ctorAny;
    if (fallbackAny.isUndefinedOrNull) return null;
    final ctx = (fallbackAny as JSFunction).callAsConstructor<JSObject>();
    _audioCtx = ctx;
    return ctx;
  } catch (_) {
    return null;
  }
}

/// Spielt einen kurzen, weichen UI-Ton ueber den Browser-`AudioContext`.
///
/// Liefert `true`, sobald der Klangimpuls an den Web-Audio-Graph uebergeben
/// wurde, sonst `false` (dann greift der `SystemSound.play`-Fallback).
bool spieleWebTon({required bool hinweis}) {
  try {
    final ctx = _holeAudioContext();
    if (ctx == null) return false;
    final state = ctx['state'];
    if (!state.isUndefinedOrNull && (state as JSString).toDart == 'suspended') {
      ctx.callMethod<JSAny?>('resume'.toJS);
    }
    final jetzt = (ctx['currentTime'] as JSNumber).toDartDouble;
    final dauer = hinweis ? 0.11 : 0.035;
    final startGain = hinweis ? 0.04 : 0.022;

    final osc = ctx.callMethod<JSObject>('createOscillator'.toJS);
    final gain = ctx.callMethod<JSObject>('createGain'.toJS);
    final dest = ctx['destination'] as JSObject;

    osc['type'] = 'sine'.toJS;
    final freq = osc['frequency'] as JSObject;
    if (hinweis) {
      freq.callMethod<JSAny?>('setValueAtTime'.toJS, 523.25.toJS, jetzt.toJS);
      freq.callMethod<JSAny?>(
        'exponentialRampToValueAtTime'.toJS,
        659.25.toJS,
        (jetzt + dauer).toJS,
      );
    } else {
      freq.callMethod<JSAny?>('setValueAtTime'.toJS, 440.0.toJS, jetzt.toJS);
    }

    final gainParam = gain['gain'] as JSObject;
    gainParam.callMethod<JSAny?>(
      'setValueAtTime'.toJS,
      startGain.toJS,
      jetzt.toJS,
    );
    gainParam.callMethod<JSAny?>(
      'exponentialRampToValueAtTime'.toJS,
      0.0001.toJS,
      (jetzt + dauer).toJS,
    );

    osc.callMethod<JSAny?>('connect'.toJS, gain);
    gain.callMethod<JSAny?>('connect'.toJS, dest);
    osc.callMethod<JSAny?>('start'.toJS, jetzt.toJS);
    osc.callMethod<JSAny?>('stop'.toJS, (jetzt + dauer + 0.01).toJS);
    return true;
  } catch (_) {
    return false;
  }
}
