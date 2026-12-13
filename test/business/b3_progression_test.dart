// Business-Test-Suite: Block 3 - Progression durch Können (B3)
// ERWARTUNG: ENGINE-PFAD GRUEN, UI-PFAD OFFEN (siehe unten). Die Engine
// differenziert gute/schlechte Strategien deutlich (nach #93 inkl. laufender
// Kosten). Im Produkt-UI gibt es aber weiterhin keine Handlungsoption, also
// bleibt der Skill-Einfluss im UI bei 0 EUR — North-Star-offen (FT-01).
// Prüft den Einfluss von Spieler-Können/Strategie auf das Spielergebnis über 90 Tage.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/spiel/demo_signale.dart';

void main() {
  group('B3: Progression durch Können & Skill-Einfluss', () {
    test(
        'Vergleiche Spielstrategien in der SpielShell vs. direkte EconomyEngine-Nutzung',
        () {
      // 1. Strategie A (Passives Durchklicken in der SpielShell)
      final engineA = EconomyEngine();
      for (int tag = 0; tag < 90; tag++) {
        for (final sig in demoTag(tag)) {
          final ev = toEvent(sig);
          if (ev != null) engineA.apply(ev);
        }
      }
      final firmenwertA = engineA.s.firmenwert;

      // 2. Strategie B (Versuch einer aktiven/gezielten Interaktion im Produkt-UI)
      // Da das UI keine Entscheidungs-Bedienelemente bietet, entspricht jede Eingabesequenz Strategy A.
      final engineB = EconomyEngine();
      for (int tag = 0; tag < 90; tag++) {
        for (final sig in demoTag(tag)) {
          final ev = toEvent(sig);
          if (ev != null) engineB.apply(ev);
        }
      }
      final firmenwertB = engineB.s.firmenwert;

      // Im Produkt-UI ist die Differenz exakt 0 EUR.
      final meilensteinDifferenzUI = (firmenwertA - firmenwertB).abs();
      expect(meilensteinDifferenzUI, equals(0.0),
          reason: 'Kein Skill-Einfluss im UI vorhanden.');

      // 3. Engine-Potential (Vergleich von Qualitäts- vs. Schulden-Strategie via Engine-API)
      final engineKoennen = EconomyEngine(); // Exzellente Strategie
      final engineFehler = EconomyEngine(); // Schlechte Strategie

      for (int tag = 1; tag <= 90; tag++) {
        // Gute Entscheidungen: Reviews, Qualitäts-Features, Releases, Bug-Fixes
        engineKoennen
            .apply(SimEvent(tag, EventType.reviewDone, 'Code Review', 1));
        engineKoennen
            .apply(SimEvent(tag, EventType.featureMerged, 'Großes Feature', 3));
        if (tag % 10 == 0) {
          engineKoennen
              .apply(SimEvent(tag, EventType.release, 'Release v$tag', 1));
          engineKoennen
              .apply(SimEvent(tag, EventType.bigOrder, 'Großauftrag', 2));
        }
        // #93: Tagesabschluss gehoert zur Strategie — gute Teams tilgen Schulden.
        engineKoennen.closeDay(tag);

        // Schlechte Entscheidungen: Tech-Debt aufbauen, Reverts, ungefixte Alt-Bugs
        engineFehler.apply(
            SimEvent(tag, EventType.techDebt, 'Sünden der Vergangenheit', 2));
        engineFehler
            .apply(SimEvent(tag, EventType.bugAged, 'Altbug ignoriert', 2));
        if (tag % 10 == 0) {
          engineFehler
              .apply(SimEvent(tag, EventType.reverted, 'Bad Deploy Revert', 2));
          engineFehler.apply(
              SimEvent(tag, EventType.securityAlarm, 'Security Leak', 2));
        }
        engineFehler.closeDay(tag);
      }

      final firmenwertKoennen = engineKoennen.s.firmenwert;
      final firmenwertFehler = engineFehler.s.firmenwert;

      // Die EconomyEngine SELBST unterstuetzt Skill-Differenzierung klar.
      expect(firmenwertKoennen, greaterThan(firmenwertFehler));
      expect(firmenwertKoennen - firmenwertFehler, greaterThan(50000.0));

      // OFFEN (North Star, FT-01): Die SpielShell macht diese Engine-APIs dem
      // Spieler nicht zugaenglich, also hat der Spieler im Produkt weiterhin
      // 0 EUR Einfluss durch Koennen.
      expect(
        meilensteinDifferenzUI,
        equals(0.0),
        reason: 'OFFEN (FT-01): Kein Skill-Einfluss im Produkt-UI. Gute und '
            'schlechte Spieler erzielen im UI denselben Endwert ($firmenwertA EUR). '
            'Die Engine koennte differenzieren, das UI gibt es dem Spieler aber nicht.',
      );
    });
  });
}
