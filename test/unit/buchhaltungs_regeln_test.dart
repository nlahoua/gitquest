// TEC-01 (Review 5): Die BUCHHALTUNGS-REGELN als Vertrag.
//
// WARUM EIN EIGENER TEST:
//   Die Regeln „was bewegt die Kasse, was zaehlt im Ergebnis" lagen bisher
//   ueber mehrere Tests verstreut. Aendert jemand eine Buchungsart, faellt das
//   nur auf, wenn zufaellig genau diese Art irgendwo geprueft wird. Dieser
//   Test haelt die VOLLSTAENDIGE Tabelle fest: jede Buchungsart traegt genau
//   die dokumentierte Wirkung — und eine NEUE Art ohne Eintrag faellt sofort
//   auf (keine stille Luecke).
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

/// Die dokumentierte Wirkung je Buchungsart: (kasse, erfolg).
///
/// Lesehilfe:
///  * (true,  true)  — regulaere Betriebsbuchung: Geld und Erfolg.
///  * (false, true)  — Aufwand OHNE Geldabfluss (Rueckstellung, OEK-11).
///  * (true,  false) — Geld OHNE Erfolg (spaete Zahlung, OEK-11).
///  * (false, false) — reiner Hinweis (Kennzahl/Fortschritt, OEK-01/OEK-05).
const Map<LedgerArt, (bool, bool)> regeln = {
  // Einnahmen (OEK-01): nur abgenommene Lieferung + Meilenstein-Abnahme.
  LedgerArt.merge: (true, true),
  LedgerArt.abnahme: (true, true),
  LedgerArt.grossauftrag: (true, true),
  // Aufwand mit Geldfluss.
  LedgerArt.huerde: (true, true),
  LedgerArt.zeremonie: (true, true),
  LedgerArt.zeremonieAusgelassen: (true, true),
  LedgerArt.personal: (true, true),
  LedgerArt.miete: (true, true),
  LedgerArt.fixkosten: (true, true),
  LedgerArt.kiBetrieb: (true, true),
  LedgerArt.zins: (true, true),
  LedgerArt.review: (true, true),
  LedgerArt.reviewSchaetzung: (true, true),
  LedgerArt.planning: (true, true),
  LedgerArt.rueckruf: (true, true),
  LedgerArt.ciRot: (true, true),
  LedgerArt.security: (true, true),
  LedgerArt.entscheidung: (true, true),
  LedgerArt.teamRegel: (true, true),
  // Gewaehrleistung (OEK-12): kein Erloes.
  LedgerArt.bugBehoben: (false, false),
  // Rueckstellung (OEK-11): Aufwand im Ergebnis, noch kein Geld.
  LedgerArt.altBug: (false, true),
  // Spaete Zahlung (OEK-11): Geld, aber kein zweiter Aufwand.
  LedgerArt.altBugZahlung: (true, false),
  // Gewaehrleistung (OEK-11): Fehler nach der Abnahme — Aufwand MIT Geld,
  // aber ohne neue Einnahme.
  LedgerArt.gewaehrleistung: (true, true),
  // Reine Ereignisse/Kennzahlen.
  LedgerArt.release: (false, false),
  LedgerArt.techDebt: (false, false),
  LedgerArt.refactoring: (false, false),
  LedgerArt.verzug: (false, false),
  // OEK-06: Finanzierung bewegt GELD, ist aber KEIN Erfolg.
  LedgerArt.kredit: (true, false),
  LedgerArt.tilgung: (true, false),
  // OEK-10: Eine Investition wird AKTIVIERT — Geld aus der Kasse, aber KEIN
  // Aufwand (das Gut steht in der Bilanz).
  LedgerArt.aktivierung: (true, false),
  // OEK-10: Die Abschreibung ist der Aufwand OHNE Geldabfluss.
  LedgerArt.abschreibung: (false, true),
  // OEK-15: Kunde und Wettbewerb mit Geldfolgen — beide Richtungen bewegen
  // Geld UND zaehlen im Ergebnis (Erloes bzw. Erloesminderung).
  LedgerArt.kundenbonus: (true, true),
  LedgerArt.einbehalt: (true, true),
  LedgerArt.marktbonus: (true, true),
  LedgerArt.preisdruck: (true, true),
  // CR-05: Ein geloestes Code-Raetsel bringt einen Bonus — echtes Geld UND
  // Ertrag (wie ein kleiner Auftrag).
  LedgerArt.reviewBonus: (true, true),
};

void main() {
  group('TEC-01 — die Buchhaltungs-Regeln gelten je Art', () {
    for (final e in regeln.entries) {
      test('${e.key.name}: kasse=${e.value.$1}, erfolg=${e.value.$2}', () {
        final w = wirkungVon(e.key);
        expect(w.kasse, e.value.$1, reason: 'Kassenwirkung von ${e.key.name}');
        expect(w.erfolg, e.value.$2,
            reason: 'Erfolgswirkung von ${e.key.name}');
      });
    }

    test('jede Buchungsart ist in der Regeltabelle erfasst', () {
      for (final art in LedgerArt.values) {
        expect(regeln.containsKey(art), isTrue,
            reason: 'Neue Buchungsart ${art.name} ohne dokumentierte Regel '
                '(TEC-01): Wirkung festlegen UND hier eintragen.');
      }
    });

    test('die Wirkungstabelle kennt ebenfalls jede Art', () {
      for (final art in LedgerArt.values) {
        expect(buchungswirkung.containsKey(art), isTrue,
            reason: '${art.name} fehlt in buchungswirkung.');
      }
    });
  });

  group('TEC-01 — Kasse und Ergebnis folgen aus denselben Regeln', () {
    test('Kasse = Summe der kassenwirksamen Betraege', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3)); // +Erloes
      eng.apply(const SimEvent(2, EventType.ciRed, 'C', 1)); // -400
      eng.apply(const SimEvent(3, EventType.techDebt, 'D', 1)); // Kennzahl

      final summe = eng.ledger
          .where((e) => wirkungVon(e.art).kasse)
          .fold<double>(0, (a, e) => a + e.amount);
      expect(eng.s.capital, closeTo(10000 + summe, 0.001));
      expect(eng.ledger.last.capitalAfter, closeTo(eng.s.capital, 0.001));
    });

    test('Ergebnis = Summe der erfolgswirksamen Betraege', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.apply(const SimEvent(2, EventType.techDebt, 'D', 1)); // kein Erfolg

      final summe = eng.ledger
          .where((e) => wirkungVon(e.art).erfolg)
          .fold<double>(0, (a, e) => a + e.amount);
      expect(eng.s.ergebnisAus(eng.ledger), closeTo(summe, 0.001));
    });

    test('jede Buchung traegt eine nicht-leere Formel (Nachvollziehbarkeit)',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.apply(const SimEvent(2, EventType.ciRed, 'C', 1));
      eng.apply(const SimEvent(3, EventType.bugAged, 'B', 2));
      eng.apply(const SimEvent(4, EventType.techDebt, 'D', 1));
      eng.apply(const SimEvent(5, EventType.release, 'R', 1));
      for (final e in eng.ledger) {
        expect(e.formula.trim(), isNotEmpty,
            reason: 'Buchung ${e.art.name} ohne Formel.');
      }
    });
  });
}
