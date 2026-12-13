// AUF-01: Ein Aufgaben-Sheet für alle Formate.
// AUF-02: Fehlerzeile direkt im Code antippen.
//
// Abnahme AUF-01:
// Widget-Test je Format: lösen, Auflösung, Semantics-Label vorhanden.
// Abnahme AUF-02:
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
  group('AUF-01 & AUF-02: Aufgaben-Formate und Fehlerzeile im Code', () {
    testWidgets('Format multipleChoice: Semantics, Lösen, Auflösung',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'MC-1',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Variablen',
        typ: RaetselTyp.ausgabe,
        format: AufgabenFormat.multipleChoice,
        code: ['x = 2', 'print(x * 3)'],
        frage: 'Was gibt der Code aus?',
        optionen: ['6', '5', '23', 'None'],
        richtig: 0,
        erklaerung: '2 * 3 = 6.',
        fehlschluss: {
          1: '5 waere Addition.',
          2: '23 waere String-Concat.',
          3: 'None waere ohne Rueckgabe.'
        },
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 150,
          prTitel: 'PR: Berechnungen',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Semantics auf Optionen vorhanden
      expect(find.byKey(const Key('raetsel-option-0')), findsOneWidget);
      final semanticsLabels = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((s) => s.properties.label != null)
          .map((s) => s.properties.label!)
          .toList();
      expect(semanticsLabels.any((l) => l.contains('Option A: 6')), isTrue);

      // Lösen
      await tester.tap(find.byKey(const Key('raetsel-option-0')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.gewaehlt, 0);
      expect(antwort!.richtig, isTrue);

      // Auflösung sichtbar
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.text('Richtig: 6'), findsOneWidget);
      expect(find.byKey(const Key('raetsel-weiter')), findsOneWidget);
    });

    testWidgets(
        'Format fehlerzeile (AUF-02): Tipp auf Codezeile beantwortet die Aufgabe',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'FZ-1',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Listen',
        typ: RaetselTyp.fehlerzeile,
        format: AufgabenFormat.fehlerzeile,
        code: [
          'items = [1, 2, 3]',
          'print(items[3])', // Fehler: IndexError in Zeile 2
          'print("Fertig")',
        ],
        frage: 'Wo steckt der Fehler?',
        fehlerZeile: 2,
        richtig: 1,
        erklaerung: 'Index 3 existiert nicht; die Indizes sind 0, 1, 2.',
        fehlschluss: {
          1: 'Zeile 1 ist eine korrekte Listen-Initialisierung.',
          3: 'Zeile 3 ist eine normale print-Ausgabe.',
        },
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 150,
          prTitel: 'PR: Warenkorb',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Semantics: Codezeilen und Kein Fehler Button
      expect(find.byKey(const Key('code-zeile-2')), findsOneWidget);
      expect(find.byKey(const Key('raetsel-kein-fehler')), findsOneWidget);

      final semanticsLabels = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((s) => s.properties.label != null)
          .map((s) => s.properties.label!)
          .toList();
      expect(semanticsLabels.any((l) => l.contains('Zeile 2: print(items[3])')),
          isTrue);
      expect(semanticsLabels.any((l) => l.contains('Kein Fehler im Code')),
          isTrue);

      // AUF-02: Tipp auf Codezeile 2
      await tester.tap(find.byKey(const Key('code-zeile-2')));
      await tester.pumpAndSettle();

      // Antwort gemeldet
      expect(antwort, isNotNull);
      expect(antwort!.gewaehlt, 2);
      expect(antwort!.richtig, isTrue);

      // Auflösung sichtbar
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining('Fehler in Zeile 2 gefunden'), findsOneWidget);
      expect(find.byKey(const Key('raetsel-weiter')), findsOneWidget);
    });

    testWidgets('Format fehlerzeile (AUF-02): Button Kein Fehler wählbar',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'FZ-2',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Syntax',
        typ: RaetselTyp.fehlerzeile,
        format: AufgabenFormat.fehlerzeile,
        code: ['x = 10', 'print(x)'],
        frage: 'Wo steckt der Fehler?',
        fehlerZeile: 0, // Kein Fehler
        erklaerung: 'Der Code ist vollkommen fehlerfrei.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 100,
          prTitel: 'PR: Clean Code',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('raetsel-kein-fehler')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.gewaehlt, 0);
      expect(antwort!.richtig, isTrue);
      expect(find.textContaining('Kein Fehler im Code'), findsWidgets);
    });

    testWidgets('Format ordnen (AUF-03): Semantics, Knöpfe, Lösen, Auflösung',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'ORD-1',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Schleifen',
        typ: RaetselTyp.ausgabe,
        format: AufgabenFormat.ordnen,
        code: [
          'summe = 0',
          'for i in range(3):',
          '    summe += i',
        ],
        ungeordneteZeilen: [
          '    summe += i',
          'summe = 0',
          'for i in range(3):',
        ],
        richtigeReihenfolge: [1, 2, 0],
        frage: 'Bringe die Zeilen in die richtige Reihenfolge:',
        erklaerung: 'Erst initialisieren, dann Schleife, dann addieren.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 150,
          prTitel: 'PR: Schleifen-Refactor',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ordnen-hoch-1')), findsOneWidget);
      expect(find.byKey(const Key('ordnen-pruefen')), findsOneWidget);

      // Klicke Prüfen
      await tester.tap(find.byKey(const Key('ordnen-pruefen')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    });

    testWidgets('Format luecke (AUF-04): Bausteine antippen und prüfen',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'LUE-1',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Funktionen',
        typ: RaetselTyp.luecke,
        format: AufgabenFormat.luecke,
        code: ['def quadrat(x):', '    ____ x * x'],
        bausteine: ['return', 'yield', 'pass'],
        gueltigeLoesungen: [
          ['return'],
        ],
        frage: 'Fülle die Lücke mit dem passenden Baustein:',
        erklaerung: 'Eine Funktion gibt Werte mit return zurück.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 150,
          prTitel: 'PR: Mathe-Funktionen',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('baustein-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('baustein-0')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('luecke-pruefen')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    });

    testWidgets(
        'Format wertVerfolgen (AUF-05): Schritt für Schritt und Vorhersage',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'TR-1',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Variablen',
        typ: RaetselTyp.wert,
        format: AufgabenFormat.wertVerfolgen,
        code: ['a = 2', 'a = a + 3'],
        zielZeile: 2,
        zielVariable: 'a',
        optionen: ['5', '2', '3', '6'],
        richtig: 0,
        frage: 'Verfolge die Werte:',
        erklaerung: '2 + 3 = 5.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 150,
          prTitel: 'PR: Variablenwert',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Schritt drücken
      expect(find.byKey(const Key('trace-schritt')), findsOneWidget);
      await tester.tap(find.byKey(const Key('trace-schritt')));
      await tester.pumpAndSettle();

      // Option wählen
      expect(find.byKey(const Key('raetsel-option-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('raetsel-option-0')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    });

    testWidgets(
        'Format versionVergleich (AUF-06): Version wählen und Kriterium begründen',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'VER-1',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Code-Review',
        typ: RaetselTyp.ausgabe,
        format: AufgabenFormat.versionVergleich,
        code: ['def summe(a, b): return a + b'],
        codeB: ['def summe(a, b):', '    return a + b'],
        bessereVersion: 1,
        kriterien: ['Lesbarer formatiert', 'Schneller', 'Typisiert'],
        richtigesKriterium: 0,
        frage: 'Welche Version würdest du mergen?',
        erklaerung:
            'Mehrzeilige Funktionskörper sind nach PEP 8 besser lesbar.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 150,
          prTitel: 'PR: Formatting',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Wähle Version B
      expect(find.byKey(const Key('version-b')), findsOneWidget);
      await tester.tap(find.byKey(const Key('version-b')));
      await tester.pumpAndSettle();

      // Wähle Kriterium 0
      expect(find.byKey(const Key('kriterium-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('kriterium-0')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    });

    testWidgets(
        'Format testAuswahl (AUF-07): Fehlschlagenden Testfall auswählen',
        (tester) async {
      RaetselAntwort? antwort;
      const raetsel = CodeRaetsel(
        id: 'TST-1',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Tests',
        typ: RaetselTyp.ausgabe,
        format: AufgabenFormat.testAuswahl,
        code: ['def geteilt(a, b):', '    return a / b'],
        testFaelle: [
          'assert geteilt(4, 2) == 2',
          'assert geteilt(10, 5) == 2',
          'assert geteilt(5, 0) == 0', // Schlägt mit ZeroDivisionError fehl
        ],
        fehlschlagenderTest: 2,
        frage: 'Welcher Testfall schlägt fehl?',
        erklaerung: 'Division durch 0 wirft einen ZeroDivisionError.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 150,
          prTitel: 'PR: Division',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('testfall-2')), findsOneWidget);
      await tester.tap(find.byKey(const Key('testfall-2')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    });
  });
}
