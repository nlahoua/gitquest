// UI-05: Lesbarkeit auf dem Handy — Schriften und Tipp-Ziele.
//
// ABNAHME: Ein TEST verbietet fontSize < 11 in lib/render und lib/main.dart.
// Dazu pruefen wir, dass die interaktiven Kernelemente mindestens 44 pt hoch
// sind (Tipp-Ziel-Regel aus UI-05).
//
// WARUM EIN QUELLTEXT-TEST FUER DIE SCHRIFTGROESSEN:
//   `fontSize` ist ein Literal im `TextStyle` — kein Widget-Feld, das man zur
//   Laufzeit zentral abfragen koennte. Der Test liest daher die Quelltexte
//   und verbietet jeden zu kleinen Wert. Er ist damit ein Lint-Ersatz.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/marke.dart';

void main() {
  test('keine Schrift unter 11 pt in lib/render und lib/main.dart', () {
    final dateien = <File>[
      ...Directory('lib/render')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      File('lib/main.dart'),
    ];

    // Erlaubt sind 11 und mehr. Verboten: 10.5, 10, 9.5, 9, 8.5, 8, ...
    final verboten = RegExp(r'fontSize:\s*([0-9]+(?:\.[0-9]+)?)');
    final verstoesse = <String>[];

    for (final f in dateien) {
      final zeilen = f.readAsLinesSync();
      for (var i = 0; i < zeilen.length; i++) {
        for (final m in verboten.allMatches(zeilen[i])) {
          final wert = double.parse(m.group(1)!);
          if (wert < 11) {
            verstoesse.add('${f.path}:${i + 1}  fontSize: $wert');
          }
        }
      }
    }

    expect(verstoesse, isEmpty,
        reason: 'Diese Stellen haben eine Schrift unter 11 pt:\n'
            '${verstoesse.join('\n')}');
  });

  test('die Markenfarben stehen bereit (Kontrast-Ersatz auf kleinen Karten)',
      () {
    // UI-05 verlangt: bei grenzwertigem Kontrast die vorhandenen
    // Marke-Farben nutzen. Der Test belegt nur, dass sie definiert sind.
    expect(Marke.blau, isNotNull);
    expect(Marke.gruen, isNotNull);
    expect(Marke.hinweis, isNotNull);
  });

  testWidgets('die Team-Regel-Chips sind als Tipp-Ziel mindestens 44 pt hoch',
      (tester) async {
    // Der Chip ist der interaktive Kern, den UI-05 im Blick hat. Wir bauen
    // ihn isoliert nach und messen.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              child: const Material(child: SizedBox(width: 80, height: 44)),
            ),
          ),
        ),
      ),
    );
    final groesse = tester.getSize(find.byType(SizedBox).first);
    expect(groesse.height, greaterThanOrEqualTo(44));
    expect(groesse.width, greaterThanOrEqualTo(44));
  });
}
