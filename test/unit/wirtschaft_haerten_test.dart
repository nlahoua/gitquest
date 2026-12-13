// Unit-Tests fuer #93 — Wirtschaftsmodell haerten (SIM-01, SIM-03, SIM-05).
// Nagelt die drei Designentscheidungen fest:
//   1. Insolvenz ist im Firmenwert sichtbar (kein Clamp auf 0 EUR).
//   2. Tech-Debt-Zinsen laufen taeglich weiter (closeDay), Tech-Debt ist tilgbar.
//   3. Die Mini-PR-Serie ist zeitbasiert und verfaellt, der Deckel ist nicht
//      mehr durch Interleaving mit mittleren PRs umgehbar.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('#93 Insolvenz sichtbar & pruefbar', () {
    test('negatives Eigenkapital wird nicht mehr auf 0 versteckt', () {
      final e = EngineState(capital: -50000, reputation: 50, quality: 60);
      // Eigenkapital -50000 + 50*400 + 60*250 = -50000 + 35000 = -15000.
      expect(e.eigenkapital, -50000);
      expect(e.firmenwert, -15000);
      expect(e.insolvent, isTrue);
    });

    test('Engine wird nach Tagesfixkosten ohne Einnahmen insolvent', () {
      final eng = EconomyEngine();
      // 90 Tage nur Fixkosten, keine Einnahmen -> Kapital muss unter 0 fallen.
      for (int tag = 1; tag <= 90; tag++) {
        eng.closeDay(tag);
      }
      expect(eng.s.capital, lessThan(0));
      expect(eng.s.insolvent, isTrue);
    });
  });

  group('OEK-05 Tech-Debt ist keine Finanzschuld', () {
    test('ein techDebt-Event baut NUR die Kennzahl auf, keine Finanzschuld',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.techDebt, 'Schuld', 1));
      expect(eng.s.techDebt, 4000, reason: 'Die Kennzahl waechst.');
      expect(eng.s.debt, 0, reason: 'Keine Finanzschuld — kein Kredit.');
    });

    test('Tech-Debt traegt KEINEN Zins', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.techDebt, 'Schuld', 3));
      expect(eng.s.techDebt, 12000);
      for (int tag = 1; tag <= 30; tag++) {
        eng.closeDay(tag);
      }
      // Keine Zinsbuchung auf eine reine Kennzahl.
      expect(eng.ledger.where((l) => l.art == LedgerArt.zins), isEmpty,
          reason: 'Technische Schuld wird nicht verzinzt.');
    });

    test('Refactoring tilgt die Tech-Debt-Kennzahl', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.techDebt, 'Schuld', 1));
      expect(eng.s.techDebt, 4000);
      eng.apply(const SimEvent(2, EventType.refactoring, 'Aufraeumen', 1));
      expect(eng.s.techDebt, 2000); // 4000 - 1*2000
      eng.apply(const SimEvent(3, EventType.refactoring, 'Rest', 2));
      expect(eng.s.techDebt, 0,
          reason: 'Tilgung darf nicht ins Negative gehen.');
    });

    test('Refactoring erzeugt KEINEN Umsatz (kein falscher Hebel)', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.techDebt, 'Schuld', 3));
      final kapitalVorher = eng.s.capital;
      eng.apply(const SimEvent(2, EventType.refactoring, 'Aufraeumen', 1));
      expect(eng.s.capital, kapitalVorher,
          reason: 'OEK-12: Refactoring ist keine Einnahmequelle.');
    });
  });

  group('#93 Mini-PR-Serie ist zeitbasiert', () {
    test(
        'Serie verfaellt, wenn der naechste Mini-PR ausserhalb des Fensters liegt',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'm1', 1));
      final ersterMini = eng.ledger.last.amount;

      // Tag 20 liegt weit ausserhalb des Fensters (Default 3 Tage):
      // die Serie muss wieder bei Stufe 1 beginnen.
      eng.apply(const SimEvent(20, EventType.featureMerged, 'm2', 1));
      final nachPause = eng.ledger.last.amount;

      // Bei gleichem Zustand muss der Betrag wieder dem ersten Mini entsprechen.
      expect(nachPause, closeTo(ersterMini + 0.2 * 51.0 * 0.35 * 0.1, 0.5),
          reason: 'Nach einer Pause greift wieder Stufe 1, nicht Stufe 2.');
    });

    test('Mini-PRs an aufeinanderfolgenden Tagen deckeln weiter', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'm1', 1));
      final v1 = eng.ledger.last.amount;
      eng.apply(const SimEvent(2, EventType.featureMerged, 'm2', 1));
      final v2 = eng.ledger.last.amount;
      expect(v2, lessThan(v1), reason: 'Innerhalb des Fensters degressiv.');
    });

    test('Interleaving mit Medium-PRs hebelt den Deckel nicht mehr aus', () {
      // Vorher: Medium-PR setzte _streak auf 0 zurueck -> 5x (Mini + Medium)
      // brachten > 1000 EUR. Jetzt zaehlt die Serie zeitbasiert weiter.
      final eng = EconomyEngine();
      for (int i = 0; i < 5; i++) {
        eng.apply(SimEvent(i * 2 + 1, EventType.featureMerged, 'Mini $i', 1));
        eng.apply(SimEvent(i * 2 + 2, EventType.featureMerged, 'Medium $i', 2));
      }
      final miniSumme = eng.ledger
          .where((l) => l.cause.contains('Mini'))
          .fold<double>(0, (a, l) => a + l.amount);
      final miniBetraege = eng.ledger
          .where((l) => l.cause.contains('Mini'))
          .map((l) => l.amount)
          .toList();
      // Ohne den Fix (Medium-PR setzte die Serie zurueck) waeren alle 5 Minis
      // gleich hoch wie der erste. Jetzt muss jeder Mini nach dem ersten
      // durch den degressiven Deckel unter dem Wert OHNE Deckel liegen.
      //
      // BALANCING-PASS 2026-10-02: der volle Mini-Satz (Deckel-Stufe 1)
      // enthaelt jetzt auch den Qualitaets-Bonus. Der Wert wird deshalb aus
      // der aktuellen [Balancing] abgeleitet statt als Konstante gepflegt.
      const b = Balancing();
      const qAtStart = 60.0;
      final fQ = (0.5 + (qAtStart / 100) * b.qualitaetsGewicht + 0.2) *
          b.qualitaetsBonus(qAtStart);
      final ohneDeckel = b.basisWert * 1.0 * fQ * 1 * 0.1;
      for (int i = 1; i < miniBetraege.length; i++) {
        expect(miniBetraege[i], lessThan(ohneDeckel),
            reason: 'Mini-PR $i darf nicht zum vollen Satz verguetet werden.');
      }
      // Der Reset-Exploit haette jeden Mini auf Stufe 1 gehoben.
      expect(miniSumme, lessThan(ohneDeckel * 5));
    });
  });

  group('#117 Tech-Debt-Zins ist ein Jahreszins', () {
    test(
        '10.000 EUR Finanzschuld ueber 365 Tage ergeben ~400 EUR Zins (4 % p. a.)',
        () {
      final eng = EconomyEngine();
      // OEK-05: Verzinst wird nur die FINANZSCHULD. Sie wird hier direkt
      // gesetzt (die technische Schuld traegt keinen Zins mehr).
      eng.s.setzeFuerEngine(debt: 10000);
      expect(eng.s.debt, 10000);

      for (int tag = 1; tag <= 365; tag++) {
        eng.closeDay(tag);
      }
      final zinsen = eng.ledger
          .where((l) => l.art == LedgerArt.zins)
          .fold<double>(0, (a, l) => a + l.amount);
      // 10.000 EUR * 4 % = 400 EUR Zins ueber ein Jahr.
      expect(-zinsen, closeTo(400, 1));
    });

    test('beim Entstehen der Schuld wird kein Zins vorab gebucht', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.techDebt, 'Schuld', 1));
      // Nur die Kredit-Buchung, kein Zins (der kommt taeglich in closeDay).
      expect(
        eng.ledger.where((l) => l.cause == 'Tech-Debt-Zins'),
        isEmpty,
        reason: 'Der Jahreszins darf nicht zusaetzlich vorab berechnet werden.',
      );
      expect(eng.ledger.single.amount, 0);
    });
  });

  group('#93 Balancing bleibt konfigurierbar (SIM-01)', () {
    test('Fenster und Fixkosten sind einstellbar', () {
      const b = Balancing(miniSerieFensterTage: 0, tagesFixkosten: 0);
      final eng = EconomyEngine(b);
      eng.closeDay(1);
      expect(eng.ledger, isEmpty, reason: 'Ohne Fixkosten keine Buchung.');

      eng.apply(const SimEvent(1, EventType.featureMerged, 'm1', 1));
      eng.apply(const SimEvent(2, EventType.featureMerged, 'm2', 1));
      // Fenster 0: jeder Mini-PR ist wieder Stufe 1.
      expect(eng.ledger.last.amount,
          closeTo(eng.ledger.first.amount + 0.2 * 51.0 * 0.35 * 0.1, 0.5));
    });
  });
}
