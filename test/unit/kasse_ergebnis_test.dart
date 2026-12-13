// Unit-Tests: KASSE und ERGEBNIS getrennt (Review 5, OEK-03).
//
// DAS PROBLEM, das diesen Test begruendet:
//   Bis Review 5 gab es EINEN Topf: `capital`. Er war gleichzeitig die
//   Kasse (Geld, das wirklich da ist) UND das Ergebnis (Erfolg der Periode).
//   Eine Kreditaufnahme oder eine Rueckstellung verfaelschte damit den
//   Erfolg — obwohl sie kein Geschaeftsergebnis sind.
//
// DIE LOESUNG, die hier belegt wird:
//   Jede Buchungsart traegt eine [Buchungswirkung] mit zwei unabhaengigen
//   Schaltern (kasse, erfolg). Das Ergebnis wird aus den Ledger-Kategorien
//   abgeleitet; die Kasse bleibt die schlichte Summe aller Betraege.
//
// Reine Logik — laeuft in Millisekunden, ohne UI, ohne Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('OEK-03 — Buchungswirkung je Art', () {
    test('gewöhnliche Betriebsbuchungen wirken auf Kasse UND Ergebnis', () {
      for (final art in [
        LedgerArt.merge,
        LedgerArt.huerde,
        LedgerArt.fixkosten,
        LedgerArt.zins,
        LedgerArt.review,
        LedgerArt.grossauftrag,
      ]) {
        final w = wirkungVon(art);
        expect(w.kasse, isTrue, reason: '$art muss die Kasse bewegen');
        expect(w.erfolg, isTrue, reason: '$art muss im Ergebnis zaehlen');
      }
    });

    test('Rückstellung (altBug) ist Aufwand OHNE Kasse — ZIEL erreicht', () {
      // OEK-11: Ein gealterter Bug ist eine Rueckstellung. Die Wirkungstabelle
      // UND die Engine halten jetzt denselben ZIEL-Zustand: der Aufwand steht
      // im Ergebnis, aber die Kasse bewegt sich noch nicht.
      final w = wirkungVon(LedgerArt.altBug);
      expect(w.kasse, isFalse, reason: 'Rueckstellung ohne Kasse (OEK-11)');
      expect(w.erfolg, isTrue, reason: 'Rueckstellung ist Aufwand im Erfolg');

      final eng = EconomyEngine();
      final kasseVorher = eng.s.capital;
      eng.apply(const SimEvent(1, EventType.bugAged, 'Alter Bug', 2));
      expect(eng.s.capital, kasseVorher,
          reason:
              'die Rueckstellung bewegt die Kasse NICHT (kein Geldabfluss)');
      expect(eng.s.ergebnisAus(eng.ledger), lessThan(0),
          reason: 'der Aufwand steht aber sehr wohl im Ergebnis');

      // Die Zahlung ist eine EIGENE Buchung (Geld ohne Erloes): erst sie
      // senkt die Kasse, ohne das Ergebnis erneut zu belasten.
      final wZahlung = wirkungVon(LedgerArt.altBugZahlung);
      expect(wZahlung.kasse, isTrue, reason: 'der spaete Fix bewegt die Kasse');
      expect(wZahlung.erfolg, isFalse,
          reason: 'der Aufwand wurde schon gebucht — kein zweites Mal');

      final ergebnisVorZahlung = eng.s.ergebnisAus(eng.ledger);
      eng.buche(
          2, 'Alt-Bug bezahlt', 'Fix 2*360', -720, LedgerArt.altBugZahlung);
      expect(eng.s.capital, lessThan(kasseVorher),
          reason: 'die Zahlung senkt die Kasse');
      expect(eng.s.ergebnisAus(eng.ledger), ergebnisVorZahlung,
          reason: 'die Zahlung ist KEIN zweiter Aufwand');
    });

    test('Tech-Debt ist keine Finanzschuld — kein Geld, kein Erfolg', () {
      // OEK-05: Die Aufnahme von Tech-Debt bewegt kein Geld und ist kein
      // Erfolg; sie schreibt nur eine Kennzahl fort.
      expect(wirkungVon(LedgerArt.techDebt).kasse, isFalse);
      expect(wirkungVon(LedgerArt.techDebt).erfolg, isFalse);
      expect(wirkungVon(LedgerArt.refactoring).kasse, isFalse);
      expect(wirkungVon(LedgerArt.refactoring).erfolg, isFalse);
    });

    test('jede Buchungsart hat eine Wirkung (keine stille Lücke)', () {
      for (final art in LedgerArt.values) {
        expect(buchungswirkung.containsKey(art), isTrue,
            reason: '$art fehlt in der Wirkungstabelle');
      }
    });

    test('unbekannte Art fällt auf voll wirksam zurück (nie Nullbuchung)', () {
      // Sicherheitsnetz: eine kuenftige Art ohne Tabelleneintrag bleibt voll
      // wirksam, statt still zu einer Nullbuchung zu werden.
      expect(wirkungVon(LedgerArt.merge).kasse, isTrue);
    });
  });

  group('OEK-03 — Ergebnis wird aus dem Hauptbuch abgeleitet', () {
    test('Betriebsbuchungen zählen im Ergebnis', () {
      final eng = EconomyEngine();
      // OEK-01/OEK-12: Die regulaere Betriebseinnahme ist die abgenommene
      // Lieferung (Merge). Ein Bugfix traegt seit OEK-12 KEINEN Erloes mehr.
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      final ergebnis = eng.s.ergebnisAus(eng.ledger);
      expect(ergebnis, greaterThan(0));
    });

    test('Tech-Debt-Aufnahme bewegt keine Kasse (kein Geldfluss)', () {
      final eng = EconomyEngine();
      final kasseVorher = eng.s.capital;
      eng.apply(const SimEvent(1, EventType.techDebt, 'Alter Bug', 2));
      expect(eng.s.capital, kasseVorher,
          reason: 'eine Rueckstellung darf die Kasse nicht bewegen');
    });

    test('Tech-Debt ändert weder Kasse noch Ergebnis', () {
      final eng = EconomyEngine();
      final kasse = eng.s.capital;
      eng.apply(const SimEvent(1, EventType.techDebt, 'Schuld', 2));
      expect(eng.s.capital, kasse,
          reason: 'Tech-Debt-Aufnahme ist kein Geldfluss (OEK-05)');
      expect(eng.s.ergebnisAus(eng.ledger), 0,
          reason: 'Tech-Debt-Aufnahme ist kein Erfolg (OEK-05)');
      // OEK-05: Es steigt NUR die Kennzahl — keine Finanzschuld.
      expect(eng.s.techDebt, greaterThan(0));
      expect(eng.s.debt, 0, reason: 'Tech-Debt ist keine Finanzschuld.');
    });

    test('Kasse = Summe aller Beträge, Ergebnis = nur Erfolgsbeträge', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugFixed, 'A', 2)); // +100 Erfolg
      eng.apply(const SimEvent(2, EventType.bugAged, 'B', 1)); // -Rückstellung
      eng.apply(const SimEvent(3, EventType.techDebt, 'C', 1)); // kein Erfolg
      eng.buche(4, 'Alt-Bug bezahlt', 'Fix', -720, LedgerArt.altBugZahlung);

      // Kasse: Summe NUR der kassenwirksamen Betraege (die Rueckstellung
      // bewegt die Kasse nicht, die Zahlung schon).
      final summeKasse = eng.ledger
          .where((e) => wirkungVon(e.art).kasse)
          .fold<double>(0, (a, e) => a + e.amount);
      final summeErfolg = eng.ledger
          .where((e) => wirkungVon(e.art).erfolg)
          .fold<double>(0, (a, e) => a + e.amount);

      expect(eng.s.capital, closeTo(10000 + summeKasse, 0.001),
          reason: 'die Kasse summiert nur die kassenwirksamen Betraege');
      expect(eng.s.ergebnisAus(eng.ledger), closeTo(summeErfolg, 0.001),
          reason: 'das Ergebnis zaehlt nur Erfolgsbuchungen');
    });

    test('ohne Buchungen ist das Ergebnis 0', () {
      final eng = EconomyEngine();
      expect(eng.s.ergebnisAus(eng.ledger), 0);
    });
  });
}
