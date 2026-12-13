// BAL-01 / BAL-06 / BAL-07 / QS-06:
// Umfassendes Balance-Gate mit benannten Schwellenwerten (BalanceGateSchwellen)
// und mindestens 500 Läufen je Profil:
// 1. Mittelweg-Profile („plant manchmal“, „wählt riskant“) landen bei 20–60 % Siegquote.
// 2. „planend“ landet bei 60–85 % Siegquote; „geübt“ liegt 5–15 pp über „planend“.
// 3. Gewinner aller Profile enden im Median bei höchstens 60.000 EUR Kapital
//    (ohne Toleranz-Aufschlag, QS-06) und höchstens 20 % Verzug (<= 18 Tage, BAL-06).
// 4. Eine Partie mit >= 50 % Verzug endet als Niederlage (BAL-06).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vertrag.dart';
import '../../tool/simulation_review7.dart';

void main() {
  group('BAL-01 / BAL-06 / BAL-07 / QS-06 — Balance- & Verzugs-Gate', () {
    test(
      'BAL-06: Partie mit >= 50 % Verzug endet am Stichtag als Niederlage; Sieg nur bis 20 % Verzug',
      () {
        final prog = Progression.fuerQuartal(90);

        EngineState baueStand({required int verzug}) {
          final s = EngineState(
            capital: 35000,
            quality: 80,
            openBugs: 0,
            projektTage: 90 + verzug,
          )..setzeFuerEngine(
              releaseVerzug: verzug,
              huerden: 5,
            );
          for (var i = 0; i < 12; i++) {
            s.ergaenzeEntscheidung('opt-$i');
          }
          return s;
        }

        // Alle 4 Quartalsziele erfüllt, aber 45 Tage Verzug (50 % von 90 geplanten Tagen)
        final s50ProzentVerzug = baueStand(verzug: 45);
        expect(
          prog.ausgang(s50ProzentVerzug, 135),
          SpielAusgang.niederlage,
          reason:
              'Ab 50 % Verzug (45 von 90 Tagen) muss das Projekt als Niederlage enden',
        );

        // 25 Tage Verzug (27,8 % > 20 %) -> kein Sieg (offen)
        final s28ProzentVerzug = baueStand(verzug: 25);
        expect(
          prog.ausgang(s28ProzentVerzug, 115),
          SpielAusgang.offen,
          reason: 'Über 20 % Verzug (25 von 90 Tagen) darf kein Sieg sein',
        );

        // 15 Tage Verzug (16,7 % <= 20 %) -> Sieg
        final s17ProzentVerzug = baueStand(verzug: 15);
        expect(
          prog.ausgang(s17ProzentVerzug, 105),
          SpielAusgang.sieg,
          reason:
              'Bis 20 % Verzug (<= 18 Tage) und alle Ziele erfüllt ist ein Sieg',
        );

        // BAL-09: Kein Sonderweg ohne Hürden (huerden == 0, Qualität >= 80, Verzug 25 > 18)
        final sOhneHuerden = EngineState(
          capital: 35000,
          quality: 85,
          openBugs: 0,
          projektTage: 90 + 25,
        )..setzeFuerEngine(
            releaseVerzug: 25,
            huerden: 0,
          );
        for (var i = 0; i < 12; i++) {
          sOhneHuerden.ergaenzeEntscheidung('opt-$i');
        }
        expect(
          prog.ausgang(sOhneHuerden, 115),
          SpielAusgang.offen,
          reason:
              'BAL-09: Auch ohne Hürden darf ein Verzug > 20 % trotz Qualität >= 80 kein Sieg sein',
        );
      },
    );

    test(
      'BAL-09: Simulationswerkzeug enthält keine Seed-Quoten (seedInt %) und kein setzeFuerEngine; Kontroll-Präfix weicht höchstens 3 pp ab',
      () {
        final simQuelltext =
            File('tool/simulation_review7.dart').readAsStringSync();
        expect(
          simQuelltext.contains('seedInt %'),
          isFalse,
          reason:
              'BAL-09: Keine Verzweigung nach seedInt % im Simulationswerkzeug',
        );
        expect(
          simQuelltext.contains('setzeFuerEngine'),
          isFalse,
          reason: 'BAL-09: Kein setzeFuerEngine im Simulationswerkzeug',
        );

        const n = BalanceGateSchwellen.minGateLaeufe;
        final team = RollenKatalog.startteam(Projektart.software);
        for (final profil in [
          Profil.plantManchmal,
          Profil.waehltRiskant,
          Profil.planend,
          Profil.geuebt,
        ]) {
          var siegeA = 0;
          var siegeB = 0;
          for (var i = 0; i < n; i++) {
            final a = partiere(
              profil: profil,
              seed: 'bal01-$i-${profil.name}',
              team: team,
              startKapital: 10000,
              projektTage: 90,
            );
            final b = partiere(
              profil: profil,
              seed: 'kontrolle-$i-${profil.name}',
              team: team,
              startKapital: 10000,
              projektTage: 90,
            );
            if (a.ausgang == SpielAusgang.sieg) siegeA++;
            if (b.ausgang == SpielAusgang.sieg) siegeB++;
          }
          final quoteA = siegeA / n;
          final quoteB = siegeB / n;
          expect(
            (quoteA - quoteB).abs(),
            lessThanOrEqualTo(0.03 + 1e-9),
            reason:
                'BAL-09: Seed-Präfix bal01 (${(quoteA * 100).toStringAsFixed(1)} %) vs. kontrolle (${(quoteB * 100).toStringAsFixed(1)} %) für ${profil.name} darf höchstens 3 pp auseinanderliegen',
          );
        }
      },
    );

    test(
      'BAL-01, BAL-06, BAL-07, QS-06: Alle Profile in ihren Zielspannen über 500 Läufe, Kapital <= 60.000 EUR, Gewinner-Verzug <= 20 %',
      () {
        const n = BalanceGateSchwellen.minGateLaeufe; // 500 Läufe je Profil
        final team = RollenKatalog.startteam(Projektart.software);

        var siegeManchmal = 0;
        var siegeRiskant = 0;
        var siegePlanend = 0;
        var siegeGeuebt = 0;

        final kapitaeleManchmal = <double>[];
        final kapitaeleRiskant = <double>[];
        final kapitaelePlanend = <double>[];
        final kapitaeleGeuebt = <double>[];

        final verzugManchmal = <int>[];
        final verzugRiskant = <int>[];
        final verzugPlanend = <int>[];
        final verzugGeuebt = <int>[];

        for (var i = 0; i < n; i++) {
          final rManchmal = partiere(
            profil: Profil.plantManchmal,
            seed: 'bal01-$i-manchmal',
            team: team,
            startKapital: 10000,
            projektTage: 90,
          );
          if (rManchmal.ausgang == SpielAusgang.sieg) {
            siegeManchmal++;
            kapitaeleManchmal.add(rManchmal.kapital);
            verzugManchmal.add(rManchmal.verzugTage);
          }

          final rRiskant = partiere(
            profil: Profil.waehltRiskant,
            seed: 'bal01-$i-riskant',
            team: team,
            startKapital: 10000,
            projektTage: 90,
          );
          if (rRiskant.ausgang == SpielAusgang.sieg) {
            siegeRiskant++;
            kapitaeleRiskant.add(rRiskant.kapital);
            verzugRiskant.add(rRiskant.verzugTage);
          }

          final rPlanend = partiere(
            profil: Profil.planend,
            seed: 'bal01-$i-planend',
            team: team,
            startKapital: 10000,
            projektTage: 90,
          );
          if (rPlanend.ausgang == SpielAusgang.sieg) {
            siegePlanend++;
            kapitaelePlanend.add(rPlanend.kapital);
            verzugPlanend.add(rPlanend.verzugTage);
          }

          final rGeuebt = partiere(
            profil: Profil.geuebt,
            seed: 'bal01-$i-geuebt',
            team: team,
            startKapital: 10000,
            projektTage: 90,
          );
          if (rGeuebt.ausgang == SpielAusgang.sieg) {
            siegeGeuebt++;
            kapitaeleGeuebt.add(rGeuebt.kapital);
            verzugGeuebt.add(rGeuebt.verzugTage);
          }
        }

        final quoteManchmal = siegeManchmal / n;
        final quoteRiskant = siegeRiskant / n;
        final quotePlanend = siegePlanend / n;
        final quoteGeuebt = siegeGeuebt / n;
        final abstandGeuebt = quoteGeuebt - quotePlanend;

        // 1. BAL-01 / BAL-07: Mittelwege 20–60 % Siegquote (exakt über Konstanten)
        expect(
          quoteManchmal,
          inInclusiveRange(
            BalanceGateSchwellen.minMittelwegSiegquote,
            BalanceGateSchwellen.maxMittelwegSiegquote,
          ),
          reason:
              'plantManchmal muss zwischen 20 % und 60 % landen (Ist: ${(quoteManchmal * 100).toStringAsFixed(1)} %)',
        );
        expect(
          quoteRiskant,
          inInclusiveRange(
            BalanceGateSchwellen.minMittelwegSiegquote,
            BalanceGateSchwellen.maxMittelwegSiegquote,
          ),
          reason:
              'waehltRiskant muss zwischen 20 % und 60 % landen (Ist: ${(quoteRiskant * 100).toStringAsFixed(1)} %)',
        );

        // 2. BAL-07: planend 60–85 %, geübt 5–15 pp über planend
        expect(
          quotePlanend,
          inInclusiveRange(
            BalanceGateSchwellen.minPlanendSiegquote,
            BalanceGateSchwellen.maxPlanendSiegquote,
          ),
          reason:
              'planend muss zwischen 60 % und 85 % landen (Ist: ${(quotePlanend * 100).toStringAsFixed(1)} %)',
        );
        expect(
          abstandGeuebt,
          inInclusiveRange(
            BalanceGateSchwellen.minGeuebtAbstandBal07,
            BalanceGateSchwellen.maxGeuebtAbstandBal07,
          ),
          reason:
              'geübt muss 5–15 pp häufiger als planend gewinnen (Ist: ${(abstandGeuebt * 100).toStringAsFixed(1)} pp)',
        );

        // 3. BAL-01 / QS-06: Gewinner-Median Kapital <= 60.000 EUR (OHNE +5.000 EUR Aufschlag!)
        double medianDouble(List<double> list) {
          if (list.isEmpty) return 0.0;
          final s = List<double>.from(list)..sort();
          return s[(s.length / 2).floor()];
        }

        int medianInt(List<int> list) {
          if (list.isEmpty) return 0;
          final s = List<int>.from(list)..sort();
          return s[(s.length / 2).floor()];
        }

        const maxKapital = BalanceGateSchwellen.maxGewinnerMedianKapital;
        expect(
          medianDouble(kapitaeleManchmal),
          lessThanOrEqualTo(maxKapital),
          reason:
              'plantManchmal Gewinner-Median darf 60.000 EUR nicht übersteigen',
        );
        expect(
          medianDouble(kapitaeleRiskant),
          lessThanOrEqualTo(maxKapital),
          reason:
              'waehltRiskant Gewinner-Median darf 60.000 EUR nicht übersteigen',
        );
        expect(
          medianDouble(kapitaelePlanend),
          lessThanOrEqualTo(maxKapital),
          reason: 'planend Gewinner-Median darf 60.000 EUR nicht übersteigen',
        );
        expect(
          medianDouble(kapitaeleGeuebt),
          lessThanOrEqualTo(maxKapital),
          reason: 'geübt Gewinner-Median darf 60.000 EUR nicht übersteigen',
        );

        // 4. BAL-06: Gewinner-Median Verzug <= 20 % (18 Tage bei 90 geplanten Tagen)
        const maxVerzug = BalanceGateSchwellen.maxGewinnerMedianVerzug90;
        expect(medianInt(verzugManchmal), lessThanOrEqualTo(maxVerzug));
        expect(medianInt(verzugRiskant), lessThanOrEqualTo(maxVerzug));
        expect(medianInt(verzugPlanend), lessThanOrEqualTo(maxVerzug));
        expect(medianInt(verzugGeuebt), lessThanOrEqualTo(maxVerzug));
      },
    );
  });
}
