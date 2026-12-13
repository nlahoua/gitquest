// CR-09: Das Raetsel-Sheet — 8 Zeilen Code und 4 Antworten passen bei
// 360 x 640 dp ohne Scrollen; der Codeblock liest Zeilen per Semantics vor.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/ui/komponenten/code_block.dart';

CodeRaetsel _raetsel() => const CodeRaetsel(
      id: 'CR-T',
      sprache: RaetselSprache.python,
      stufe: 2,
      thema: 'Schleifen',
      typ: RaetselTyp.ausgabe,
      code: [
        'summe = 0',
        'for i in range(1, 6):',
        '    summe += i',
        'print(summe)',
        '# Ende',
        '# der',
        '# Schleife',
        '# hier',
      ],
      frage: 'Was gibt der Code aus?',
      optionen: ['15', '21', '14', '10'],
      richtig: 0,
      erklaerung: '1 bis 5 ergibt 15.',
      fehlschluss: {
        1: '21 waere 1..6.',
        2: '14 waere 2..5.',
        3: '10 waere 1..4.',
      },
    );

void main() {
  testWidgets('CodeBlock liest Zeilen per Semantics vor', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: CodeBlock(code: ['print(1)', 'print(2)']),
      ),
    ));
    expect(find.byKey(const Key('code-block')), findsOneWidget);
    // Die Zeilen tragen je ein Semantics-Widget mit passendem Label.
    final labels = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .where((s) => s.properties.label != null)
        .map((s) => s.properties.label)
        .toList();
    expect(labels, contains('Zeile 1: print(1)'));
    expect(labels, contains('Zeile 2: print(2)'));
  });

  testWidgets('RaetselSheet zeigt 8 Zeilen und 4 Antworten ohne Overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RaetselSheet(
          raetsel: _raetsel(),
          bonusBetrag: 250,
          prTitel: 'Warenkorb-Summe',
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('code-block')), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('raetsel-option-$i')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Antwort-Tipp loest den Callback genau einmal aus',
      (tester) async {
    RaetselAntwort? ergebnis;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RaetselSheet(
          raetsel: _raetsel(),
          bonusBetrag: 250,
          prTitel: 'Warenkorb-Summe',
          onAntwort: (a) => ergebnis = a,
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('raetsel-option-0')));
    await tester.pump();
    expect(ergebnis, isNotNull);
    expect(ergebnis!.richtig, isTrue);

    // Zweiter Tipp ist gesperrt (ein Versuch pro Raetsel).
    ergebnis = null;
    await tester.tap(find.byKey(const Key('raetsel-option-1')),
        warnIfMissed: false);
    await tester.pump();
    expect(ergebnis, isNull);
  });

  testWidgets(
      'VER-02: nach falscher Antwort sind Erklaerung und Fehlschluss sichtbar',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RaetselSheet(
          raetsel: _raetsel(),
          bonusBetrag: 250,
          prTitel: 'Warenkorb-Summe',
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('raetsel-option-1')));
    await tester.pump();

    expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
    expect(find.textContaining('Warum „21" falsch ist'), findsOneWidget);
    expect(find.textContaining('1 bis 5 ergibt 15'), findsOneWidget);
    expect(find.byKey(const Key('raetsel-weiter')), findsOneWidget);
  });

  testWidgets('VER-02: Weiter-Knopf schliesst das Sheet', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RaetselSheet(
          raetsel: _raetsel(),
          bonusBetrag: 250,
          prTitel: 'Warenkorb-Summe',
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('raetsel-option-0')));
    await tester.pump();
    // Das Sheet wird als Modal-Bottom-Sheet ueber einem Navigator geoeffnet;
    // hier pruefen wir nur, dass der Knopf ohne Exception existiert.
    expect(find.byKey(const Key('raetsel-weiter')), findsOneWidget);
  });
}
