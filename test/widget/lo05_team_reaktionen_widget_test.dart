import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';

void main() {
  group('LO-05: Sprüche und Reaktionen im Team (Widget-Tests)', () {
    testWidgets('RaetselSheet zeigt Team-Reaktion nach richtiger Antwort',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const raetsel = CodeRaetsel(
        id: 'test-spruch-1',
        thema: 'Variablen',
        frage: 'Was ergibt 1 + 1?',
        code: ['x = 1 + 1'],
        optionen: ['2', '11', '1', '0'],
        richtig: 0,
        erklaerung: '1 + 1 ist 2.',
        sprache: RaetselSprache.python,
        typ: RaetselTyp.ausgabe,
        stufe: 1,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RaetselSheet(
                raetsel: raetsel,
                bonusBetrag: 100,
                prTitel: 'Test-PR',
                autorName: 'Sam',
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('team-reaktion-spruch')), findsNothing);

      // Richtige Option antippen
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('team-reaktion-spruch')), findsOneWidget);
      expect(find.byKey(const Key('team-reaktion-autor')), findsOneWidget);
      expect(find.byKey(const Key('team-reaktion-text')), findsOneWidget);
    });

    testWidgets('RaetselSheet zeigt ermutigende Reaktion nach falscher Antwort',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const raetsel = CodeRaetsel(
        id: 'test-spruch-2',
        thema: 'Bedingungen',
        frage: 'Ist true wahr?',
        code: ['b = True'],
        optionen: ['Ja', 'Nein'],
        richtig: 0,
        erklaerung: 'True ist wahr.',
        sprache: RaetselSprache.python,
        typ: RaetselTyp.ausgabe,
        stufe: 1,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RaetselSheet(
                raetsel: raetsel,
                bonusBetrag: 100,
                prTitel: 'Test-PR',
                autorName: 'Alex',
              ),
            ),
          ),
        ),
      );

      // Falsche Option 'Nein' antippen
      await tester.tap(find.text('Nein'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('team-reaktion-spruch')), findsOneWidget);
      expect(find.byKey(const Key('team-reaktion-autor')), findsOneWidget);
      expect(find.textContaining('Alex'), findsWidgets);
    });
  });
}
