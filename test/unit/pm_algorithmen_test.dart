import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/core/pm_algorithmen.dart';
import 'package:gitquest/core/schaetzung.dart';

Anforderung _item(
  String id, {
  int churn = 100, // M -> 5 P (40 -> S=3P, 450 -> L=8P)
  Rang rang = Rang.soll,
  bool istBug = false,
  bool istFundament = false,
  bool istBallast = false,
  List<String> pre = const [],
}) =>
    Anforderung(
      id: id,
      titel: id,
      churn: churn,
      rang: rang,
      istBug: istBug,
      istFundament: istFundament,
      istBallast: istBallast,
      voraussetzungen: pre,
    );

void main() {
  group('1. CpmPertNetzplan', () {
    test('handberechneter Diamant-DAG stimmt exakt mit PERT/CPM ueberein', () {
      // A (Fundament, M=8, 2 Nachfolger B & C)
      // B (M=5, Bug, nach A -> D)
      // C (M=3, nach A -> D)
      // D (M=5, nach B, C)
      final dag = [
        _item('A', churn: 450, rang: Rang.muss, istFundament: true),
        _item('B', churn: 100, rang: Rang.muss, istBug: true, pre: ['A']),
        _item('C', churn: 40, rang: Rang.kann, pre: ['A']),
        _item('D', churn: 100, rang: Rang.soll, pre: ['B', 'C']),
        _item('BALLAST', churn: 20, istBallast: true),
        _item('SCHON_FERTIG', churn: 100),
      ];

      final res = CpmPertNetzplan.berechne(
        backlog: dag,
        erledigt: const {'SCHON_FERTIG'},
        teamVelocityProTag: 4.0,
        zielTage: 10,
      );

      expect(res.hatZyklus, isFalse);
      expect(res.fehlendeVoraussetzungen, isEmpty);
      expect(res.ballastIds, ['BALLAST']);
      expect(res.knoten.containsKey('BALLAST'), isFalse);
      expect(res.knoten.containsKey('SCHON_FERTIG'), isFalse);

      // A: M=8, O=8*0.80=6.4, P=8*(1.35+0.25+0.08*2)=8*1.76=14.08
      // mu_A = (6.4 + 32 + 14.08)/6 = 52.48/6, d_A = mu_A / 4
      final kA = res.knoten['A']!;
      expect(kA.optimistischPunkte, closeTo(6.4, 1e-9));
      expect(kA.wahrscheinlichPunkte, closeTo(8.0, 1e-9));
      expect(kA.pessimistischPunkte, closeTo(14.08, 1e-9));
      expect(kA.erwartetPunkte, closeTo(52.48 / 6.0, 1e-9));
      expect(kA.sigmaPunkte, closeTo((14.08 - 6.4) / 6.0, 1e-9));
      expect(kA.es, closeTo(0.0, 1e-9));
      expect(kA.ef, closeTo(kA.dauerTage, 1e-9));

      // B: M=5, O=5*0.75=3.75, P=5*(1.35+0.30+0.08*1)=5*1.73=8.65
      // C: M=3, O=3*0.75=2.25, P=3*(1.35+0.08*1)=3*1.43=4.29
      // D: M=5, O=5*0.75=3.75, P=5*(1.35+0)=5*1.35=6.75
      final kB = res.knoten['B']!;
      final kC = res.knoten['C']!;
      final kD = res.knoten['D']!;

      expect(kB.pessimistischPunkte, closeTo(8.65, 1e-9));
      expect(kC.pessimistischPunkte, closeTo(4.29, 1e-9));
      expect(kD.pessimistischPunkte, closeTo(6.75, 1e-9));

      // B dauert laenger als C -> Kritischer Pfad: A -> B -> D.
      expect(res.kritischerPfad, ['A', 'B', 'D']);
      expect(kA.gesamtpuffer, closeTo(0.0, 1e-9));
      expect(kB.gesamtpuffer, closeTo(0.0, 1e-9));
      expect(kD.gesamtpuffer, closeTo(0.0, 1e-9));
      expect(kC.gesamtpuffer, closeTo(kB.dauerTage - kC.dauerTage, 1e-9));
      expect(kC.freierPuffer, closeTo(kB.dauerTage - kC.dauerTage, 1e-9));

      final erwarteteDauer = kA.dauerTage + kB.dauerTage + kD.dauerTage;
      expect(res.gesamtDauerTage, closeTo(erwarteteDauer, 1e-9));

      final erwarteteSigmaCp = math.sqrt(
        kA.sigmaTage * kA.sigmaTage +
            kB.sigmaTage * kB.sigmaTage +
            kD.sigmaTage * kD.sigmaTage,
      );
      expect(res.sigmaKritischerPfad, closeTo(erwarteteSigmaCp, 1e-9));
      expect(res.p50Tage, closeTo(erwarteteDauer, 1e-9));
      expect(res.p85Tage,
          closeTo(erwarteteDauer + 1.036433 * erwarteteSigmaCp, 1e-9));
      expect(res.p95Tage,
          closeTo(erwarteteDauer + 1.644854 * erwarteteSigmaCp, 1e-9));
      expect(res.pTermingerecht, inInclusiveRange(0.0, 1.0));
      expect(res.pTermingerecht, greaterThan(0.5)); // dauer ~ 5.6 Tage < 10
    });

    test('klemmt Velocity auf >= 0.25 und meldet fehlende Voraussetzungen', () {
      final res = CpmPertNetzplan.berechne(
        backlog: [
          _item('X', churn: 40, pre: ['EXTERN_FEHLT']),
        ],
        teamVelocityProTag: 0.0,
        pokerPunkte: const {'X': 2},
      );
      expect(res.teamVelocityProTag, 0.25);
      expect(res.fehlendeVoraussetzungen, ['EXTERN_FEHLT']);
      expect(res.knoten['X']!.wahrscheinlichPunkte, 2.0);
    });

    test('erkennt Zyklen via Kahn und isoliert Zyklusknoten', () {
      final res = CpmPertNetzplan.berechne(
        backlog: [
          _item('ROOT'),
          _item('Z1', pre: ['ROOT', 'Z2']),
          _item('Z2', pre: ['Z1']),
          _item('DANACH', pre: ['Z2']),
        ],
      );
      expect(res.hatZyklus, isTrue);
      expect(res.zyklusKnoten, containsAll(['Z1', 'Z2']));
      expect(res.zyklusKnoten, isNot(contains('ROOT')));
      expect(res.zyklusKnoten, isNot(contains('DANACH')));
      expect(res.kritischerPfad, isEmpty);
    });

    test('funktioniert mit Backlog.sprint1 und beruecksichtigt belegPunkte',
        () {
      final res = CpmPertNetzplan.berechne(backlog: Backlog.sprint1);
      expect(res.hatZyklus, isFalse);
      expect(res.fehlendeVoraussetzungen, isEmpty);
      expect(res.kritischerPfad, isNotEmpty);
      expect(res.kritischerPfad.first, 'architektur');
      expect(res.p50Tage, lessThanOrEqualTo(res.p85Tage));
      expect(res.p85Tage, lessThanOrEqualTo(res.p95Tage));

      final mitBeleg = CpmPertNetzplan.berechne(
        backlog: Backlog.sprint1,
        belegPunkte: const [
          SchaetzPunkt(40, 3),
          SchaetzPunkt(150, 5),
          SchaetzPunkt(500, 13),
          SchaetzPunkt(300, 9),
          SchaetzPunkt(600, 15),
        ],
      );
      expect(mitBeleg.p95Tage, greaterThanOrEqualTo(res.p95Tage));
    });
  });

  group('2. WsjfKnapsackOptimierer', () {
    test('Brute-Force 2^12 Optimalitaetsbeweis fuer PCKP mit Diamant & Ballast',
        () {
      // 12 Anforderungen mit komplexen Abhaengigkeiten und Ballast.
      final items = [
        _item('F1', churn: 100, rang: Rang.muss, istFundament: true), // 5P
        _item('F2', churn: 40, rang: Rang.muss, istFundament: true), // 3P
        _item('A1', churn: 40, rang: Rang.muss, pre: ['F1']), // 3P
        _item('A2', churn: 100, rang: Rang.soll, pre: ['F1']), // 5P
        _item('B1',
            churn: 40, rang: Rang.muss, istBug: true, pre: ['F2']), // 3P
        _item('D1',
            churn: 40, rang: Rang.muss, pre: ['A1', 'B1']), // 3P Diamant
        _item('D2', churn: 100, rang: Rang.kann, pre: ['A2']), // 5P
        _item('S1', churn: 40, rang: Rang.soll, istBug: true), // 3P
        _item('S2', churn: 450, rang: Rang.muss), // 8P
        _item('S3', churn: 40, rang: Rang.spaeter, pre: ['D1']), // 3P
        _item('S4', churn: 100, rang: Rang.kann), // 5P
        _item('BAL',
            churn: 40, rang: Rang.muss, istBallast: true), // 3P Ballast
      ];

      final plan = SprintPlan(
        sprintTage: 10,
        kapazitaetProTagOverride:
            2.5, // kapazitaet=25, budget=floor(25*0.85)=21
        backlogOverride: items,
      );

      final erg = WsjfKnapsackOptimierer.optimiereSprint(plan);
      expect(erg.exaktGeloest, isTrue);
      expect(erg.kapazitaetsBudget, 21);
      expect(erg.optimalerPlan.ballastPunkte, 0);
      expect(erg.optimalerPlan.hatFehlendeGrundlage, isFalse);
      expect(erg.optimalerPlan.gezogenePunkte, lessThanOrEqualTo(21));

      // Exakte Brute-Force-Pruefung ueber alle 2^12 Teilmengen.
      final bewById = {for (final b in erg.bewertungen) b.id: b};
      var bruteBestCod = 0.0;
      for (var mask = 0; mask < (1 << items.length); mask++) {
        final chosenIds = <String>{};
        var weight = 0;
        var valid = true;
        var cod = 0.0;
        for (var i = 0; i < items.length; i++) {
          if ((mask & (1 << i)) == 0) continue;
          final a = items[i];
          if (a.istBallast) {
            valid = false;
            break;
          }
          chosenIds.add(a.id);
          weight += a.punkte;
          cod += bewById[a.id]!.costOfDelay;
        }
        if (!valid || weight > erg.kapazitaetsBudget) continue;
        for (var i = 0; i < items.length; i++) {
          if ((mask & (1 << i)) == 0) continue;
          if (!items[i].voraussetzungen.every(chosenIds.contains)) {
            valid = false;
            break;
          }
        }
        if (valid && cod > bruteBestCod) {
          bruteBestCod = cod;
        }
      }

      expect(erg.optimalerCod, closeTo(bruteBestCod, 1e-9));
      expect(erg.vorschlagCod, lessThanOrEqualTo(erg.optimalerCod + 1e-9));
      expect(erg.optimalitaetsLueckeProzent, greaterThanOrEqualTo(0.0));
      expect(erg.besuchteKnoten, lessThan(1 << items.length));
    });

    test('aktuellerCod bewertet Ballast und fehlende Voraussetzungen mit 0',
        () {
      final items = [
        _item('ROOT', churn: 40, rang: Rang.muss),
        _item('DEP', churn: 40, rang: Rang.muss, pre: ['ROOT']),
        _item('BAL', churn: 40, rang: Rang.muss, istBallast: true),
      ];
      // DEP ohne ROOT gezogen + Ballast -> effektiver CoD == 0.
      final plan = SprintPlan(
        backlogOverride: items,
        gezogen: [items[1], items[2]],
      );
      final erg = WsjfKnapsackOptimierer.optimiereSprint(plan);
      expect(erg.aktuellerCod, closeTo(0.0, 1e-9));
      expect(erg.optimalerCod, greaterThan(0.0));
    });

    test('Greedy-Fallback fuer N > 60 und exakte Optimierung auf Backlog.alle',
        () {
      final gross = [
        for (var i = 0; i < 64; i++)
          _item(
            'N$i',
            churn: i % 2 == 0 ? 40 : 100,
            rang: i < 10 ? Rang.muss : Rang.soll,
            pre: i > 0 && i % 6 == 0 ? ['N${i - 1}'] : const [],
          ),
      ];
      final planGross = SprintPlan(sprintTage: 10, backlogOverride: gross);
      final ergGross = WsjfKnapsackOptimierer.optimiereSprint(planGross);
      expect(ergGross.exaktGeloest, isFalse);
      expect(ergGross.optimalerPlan.hatFehlendeGrundlage, isFalse);
      expect(
        ergGross.optimalerPlan.gezogenePunkte,
        lessThanOrEqualTo(ergGross.kapazitaetsBudget),
      );

      final sprint1Erg = WsjfKnapsackOptimierer.optimiereSprint(
        const SprintPlan(),
      );
      expect(sprint1Erg.exaktGeloest, isTrue);
      expect(sprint1Erg.optimalerPlan.hatFehlendeGrundlage, isFalse);
      expect(sprint1Erg.optimalerPlan.ballastPunkte, 0);
      expect(sprint1Erg.optimalerCod,
          greaterThanOrEqualTo(sprint1Erg.vorschlagCod));

      final vollErg = WsjfKnapsackOptimierer.optimiereSprint(
        SprintPlan(backlogOverride: Backlog.alle),
      );
      expect(vollErg.exaktGeloest, isTrue);
      expect(vollErg.optimalerCod, greaterThanOrEqualTo(vollErg.vorschlagCod));
    });
  });

  group('3. EarnedValueAnalyse', () {
    test('prueft alle EVM-Identitaeten und erfolgswirksame Abgrenzung in AC',
        () {
      final buchungen = [
        // Tag 1: Personal -1000 (erfolg), Kredit +5000 (kein erfolg), Aktivierung -3000 (kein erfolg)
        const LedgerEntry(1, 'Personal', '', -1000, 9000,
            art: LedgerArt.personal),
        const LedgerEntry(1, 'Kredit', '', 5000, 14000, art: LedgerArt.kredit),
        const LedgerEntry(1, 'Laptop', '', -3000, 11000,
            art: LedgerArt.aktivierung),
        // Tag 2: Personal -1000 (erfolg), Tilgung -500 (geldOhneErfolg)
        const LedgerEntry(2, 'Personal', '', -1000, 10000,
            art: LedgerArt.personal),
        const LedgerEntry(2, 'Tilgung', '', -500, 9500, art: LedgerArt.tilgung),
        // Tag 3: Miete -500 (erfolg), Rueckstellung altBug -500 (erfolgOhneKasse)
        const LedgerEntry(3, 'Miete', '', -500, 9000, art: LedgerArt.miete),
        const LedgerEntry(3, 'AltBug', '', -500, 9000, art: LedgerArt.altBug),
        // Tag 4: Spaete Zahlung einer Rueckstellung -500 (geldOhneErfolg -> NICHT AC)
        const LedgerEntry(4, 'AltBugZahlung', '', -500, 8500,
            art: LedgerArt.altBugZahlung),
        // Tag 5: Merge +2000 (Einnahme -> NICHT AC), Huerde -1000 (erfolg)
        const LedgerEntry(5, 'Merge', '', 2000, 10500, art: LedgerArt.merge),
        const LedgerEntry(5, 'Huerde', '', -1000, 9500, art: LedgerArt.huerde),
        // Tag 6 (Zukunft): darf bei aktuellerTag == 5 nicht gezaehlt werden
        const LedgerEntry(6, 'Personal', '', -1000, 8500,
            art: LedgerArt.personal),
      ];

      final evm = EarnedValueAnalyse.berechne(
        geplanteTage: 10,
        aktuellerTag: 5,
        tagesPlankosten: 1000.0, // BAC = 10000
        gesamtScopePunkte: 100.0,
        geliefertePunkte: 40.0, // EV = 4000
        buchungen: buchungen,
        geliefertePunkteJeTag: const {1: 8, 2: 8, 3: 8, 4: 8, 5: 8},
      );

      // AC = 1000 + 1000 + 500 + 500 + 1000 = 4000 (Tag 1..5, nur erfolg < 0)
      expect(evm.bac, closeTo(10000.0, 1e-9));
      expect(evm.pv, closeTo(5000.0, 1e-9));
      expect(evm.ev, closeTo(4000.0, 1e-9));
      expect(evm.ac, closeTo(4000.0, 1e-9));

      // EVM-Identitaeten
      expect(evm.sv, closeTo(evm.ev - evm.pv, 1e-9)); // -1000
      expect(evm.cv, closeTo(evm.ev - evm.ac, 1e-9)); // 0
      expect(evm.spi, closeTo(0.8, 1e-9));
      expect(evm.cpi, closeTo(1.0, 1e-9));
      expect(evm.eacCpi, closeTo(evm.bac / evm.cpi, 1e-9));
      expect(
        evm.eacKomp,
        closeTo(
          evm.ac + (evm.bac - evm.ev) / math.max(0.05, evm.cpi * evm.spi),
          1e-9,
        ),
      );
      expect(evm.etc, closeTo(math.max(0.0, evm.eacCpi - evm.ac), 1e-9));
      expect(evm.vac, closeTo(evm.bac - evm.eacCpi, 1e-9));
      expect(
        evm.tcpi,
        closeTo((evm.bac - evm.ev) / (evm.bac - evm.ac), 1e-9),
      );
      expect(evm.verlauf.length, 5);
      expect(evm.verlauf.first.tag, 1);
      expect(evm.verlauf.last.tag, 5);
      expect(evm.verlauf.last.ac, closeTo(evm.ac, 1e-9));
    });
  });

  group('4. TeamFlowDynamik', () {
    test('Brooks Law: Kanaele, Peak n* und Mentoring J-Curve', () {
      expect(TeamFlowDynamik.kommunikationsKanaele(1), 0);
      expect(TeamFlowDynamik.kommunikationsKanaele(5), 10);
      expect(TeamFlowDynamik.brooksEffizienz(5, kappa: 0.025),
          closeTo(0.75, 1e-9));
      expect(TeamFlowDynamik.brooksEffizienz(20, kappa: 0.025),
          closeTo(0.35, 1e-9));

      final brooks = TeamFlowDynamik.brooksAnalyse(
        teamGroesseJetzt: 3,
        neueEinstellungen: 1,
        kappa: 0.025,
        einarbeitungsTage: 12,
        horizontTage: 40,
      );
      expect(brooks.optimalTeamGroesse, 5);
      // J-Curve: waehrend Einarbeitung sinkt Produktivitaet, danach steigt sie.
      expect(
          brooks.leistungWaehrendEinarbeitung, lessThan(brooks.leistungVorher));
      expect(brooks.leistungNachher, greaterThan(brooks.leistungVorher));
      expect(brooks.jKurveKumulierteDifferenz.first, lessThan(0.0));
      expect(brooks.jKurveKumulierteDifferenz.last, greaterThan(0.0));
      expect(brooks.tAmortisationTage, greaterThan(12.0));
      expect(brooks.tAmortisationTage.isFinite, isTrue);

      // Einstellen jenseits des Optimums amortisiert sich nie.
      final ueberOptimal = TeamFlowDynamik.brooksAnalyse(
        teamGroesseJetzt: 6,
        neueEinstellungen: 1,
        kappa: 0.025,
      );
      expect(ueberOptimal.tAmortisationTage, double.infinity);
    });

    test('Kingman VUT: Konvexitaet, Little Law und 85%-vs-98%-Multiplikator',
        () {
      final kurve = TeamFlowDynamik.kingmanKurve();
      expect(kurve.first.rho, closeTo(0.10, 1e-9));
      expect(kurve.last.rho, closeTo(0.98, 1e-9));

      for (var i = 1; i < kurve.length; i++) {
        expect(
          kurve[i].durchlaufzeitTage,
          greaterThan(kurve[i - 1].durchlaufzeitTage),
        );
        expect(
          kurve[i].flussEffizienz,
          lessThan(kurve[i - 1].flussEffizienz),
        );
        // Little's Law: WIP = lambda * W
        expect(
          kurve[i].wip,
          closeTo(
              kurve[i].ankunftsRateLambda * kurve[i].durchlaufzeitTage, 1e-9),
        );
      }

      // Strikte Konvexitaet von W(rho).
      final p1 = TeamFlowDynamik.kingmanPunkt(rho: 0.40);
      final p2 = TeamFlowDynamik.kingmanPunkt(rho: 0.90);
      final pMid = TeamFlowDynamik.kingmanPunkt(rho: 0.65);
      expect(
        pMid.durchlaufzeitTage,
        lessThan(0.5 * (p1.durchlaufzeitTage + p2.durchlaufzeitTage)),
      );

      final mult = TeamFlowDynamik.kingmanVerzoegerungsMultiplikator();
      expect(mult, greaterThan(7.0));
    });

    test('Tech-Debt Decay, Refactoring Break-Even und DORA-Metriken', () {
      expect(TeamFlowDynamik.techDebtVelocity(3.2, 0), closeTo(3.2, 1e-9));
      expect(
        TeamFlowDynamik.techDebtVelocity(3.2, 10000),
        closeTo(3.2 * math.exp(-0.18), 1e-9),
      );

      final ref = TeamFlowDynamik.refactoringBreakEven(
        basisVelocity: 3.2,
        techDebt: 15000,
        tilgung: 5000,
        investitionTage: 1.5,
        restProjektTage: 40,
      );
      expect(ref.velocityNachher, greaterThan(ref.velocityVorher));
      expect(ref.lohntSich, isTrue);
      expect(ref.nettoGewinnPunkte, greaterThan(0.0));

      final refNull = TeamFlowDynamik.refactoringBreakEven(
        basisVelocity: 3.2,
        techDebt: 0,
      );
      expect(refNull.lohntSich, isFalse);
      expect(refNull.breakEvenTage, double.infinity);

      // DORA Elite/High vs Low
      final verlaufGut = [
        for (var i = 1; i <= 10; i++) ...[
          GitFlowEreignis(i * 2 - 1, GitFlowEreignisArt.feature, 'Feat $i', 2),
          GitFlowEreignis(i * 2, GitFlowEreignisArt.release, 'Rel $i', 1),
        ],
      ];
      final graphGut = GitFlow.aus(verlaufGut);
      final stateGut = EngineState(merged: 10, reverted: 0);
      final doraGut = DoraMetriken.aus(stateGut, graphGut, 20);
      expect(doraGut.tier, anyOf('Elite', 'High'));
      expect(doraGut.changeFailureRate, closeTo(0.0, 1e-9));

      final graphLeer = GitFlow.aus(const []);
      final doraLeer = DoraMetriken.aus(EngineState(), graphLeer, 30);
      expect(doraLeer.tier, 'Low');
    });
  });

  group('5. MonteCarloBacklogPrognose', () {
    test('Determinismus, Quantil-Ordnung und Monotonie bei N=250', () {
      final a = MonteCarloBacklogPrognose.simuliere(
        backlog: Backlog.sprint1,
        zielTage: 35,
      );
      final b = MonteCarloBacklogPrognose.simuliere(
        backlog: Backlog.sprint1,
        zielTage: 35,
      );

      expect(a.laeufe, 250);
      expect(a.hatZyklus, isFalse);
      expect(a.p50AbschlussTag, b.p50AbschlussTag);
      expect(a.p85AbschlussTag, b.p85AbschlussTag);
      expect(a.p95AbschlussTag, b.p95AbschlussTag);
      expect(a.verlauf.length, b.verlauf.length);

      expect(a.p50AbschlussTag, greaterThan(0.0));
      expect(a.p50AbschlussTag, lessThanOrEqualTo(a.p85AbschlussTag));
      expect(a.p85AbschlussTag, lessThanOrEqualTo(a.p95AbschlussTag));
      expect(a.pTermingerecht, inInclusiveRange(0.0, 1.0));

      for (var i = 0; i < a.verlauf.length; i++) {
        final t = a.verlauf[i];
        expect(t.p10RestPunkte, greaterThanOrEqualTo(0.0));
        expect(t.p10RestPunkte, lessThanOrEqualTo(t.p50RestPunkte + 1e-9));
        expect(t.p50RestPunkte, lessThanOrEqualTo(t.p90RestPunkte + 1e-9));
        if (i > 0) {
          expect(
            t.p50RestPunkte,
            lessThanOrEqualTo(a.verlauf[i - 1].p50RestPunkte + 1e-9),
          );
        }
      }
      expect(a.verlauf.last.p90RestPunkte, closeTo(0.0, 1e-6));
    });
  });
}
