// AUF-05: Werte Schritt für Schritt verfolgen — Widget-Test.
// Akzeptanzkriterium: Widget-Test: Schritte vor und zurück, Vorhersage, Tabelle in der Auflösung.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';

Widget _huelle(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: child,
    ),
  );
}

void main() {
  group('AUF-05 Werte Schritt für Schritt verfolgen - Widget Test', () {
    testWidgets('Schritte vor und zurück, Vorhersage, Tabelle in der Auflösung',
        (tester) async {
      RaetselAntwort? antwort;
      final raetsel = CodeRaetsel.wertVerfolgen(
        id: 'TR-WIDGET-01',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Variablen',
        code: ['x = 3', 'x = x * 2', 'y = x + 1'],
        frage: 'Verfolge die Variablenwerte Schritt für Schritt:',
        zielVariable: 'y',
        zielZeile: 3,
        optionen: ['7', '6', '8', '5'],
        richtig: 0,
        spuren: [
          {'zeile': 1, 'code': 'x = 3', 'x': '3', 'y': '-'},
          {'zeile': 2, 'code': 'x = x * 2', 'x': '6', 'y': '-'},
          {'zeile': 3, 'code': 'y = x + 1', 'x': '6', 'y': '7'},
        ],
        erklaerung: 'In Zeile 3 wird y auf x + 1 (also 6 + 1 = 7) gesetzt.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 120,
          prTitel: 'PR #42: Mathe-Pipeline',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // 1. Initialzustand: Schritt 1 von 3
      expect(find.text('Schritt 1 von 3'), findsOneWidget);
      // Vorhersage-Optionen noch nicht sichtbar
      expect(find.byKey(const Key('raetsel-option-0')), findsNothing);
      // Zurück-Button noch nicht sichtbar
      expect(find.byKey(const Key('trace-zurueck')), findsNothing);

      // 2. Schritt vor
      expect(find.byKey(const Key('trace-schritt')), findsOneWidget);
      await tester.tap(find.byKey(const Key('trace-schritt')));
      await tester.pumpAndSettle();

      // Nun Schritt 2 von 3
      expect(find.text('Schritt 2 von 3'), findsOneWidget);
      expect(find.byKey(const Key('trace-zurueck')), findsOneWidget);

      // 3. Schritt ZURÜCK (Schritte vor und zurück)
      await tester.tap(find.byKey(const Key('trace-zurueck')));
      await tester.pumpAndSettle();

      // Wieder Schritt 1 von 3
      expect(find.text('Schritt 1 von 3'), findsOneWidget);

      // 4. Vor bis zum Ziel (Schritt 3)
      await tester.tap(find.byKey(const Key('trace-schritt')));
      await tester.pumpAndSettle();
      expect(find.text('Schritt 2 von 3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trace-schritt')));
      await tester.pumpAndSettle();

      // Am Ziel: Schritt 3 von 3
      expect(find.text('Schritt 3 von 3'), findsOneWidget);

      // 5. Vorhersage des Variablenwerts an der markierten Stelle
      expect(find.text('Welchen Wert hat y nach Zeile 3?'), findsOneWidget);
      expect(find.byKey(const Key('raetsel-option-0')), findsOneWidget);

      // Richtige Vorhersage ('7') antippen
      await tester.tap(find.byKey(const Key('raetsel-option-0')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);

      // 6. Tabelle in der Auflösung
      final tabelleFinder = find.byKey(const Key('trace-tabelle'));
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(tabelleFinder, findsOneWidget);
      expect(find.text('Ablauf- und Wertetabelle:'), findsOneWidget);
      expect(
          find.descendant(of: tabelleFinder, matching: find.text('x = x * 2')),
          findsOneWidget);
      expect(
          find.descendant(of: tabelleFinder, matching: find.text('y = x + 1')),
          findsOneWidget);
      expect(find.text('In Zeile 3 wird y auf x + 1 (also 6 + 1 = 7) gesetzt.'),
          findsOneWidget);
    });
  });
}
