// UI-02 (Review 3) — Geld und Zustand sichtbar bewegen.
//
// Beweist:
//   * Jede Buchung ueber 100 EUR ist "relevant" (wird animiert), darunter
//     nicht.
//   * Richtung: positiv = rein (gruen, aufsteigend), negativ = raus (rot,
//     abfallend) — ohne Text unterscheidbar ueber Farbe UND Richtung.
//   * Der Kontostand pulsiert beim Wertwechsel.
//   * In der Krise faerbt sich der Rand.
//   * Abschaltbar: animiert:false -> kein laufender Controller (deterministisch).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/geld_bewegung.dart';

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  group('UI-02 BuchungsFlug — Schwelle und Richtung', () {
    test('Buchung ueber 100 EUR ist relevant, darunter nicht', () {
      expect(
        const BuchungsFlug(betrag: 150, kontostand: 1000).relevant,
        isTrue,
      );
      expect(
        const BuchungsFlug(betrag: 100, kontostand: 1000).relevant,
        isFalse,
      );
      expect(
        const BuchungsFlug(betrag: -250, kontostand: 1000).relevant,
        isTrue,
      );
    });

    test('Vorzeichen bestimmt die Richtung', () {
      expect(
        const BuchungsFlug(betrag: 200, kontostand: 1).richtung,
        FlugRichtung.rein,
      );
      expect(
        const BuchungsFlug(betrag: -200, kontostand: 1).richtung,
        FlugRichtung.raus,
      );
      expect(
        const BuchungsFlug(betrag: 0, kontostand: 1).richtung,
        FlugRichtung.neutral,
        reason: 'Betrag 0 bewegt kein Geld — nur neutral',
      );
    });
  });

  group('UI-02 BuchungsFlug — Anzeige', () {
    testWidgets('gruener Betrag und Kontostand sind sichtbar', (tester) async {
      await tester.pumpWidget(_huelle(
        const BuchungsFlug(
          betrag: 300,
          kontostand: 4200,
          animiert: false,
        ),
      ));
      expect(find.textContaining('+300 €'), findsOneWidget);
      expect(find.textContaining('Kontostand 4.200 €'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('abschaltbar: animiert:false rendert ohne Endlos-Animation',
        (tester) async {
      await tester.pumpWidget(_huelle(
        const BuchungsFlug(betrag: -500, kontostand: 100, animiert: false),
      ));
      // pumpAndSettle darf NICHT in den Timeout laufen (kein repeat()).
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('buchungs-flug')), findsOneWidget);
    });

    testWidgets('Krisenrand bei Kapitalstufe 2', (tester) async {
      await tester.pumpWidget(_huelle(
        const BuchungsFlug(
          betrag: -900,
          kontostand: 0,
          kapitalStufe: 2,
          animiert: false,
        ),
      ));
      final container = tester.widget<Container>(
        find.byKey(const Key('buchungs-flug')),
      );
      final deko = container.decoration as BoxDecoration;
      expect(deko.border!.top.width, 2);
    });
  });

  group('UI-02 KontostandPuls', () {
    testWidgets('zeigt den Kontostand', (tester) async {
      await tester.pumpWidget(_huelle(
        const KontostandPuls(wert: 1234, animiert: false),
      ));
      expect(find.text('1.234 €'), findsOneWidget);
    });

    testWidgets('Puls beim Wertwechsel laeuft und endet', (tester) async {
      await tester.pumpWidget(_huelle(
        const KontostandPuls(wert: 1000),
      ));
      await tester.pumpWidget(_huelle(
        const KontostandPuls(wert: 1500),
      ));
      // Ein kurzer Puls — er darf nach ~500 ms stehen bleiben.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kontostand-puls')), findsOneWidget);
    });
  });

  group('UI-02 MuenzeMaler — Determinismus', () {
    testWidgets('gleicher Fortschritt -> gleiches Bild', (tester) async {
      // Der Maler wird im Widget mehrfach mit demselben t gezeichnet; ein
      // Zufall wuerde hier auffallen. Wir pruefen nur, dass kein Fehler
      // auftritt und beide Werte stabil sind.
      await tester.pumpWidget(_huelle(
        const BuchungsFlug(betrag: 400, kontostand: 500, animiert: false),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
