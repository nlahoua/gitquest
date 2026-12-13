// Tests: Graphen — Verlaufsdaten aus dem echten Spielverlauf.
//
// Die Graphen selbst sind Flutter-Widgets (Widget-Test weiter unten), aber
// die DATEN-Aufbereitung ist reine Logik und wird hier direkt geprueft.
// Wichtig: die Punkte muessen aus dem Hauptbuch stammen, nicht aus Demo-Werten.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/render/graphen.dart';

void main() {
  group('Verlauf — Kapitalkurve aus dem Hauptbuch', () {
    test('ohne Buchungen gibt es keine Punkte', () {
      expect(Verlauf.kapital(const [], 10), isEmpty);
      expect(Verlauf.kapital(const [], 0), isEmpty);
    });

    test('es gibt einen Punkt je Tag bis zum Stichtag', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'A', 2));
      e.closeDay(1);
      final p = Verlauf.kapital(e.ledger, 5);
      expect(p.length, 5);
      expect(p.first.tag, 1);
      expect(p.last.tag, 5);
    });

    test('Tage ohne Buchung erben den Vortag (durchgehende Linie)', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'A', 2));
      final p = Verlauf.kapital(e.ledger, 4);
      // Tag 2 und 3 haben keine eigene Buchung, muessen aber existieren.
      expect(p.map((x) => x.tag), containsAll([1, 2, 3, 4]));
      expect(p[1].wert, p[2].wert);
    });

    test('der letzte Punkt entspricht dem aktuellen Kontostand', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'A', 3));
      e.closeDay(1);
      e.apply(const SimEvent(2, EventType.featureMerged, 'B', 2));
      final p = Verlauf.kapital(e.ledger, 2);
      expect(p.last.wert, closeTo(e.s.capital, 0.001));
    });

    test('der Verlauf steigt mit Einnahmen und sinkt mit Fixkosten', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'Gross', 3));
      final nachMerge = Verlauf.kapital(e.ledger, 1).last.wert;
      e.closeDay(1);
      final nachFixkosten = Verlauf.kapital(e.ledger, 1).last.wert;
      expect(nachFixkosten, lessThan(nachMerge));
    });
  });

  group('Verlauf — Cashflow trennt Einnahmen und Ausgaben', () {
    test('Einnahmen und Ausgaben sind getrennt und wachsen monoton', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'A', 2));
      e.closeDay(1);
      e.apply(const SimEvent(2, EventType.featureMerged, 'B', 2));
      e.closeDay(2);
      final c = Verlauf.cashflow(e.ledger, 2);
      expect(c.einnahmen.length, 2);
      expect(c.ausgaben.length, 2);
      // Kumuliert: nie fallend.
      expect(c.einnahmen[1].wert, greaterThanOrEqualTo(c.einnahmen[0].wert));
      expect(c.ausgaben[1].wert, greaterThanOrEqualTo(c.ausgaben[0].wert));
    });

    test('Einnahmen sind echt positiv, Ausgaben als Betrag positiv', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'A', 2));
      e.closeDay(1);
      final c = Verlauf.cashflow(e.ledger, 1);
      expect(c.einnahmen.last.wert, greaterThan(0));
      // Ausgaben werden als positiver Betrag gefuehrt (Darstellungshilfe).
      expect(c.ausgaben.last.wert, greaterThan(0));
    });
  });

  group('Verlauf — Kostengruppen (Balken-Diagramm)', () {
    test('Huerden, Fixkosten und Zinsen landen in eigenen Gruppen', () {
      final e = EconomyEngine();
      e.closeDay(1); // Fixkosten
      e.apply(
          const SimEvent(2, EventType.techDebt, 'Umbau', 2)); // Schulden + Zins
      e.buche(3, 'Huerde: Builds werden langsam', 'Wartezeit', -400,
          LedgerArt.huerde);
      final anteile = Verlauf.kostenAnteile(e.ledger);
      final labels = anteile.map((a) => a.label).toList();
      expect(labels, contains('Fixkosten'));
      expect(labels, contains('Hürden'));
    });

    test('Einnahmen erscheinen NICHT als Kosten', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'A', 3));
      final anteile = Verlauf.kostenAnteile(e.ledger);
      expect(anteile, isEmpty, reason: 'Ein Merge ist keine Ausgabe');
    });

    test('die groesste Gruppe steht vorn', () {
      final e = EconomyEngine();
      // Kleine Huerde, dann ein grosser Datenverlust.
      e.buche(1, 'Huerde: Vage Anforderung', 'x', -100, LedgerArt.huerde);
      e.buche(
          2, 'Huerde: Dateispeicher beschaedigt', 'x', -9000, LedgerArt.huerde);
      final anteile = Verlauf.kostenAnteile(e.ledger);
      expect(anteile.first.label, 'Hürden');
      expect(anteile.first.wert, closeTo(9100, 1));
    });
  });

  group('Graphen — Widgets rendern ohne Fehler', () {
    testWidgets('VerlaufsGraph zeigt Hinweis ohne Daten', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VerlaufsGraph(titel: 'Budget', punkte: []),
          ),
        ),
      );
      expect(find.text('Budget'), findsOneWidget);
      expect(
        find.textContaining('Noch keine Daten'),
        findsOneWidget,
      );
    });

    testWidgets('VerlaufsGraph zeichnet mit Daten', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VerlaufsGraph(
              titel: 'Kapital',
              einheit: 'EUR',
              punkte: [
                VerlaufsPunkt(1, 10000),
                VerlaufsPunkt(2, 11000),
                VerlaufsPunkt(3, 9500),
              ],
              nullLinie: true,
              zielwert: 10000,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Kapital'), findsOneWidget);
      // Der aktuelle Wert steht in der Kopfzeile.
      expect(find.textContaining('9500'), findsOneWidget);
    });

    testWidgets('VerlaufsGraph kommt mit einer flachen Kurve klar', (
      tester,
    ) async {
      // Gleicher Wert an allen Tagen: darf nicht durch Null teilen.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VerlaufsGraph(
              titel: 'Flach',
              punkte: [
                VerlaufsPunkt(1, 5000),
                VerlaufsPunkt(2, 5000),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('BalkenGraph zeigt Gruppen und Werte', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BalkenGraph(
              titel: 'Kosten',
              balken: [
                (label: 'Fixkosten', wert: 2200, farbe: Colors.blue),
                (label: 'Hürden', wert: 800, farbe: Colors.orange),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Kosten'), findsOneWidget);
      expect(find.text('Fixkosten'), findsOneWidget);
      expect(find.text('Hürden'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BalkenGraph ohne Daten zeigt Hinweis', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: BalkenGraph(titel: 'Kosten', balken: [])),
        ),
      );
      expect(find.text('Noch keine Buchungen.'), findsOneWidget);
    });
  });
}
