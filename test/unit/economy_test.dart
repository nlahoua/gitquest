// Unit-Tests: Wirtschafts-Engine (Core-Layer).
// SIM-01 deterministisch, SIM-02 Hauptbuch, SIM-03 Anti-Gaming, SIM-05 Ereignisse.
// Reine Logik — laeuft in Millisekunden, ohne UI, ohne Geraet.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('EngineState — Firmenwert', () {
    test('Firmenwert = (Kapital - Schulden) + Reputation*400 + Qualitaet*250',
        () {
      final e = EngineState(
        capital: 10000,
        reputation: 50,
        quality: 60,
        debt: 0,
      );
      // 10000 + 50*400 + 60*250 = 10000 + 20000 + 15000 = 45000
      expect(e.firmenwert, 45000);
    });

    test('Firmenwert zeigt negatives Eigenkapital (kein Clamp auf 0)', () {
      // #93: Ein negatives Eigenkapital darf NICHT hinter 0 verschwinden,
      // sonst sieht man eine Insolvenz im Firmenwert nicht.
      // 100 - 5000 = -4900.
      final e =
          EngineState(capital: 100, reputation: 0, quality: 0, debt: 5000);
      expect(e.firmenwert, -4900);
      expect(e.eigenkapital, -4900);
      expect(e.insolvent, isTrue);
    });

    test('Startwerte sind die dokumentierten Defaults', () {
      final e = EngineState();
      expect(e.capital, 10000);
      expect(e.reputation, 50);
      expect(e.quality, 60);
      expect(e.debt, 0);
      expect(e.ciGreen, isTrue);
    });
  });

  group('Hauptbuch (SIM-02)', () {
    test('jede Buchung landet im Hauptbuch mit fortgeschriebenem Kapital', () {
      final eng = EconomyEngine();
      // OEK-01: Die regulaere Einnahme ist die abgenommene Lieferung (Merge).
      eng.apply(const SimEvent(1, EventType.featureMerged, 'X', 3));
      expect(eng.ledger, hasLength(1));
      final l = eng.ledger.first;
      expect(l.day, 1);
      expect(l.cause, contains('X'));
      expect(l.amount, greaterThan(0));
      expect(l.capitalAfter, closeTo(10000 + l.amount, 0.001));
    });

    test('capitalAfter ist die Summe der KASSENWIRKSAMEN Betraege', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugFixed, 'A', 1));
      eng.apply(const SimEvent(2, EventType.ciRed, 'B', 1));
      eng.apply(const SimEvent(3, EventType.reviewDone, 'C', 1));

      // OEK-11: Die Kasse summiert nur die kassenwirksamen Buchungen — eine
      // Rueckstellung (altBug) bewegt sie nicht, der Einfachheit halber hier
      // ueber die Wirkungstabelle geprueft.
      final summe = eng.ledger
          .where((e) => wirkungVon(e.art).kasse)
          .fold<double>(0, (a, e) => a + e.amount);
      expect(eng.s.capital, closeTo(10000 + summe, 0.001));
      expect(eng.ledger.last.capitalAfter, closeTo(eng.s.capital, 0.001));
    });

    test('Hauptbuch-Eintraege haben immer eine Formel (Nachvollziehbarkeit)',
        () {
      final eng = EconomyEngine();
      for (final t in EventType.values) {
        eng.apply(SimEvent(1, t, 'T', 2));
      }
      expect(eng.ledger, hasLength(EventType.values.length));
      for (final l in eng.ledger) {
        expect(l.formula, isNotEmpty, reason: 'Formel fehlt bei ${l.cause}');
      }
    });
  });

  group('Anti-Gaming (SIM-03) — Mini-PR-Deckel', () {
    test('viele kleine Merges bringen weniger als ein grosser', () {
      // Spieler A: 5 Mini-Merges (size 1) hintereinander
      final a = EconomyEngine();
      for (int i = 0; i < 5; i++) {
        a.apply(SimEvent(i, EventType.featureMerged, 'mini', 1));
      }
      final aSumme = a.ledger
          .where((l) => l.cause.startsWith('Merge'))
          .fold<double>(0, (x, l) => x + l.amount);

      // Spieler B: 1 grosser Merge (size 3)
      final b = EconomyEngine();
      b.apply(const SimEvent(0, EventType.featureMerged, 'gross', 3));
      final bSumme = b.ledger
          .where((l) => l.cause.startsWith('Merge'))
          .fold<double>(0, (x, l) => x + l.amount);

      expect(
        aSumme,
        lessThan(bSumme),
        reason:
            'Anti-Gaming: 5 Mini-PRs duerfen nicht mehr bringen als 1 grosser PR',
      );
    });

    test(
        'Mini-Deckel greift degressiv — jeder weitere Mini-Merge bringt weniger',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'm1', 1));
      final v1 = eng.ledger.last.amount;
      eng.apply(const SimEvent(2, EventType.featureMerged, 'm2', 1));
      final v2 = eng.ledger.last.amount;
      expect(v2, lessThan(v1));
    });

    test('ein grosser Merge setzt den Mini-Zaehler zurueck', () {
      // Wichtig: Der Reset bedeutet "Deckel wieder bei Stufe 1", NICHT
      // "identischer Betrag". Der grosse Merge hebt naemlich die Qualitaet,
      // und die Einnahmeformel haengt an der Qualitaet.
      //
      // Reihenfolge im Code: _mergeRechnung() laeuft VOR der Qualitaets-
      // erhoehung. Der zweite Mini-Merge rechnet also mit dem Qualitaetsstand
      // NACH dem grossen Merge.
      //
      // BALANCING-PASS 2026-10-02 (dokumentiert in lib/core/economy.dart):
      // `qualitaetsErhalt` 1.0 verstaerkt den Qualitaets-Zuwachs mit
      // (1 + quality/100). Mini-Zuwachs = 0.2 * (1 + q/100),
      // Gross-Zuwachs = 1.5 * (1 + q/100). Bei q=60 sind das 0.32 bzw. 2.4.
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'm1', 1));
      final ersteMini = eng.ledger.last.amount;

      final nurMini = EconomyEngine();
      nurMini.apply(const SimEvent(1, EventType.featureMerged, 'm1', 1));
      nurMini.apply(const SimEvent(2, EventType.featureMerged, 'm2', 1));
      final zweiterMiniOhneReset = nurMini.ledger.last.amount;

      eng.apply(const SimEvent(2, EventType.featureMerged, 'gross', 3));
      eng.apply(const SimEvent(3, EventType.featureMerged, 'm2', 1));
      final miniNachReset = eng.ledger.last.amount;

      // Mit Reset deutlich mehr als der zweite Mini ohne Reset (dort greift der
      // Deckel schon), und wegen der hoeheren Qualitaet sogar etwas mehr als
      // der allererste Mini.
      expect(miniNachReset, greaterThan(zweiterMiniOhneReset));
      expect(miniNachReset, greaterThan(ersteMini));

      // Der Reset stellt Stufe 1 wieder her: Faktor 0.35^1. Die Buchung nutzt
      // die Qualitaet VOR diesem Merge (qVorher) und den neuen Qualitaets-
      // Bonus. Die Werte werden aus der Engine gelesen und mit der Formel
      // nachgerechnet — nicht hartcodiert (sonst veralten sie erneut).
      final qVorher = eng.ledger.last.formula;
      final mQ = RegExp(r'f_Q\(([0-9.]+)\)').firstMatch(qVorher);
      final q = double.parse(mQ!.group(1)!);
      const b = Balancing();
      final fQ =
          (0.5 + (q / 100) * b.qualitaetsGewicht + 0.2) * b.qualitaetsBonus(q);
      final erwartet = b.basisWert * 1.0 * fQ * b.miniPrDeckel * 0.1;
      // Die Formel zeigt die Qualitaet GERUNDET (f_Q(62.7)); die Engine rechnet
      // mit dem ungerundeten Wert. Toleranz deckt diese Anzeige-Rundung ab.
      expect(miniNachReset, closeTo(erwartet, 0.05));
      // Qualitaet: 60 + 0.32 (Mini) + 2.4 (Gross) + 0.32 (Mini) = 63.04.
      // Die Engine bucht mit ungerundeten Zwischenwerten -> 63.0502.
      expect(eng.s.quality, closeTo(63.05, 0.01));
    });

    test('Mini-Features erhoehen die Qualitaet nur minimal (0.32 vs 2.4)', () {
      // BALANCING-PASS 2026-10-02: qualitaetsErhalt 1.0 verstaerkt BEIDE
      // Zuwaechse mit (1 + q/100). Der Mini-Vorteil bleibt erhalten
      // (0.32 < 2.4), nur die absolute Hoehe steigt mit der Codebasis.
      final mini = EconomyEngine();
      mini.apply(const SimEvent(1, EventType.featureMerged, 'x', 1));
      final qMini = mini.s.quality - 60;

      final gross = EconomyEngine();
      gross.apply(const SimEvent(1, EventType.featureMerged, 'x', 3));
      final qGross = gross.s.quality - 60;

      expect(qMini, closeTo(0.2 * (1 + 60 / 100), 0.001)); // 0.32
      expect(qGross, closeTo(1.5 * (1 + 60 / 100), 0.001)); // 2.4
      expect(qMini, lessThan(qGross));
    });
  });

  group('Ereignisse (SIM-05) — Wirkung je Typ', () {
    test('bugFixed: Bug -1, Reputation +2, Einnahme size*50', () {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(openBugs: 3);
      eng.apply(const SimEvent(1, EventType.bugFixed, 'B', 2));
      expect(eng.s.openBugs, 2);
      expect(eng.s.reputation, 52);
      expect(eng.ledger.last.amount, 100);
    });

    test('bugFixed kann Bugs nicht unter 0 druecken', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugFixed, 'B', 1));
      expect(eng.s.openBugs, 0);
    });

    test('bugAged: Bug +1, Reputation -1.5, Rueckstellung negativ', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugAged, 'A', 1));
      expect(eng.s.openBugs, 1);
      expect(eng.s.reputation, 48.5);
      // BALANCING-PASS 2026-10-03: Die Rueckstellung (size*180) wird mit dem
      // Schnellzug-Risiko [Balancing.schnellzugRisiko] = 4.5 gewichtet, damit
      // der schnelle "jetzt mergen"-Weg die Nacharbeit SPUERT (die Schuldlast
      // ist die Konsequenz des Aufschubs).
      expect(eng.ledger.last.amount, -180 * const Balancing().schnellzugRisiko);
      // Balancing.alt() traegt denselben Risikofaktor 4.5 (der Pass hat ihn
      // auch dort gesetzt); der Nachweis ist also identisch -810, solange das
      // Risiko gesetzt ist. Der alte Wert -180 gilt nur bei Faktor 1.0.
      final alt = EconomyEngine(const Balancing.alt());
      alt.apply(const SimEvent(1, EventType.bugAged, 'A', 1));
      expect(alt.ledger.last.amount,
          -180 * const Balancing.alt().schnellzugRisiko);
    });

    test('reviewDone: Reviews +1, Qualitaet +0.8, keine Buchung', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.reviewDone, 'R', 1));
      expect(eng.s.reviews, 1);
      expect(eng.s.quality, closeTo(60.8, 0.001));
      expect(eng.ledger.last.amount, 0);
    });

    test('reverted: Qualitaet -3, Reputation -2, Kosten size*350', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.reverted, 'RV', 2));
      expect(eng.s.reverted, 1);
      expect(eng.s.quality, 57);
      expect(eng.s.reputation, 48);
      expect(eng.ledger.last.amount, -700);
    });

    test('ciRed setzt CI auf rot und kostet 400', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.ciRed, 'F', 1));
      expect(eng.s.ciGreen, isFalse);
      expect(eng.ledger.last.amount, -400);
    });

    test('release: Ereignis + Abnahme NUR bei gelieferter Leistung (OEK-01)',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.ciRed, 'F', 1));
      expect(eng.s.ciGreen, isFalse);
      final kasseVorher = eng.s.capital;
      // OHNE Lieferung: Das Release ist reines Ereignis — kein Geld.
      eng.apply(const SimEvent(2, EventType.release, 'v1', 1));
      expect(eng.s.ciGreen, isTrue);
      expect(eng.s.reputation, 53);
      expect(eng.s.capital, kasseVorher,
          reason: 'Ohne gelieferte Leistung zahlt der Kunde nichts (OEK-01).');
    });

    test(
        'release zahlt den Meilenstein, wenn Leistung geliefert wurde (OEK-01)',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Feature', 3));
      final vorRelease = eng.s.capital;
      eng.apply(const SimEvent(2, EventType.release, 'v1', 1));
      expect(eng.s.capital, greaterThan(vorRelease),
          reason: 'Der Kunde nimmt den Meilenstein ab und bezahlt ihn.');
      expect(eng.ledger.last.art, LedgerArt.abnahme);
    });

    test(
        'techDebt: nur die Kennzahl steigt, keine Finanzschuld, kein Zins (OEK-05)',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.techDebt, 'D', 1));
      expect(eng.s.techDebt, 4000, reason: 'Die Kennzahl waechst.');
      expect(eng.s.debt, 0, reason: 'Keine Finanzschuld (kein Kredit).');
      expect(eng.ledger.last.amount, 0);
      expect(
        eng.ledger.where((l) => l.art == LedgerArt.zins),
        isEmpty,
      );
      eng.closeDay(2);
      // Auch nach einem Tag entsteht KEIN Zins auf die technische Schuld.
      expect(
        eng.ledger.where((l) => l.art == LedgerArt.zins),
        isEmpty,
        reason: 'Technische Schuld traegt keinen Zins.',
      );
    });

    test('securityAlarm: Reputation -1, Kosten size*900', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.securityAlarm, 'S', 2));
      expect(eng.s.reputation, 49);
      expect(eng.ledger.last.amount, -1800);
    });

    test('bigOrder: Einnahme an Qualitaet UND Ruf gekoppelt, Reputation +1',
        () {
      // BALANCING-PASS 2026-10-02 (dokumentiert in lib/core/economy.dart):
      // grossauftragReputationsGewicht 1.0 haengt die Sondereinnahme zusaetzlich
      // an den Ruf. Bei Startruf 50: 2 * 2500 * (0.5 + 0.6) * (1 + 1.0 * 0.5)
      // = 2 * 2500 * 1.1 * 1.5 = 8250.
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bigOrder, 'O', 2));
      expect(eng.s.reputation, 51);
      final erwartet = 2 *
          2500 *
          (0.5 + 60 / 100) *
          (1 + const Balancing().grossauftragReputationsGewicht * 50 / 100);
      expect(eng.ledger.last.amount, closeTo(erwartet, 0.001));
      expect(eng.ledger.last.amount, closeTo(8250, 0.001));
    });

    test('featureMerged: merged-Zaehler steigt', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 2));
      expect(eng.s.merged, 1);
      expect(eng.ledger.last.amount, greaterThan(0));
    });
  });

  group('Grenzen (Clamping)', () {
    test('Reputation bleibt in [0, 100]', () {
      final eng = EconomyEngine();
      for (int i = 0; i < 60; i++) {
        eng.apply(SimEvent(i, EventType.bugFixed, 'x', 1));
      }
      expect(eng.s.reputation, 100);
    });

    test('Qualitaet bleibt in [0, 100]', () {
      final eng = EconomyEngine();
      for (int i = 0; i < 60; i++) {
        eng.apply(SimEvent(i, EventType.reverted, 'x', 1));
      }
      expect(eng.s.quality, 0);
    });

    test('Reputation faellt nicht unter 0', () {
      final eng = EconomyEngine();
      for (int i = 0; i < 60; i++) {
        eng.apply(SimEvent(i, EventType.bugAged, 'x', 1));
      }
      expect(eng.s.reputation, 0);
    });
  });

  group('Determinismus (SIM-01)', () {
    test('gleiche Ereignisfolge ergibt identisches Ergebnis', () {
      final ereignisse = [
        const SimEvent(1, EventType.featureMerged, 'a', 2),
        const SimEvent(2, EventType.reviewDone, 'b', 1),
        const SimEvent(3, EventType.bugAged, 'c', 2),
        const SimEvent(4, EventType.release, 'd', 1),
      ];
      final e1 = EconomyEngine();
      final e2 = EconomyEngine();
      for (final e in ereignisse) {
        e1.apply(e);
        e2.apply(e);
      }
      expect(e1.s.capital, e2.s.capital);
      expect(e1.s.reputation, e2.s.reputation);
      expect(e1.s.quality, e2.s.quality);
      expect(e1.s.firmenwert, e2.s.firmenwert);
    });

    test('Balancing ist konfigurierbar und wirkt', () {
      final eng = EconomyEngine(
        const Balancing(basisWert: 2000, miniPrDeckel: 0.2),
      );
      eng.apply(const SimEvent(1, EventType.featureMerged, 'x', 3));
      final standard = EconomyEngine();
      standard.apply(const SimEvent(1, EventType.featureMerged, 'x', 3));
      expect(eng.ledger.last.amount, greaterThan(standard.ledger.last.amount));
    });
  });
}
