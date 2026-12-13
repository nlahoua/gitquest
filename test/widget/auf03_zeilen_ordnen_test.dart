// AUF-03: Zeilen in die richtige Reihenfolge bringen.
//
// Abnahmekriterien:
// 1. Drei bis sechs gemischte Zeilen per Ziehen oder mit ↑↓-Knöpfen ordnen, dann „Prüfen“.
// 2. Ordnen per Knöpfen löst die Aufgabe (vollständig richtig).
// 3. Teilrückmeldung stimmt: Die Auflösung zeigt für jede Zeile an, ob sie schon richtig steht.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';

Widget _huelle(Widget sheet) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: SingleChildScrollView(child: sheet)),
    );

CodeRaetsel _beispielOrdnenRaetsel() {
  return CodeRaetsel.ordnen(
    id: 'AUF-03-TEST',
    sprache: RaetselSprache.python,
    stufe: 1,
    thema: 'Variablen',
    frage:
        'Bringe die Zeilen in die richtige Reihenfolge, damit c berechnet und ausgegeben wird.',
    ungeordneteZeilen: [
      'c = a + b', // Index 0 (soll an Pos 2)
      'a = 1', // Index 1 (soll an Pos 0)
      'print(c)', // Index 2 (soll an Pos 3)
      'b = 2', // Index 3 (soll an Pos 1)
    ],
    // Richtige Reihenfolge: [a = 1, b = 2, c = a + b, print(c)]
    richtigeReihenfolge: [1, 3, 0, 2],
    erklaerung:
        'a und b müssen definiert sein, bevor c berechnet und schließlich ausgegeben wird.',
  );
}

void main() {
  group('AUF-03: Zeilen in die richtige Reihenfolge bringen', () {
    testWidgets('Ordnen per Knöpfen löst die Aufgabe vollständig',
        (tester) async {
      final r = _beispielOrdnenRaetsel();
      RaetselAntwort? gegebeneAntwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: r,
        bonusBetrag: 0,
        prTitel: 'Story #1',
        onAntwort: (a) => gegebeneAntwort = a,
      )));
      await tester.pumpAndSettle();

      // Anfangszustand:
      // Pos 0: 'c = a + b'
      // Pos 1: 'a = 1'
      // Pos 2: 'print(c)'
      // Pos 3: 'b = 2'
      expect(find.text('c = a + b'), findsOneWidget);
      expect(find.text('a = 1'), findsOneWidget);
      expect(find.text('print(c)'), findsOneWidget);
      expect(find.text('b = 2'), findsOneWidget);
      expect(find.byKey(const Key('ordnen-pruefen')), findsOneWidget);

      // Wir bringen die Zeilen in die richtige Reihenfolge:
      // Schritt 1: 'a = 1' (Pos 1) nach oben schieben -> neue Pos 0
      await tester.tap(find.byKey(const Key('ordnen-hoch-1')));
      await tester.pumpAndSettle();
      // Reihenfolge jetzt: [a = 1, c = a + b, print(c), b = 2]

      // Schritt 2: 'b = 2' (Pos 3) nach oben schieben -> neue Pos 2
      await tester.tap(find.byKey(const Key('ordnen-hoch-3')));
      await tester.pumpAndSettle();
      // Reihenfolge jetzt: [a = 1, c = a + b, b = 2, print(c)]

      // Schritt 3: 'b = 2' (Pos 2) nochmal nach oben schieben -> neue Pos 1
      await tester.tap(find.byKey(const Key('ordnen-hoch-2')));
      await tester.pumpAndSettle();
      // Reihenfolge jetzt: [a = 1, b = 2, c = a + b, print(c)] -> PERFEKT!

      // Auf „Prüfen“ tippen
      await tester.tap(find.byKey(const Key('ordnen-pruefen')));
      await tester.pumpAndSettle();

      expect(gegebeneAntwort, isNotNull);
      expect(gegebeneAntwort!.richtig, isTrue);

      // Auflösung zeigt Erfolg und Erklärung
      expect(find.text('Richtig gelöst!'), findsOneWidget);
      expect(
          find.textContaining('a und b müssen definiert sein'), findsOneWidget);

      // 4 Zeilen zeigen Erfolgs-Icon, plus 1 im Header der Auflösung = 5
      expect(find.byIcon(Icons.check_circle), findsNWidgets(5));
      expect(find.byIcon(Icons.cancel), findsNothing);
    });

    testWidgets(
        'Teilrückmeldung stimmt: zeigt für jede Zeile an, ob sie richtig steht',
        (tester) async {
      final r = _beispielOrdnenRaetsel();
      RaetselAntwort? gegebeneAntwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: r,
        bonusBetrag: 0,
        prTitel: 'Story #1',
        onAntwort: (a) => gegebeneAntwort = a,
      )));
      await tester.pumpAndSettle();

      // Wir lassen Pos 0 ('c = a + b') und Pos 3 ('b = 2') falsch,
      // aber schieben Pos 1 ('a = 1') und Pos 2 ('print(c)') so, dass genau ein Teil stimmt.
      // Zielliste ist: ['a = 1', 'b = 2', 'c = a + b', 'print(c)']
      // Aktuell: ['c = a + b', 'a = 1', 'print(c)', 'b = 2']
      // Wenn wir 'a = 1' (Pos 1) nach oben schieben:
      // Liste: ['a = 1', 'c = a + b', 'print(c)', 'b = 2']
      // Pos 0 ist 'a = 1' -> RICHTIG!
      // Pos 1 ist 'c = a + b' (Ziel ist 'b = 2') -> FALSCH!
      // Pos 2 ist 'print(c)' (Ziel ist 'c = a + b') -> FALSCH!
      // Pos 3 ist 'b = 2' (Ziel ist 'print(c)') -> FALSCH!
      await tester.tap(find.byKey(const Key('ordnen-hoch-1')));
      await tester.pumpAndSettle();

      // Auf „Prüfen“ tippen
      await tester.tap(find.byKey(const Key('ordnen-pruefen')));
      await tester.pumpAndSettle();

      expect(gegebeneAntwort, isNotNull);
      expect(gegebeneAntwort!.richtig, isFalse);

      // Auflösung zeigt Teilrückmeldung:
      // Genau 1 Zeile richtig (check_circle), 3 Zeilen falsch (cancel) + 1 im Header = 4
      expect(find.byIcon(Icons.check_circle), findsNWidgets(1));
      expect(find.byIcon(Icons.cancel), findsNWidgets(4));
      expect(find.text('Leider noch nicht ganz richtig.'), findsOneWidget);
    });
  });
}
