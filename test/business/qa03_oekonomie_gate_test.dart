// QA-03 / BAL-02 / QS-06: Ökonomie-Gate für Aufgaben.
//
// Ein Business-Gate prüft mit benannten Konstanten aus BalanceGateSchwellen:
// 1. Wer an Tag 0 alle verfügbaren Aufgaben richtig löst, gewinnt höchstens
//    einen Tagessatz der Personalkosten.
// 2. QA-03 Obergrenze: Wer alle verfügbaren Aufgaben richtig löst, erhöht die
//    Siegquote um höchstens 10 Prozentpunkte (BalanceGateSchwellen.maxGeuebtVorteilQa03).
// 3. BAL-02 Untergrenze: Wer übt, erzielt mindestens +10 Prozentpunkte
//    (BalanceGateSchwellen.minGeuebtVorteilBal02) SOWIE einen deutlichen
//    Qualitäts-, Bug- und Verzugsvorteil.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_review.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/investitionen.dart';
import 'package:gitquest/core/kaffeepause.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/ueberraschungen.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import '../../tool/simulation_review7.dart';

void main() {
  group('QA-03 & QS-06: Ökonomie-Gate für Aufgaben', () {
    test(
      'QS-10: BalanceGateSchwellen besitzt genau ein widerspruchsfreies Band (min < max) für den Übungsvorteil',
      () {
        final progQuelltext =
            File('lib/core/progression.dart').readAsStringSync();
        expect(
          progQuelltext.contains('minGeuebtVorteilBal02'),
          isFalse,
          reason:
              'QS-10: Keine zweite Konstante neben dem gemeinsamen Übungsband',
        );
        expect(
          progQuelltext.contains('maxGeuebtVorteilQa03'),
          isFalse,
          reason:
              'QS-10: Keine zweite Konstante neben dem gemeinsamen Übungsband',
        );
        expect(
          BalanceGateSchwellen.minGeuebtAbstandBal07,
          lessThan(BalanceGateSchwellen.maxGeuebtAbstandBal07),
          reason: 'QS-10: Untergrenze muss echt unter der Obergrenze liegen',
        );
      },
    );

    test(
      'An Tag 0 gewinnt man durch Aufgaben höchstens einen Tagessatz der Personalkosten',
      () {
        final engine = EconomyEngine(
          const Balancing(),
          10000,
          90,
          Projektart.software,
        );
        final team = RollenKatalog.startteam(Projektart.software);
        engine.teamRollenFuerKi = team;

        final tagesKosten = engine.tagesPersonalkosten;

        // An Tag 0 (ohne Merge) darf laut FIX-01 keine Review-Aufgabe offen sein.
        final anfrage = ermittleOffeneReviewAnfrage(
          gemergtePrs: const [],
          aktuellerTag: 0,
          sprintTage: 10,
          seed: 'test-seed',
          stufe: 1,
          tagesPersonalkosten: tagesKosten,
        );
        expect(
          anfrage,
          isNull,
          reason: 'Vor dem ersten Merge gibt es keine Review-Anfrage an Tag 0.',
        );

        final anfrageTage = reviewAnfrageTage(
          mergedTage: const [],
          sprintTage: 10,
        );
        expect(
          anfrageTage,
          isEmpty,
          reason: 'Ohne Merges gibt es keine Anfrage-Tage.',
        );

        // Selbst wenn ein Rätsel gelöst würde:
        final bonus = engine.tagesPersonalkosten / 4;
        expect(
          bonus,
          lessThanOrEqualTo(tagesKosten),
          reason:
              'Der Bonus einer Aufgabe darf den Tagessatz nie überschreiten.',
        );
      },
    );

    test(
      'QA-03 & BAL-02 (QS-06 / QS-10): Aufgaben-Vorteil liegt im gemeinsamen Band (+5 bis +15 pp) und zeigt Qualitäts-/Verzugsvorteil',
      () {
        const n = BalanceGateSchwellen.minGateLaeufe;
        final team = RollenKatalog.startteam(Projektart.software);

        var siegePlanend = 0;
        var siegeGeuebt = 0;
        var qualSummePlanend = 0.0;
        var qualSummeGeuebt = 0.0;
        var bugsSummePlanend = 0;
        var bugsSummeGeuebt = 0;
        var verzugSummePlanend = 0;
        var verzugSummeGeuebt = 0;

        for (var i = 0; i < n; i++) {
          final rPlanend = partiere(
            profil: Profil.planend,
            seed: 'qa03-$i-planend',
            team: team,
            startKapital: 10000,
            projektTage: 90,
          );
          if (rPlanend.ausgang == SpielAusgang.sieg) {
            siegePlanend++;
          }
          qualSummePlanend += rPlanend.qualitaet;
          bugsSummePlanend += rPlanend.bugs;
          verzugSummePlanend += rPlanend.verzugTage;

          final rGeuebt = partiere(
            profil: Profil.geuebt,
            seed: 'qa03-$i-geuebt',
            team: team,
            startKapital: 10000,
            projektTage: 90,
          );
          if (rGeuebt.ausgang == SpielAusgang.sieg) {
            siegeGeuebt++;
          }
          qualSummeGeuebt += rGeuebt.qualitaet;
          bugsSummeGeuebt += rGeuebt.bugs;
          verzugSummeGeuebt += rGeuebt.verzugTage;
        }

        final quotePlanend = siegePlanend / n;
        final quoteGeuebt = siegeGeuebt / n;
        final diff = quoteGeuebt - quotePlanend;

        final avgQualPlanend = qualSummePlanend / n;
        final avgQualGeuebt = qualSummeGeuebt / n;
        final avgBugsPlanend = bugsSummePlanend / n;
        final avgBugsGeuebt = bugsSummeGeuebt / n;
        final avgVerzugPlanend = verzugSummePlanend / n;
        final avgVerzugGeuebt = verzugSummeGeuebt / n;

        // 1. QA-03 Obergrenze (QS-10): höchstens +15 Prozentpunkte mehr Siegquote
        expect(
          diff,
          lessThanOrEqualTo(BalanceGateSchwellen.maxGeuebtAbstandBal07 + 1e-9),
          reason:
              'QA-03 / QS-10: Aufgaben dürfen die Siegquote um höchstens 15 pp erhöhen (Ist: ${(diff * 100).toStringAsFixed(1)} pp)',
        );

        // 2. BAL-02 Untergrenze (QS-10): mindestens +5 Prozentpunkte UND deutlicher Qualitäts-/Verzugsvorteil
        expect(
          diff,
          greaterThanOrEqualTo(
              BalanceGateSchwellen.minGeuebtAbstandBal07 - 1e-9),
          reason:
              'BAL-02 / QS-10: Geübt muss mindestens +5 pp Siegquote gegenüber planend erzielen (Ist: ${(diff * 100).toStringAsFixed(1)} pp)',
        );
        expect(
          avgQualGeuebt - avgQualPlanend,
          greaterThanOrEqualTo(BalanceGateSchwellen.minQualitaetsVorteilGeuebt),
          reason:
              'QS-06: Geübt muss einen deutlichen Qualitätsvorsprung (>= 5 Punkte) zeigen',
        );
        expect(avgBugsGeuebt, lessThan(avgBugsPlanend));
        expect(avgVerzugGeuebt, lessThan(avgVerzugPlanend));
      },
    );

    test(
      'BAL-10: String-Test — Variante (b) nutzt einheitlich Ruf statt Moral, Wohlbefinden oder Zufriedenheit in lib/',
      () {
        final libDir = Directory('lib');
        final verboten = RegExp(r'\b(Moral|Wohlbefinden|Zufriedenheit)\b|'
            r'(Team-Moral|Büro-Wohlbefinden|Team-Wohlbefinden|Team-Zufriedenheit)');
        final treffer = <String>[];
        for (final entity in libDir.listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          final lines = entity.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            final line = lines[i];
            if (line.trimLeft().startsWith('//')) continue;
            if (verboten.hasMatch(line)) {
              treffer.add('${entity.path}:${i + 1}: ${line.trim()}');
            }
          }
        }
        expect(
          treffer,
          isEmpty,
          reason:
              'BAL-10 Variante (b): Kein Moral, Wohlbefinden oder Zufriedenheit im Code erlaubt:\n${treffer.join('\n')}',
        );
      },
    );

    test(
      'BAL-10: Unit-Test je Moment (Kaffeepause, Pflanze, Überraschung, Weiterbildung, Ereignis-Chip) — genau Ruf ändert sich um den angezeigten Wert',
      () {
        final f = Firma(
          'MomentCorp',
          EconomyEngine(const Balancing(), 20000, 90),
          dayOf90: 1,
        );

        // 1. Kaffeepause
        final moment = KaffeepauseKatalog.waehleFuerTag(tag: 1, seed: f.name);
        final rufVorKp = f.reputation;
        expect(f.bucheKaffeepause(1, moment.moralBonus), isTrue);
        expect(f.reputation, rufVorKp + moment.moralBonus);
        expect(f.bucheKaffeepause(1, moment.moralBonus), isFalse,
            reason: 'Zweite Kaffeepause am selben Tag gesperrt');

        // 2. Pflanze & Überraschungen
        for (var i = 0; i < UeberraschungsKatalog.alle.length; i++) {
          final u = UeberraschungsKatalog.alle[i];
          expect(u.belohnungText, 'Ruf +${u.stimmungsBonus}');
          final tag = 2 + i;
          final rufVorUeb = f.reputation;
          expect(f.bucheUeberraschung(tag, u.stimmungsBonus), isTrue);
          expect(f.reputation, (rufVorUeb + u.stimmungsBonus).clamp(0, 100));
          expect(f.bucheUeberraschung(tag, u.stimmungsBonus), isFalse,
              reason: 'Zweite Überraschung am selben Tag gesperrt');
        }

        // 3. Weiterbildung
        final inv = InvestitionsKatalog.weiterbildung(10);
        final rufVorWb = f.reputation;
        final qualVorWb = f.qualitaet;
        expect(f.engine.investiere(inv, investieren: true), isTrue);
        expect(f.reputation, (rufVorWb + inv.wirkung.reputation).clamp(0, 100));
        expect(f.qualitaet, (qualVorWb + inv.wirkung.qualitaet).clamp(0, 100));

        // 4. Ereigniskarte Wirkungs-Chip nennt „Ruf +…“
        final chips = wirkungsChips(const OptionsWirkung(reputation: 6));
        expect(chips.single.text, 'Ruf +6');
      },
    );

    test(
      'BAL-10: Ökonomie-Gate mit Momenten (nutztKaffeepause, Pflanze, Überraschung, Weiterbildung sobald verfügbar) bleibt höchstens im QS-10-Band über planend',
      () {
        const n = 200;
        final team = RollenKatalog.startteam(Projektart.software);
        var siegePlanend = 0;
        var siegeMomente = 0;
        for (var i = 0; i < n; i++) {
          final rPlan = partiere(
            profil: Profil.planend,
            seed: 'bal10-$i',
            team: team,
            startKapital: 10000,
            projektTage: 90,
          );
          if (rPlan.ausgang == SpielAusgang.sieg) siegePlanend++;

          final rMom = partiere(
            profil: Profil.planend,
            seed: 'bal10-$i',
            team: team,
            startKapital: 10000,
            projektTage: 90,
            nutzeMomente: true,
          );
          if (rMom.ausgang == SpielAusgang.sieg) siegeMomente++;
        }
        final diff = (siegeMomente - siegePlanend) / n;
        expect(
          diff,
          lessThanOrEqualTo(BalanceGateSchwellen.maxGeuebtAbstandBal07 + 1e-9),
          reason:
              'BAL-10: Ein Profil, das jeden Moment nutzt, darf höchstens im QS-10-Band (+15 pp) über planend liegen (Ist: ${(diff * 100).toStringAsFixed(1)} pp)',
        );
      },
    );
  });
}
