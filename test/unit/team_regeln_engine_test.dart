// SD-01: Team-Regeln wirken TAEGLICH in der Engine (closeDay).
//
// ABNAHME: Zwei Partien mit GLEICHEM Seed und VERSCHIEDENEN Regeln enden mit
// UNTERSCHIEDLICHEM Kapital. Dieser Test faehrt beide Regel-SAETZE auf
// demselben deterministischen Tagesverlauf und vergleicht den Kapitalstand.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/team_regeln.dart';

/// Baut eine Engine, spielt [tage] Arbeitstage und liefert das Kapital.
///
/// Der Tagesverlauf ist bewusst trivial und DETERMINISTISCH: es gibt keine
/// Zufallselemente. Der einzige Unterschied zwischen den Laeufen ist der
/// Regelsatz — damit misst der Test genau die Regelwirkung (SIM-01).
double _partie(TeamRegelsatz regeln, {int tage = 10}) {
  final eng = EconomyEngine(const Balancing(), 10000);
  eng.teamRegelnWirkung = (day) {
    final w = regeln.tagesWirkung(hatMerge: true);
    final hatWirkung = w.kapital != 0 ||
        w.qualitaet != 0 ||
        w.reputation != 0 ||
        w.bugs != 0 ||
        w.techDebt != 0;
    if (!hatWirkung) return null;
    return TeamTagesWirkung(
      kapital: w.kapital,
      qualitaet: w.qualitaet,
      reputation: w.reputation,
      bugs: w.bugs,
      techDebt: w.techDebt,
      formel: 'Haltung',
    );
  };
  for (int t = 1; t <= tage; t++) {
    eng.closeDay(t);
  }
  return eng.s.capital;
}

void main() {
  group('SD-01 — Regeln wirken taeglich in closeDay', () {
    test('gleicher Seed + verschiedene Regeln -> verschiedenes Kapital', () {
      final gruendlich = TeamRegelsatz.standard(); // alle drei gruendlich
      final schnell = TeamRegelsatz.aus({
        Regelart.merge: RegelHaltung.schnell,
        Regelart.bug: RegelHaltung.schnell,
        Regelart.review: RegelHaltung.schnell,
      });

      final kapitalGruendlich = _partie(gruendlich);
      final kapitalSchnell = _partie(schnell);

      expect(kapitalSchnell, isNot(equals(kapitalGruendlich)),
          reason: 'Verschiedene Regeln muessen zu verschiedenem Kapital '
              'fuehren — sonst wirken sie nicht.');
      expect(kapitalSchnell, greaterThan(kapitalGruendlich),
          reason: 'Die schnelle Haltung nimmt heute mehr ein (dafuer '
              'Qualitaet/Ruf/Debt als Preis).');
    });

    test('die gebuchten Team-Regel-Betraege summieren sich zur Tageswirkung',
        () {
      final schnell = TeamRegelsatz.aus({
        Regelart.merge: RegelHaltung.schnell,
        Regelart.bug: RegelHaltung.schnell,
        Regelart.review: RegelHaltung.schnell,
      });
      final eng = EconomyEngine(const Balancing(), 10000);
      eng.teamRegelnWirkung = (day) {
        final w = schnell.tagesWirkung(hatMerge: true);
        return TeamTagesWirkung(
          kapital: w.kapital,
          qualitaet: w.qualitaet,
          reputation: w.reputation,
          bugs: w.bugs,
          techDebt: w.techDebt,
          formel: 'Haltung',
        );
      };
      for (int t = 1; t <= 10; t++) {
        eng.closeDay(t);
      }
      // Der Kapital-Effekt einer Regel steckt direkt in ihrer eigenen Zeile.
      // (Ein Vergleich des Endkapitals enthielte ZUSaETZLICH den Tech-Debt-
      // Zins, der auf die veraenderte Schuld folgt — das ist gewollt, aber
      // kein reiner Regel-Effekt.)
      final summe = eng.ledger
          .where((l) => l.art == LedgerArt.teamRegel)
          .fold<double>(0, (s, l) => s + l.amount);
      final erwartet = schnell.tagesWirkung(hatMerge: true).kapital * 10;
      expect(summe, closeTo(erwartet, 0.001));
    });

    test('ohne verdrahtete Regeln bleibt der Tag bitgleich (Bestandsschutz)',
        () {
      final eng = EconomyEngine(const Balancing(), 10000);
      // Kein teamRegelnWirkung-Callback -> keine Team-Regel-Zeile.
      for (int t = 1; t <= 5; t++) {
        eng.closeDay(t);
      }
      final teamZeilen =
          eng.ledger.where((l) => l.art == LedgerArt.teamRegel).toList();
      expect(teamZeilen, isEmpty);
    });

    test('die Regelwirkung steht als eigene Zeile im Hauptbuch', () {
      final schnell = TeamRegelsatz.aus({
        Regelart.merge: RegelHaltung.schnell,
        Regelart.bug: RegelHaltung.schnell,
        Regelart.review: RegelHaltung.schnell,
      });
      final eng = EconomyEngine(const Balancing(), 10000);
      eng.teamRegelnWirkung = (day) {
        final w = schnell.tagesWirkung(hatMerge: true);
        return TeamTagesWirkung(
          kapital: w.kapital,
          qualitaet: w.qualitaet,
          reputation: w.reputation,
          bugs: w.bugs,
          techDebt: w.techDebt,
          formel: 'Haltung',
        );
      };
      eng.closeDay(1);
      final zeile = eng.ledger.firstWhere((l) => l.art == LedgerArt.teamRegel);
      expect(zeile.amount, greaterThan(0));
    });

    test('die Merge-Regel wirkt nur, wenn ein Merge anstand', () {
      final regeln = TeamRegelsatz.aus({
        Regelart.merge: RegelHaltung.schnell,
      });
      final mitMerge = regeln.tagesWirkung(hatMerge: true).kapital;
      final ohneMerge = regeln.tagesWirkung(hatMerge: false).kapital;
      // Die bug/review-Regeln sind standard (gruendlich) und wirken immer;
      // der MERGE-Anteil (+600) faellt ohne Merge weg.
      expect(mitMerge - ohneMerge, 600);
    });
  });
}
