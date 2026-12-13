// OEK-06 (Review 5): Finanzierung als ENTscheidung — Darlehen und Tilgung.
//
// Der Kern: eine Kreditaufnahme ist GELD OHNE ERFOLG. Sie bringt Kasse in
// die Firma und eine Verbindlichkeit in die Bilanz — aber sie ist kein
// Gewinn. Vorher war die Schuld ein direkt gesetzter Wert und die einzige
// Bilanzposition ohne Buchungssatz; jetzt ist sie gebucht, und die Bilanz
// geht auch MIT einem Darlehen auf.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firmenakte.dart';

void main() {
  group('OEK-06 — Darlehen und Tilgung sind Buchungen, kein Gewinn', () {
    test('darlehen: Kasse rauf, Schuld rauf, Ergebnis unveraendert', () {
      final eng = EconomyEngine();
      eng.darlehen(1, 20000);
      expect(eng.s.capital, 30000); // 10000 + 20000
      expect(eng.s.debt, 20000);
      expect(eng.s.ergebnisAus(eng.ledger), 0,
          reason: 'Ein Darlehen ist kein Gewinn (Geld ohne Erfolg).');
      expect(eng.ledger.last.art, LedgerArt.kredit);
      expect(wirkungVon(LedgerArt.kredit).kasse, isTrue);
      expect(wirkungVon(LedgerArt.kredit).erfolg, isFalse);
    });

    test('tilge: Kasse runter, Schuld runter, Ergebnis unveraendert', () {
      final eng = EconomyEngine();
      eng.darlehen(1, 20000);
      eng.tilge(2, 5000);
      expect(eng.s.capital, 25000); // 10000 + 20000 - 5000
      expect(eng.s.debt, 15000);
      expect(eng.s.ergebnisAus(eng.ledger), 0);
      expect(eng.ledger.last.art, LedgerArt.tilgung);
    });

    test('tilge ist auf die bestehende Schuld gedeckelt', () {
      final eng = EconomyEngine();
      eng.darlehen(1, 5000);
      eng.tilge(2, 9000);
      expect(eng.s.debt, 0, reason: 'Kein negativer Kredit.');
      expect(eng.s.capital, 10000); // 10000 + 5000 - 5000
    });

    test('ohne Schuld tilgt nichts (keine Leerbuchung)', () {
      final eng = EconomyEngine();
      eng.tilge(1, 5000);
      expect(eng.ledger, isEmpty);
      expect(eng.s.capital, 10000);
    });

    test('der Zins laeuft auf die Finanzschuld (closeDay)', () {
      final eng = EconomyEngine();
      eng.darlehen(1, 36500);
      eng.closeDay(2);
      final zins = eng.ledger.where((e) => e.art == LedgerArt.zins).toList();
      expect(zins, isNotEmpty, reason: 'Schuld traegt einen Zins.');
      expect(zins.first.amount, lessThan(0));
    });

    test('die Bilanz bleibt MIT einem Darlehen ausgeglichen', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.darlehen(2, 20000);
      eng.closeDay(2);
      final akte = Firmenakte.aus(
        buchungen: eng.ledger,
        kasse: eng.s.capital,
        ergebnis: eng.s.ergebnisAus(eng.ledger),
        startKapital: 10000,
        schulden: eng.s.debt,
      );
      expect(akte.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${akte.aktiva} vs. Passiva ${akte.passiva}');
    });
  });

  group('OEK-06 — die Finanzierung als ENTSCHEIDUNG', () {
    test('die Fabrik liefert zwei ehrliche Optionen', () {
      final e = EntscheidungsKatalog.finanzierung(10, betrag: 20000);
      expect(e.art, EntscheidungsArt.finanzierung);
      expect(e.optionen.length, 2);
      expect(e.option('darlehen'), isNotNull);
      expect(e.option('ohne'), isNotNull);
    });

    test('die Aufnahme bucht als kredit — NICHT als Spielerwahl', () {
      final eng = EconomyEngine();
      final e = EntscheidungsKatalog.finanzierung(10, betrag: 20000);
      expect(eng.entscheide(e, 'darlehen'), isTrue);
      expect(eng.s.capital, 30000);
      expect(eng.s.debt, 20000);
      expect(eng.s.ergebnisAus(eng.ledger), 0,
          reason: 'Ein Darlehen ist kein Gewinn.');
      expect(eng.ledger.last.art, LedgerArt.kredit,
          reason: 'Nicht LedgerArt.entscheidung — sonst zaehlte es im Erfolg.');
    });

    test('ohne Kredit passiert nichts', () {
      final eng = EconomyEngine();
      final e = EntscheidungsKatalog.finanzierung(10);
      expect(eng.entscheide(e, 'ohne'), isTrue);
      expect(eng.s.capital, 10000);
      expect(eng.s.debt, 0);
      expect(eng.s.ergebnisAus(eng.ledger), 0);
    });

    test('die Wahl ist genau einmal moeglich (Guard)', () {
      final eng = EconomyEngine();
      final e = EntscheidungsKatalog.finanzierung(10);
      expect(eng.entscheide(e, 'darlehen'), isTrue);
      expect(eng.entscheide(e, 'darlehen'), isFalse);
    });
  });
}
