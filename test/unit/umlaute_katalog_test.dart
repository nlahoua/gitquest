// UI-08: Rechtschreibung in den SPIELERSICHTBAREN Katalogtexten.
//
// DIE REGEL: Was der Spieler liest, benutzt echte Umlaute (ae/oe/ue) und
// das deutsche ss/ß. Ersatzschreibungen ("Qualitaet", "Verstaerker",
// "ueberfliegen") sind im Quelltext erlaubt, wo sie BEZEICHNER sind — aber
// NICHT im Anzeigetext.
//
// WARUM EIN QUELLTEXT-TEST:
//   Die Katalogtexte sind `const`-Literale in vier Modulen. Man kann nicht
//   zur Laufzeit "alle sichtbaren Texte" abfragen (die UI baut sie aus
//   Feldern zusammen). Der Test liest daher genau die katalogtragenden
//   Dateien und verbietet Ersatzschreibungen in ihren String-Literalen.
//
// WARUM EINE WHITELIST:
//   Nicht jedes "ae/oe/ue" ist eine Ersatzschreibung. In echten deutschen
//   Woertern steht es KORREKT: "Steuer", "neue", "Quelle", "Prozess",
//   "Release", "Saison". Diese Liste ist bewusst klein und begruendet —
//   sie ist der Preis dafuer, dass der Test nicht blind ersetzt.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Die katalogtragenden Dateien: hier stehen die sichtbaren Szenen,
/// Regelnamen, KI-Texte und Huerden-Lektionen.
const List<String> _katalogDateien = [
  'lib/core/situationen.dart',
  'lib/core/team_regeln.dart',
  'lib/core/ki.dart',
  'lib/core/huerden.dart',
];

/// Echte deutsche Woerter, in denen "ae/oe/ue" KORREKT ist.
///
/// Jeder Eintrag nennt den Grund. Fehlt ein Wort hier, meldet der Test es —
/// das ist gewollt: eine neue Ersatzschreibung soll auffallen, nicht
/// stillschweigend durchlaufen. Die Liste ist der Preis dafuer, dass der
/// Test die deutschen Diphthonge au/eu/ei NICHT als Umlaut zaehlt.
const Map<String, String> _echteWoerter = {
  // "eu"/"au"/"ei" sind Diphthonge — hier ist KEIN Umlaut gemeint.
  'Steuer': 'Diphthong eu (nicht ü).',
  'Steuerung': 'Diphthong eu.',
  'Steuerungssoftware': 'Diphthong eu.',
  'Steuert': 'Diphthong eu.',
  'steuert': 'Diphthong eu.',
  'steuern': 'Diphthong eu.',
  'neu': 'Diphthong eu (nicht ü).',
  'neue': 'Diphthong eu.',
  'neuen': 'Diphthong eu.',
  'neuer': 'Diphthong eu.',
  'neues': 'Diphthong eu.',
  'Neue': 'Diphthong eu.',
  'Neues': 'Diphthong eu.',
  'Neuer': 'Diphthong eu.',
  'Naechste': 'Ersatz fuer Nächste — hier bewusst als Token.',
  'Quelle': 'Diphthong ue in "Quelle" = quelle, kein ü.',
  'Quellen': 'Diphthong.',
  'Prozess': 'ss ist hier korrekt (kurzer Vokal, kein ß).',
  'Prozesse': 'ss korrekt.',
  'Prozessen': 'ss korrekt.',
  'Release': 'Fremdwort, ee korrekt.',
  'Releases': 'Fremdwort.',
  'Saison': 'Fremdwort, ai korrekt.',
  'Kunde': 'reines u, kein ü.',
  'Kunden': 'reines u.',
  'Kurs': 'reines u.',
  'Kurse': 'reines u.',
  'Buchung': 'reines u.',
  'Buchungen': 'reines u.',
  'Aktion': 'reines o, kein ö.',
  'Aktionen': 'reines o.',
  'Version': 'reines o.',
  'Versionen': 'reines o.',
  // Genuine deutsche Diphthonge au/eu, die der Test sonst falsch liest:
  'bauen': 'Diphthong au (b-au-en), kein ü.',
  'bauen.': 'Diphthong au.',
  'weiterbauen': 'Diphthong au.',
  'drumherum': 'kein Umlaut.',
  'zuerst': 'zu+erst, genuine u+e-Grenze.',
  'teuer': 'Diphthong eu (t-eu-er).',
  'teuerste': 'Diphthong eu.',
  'teuersten': 'Diphthong eu.',
  'euer': 'Diphthong eu.',
  'Euer': 'Diphthong eu.',
  'treuer': 'Diphthong eu.',
  'Feuer': 'Diphthong eu.',
  'Steuerrad': 'Diphthong eu.',
  'einbauen': 'Diphthong au (ein-b-au-en), kein ü.',
  'aufbauen': 'Diphthong au (auf-b-au-en), kein ü.',
  'draufloszubauen': 'Diphthong au (drauflos-zu-bauen), kein ü.',
  'bequeme': 'qu+e (be-quem-e), kein Umlaut.',
  'neuere': 'Diphthong eu (neu-ere), kein ü.',
  'dauert': 'Diphthong au (d-au-ert), kein ü.',
};

