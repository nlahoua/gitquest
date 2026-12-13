// AUF-02: Fehlerzeile direkt im Code antippen.
//
// Anforderung:
// Bei „Wo steckt der Fehler?“ tippt man die Zeile im Code an, wie in einem echten Review.
// Ein Knopf „Kein Fehler“ steht darunter. Die Auflösung färbt die richtige Zeile grün und die gewählte rot.
//
// Abnahme:
// Widget-Test: Tipp auf eine Codezeile beantwortet die Aufgabe.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  group('AUF-02: Fehlerzeile direkt im Code antippen', () {
    testWidgets('Tipp auf fehlerhafte Codezeile färbt grün und meldet Erfolg',
        (tester) async {
      RaetselAntwort? gemeldeteAntwort;
      const aufgabe = CodeRaetsel(
        id: 'CR-FZ-1',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Bedingungen',
        typ: RaetselTyp.fehlerzeile,
        format: AufgabenFormat.fehlerzeile,
        code: [
          'alter = 17',
          'if alter = 18:', // Fehler: Zuweisung statt Vergleich '=='
          '    print("Volljährig")',
        ],
        frage: 'Wo steckt der Fehler?',
        fehlerZeile: 2,
        richtig: 1,
        erklaerung:
            'In if-Bedingungen muss == für Vergleiche genutzt werden, nicht =.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: aufgabe,
          bonusBetrag: 150,
          prTitel: 'PR: Altersprüfung',
          onAntwort: (a) => gemeldeteAntwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // AUF-02 Abnahme: Tipp auf Codezeile beantwortet die Aufgabe
      final zeile2 = find.byKey(const Key('code-zeile-2'));
      expect(zeile2, findsOneWidget);
      await tester.tap(zeile2);
      await tester.pumpAndSettle();

      expect(gemeldeteAntwort, isNotNull);
      expect(gemeldeteAntwort!.gewaehlt, 2);
      expect(gemeldeteAntwort!.richtig, isTrue);

      // Auflösung zeigt Erfolg und Weiter-Knopf
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining('Fehler in Zeile 2 gefunden'), findsOneWidget);

      // Zeile 2 hat grünen Check
      expect(find.byIcon(Icons.check), findsWidgets);
    });

    testWidgets(
        'Tipp auf falsche Codezeile färbt gewählte rot und richtige grün',
        (tester) async {
      RaetselAntwort? gemeldeteAntwort;
      const aufgabe = CodeRaetsel(
        id: 'CR-FZ-2',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Bedingungen',
        typ: RaetselTyp.fehlerzeile,
        format: AufgabenFormat.fehlerzeile,
        code: [
          'alter = 17',
          'if alter = 18:', // Fehler in Zeile 2
          '    print("Volljährig")',
        ],
        frage: 'Wo steckt der Fehler?',
        fehlerZeile: 2,
        richtig: 1,
        erklaerung: 'In if-Bedingungen muss == genutzt werden.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: aufgabe,
          bonusBetrag: 150,
          prTitel: 'PR: Altersprüfung',
          onAntwort: (a) => gemeldeteAntwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Spieler tippt fälschlicherweise auf Zeile 1
      await tester.tap(find.byKey(const Key('code-zeile-1')));
      await tester.pumpAndSettle();

      expect(gemeldeteAntwort, isNotNull);
      expect(gemeldeteAntwort!.gewaehlt, 1);
      expect(gemeldeteAntwort!.richtig, isFalse);

      // Auflösung zeigt Fehlschluss
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining('Falsch — du hast Zeile 1 gewählt'),
          findsOneWidget);

      // Richtige Zeile (2) zeigt Check (grün), gewählte falsche Zeile (1) zeigt Close (rot)
      expect(find.byIcon(Icons.check), findsWidgets);
      expect(find.byIcon(Icons.close), findsWidgets);
    });
  });
}
