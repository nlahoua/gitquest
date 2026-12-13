// AUF-07: Welcher Test findet den Fehler? — Widget-Test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/render/code_review_sheet.dart';

Widget _huelle(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: child,
    ),
  );
}

void main() {
  group('AUF-07 Welcher Test findet den Fehler? - Widget Test', () {
    testWidgets(
        'Tipp auf fehlschlagenden Testfall zeigt roten Balken und löst Aufgabe',
        (tester) async {
      RaetselAntwort? antwort;
      final raetsel = CodeRaetselKatalog
          .testAuswahlAufgaben.first; // TST-01 (fehlschlagenderTest: 1)

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 110,
          prTitel: 'PR #101: Volljährigkeit',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Testfälle 1 bis 4 sind sichtbar
      expect(find.byKey(const Key('testfall-0')), findsOneWidget);
      expect(find.byKey(const Key('testfall-1')), findsOneWidget);
      expect(find.byKey(const Key('testfall-2')), findsOneWidget);
      expect(find.byKey(const Key('testfall-3')), findsOneWidget);

      // Noch kein roter Balken sichtbar
      expect(find.byKey(const Key('test-roter-balken')), findsNothing);

      // Fehlschlagenden Testfall (Test 2 / Index 1) antippen
      await tester.tap(find.byKey(const Key('testfall-1')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);

      // Roter Balken ("FAIL (rot)") erscheint
      expect(find.byKey(const Key('test-roter-balken')), findsOneWidget);
      expect(find.text('FAIL (rot)'), findsOneWidget);

      // Auflösung zeigt Erfolgsmeldung
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining('Test 2 schlägt fehl'), findsOneWidget);
    });
  });
}
