import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';

void main() {
  group('LO-04: Gummiente fragen (Widget-Tests)', () {
    testWidgets(
        'RaetselSheet zeigt Gummienten-Knopf und klappt Tipp auf und zu',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const raetsel = CodeRaetsel(
        id: 'test-duck',
        thema: 'Listen und Schleifen',
        frage: 'Was gibt der Code aus?',
        code: ['x = [1, 2, 3]', 'print(x[0])'],
        optionen: ['1', '2', '3', '0'],
        richtig: 0,
        erklaerung: 'Der erste Index ist 0.',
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
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('gummiente-bereich')), findsOneWidget);
      expect(find.byKey(const Key('gummiente-knopf')), findsOneWidget);
      expect(find.byKey(const Key('gummiente-tipp-box')), findsNothing);

      // Gummiente antippen
      await tester.tap(find.byKey(const Key('gummiente-knopf')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('gummiente-tipp-box')), findsOneWidget);
      expect(find.textContaining('Quak!'), findsOneWidget);
      expect(find.byKey(const Key('gummiente-danke-knopf')), findsOneWidget);

      // Danke antippen
      await tester.tap(find.byKey(const Key('gummiente-danke-knopf')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('gummiente-tipp-box')), findsNothing);
      expect(find.byKey(const Key('gummiente-knopf')), findsOneWidget);
    });
  });
}
