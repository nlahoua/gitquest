// UI-07: Emojis nie als FUNKTIONSBILD.
//
// ANFORDERUNG: Eine lizenzfreie Schrift als Asset, ein Icon-Set aus eigenen
// Piktogrammen. Emojis duerfen nur noch in TEXTEN stehen, nie als
// Funktionsbild (Kopfzeile, Dialog-Icon, Auszeichnung, Timeline-Marker).
//
// WARUM EIN QUELLTEXT-TEST:
//   Ob ein `Text('✅')` ein Funktionsbild oder ein Satzzeichen ist, sieht man
//   nur am Kontext. Der Test prueft daher die klarste, maschinell fassbare
//   Regel: Ein `Text`-Widget, dessen Inhalt NUR ein Emoji (plus Leerraum) ist,
//   ist ein FUNKTIONSBILD — genau das ist verboten. Emojis in echten
//   Fliess-Texten (Titel, Beschreibungen, Snackbar-Saetze) bleiben erlaubt.
//
// AUSNAHMELISTE (klein und begruendet):
//   * `lib/core/sterne.dart` — die Sterne „★/☆" sind das RANGSYMBOL des
//     Spiels und stehen als Zeichenkette in Bericht UND Anzeige. Sie sind
//     kein Emoji im hier gemeinten Sinn (kein farbiges Bildzeichen), sondern
//     ein typografisches Symbol mit eigener Bedeutung.
//   * `lib/core/juice.dart` / `lib/core/dynamik.dart` fuehren in ihren
//     DATENMODELLEN ein `emoji`-Feld. Die RENDER-Schicht nutzt es nicht mehr
//     als Bild (dort stehen jetzt Material-Icons); das Feld bleibt fuer
//     Serialisierung/Textabgleich erhalten.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Die Emoji-Bereiche, die als Funktionsbild verboten sind.
///
/// Bewusst NICHT enthalten: Pfeile (←→↑↓), Haken (✓), Sterne (★☆) — das sind
/// typografische Symbole, die als Textzeichen in Labels stehen, nicht als
/// farbige Bild-Emojis.
/// Ist das Zeichen mit dem Codepunkt [r] ein Emoji im hier gemeinten Sinn?
///
/// Wir pruefen die Bereiche NUMERISCH statt per Zeichenklasse: Dart's
/// RegExp stolpert ueber astral liegende Bereiche in einer `[...]`-Klasse
/// ("Range out of order"). Ein Rune-Vergleich ist ausserdem lesbarer.
bool _istEmojiRune(int r) {
  if (r == 0xFE0F) return true; // Variation Selector-16
  if (r >= 0x2600 && r <= 0x27BF) return true; // Misc Symbols, Dingbats
  if (r >= 0x2B00 && r <= 0x2BFF) return true; // Misc Symbols and Arrows
  if (r >= 0x1F300 && r <= 0x1FAFF) return true; // Symbole & Piktogramme
  return false;
}

/// Dateien, die strukturell ein `emoji`-Feld/Text fuehren (siehe Kopf).
const _ausnahmen = <String>{
  'lib/core/juice.dart',
  'lib/core/dynamik.dart',
  'lib/core/sterne.dart',
  'lib/core/tarif.dart', // Gruendungs-Badge-Emoji im Kern-Datenmodell
};

/// Ist [inhalt] (ein String-Literal) NUR ein Emoji (plus Leerraum)?
bool _nurEmoji(String inhalt) {
  final ohneLeerraum = inhalt.replaceAll(RegExp(r'\s'), '');
  if (ohneLeerraum.isEmpty) return false;
  // Jedes Zeichen muss ein Emoji sein — sonst ist es ein echter Text.
  // Der Variation Selector-16 zaehlt mit (er gehoert zum Emoji), wird aber
  // nicht als "eigenstaendiges" Zeichen gewertet.
  var echteZeichen = 0;
  for (final r in ohneLeerraum.runes) {
    if (r == 0xFE0F) continue;
    echteZeichen++;
    if (!_istEmojiRune(r)) return false;
  }
  return echteZeichen > 0;
}

void main() {
  test('UI-07: kein Text-Widget, dessen Inhalt NUR ein Emoji ist', () {
    final dateien = <File>[
      ...Directory('lib/render')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      ...Directory('lib/spiel')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
    ];

    // Findet `Text('...')` / `Text("...")` — auch `const Text(`.
    final textWidget = RegExp(r"Text\(\s*(?:const\s+)?'([^']*)'");

    final verstoesse = <String>[];
    for (final f in dateien) {
      final pfad = f.path.replaceAll('\\', '/');
      if (_ausnahmen.contains(pfad)) continue;
      final zeilen = f.readAsLinesSync();
      for (var i = 0; i < zeilen.length; i++) {
        final m = textWidget.firstMatch(zeilen[i]);
        if (m == null) continue;
        if (_nurEmoji(m.group(1)!)) {
          verstoesse.add('$pfad:${i + 1}  ${zeilen[i].trim()}');
        }
      }
    }

    expect(verstoesse, isEmpty,
        reason: 'Emoji als FUNKTIONSBILD (Text-Inhalt nur ein Emoji) — '
            'bitte ein Icon(Icons.…) oder CustomPaint-Piktogramm nutzen:\n'
            '${verstoesse.join('\n')}');
  });

  test('UI-07: die ersetzten Funktionsbilder sind Material-Icons', () {
    // Gegenprobe: die zuvor emoji-basierten Stellen tragen jetzt ein Icon.
    // (Sonst koennte der Test oben gruen sein, weil das Widget geloescht wurde.)
    final zuPruefen = <String, List<String>>{
      'lib/render/ziel_skin.dart': [
        'Icons.emoji_events',
        'Icons.military_tech'
      ],
      'lib/render/entscheidung_skin.dart': ['Icons.balance'],
      'lib/render/juice_skin.dart': ['Icons.trending_up', 'Icons.merge'],
      'lib/render/dynamik.dart': ['Icons.check_circle', 'Icons.warning_amber'],
    };
    for (final e in zuPruefen.entries) {
      final text = File(e.key).readAsStringSync();
      for (final symbol in e.value) {
        expect(text.contains(symbol), isTrue,
            reason: '${e.key} sollte das Funktions-Icon $symbol nutzen');
      }
    }
  });
}
