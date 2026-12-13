// Tests fuer SD-06 — Investitionen als Spielzug.
//
// WAS HIER GEPRUEFT WIRD — und warum:
//   Die Anforderung verlangt, dass jede Investition eine NACHWEISBARE Wirkung
//   hat — „nicht nur im UI behauptet". Deshalb misst jeder Test einen Wert
//   VORHER und NACHHER am echten Spielzustand:
//     * Fixkosten: die naechste Fixkosten-Buchung ist NACH der Investition
//       kleiner als VORHER.
//     * Tempo/Qualitaet: der Qualitaets-Wert steigt messbar.
//     * Reputation: der Reputations-Wert steigt messbar.
//     * Debt: die Schulden sinken messbar.
//   Der Test rechnet die Wirkung also am Spielstand nach, statt sie zu
//   glauben.
//
// Determinismus (SIM-01): keine Zeit, kein Random — dieselbe Investition
// ergibt immer dasselbe.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/investitionen.dart';

void main() {
  group('SD-06 · Katalog', () {
    test('es gibt mindestens drei Investitionstypen', () {
      final liste = InvestitionsKatalog.fuer(10);
      expect(liste.length, greaterThanOrEqualTo(3));
      // Jeder Typ ist genau einmal vertreten.
      final arten = liste.map((i) => i.art).toSet();
      expect(arten.length, liste.length);
    });

    test('jede Investition nennt Kosten UND eine Wirkung', () {
      for (final inv in InvestitionsKatalog.fuer(10)) {
        expect(inv.kosten, greaterThan(0), reason: '${inv.titel} ohne Kosten');
        final w = inv.wirkung;
        final hatWirkung = w.fixkostenNachlass > 0 ||
            w.qualitaet != 0 ||
            w.reputation != 0 ||
            w.debtTilgung > 0;
        expect(hatWirkung, isTrue, reason: '${inv.titel} ohne Wirkung');
      }
    });

    test('fuer(tag) ist deterministisch (SIM-01)', () {
      final a = InvestitionsKatalog.fuer(7);
      final b = InvestitionsKatalog.fuer(7);
      for (var i = 0; i < a.length; i++) {
        expect(a[i].id, b[i].id);
        expect(a[i].kosten, b[i].kosten);
        expect(a[i].wirkungSatz, b[i].wirkungSatz);
      }
    });
  });

  group('SD-06 · Werkzeuge senken die Fixkosten DAUERHAFT', () {
    test('Vorher/Nachher: naechste Fixkostenbuchung kleiner', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      final inv = InvestitionsKatalog.werkzeuge(1);

      // VORHER: einen Tag schliessen und die Fixkosten messen.
      eng.closeDay(1);
      final vorher = eng.ledger
          .where((b) => b.art == LedgerArt.fixkosten)
          .fold(0.0, (s, b) => s + b.amount);
      expect(vorher, lessThan(0), reason: 'Fixkosten sind eine Ausgabe.');

      // Investieren (bucht Kapital -Kosten, setzt den Nachlass).
      expect(eng.investiere(inv, investieren: true), isTrue);
      expect(eng.s.fixkostenNachlass, inv.wirkung.fixkostenNachlass);

      // NACHHER: den naechsten Tag schliessen und erneut messen.
      final vorherFixkosten = eng.ledger
          .where((b) => b.art == LedgerArt.fixkosten)
          .fold(0.0, (s, b) => s + b.amount);
      eng.closeDay(2);
      final nachherFixkosten = eng.ledger
          .where((b) => b.art == LedgerArt.fixkosten)
          .fold(0.0, (s, b) => s + b.amount);
      final tag2 = nachherFixkosten - vorherFixkosten;

      // Tag 2 kostet WENIGER als Tag 1 — der Nachlass wirkt wirklich.
      expect(tag2, greaterThan(vorher),
          reason: 'Nachlass macht Tag 2 billiger als Tag 1 '
              '(weniger negativ).');
      expect(tag2 - vorher, closeTo(inv.wirkung.fixkostenNachlass, 0.01));
    });

    test('Nachlass ist aufsummierbar und nie negativ', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      eng.investiere(InvestitionsKatalog.werkzeuge(1), investieren: true);
      eng.investiere(InvestitionsKatalog.werkzeuge(5), investieren: true);
      expect(eng.s.fixkostenNachlass, closeTo(120, 0.01));
    });
  });

  group('SD-06 · Weiterbildung hebt Qualitaet und Reputation', () {
    test('Vorher/Nachher messbar', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      final qVorher = eng.s.quality;
      final rVorher = eng.s.reputation;

      final inv = InvestitionsKatalog.weiterbildung(3);
      expect(eng.investiere(inv, investieren: true), isTrue);

      expect(eng.s.quality, greaterThan(qVorher));
      expect(eng.s.reputation, greaterThan(rVorher));
      expect(eng.s.quality - qVorher, closeTo(inv.wirkung.qualitaet, 0.01));
      expect(eng.s.reputation - rVorher, closeTo(inv.wirkung.reputation, 0.01));
    });
  });

  group('SD-06 · Testinfrastruktur hebt Qualitaet und tilgt Tech-Debt', () {
    test('Vorher/Nachher: Tech-Debt sinkt, Qualitaet steigt', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      // OEK-05 (Review 5): Die Testinfrastruktur tilgt TECHNISCHE Schuld —
      // eine Kennzahl. Die FINANZSCHULD (debt) bleibt unberuehrt; deshalb
      // wird techDebt gesetzt und geprueft.
      eng.s.setzeFuerEngine(techDebt: 5000);
      final debtVorher = eng.s.techDebt;
      final qVorher = eng.s.quality;

      final inv = InvestitionsKatalog.testinfrastruktur(4);
      expect(eng.investiere(inv, investieren: true), isTrue);

      expect(eng.s.techDebt, lessThan(debtVorher));
      expect(
          debtVorher - eng.s.techDebt, closeTo(inv.wirkung.debtTilgung, 0.01));
      expect(eng.s.quality, greaterThan(qVorher));
    });
  });

  group('SD-06 · Markenaufbau hebt die Reputation', () {
    test('Vorher/Nachher messbar', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      final rVorher = eng.s.reputation;
      final inv = InvestitionsKatalog.markenaufbau(6);
      expect(eng.investiere(inv, investieren: true), isTrue);
      expect(eng.s.reputation - rVorher, closeTo(inv.wirkung.reputation, 0.01));
    });
  });

  group('SD-06 · Kosten und Guard', () {
    test('Investieren kostet Kapital (Kosten heute)', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      final vorher = eng.s.capital;
      final inv = InvestitionsKatalog.werkzeuge(1);
      eng.investiere(inv, investieren: true);
      expect(eng.s.capital, closeTo(vorher - inv.kosten, 0.01));
    });

    test('doppelte Investition wird abgewehrt (Guard)', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      final inv = InvestitionsKatalog.werkzeuge(1);
      expect(eng.investiere(inv, investieren: true), isTrue);
      expect(eng.investiere(inv, investieren: true), isFalse,
          reason: 'Derselbe Guard wie bei Entscheidungen.');
      // Der Nachlass darf NICHT doppelt gesetzt worden sein.
      expect(eng.s.fixkostenNachlass,
          closeTo(inv.wirkung.fixkostenNachlass, 0.01));
    });

    test('Nicht investieren laesst den Zustand unveraendert', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      final kapitalVorher = eng.s.capital;
      final nachlassVorher = eng.s.fixkostenNachlass;
      final inv = InvestitionsKatalog.werkzeuge(1);
      expect(eng.investiere(inv, investieren: false), isTrue);
      expect(eng.s.capital, kapitalVorher);
      expect(eng.s.fixkostenNachlass, nachlassVorher);
    });

    test('die Wahl steht im Hauptbuch (SIM-02)', () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      eng.investiere(InvestitionsKatalog.markenaufbau(2), investieren: true);
      // OEK-10: Eine Investition wird AKTIVIERT (Geld ohne Aufwand) — die
      // Zeile nennt die Investitionsart im Anzeigetext, traegt aber die
      // eigene Buchungsart [LedgerArt.aktivierung].
      expect(
        eng.ledger.any((b) =>
            b.art == LedgerArt.aktivierung && b.cause.contains('Markenaufbau')),
        isTrue,
      );
    });
  });
}
