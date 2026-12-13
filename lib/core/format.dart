// ARC-02 / TXT-03 / TXT-04: Einheitlicher Formatierer fuer Geld, Zahlen, Prozent und Einheiten.
// Gehoert in lib/core/, damit der Kern unabhaengig von lib/ui/ formatieren kann.
//
// Garantiert konsistente Darstellung gemaess Review 9:
// - Echtes Minuszeichen '−' (U+2212)
// - Tausenderpunkt bei allen Zahlen ab 1.000
// - Einheitliches Waehrungszeichen '€' (kein 'EUR')
// - Saubere Pluralformen ohne '(en)'

/// Formatiert eine ganze Zahl mit deutschem Tausendertrennzeichen (Punkt)
/// und echtem typografischem Minuszeichen '−' (U+2212).
String formatZahl(num wert) {
  final ganz = wert.round();
  final negativ = ganz < 0;
  final positivStr = ganz.abs().toString();
  final puffer = StringBuffer();
  for (var i = 0; i < positivStr.length; i++) {
    if (i > 0 && (positivStr.length - i) % 3 == 0) {
      puffer.write('.');
    }
    puffer.write(positivStr[i]);
  }
  final formatiert = puffer.toString();
  return negativ ? '−$formatiert' : formatiert;
}

/// Formatiert einen Geldbetrag mit Tausenderpunkt, echtem Minus und '€'.
///
/// Beispiele:
/// - `formatGeld(10000)` -> `'10.000 €'`
/// - `formatGeld(-1155)` -> `'−1.155 €'`
/// - `formatGeld(1500, mitVorzeichen: true)` -> `'+1.500 €'`
/// - `formatGeld(0)` -> `'0 €'`
String formatGeld(num betrag, {bool mitVorzeichen = false}) {
  final ganz = betrag.round();
  if (ganz == 0) return '0 €';
  final zahl = formatZahl(ganz.abs());
  if (ganz < 0) {
    return '−$zahl €';
  } else if (mitVorzeichen && ganz > 0) {
    return '+$zahl €';
  } else {
    return '$zahl €';
  }
}

/// Formatiert einen Prozentwert (z. B. 16 -> '16 %').
String formatProzent(num prozent, {int dezimalstellen = 0}) {
  if (dezimalstellen == 0) {
    return '${formatZahl(prozent.round())} %';
  }
  final gerundet = prozent.toStringAsFixed(dezimalstellen);
  final teile = gerundet.split('.');
  final ganz = formatZahl(int.parse(teile[0]));
  return '$ganz,${teile[1]} %';
}

/// Formatiert Tage sauber mit Pluralform.
///
/// Beispiele:
/// - `formatTage(1)` -> `'1 Tag'`
/// - `formatTage(2)` -> `'2 Tage'`
/// - `formatTage(1, mitVorzeichen: true)` -> `'+1 Tag'`
/// - `formatTage(-3)` -> `'−3 Tage'`
String formatTage(int tage, {bool mitVorzeichen = false}) {
  final ganz = tage;
  final abs = ganz.abs();
  final wort = abs == 1 ? 'Tag' : 'Tage';
  if (ganz < 0) {
    return '−$abs $wort';
  } else if (mitVorzeichen && ganz > 0) {
    return '+$abs $wort';
  } else {
    return '$abs $wort';
  }
}

/// TXT-03: Hilfsfunktion fuer grammatikalisch saubere Pluralformen statt '(en)'.
///
/// Beispiele:
/// - `plural(1, 'Tag', 'Tage')` -> `'1 Tag'`
/// - `plural(3, 'Änderung', 'Änderungen')` -> `'3 Änderungen'`
String plural(int anzahl, String singular, String plural) {
  return anzahl == 1 ? '$anzahl $singular' : '$anzahl $plural';
}
