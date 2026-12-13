// DAR-03 (Review 5): DER GELDFLUSS (als Bild) — die Rechnung dahinter.
//
// Der Kern-Vertrag dieser Welle:
//   * Der Fluss kommt aus der EINEN Quelle (dem Hauptbuch, ueber die
//     Firmenakte) — kein zweites Wissen.
//   * Er folgt der KASSE, nicht dem Erfolg: ein Darlehen (Geld ohne Erfolg)
//     steht im Bild, eine Abschreibung (Aufwand ohne Geld) steht NICHT darin.
//   * Der Saldo IST die Veraenderung der Kasse.
//   * Das Bild ist deterministisch (feste Sortierung) — kein Zufall.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenakte.dart';
import 'package:gitquest/core/geldfluss.dart';
import 'package:gitquest/core/investitionen.dart';

/// Ein Balancing ohne laufende Kosten, damit nur die GEPRUEFTE Buchung zaehlt.
const b = Balancing(tagesFixkosten: 0, mieteProTag: 0);

Firmenakte akte(EconomyEngine eng) => Firmenakte.aus(
      buchungen: eng.ledger,
      kasse: eng.s.capital,
      ergebnis: eng.s.ergebnisAus(eng.ledger),
      startKapital: 20000,
      schulden: eng.s.debt,
    );

void main() {
  group('DAR-03 — der Geldfluss kommt aus der EINEN Quelle', () {
    test('ohne Buchungen ist der Fluss leer (und teilt nicht durch null)', () {
      final g = Geldfluss.aus(akte(EconomyEngine(b, 20000, 90)));

      expect(g.leer, isTrue);
      expect(g.zuflussGesamt, 0);
      expect(g.abflussGesamt, 0);
      expect(g.saldo, 0);
      expect(g.ausgeglichen, isTrue);
      expect(g.skala, greaterThan(0), reason: 'Skala 0 wuerde teilen.');
      expect(g.kasseStart, g.kasseEnde,
          reason: 'Ohne Fluss bewegt sich die Kasse nicht.');
      expect(g.beschreibung, contains('Kein Geldfluss'));
    });

    test('Zu- und Abfluesse sind genau die Seiten der Firmenakte', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3)); // Merge
      eng.buche(2, 'Miete', 'Miete', -300, LedgerArt.miete);
      final a = akte(eng);
      final g = Geldfluss.aus(a);

      double summe(List<FirmenPosten> l) => l.fold(0.0, (s, p) => s + p.betrag);

      expect(g.zuflussGesamt, closeTo(summe(a.einzahlungen), 0.001));
      expect(g.abflussGesamt, closeTo(summe(a.auszahlungen), 0.001));
      expect(g.zufluesse.map((p) => p.gruppe), contains('Merges'));
      expect(g.abfluesse.map((p) => p.gruppe), contains('Miete'));
      expect(g.zufluesse.every((p) => p.ein), isTrue);
      expect(g.abfluesse.every((p) => !p.ein), isTrue);
    });

    test('der Saldo IST die Veraenderung der Kasse', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.buche(2, 'Miete', 'Miete', -300, LedgerArt.miete);
      final g = Geldfluss.aus(akte(eng));

      expect(g.saldo, closeTo(g.kasseEnde - g.kasseStart, 0.001),
          reason: 'Der Saldo ist die Kassenveraenderung.');
      expect(g.kasseEnde, closeTo(eng.s.capital, 0.001));
    });
  });

  group('DAR-03 — der Fluss folgt der Kasse, nicht dem Erfolg', () {
    test('ein Darlehen steht im Bild, obwohl es kein Ertrag ist', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.darlehen(1, 5000);
      final a = akte(eng);
      final g = Geldfluss.aus(a);

      expect(a.ertraege.map((p) => p.gruppe), isNot(contains('Finanzierung')),
          reason: 'Ein Darlehen ist kein Ertrag.');
      expect(g.zufluesse.map((p) => p.gruppe), contains('Finanzierung'),
          reason: 'Aber es bewegt die Kasse — also gehoert es ins Bild.');
      expect(g.zuflussGesamt, closeTo(5000, 0.001));
    });

    test('eine Abschreibung steht NICHT im Bild (Aufwand ohne Geld)', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.investiere(InvestitionsKatalog.werkzeuge(1), investieren: true);
      // Die Anschaffung ist ein Abfluss (Investitionen) …
      var g = Geldfluss.aus(akte(eng));
      expect(g.abfluesse.map((p) => p.gruppe), contains('Investitionen'));

      // … die taegliche Abschreibung ist Aufwand OHNE Geld und daher nicht
      // im Fluss, auch wenn sie im Erfolg steht.
      eng.closeDay(2);
      final a = akte(eng);
      g = Geldfluss.aus(a);
      expect(a.aufwendungen.map((p) => p.gruppe), contains('Abschreibung'),
          reason: 'Die Abschreibung steht im Erfolg.');
      expect(g.abfluesse.map((p) => p.gruppe), isNot(contains('Abschreibung')),
          reason: 'Sie bewegt aber kein Geld — kein Balken im Bild.');
    });
  });

  group('DAR-03 — Anteile und Reihenfolge sind deterministisch', () {
    test('jeder Anteil liegt in 0..1 und misst an der laengeren Seite', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.darlehen(1, 5000);
      eng.buche(2, 'Miete', 'Miete', -300, LedgerArt.miete);
      eng.buche(2, 'Zins', 'Zins', -120, LedgerArt.zins);
      final g = Geldfluss.aus(akte(eng));

      for (final p in [...g.zufluesse, ...g.abfluesse]) {
        expect(p.anteil, inInclusiveRange(0.0, 1.0));
        expect(p.anteil, closeTo(p.betrag / g.skala, 0.0001));
      }
      final summeZu = g.zufluesse.fold(0.0, (s, p) => s + p.anteil);
      expect(summeZu, closeTo(g.zuflussGesamt / g.skala, 0.0001));
    });

    test('die Reihenfolge ist fest: groesster Betrag zuerst', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.buche(1, 'a', 'A', -100, LedgerArt.miete);
      eng.buche(1, 'b', 'B', -400, LedgerArt.zins);
      eng.buche(1, 'c', 'C', -250, LedgerArt.rueckruf);
      final g = Geldfluss.aus(akte(eng));

      final betraege = g.abfluesse.map((p) => p.betrag).toList();
      final sortiert = [...betraege]..sort((x, y) => y.compareTo(x));
      expect(betraege, sortiert);

      // Zweimal dieselbe Akte -> zweimal dasselbe Bild (kein Zufall).
      final nochmal = Geldfluss.aus(akte(eng));
      expect(nochmal.abfluesse.map((p) => p.gruppe).toList(),
          g.abfluesse.map((p) => p.gruppe).toList());
    });

    test('bei Gleichstand entscheidet der Gruppenname (stabil)', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.buche(1, 'a', 'A', -200, LedgerArt.miete);
      eng.buche(1, 'b', 'B', -200, LedgerArt.zins);
      final g = Geldfluss.aus(akte(eng));
      expect(g.abfluesse.map((p) => p.gruppe).toList(), ['Miete', 'Zinsen'],
          reason: 'Gleicher Betrag -> alphabetisch, damit es stabil bleibt.');
    });
  });
}
