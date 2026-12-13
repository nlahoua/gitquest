// AUF-04: Widget-Test für Lücke mit Bausteinen füllen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

Widget _huelle(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: child,
    ),
  );
}

void main() {
  group('AUF-04 Lücke mit Bausteinen Widget-Test', () {
    testWidgets(
        'Baustein setzen, wieder entfernen, anderen Baustein setzen und prüfen',
        (tester) async {
      RaetselAntwort? antwort;
      final raetsel = CodeRaetsel.luecke(
        id: 'LUE-WIDGET-01',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Schleifen',
        code: ['for i in ___:', '    print(i)'],
        frage: 'Fülle die Lücke für 3 Durchläufe (0, 1, 2):',
        bausteine: ['range(3)', '[0, 1, 2]', 'range(4)'],
        loesungsRegel: (gesetzte) =>
            gesetzte.length == 1 &&
            (gesetzte.first == 'range(3)' || gesetzte.first == '[0, 1, 2]'),
        erklaerung: 'Sowohl range(3) als auch [0, 1, 2] sind korrekt.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 100,
          prTitel: 'PR #12: Schleife bauen',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Prüfen-Button ist anfangs deaktiviert (Slot ist leer)
      final pruefenFinder = find.byKey(const Key('luecke-pruefen'));
      expect(pruefenFinder, findsOneWidget);
      final initialButton = tester.widget<SpielKnopf>(pruefenFinder);
      expect(initialButton.onDruck, isNull);

      // Baustein 2 (range(4)) antippen -> landet in Lücke 0
      expect(find.byKey(const Key('baustein-2')), findsOneWidget);
      await tester.tap(find.byKey(const Key('baustein-2')));
      await tester.pumpAndSettle();

      // Code-Block zeigt nun die Einsetzung [ range(4) ]
      expect(find.textContaining('[ range(4) ]'), findsOneWidget);

      // Lücke 0 antippen -> entfernt den Baustein wieder
      await tester.tap(find.byKey(const Key('luecke-feld-0')));
      await tester.pumpAndSettle();

      // Wieder leer
      expect(find.textContaining('_____'), findsOneWidget);

      // Baustein 1 ([0, 1, 2]) antippen (Variante 2)
      // Nach dem Entfernen wurde range(4) wieder hinzugefügt
      // Tippe auf Chip mit Label '[0, 1, 2]'
      await tester.tap(find.text('[0, 1, 2]'));
      await tester.pumpAndSettle();

      // Prüfen antippen
      await tester.tap(find.byKey(const Key('luecke-pruefen')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.text('Sowohl range(3) als auch [0, 1, 2] sind korrekt.'),
          findsOneWidget);
    });
  });
}