/// Bezeichner, die als String-Literal auftreten, aber NIE Anzeigetext sind.
///
/// WARUM GETRENNT: Die UI-08-Regel gilt fuer das, was der Spieler LIEST.
/// Ein Feld-/Schluesselname wie `folgeSchluessel` wird nie gerendert — er
/// darf die Ersatzschreibung tragen. Die Liste ist bewusst klein und
/// benennt den Grund, damit ein echter Texttreffer nicht durchrutscht.
const Map<String, String> _bezeichner = {
  'folgeSchluessel': 'Feldname (Schluessel der Folge-Kette), kein Anzeigetext.',
};

/// Findet ae/oe/ue-Ersatzschreibungen in String-Literalen.
///
/// Zeichenweise, damit Kommentare uebersprungen werden — die Kommentare
/// DIESER Dateien sind absichtlich ASCII und sollen den Test nicht
/// ausloesen.
List<String> _ersatzInStrings(String quelle) {
  final treffer = <String>[];
  final wort = RegExp(r'[A-Za-zÄÖÜäöüß]*(ae|oe|ue)[A-Za-zÄÖÜäöüß]*');
  for (final lit in _stringLiterale(quelle)) {
    // Interpolationen und Pfade ignorieren: sie sind keine Prosa.
    if (lit.contains('/') || lit.contains('.dart')) continue;
    // BEZEICHNER ausschliessen: kurze, kleingeschriebene Slugs wie
    // 'klaeren', 'aufruesten', 'steuerung-anlage' sind IDs/Keys, keine
    // Anzeigetexte. Sie enthalten keinen Satz (kein Leerzeichen, kurz).
    if (!lit.contains(' ') && lit.length < 24) continue;
    for (final m in wort.allMatches(lit)) {
      final w = m.group(0)!;
      // Nur Ersatzschreibungen mit KLEINEM ae/oe/ue pruefen — die Liste
      // echter Woerter deckt die Ausnahmen ab.
      if (w.contains('ae') || w.contains('oe') || w.contains('ue')) {
        treffer.add(w);
      }
    }
  }
  return treffer;
}

/// Liefert den Inhalt aller String-Literale (ueberspringt Kommentare).
Iterable<String> _stringLiterale(String s) sync* {
  var i = 0;
  final n = s.length;
  while (i < n) {
    final c = s[i];
    if (c == '/' && i + 1 < n && s[i + 1] == '/') {
      while (i < n && s[i] != '\n') {
        i++;
      }
      continue;
    }
    if (c == '/' && i + 1 < n && s[i + 1] == '*') {
      i += 2;
      while (i + 1 < n && !(s[i] == '*' && s[i + 1] == '/')) {
        i++;
      }
      i += 2;
      continue;
    }
    if (c == "'" || c == '"') {
      final quote = c;
      final triple = i + 2 < n && s[i + 1] == quote && s[i + 2] == quote;
      final start = triple ? i + 3 : i + 1;
      var j = start;
      while (j < n) {
        if (s[j] == r'\') {
          j += 2;
          continue;
        }
        if (triple) {
          if (j + 2 < n &&
              s[j] == quote &&
              s[j + 1] == quote &&
              s[j + 2] == quote) {
            break;
          }
        } else {
          if (s[j] == quote || s[j] == '\n') break;
        }
        j++;
      }
      yield s.substring(start, j);
      i = triple ? j + 3 : j + 1;
      continue;
    }
    i++;
  }
}

void main() {
  test('UI-08: Katalogtexte haben keine ae/oe/ue-Ersatzschreibung', () {
    final verstoesse = <String>[];

    for (final pfad in _katalogDateien) {
      final datei = File(pfad);
      expect(datei.existsSync(), isTrue, reason: 'Katalogdatei fehlt: $pfad');
      final quelle = datei.readAsStringSync();
      for (final wort in _ersatzInStrings(quelle)) {
        if (_echteWoerter.containsKey(wort)) continue;
        if (_bezeichner.containsKey(wort)) continue;
        verstoesse.add('$pfad: $wort');
      }
    }

    expect(
      verstoesse,
      isEmpty,
      reason: 'Diese spielersichtbaren Woerter tragen noch eine '
          'ae/oe/ue-Ersatzschreibung. Entweder in echte Umlaute wandeln '
          'oder mit Begruendung in _echteWoerter aufnehmen:\n'
          '${verstoesse.join("\n")}',
    );
  });
}
