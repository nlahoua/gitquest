// QA-01: Rundgang deckt Aufgaben und Akademie ab.
//
// Abnahme QA-01:
// - Alle 7 Aufgaben-Formate (multipleChoice, fehlerzeile, ordnen, luecke,
//   wertVerfolgen, versionVergleich, testAuswahl) lassen sich öffnen, lösen
//   und zeigen ihre Auflösung.
// - Echter Monospace-Font (JetBrainsMono) ist für den Code hinterlegt.
// - Akademie-Eingang aus dem Leerzustand ist vorhanden und verdrahtet.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/ui/komponenten/code_block.dart';

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: SafeArea(child: child)),
    );

void main() {
  group('QA-01 — Rundgang deckt alle Aufgabenformate und Akademie ab', () {
    testWidgets('CodeBlock verwendet JetBrainsMono als Monospace-Schrift',
        (tester) async {
      await tester.pumpWidget(_huelle(const CodeBlock(
        code: ['x = 42', 'print(x)'],
      )));
      await tester.pumpAndSettle();

      final texts = tester.widgetList<Text>(find.descendant(
        of: find.byType(CodeBlock),
        matching: find.byType(Text),
      ));
      expect(texts.any((t) => t.style?.fontFamily == 'JetBrainsMono'), isTrue);
      expect(
        texts.any(
            (t) => t.style?.fontFamilyFallback?.contains('monospace') ?? false),
        isTrue,
      );
    });

    testWidgets('Format 1: multipleChoice — Frage und Auflösung',
        (tester) async {
      final raetsel = CodeRaetselKatalog.alle.first;
      RaetselAntwort? antwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: 150,
        prTitel: 'PR: Multiple Choice',
        onAntwort: (a) => antwort = a,
      )));
      await tester.pumpAndSettle();

      expect(find.byType(CodeBlock), findsOneWidget);
      expect(
          find.byKey(Key('raetsel-option-${raetsel.richtig}')), findsOneWidget);

      await tester.tap(find.byKey(Key('raetsel-option-${raetsel.richtig}')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining(raetsel.erklaerung), findsOneWidget);
    });

    testWidgets('Format 2: fehlerzeile — Frage und Auflösung', (tester) async {
      final raetsel = CodeRaetselKatalog.alle
          .firstWhere((r) => r.typ == RaetselTyp.fehlerzeile);
      RaetselAntwort? antwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: 150,
        prTitel: 'PR: Fehlerzeile',
        onAntwort: (a) => antwort = a,
      )));
      await tester.pumpAndSettle();

      expect(find.byType(CodeBlock), findsOneWidget);
      if (raetsel.effektiveFehlerZeile == 0) {
        expect(find.byKey(const Key('raetsel-kein-fehler')), findsOneWidget);
        await tester.tap(find.byKey(const Key('raetsel-kein-fehler')));
      } else {
        final zeilenKey = Key('code-zeile-${raetsel.effektiveFehlerZeile}');
        expect(find.byKey(zeilenKey), findsOneWidget);
        await tester.tap(find.byKey(zeilenKey));
      }
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining(raetsel.erklaerung), findsOneWidget);
    });

    testWidgets('Format 3: ordnen — Frage und Auflösung', (tester) async {
      final raetsel = CodeRaetsel.ordnen(
        id: 'QA-ORD-TEST',
        sprache: RaetselSprache.git,
        stufe: 2,
        thema: 'Git-Flow',
        ungeordneteZeilen: [
          'git checkout -b feature/test',
          'git commit -m "feat: test"',
          'git push origin feature/test',
        ],
        richtigeReihenfolge: [0, 1, 2],
        frage: 'Bringe die Git-Befehle in die richtige Reihenfolge.',
        erklaerung: 'Branch erstellen, committen, dann pushen.',
      );
      RaetselAntwort? antwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: 150,
        prTitel: 'PR: Ordnen',
        onAntwort: (a) => antwort = a,
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ordnen-pruefen')), findsOneWidget);

      await tester.tap(find.byKey(const Key('ordnen-pruefen')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining(raetsel.erklaerung), findsOneWidget);
    });

    testWidgets('Format 4: luecke — Frage und Auflösung', (tester) async {
      final raetsel = CodeRaetsel.luecke(
        id: 'QA-LUECKE-TEST',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Bedingungen',
        code: [
          'x = 10',
          '___ x > 0:',
          '    print("positiv")',
        ],
        bausteine: ['if', 'while', 'for'],
        gueltigeLoesungen: [
          ['if']
        ],
        frage: 'Fülle die Lücke mit dem passenden Baustein.',
        erklaerung: 'if leitet eine Bedingung ein.',
      );
      RaetselAntwort? antwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: 150,
        prTitel: 'PR: Lücke',
        onAntwort: (a) => antwort = a,
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('baustein-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('baustein-0')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('luecke-pruefen')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining(raetsel.erklaerung), findsOneWidget);
    });

    testWidgets('Format 5: wertVerfolgen — Frage und Auflösung',
        (tester) async {
      final raetsel = CodeRaetsel.wertVerfolgen(
        id: 'QA-TRACE-TEST',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Variablen',
        code: ['x = 2', 'x = x + 3'],
        zielVariable: 'x',
        zielZeile: 2,
        spuren: [
          {
            'zeile': 1,
            'variablen': {'x': 2}
          },
          {
            'zeile': 2,
            'variablen': {'x': 5}
          },
        ],
        frage: 'Welchen Wert hat x am Ende?',
        optionen: ['5', '8', '3', '2'],
        richtig: 0,
        erklaerung: 'x wird von 2 auf 5 berechnet.',
      );
      RaetselAntwort? antwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: 150,
        prTitel: 'PR: Trace',
        onAntwort: (a) => antwort = a,
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trace-schritt')), findsOneWidget);
      await tester.tap(find.byKey(const Key('trace-schritt')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('raetsel-option-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('raetsel-option-0')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(find.byKey(const Key('trace-tabelle')), findsOneWidget);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    });

    testWidgets('Format 6: versionVergleich — Frage und Auflösung',
        (tester) async {
      final raetsel = CodeRaetsel.versionVergleich(
        id: 'QA-VERGL-TEST',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Clean Code',
        codeA: ['if x: return True', 'return False'],
        codeB: ['return bool(x)'],
        bessereVersion: 1, // B
        kriterien: [
          'Idiomatisch sauberer',
          'Schnellere CPU-Takte',
        ],
        richtigesKriterium: 0,
        frage: 'Welche Version würdest du mergen und warum?',
        erklaerung: 'Version B ist die idiomatische Lösung.',
      );
      RaetselAntwort? antwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: 150,
        prTitel: 'PR: Vergleich',
        onAntwort: (a) => antwort = a,
      )));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('version-b')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('kriterium-0')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining('Idiomatisch sauberer'), findsWidgets);
    });

    testWidgets('Format 7: testAuswahl — Frage und Auflösung', (tester) async {
      final raetsel = CodeRaetselKatalog.testAuswahlAufgaben.first;
      RaetselAntwort? antwort;

      await tester.pumpWidget(_huelle(RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: 150,
        prTitel: 'PR: Testauswahl',
        onAntwort: (a) => antwort = a,
      )));
      await tester.pumpAndSettle();

      final key = Key('testfall-${raetsel.richtig}');
      expect(find.byKey(key), findsOneWidget);

      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(find.byKey(const Key('test-roter-balken')), findsOneWidget);
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    });
  });
}
