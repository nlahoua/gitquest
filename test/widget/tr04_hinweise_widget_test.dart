import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';

void main() {
  group('TR-04: Hinweise in zwei Stufen - Widget Tests', () {
    const testRaetsel = CodeRaetsel(
      id: 'TR04-R1',
      sprache: RaetselSprache.python,
      stufe: 1,
      typ: RaetselTyp.ausgabe,
      thema: 'Bedingungen',
      frage: 'Was wird ausgegeben?',
      code: ['x = 10', 'if x > 5: print("Ja")'],
      optionen: ['Ja', 'Nein'],
      richtig: 0,
      erklaerung: 'x ist größer als 5.',
      hinweis1: 'Prüfe den Vergleich x > 5 mit x = 10.',
      hinweis2: '10 ist größer als 5, die Verzweigung wird betreten.',
    );

    testWidgets('Zweistufige Aufdeckung von Hinweisen im RaetselSheet',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RaetselSheet(
              raetsel: testRaetsel,
              bonusBetrag: 100,
              prTitel: 'PR #42',
            ),
          ),
        ),
      );

      // 1. Initialer Zustand: Button für Stufe 1 sichtbar, keine Hinweiskarten
      expect(find.byKey(const Key('raetsel-hinweis-bereich')), findsOneWidget);
      expect(find.byKey(const Key('raetsel-hinweis-knopf')), findsOneWidget);
      expect(find.text('Hinweis anzeigen (Stufe 1)'), findsOneWidget);
      expect(find.byKey(const Key('raetsel-hinweis-stufe-1')), findsNothing);
      expect(find.byKey(const Key('raetsel-hinweis-stufe-2')), findsNothing);

      // 2. Klick auf Stufe-1-Hinweis
      await tester.tap(find.byKey(const Key('raetsel-hinweis-knopf')));
      await tester.pumpAndSettle();

      // Stufe 1 ist aufgedeckt
      expect(find.byKey(const Key('raetsel-hinweis-stufe-1')), findsOneWidget);
      expect(find.text('Hinweis 1: Denkanstoß'), findsOneWidget);
      expect(
          find.text('Prüfe den Vergleich x > 5 mit x = 10.'), findsOneWidget);
      expect(find.byKey(const Key('raetsel-hinweis-stufe-2')), findsNothing);

      // Button zeigt jetzt Stufe 2 an
      expect(find.byKey(const Key('raetsel-hinweis-knopf')), findsOneWidget);
      expect(
          find.text('Konkreten Code-Tipp anzeigen (Stufe 2)'), findsOneWidget);

      // 3. Klick auf Stufe-2-Hinweis
      await tester.tap(find.byKey(const Key('raetsel-hinweis-knopf')));
      await tester.pumpAndSettle();

      // Beide Hinweiskarten sind sichtbar
      expect(find.byKey(const Key('raetsel-hinweis-stufe-1')), findsOneWidget);
      expect(find.byKey(const Key('raetsel-hinweis-stufe-2')), findsOneWidget);
      expect(find.text('Hinweis 2: Konkreter Code-Tipp'), findsOneWidget);
      expect(find.text('10 ist größer als 5, die Verzweigung wird betreten.'),
          findsOneWidget);

      // Kein weiterer Hinweis-Knopf vorhanden
      expect(find.byKey(const Key('raetsel-hinweis-knopf')), findsNothing);
    });

    testWidgets('Rätselwechsel setzt aufgedeckte Hinweise zurück',
        (tester) async {
      const anderesRaetsel = CodeRaetsel(
        id: 'TR04-R2',
        sprache: RaetselSprache.dart,
        stufe: 2,
        typ: RaetselTyp.ausgabe,
        thema: 'Schleifen',
        frage: 'Was zählt die Schleife?',
        code: ['for (var i = 0; i < 3; i++) {}'],
        optionen: ['3', '2'],
        richtig: 0,
        erklaerung: '3 Durchläufe.',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RaetselSheet(
              raetsel: testRaetsel,
              bonusBetrag: 100,
              prTitel: 'PR #42',
            ),
          ),
        ),
      );

      // Decke Stufe 1 auf
      await tester.tap(find.byKey(const Key('raetsel-hinweis-knopf')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('raetsel-hinweis-stufe-1')), findsOneWidget);

      // Jetzt Widget mit neuem Rätsel neu aufbauen
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RaetselSheet(
              raetsel: anderesRaetsel,
              bonusBetrag: 100,
              prTitel: 'PR #43',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hinweiszustand ist wieder auf 0
      expect(find.byKey(const Key('raetsel-hinweis-stufe-1')), findsNothing);
      expect(find.byKey(const Key('raetsel-hinweis-knopf')), findsOneWidget);
      expect(find.text('Hinweis anzeigen (Stufe 1)'), findsOneWidget);
    });
  });
}
