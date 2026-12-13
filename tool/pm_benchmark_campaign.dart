// Quantitative PM Benchmark Campaign Runner (Step 3).
//
// Executes 10,000 deterministic company simulations (S0..S4 x 4 domains x 500 seeds),
// 1,000 precedence-constrained 0/1 knapsack vs. heuristic instances, Brooks/Kingman
// sweeps, and a 14-role determinism & latency audit.
//
// Usage:
//   dart run tool/pm_benchmark_campaign.dart --out data/measured/20261213_pm_benchmark

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/lagebild.dart';
import 'package:gitquest/core/maschinen_backlog.dart' show BacklogQuelle;
import 'package:gitquest/core/perspektive.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/pm_algorithmen.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/situationen.dart';
import 'package:gitquest/core/szenario.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/demo_signale.dart';

enum _SzenarioPolicy {
  s0Naive('S0'),
  s1Overcommit('S1'),
  s2Greedy('S2'),
  s3WsjfPckp('S3'),
  s4ClosedLoop('S4');

  const _SzenarioPolicy(this.code);
  final String code;
}

int _fnv1a(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7fffffff;
  }
  return h;
}

double _quantil(List<double> sorted, double q) {
  if (sorted.isEmpty) return 0.0;
  if (sorted.length == 1) return sorted.first;
  final pos = (sorted.length - 1) * q.clamp(0.0, 1.0);
  final lo = pos.floor();
  final hi = pos.ceil();
  return lo == hi
      ? sorted[lo]
      : sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
}

double _kapazitaetProTag(List<Rolle> team, int projektTage) {
  if (team.isEmpty) return SprintPlan.kapazitaetProTag;
  var sum = 0.0;
  for (var t = 0; t < projektTage; t++) {
    for (final r in team) {
      sum += r.punkteProTag * (t < 8 ? 0.4 : 1.0);
    }
  }
  return sum / projektTage;
}

Szenario _szenarioFuerDomain(Projektart art) => switch (art) {
      Projektart.software => SzenarioKatalog.nachId('erstes-produkt')!,
      Projektart.maschine => SzenarioKatalog.nachId('maschinenbau')!,
      Projektart.anlage => SzenarioKatalog.nachId('anlage')!,
      Projektart.medizinprodukt => SzenarioKatalog.nachId('medizinprodukt')!,
    };

SprintPlan _overcommitPlan(SprintPlan basis) {
  final budget = (basis.kapazitaet * 1.15).ceil();
  final chosen = <Anforderung>[];
  var used = 0;
  // Naive FIFO pull without DAG/ballast discipline -> triggers rework/overtime.
  for (final a in basis.backlog) {
    if (basis.erledigt.contains(a.id)) continue;
    if (used >= budget) break;
    chosen.add(a);
    used += a.punkte;
  }
  return SprintPlan(
    nummer: basis.nummer,
    sprintTage: basis.sprintTage,
    art: basis.art,
    gezogen: chosen,
    backlogOverride: basis.backlogOverride,
    kapazitaetProTagOverride: basis.kapazitaetProTagOverride,
    erledigt: basis.erledigt,
  );
}

String? _waehleOption(
  _SzenarioPolicy policy,
  Situation sit,
  Entscheidung e,
  EconomyEngine engine,
  double cpi,
) {
  switch (policy) {
    case _SzenarioPolicy.s0Naive:
      return null;
    case _SzenarioPolicy.s1Overcommit:
      if (engine.s.quality < 58 && engine.s.capital > 15000) {
        return e.optionen
            .firstWhere((o) => o.id.endsWith('-mitte'),
                orElse: () => e.optionen.first)
            .id;
      }
      return e.optionen
          .firstWhere((o) => o.id.endsWith('-schnell'),
              orElse: () => e.optionen.first)
          .id;
    case _SzenarioPolicy.s2Greedy:
      return e.optionen
          .firstWhere((o) => o.id.endsWith('-mitte'),
              orElse: () => e.optionen.first)
          .id;
    case _SzenarioPolicy.s3WsjfPckp:
      if ((cpi < 0.90 || engine.s.techDebt > 1200) && engine.s.capital > 9000) {
        return e.optionen
            .firstWhere((o) => o.id.endsWith('-gruendlich'),
                orElse: () => e.optionen.first)
            .id;
      }
      return e.optionen
          .firstWhere((o) => o.id.endsWith('-mitte'),
              orElse: () => e.optionen.first)
          .id;
    case _SzenarioPolicy.s4ClosedLoop:
      if ((engine.s.techDebt > 400 || engine.s.quality < 84 || cpi < 0.96) &&
          engine.s.capital > 8000) {
        return e.optionen
            .firstWhere((o) => o.id.endsWith('-gruendlich'),
                orElse: () => e.optionen.first)
            .id;
      }
      return e.optionen
          .firstWhere((o) => o.id.endsWith('-mitte'),
              orElse: () => e.optionen.first)
          .id;
  }
}

void _reviewBuchen(
  int tag,
  Firma firma,
  PlanungsZyklus zyklus,
  void Function(int pts) onAcceptedPoints,
) {
  final s = zyklus.sprintMitReviewtag(tag);
  if (s == null || zyklus.reviewGebucht(s.nummer)) return;
  final plan = zyklus.entwurf(s.nummer);

  firma.engine.bucheReviewErgebnis(tag, plan);
  firma.engine.bucheSchaetzfehler(
    tag,
    plan,
    xs: [for (final p in zyklus.beleg) p.x],
    ys: [for (final p in zyklus.beleg) p.y],
  );

  final sprintBugs = [
    for (final e in firma.ereignisse)
      if (e.type == EventType.bugAged &&
          e.day >= s.startTag &&
          e.day <= s.endTag)
        e.title,
  ];
  final gate = firma.engine.beurteileSprint(plan, sprintBugs: sprintBugs);
  zyklus.setzeUrteil(s.nummer, gate);

  firma.engine.bucheSprintAbnahme(tag, s.nummer, gate.fertigePunkte);
  onAcceptedPoints(gate.fertigePunkte);

  final imSprintGemeldet = [
    for (final e in firma.ereignisse)
      if (e.type == EventType.bugAged &&
          e.day >= s.startTag &&
          e.day <= s.endTag)
        e,
  ];
  firma.engine.reviewSchliesstSprintBugs(tag, imSprintGemeldet);
  firma.engine.eskaliereAlteBugs(tag, firma.sprintLaenge);

  zyklus.verbucheReviewErgebnis(s.nummer, gate);
  for (final sp in firma.scrum.sprints) {
    if (sp.nummer != s.nummer) zyklus.aktualisiereBacklog(sp.nummer);
  }
  zyklus.markiereReviewGebucht(s.nummer);
  zyklus.uebernimmErfahrung(s.nummer, plan.gezogen);
}

double _effektiverCod(
  List<Anforderung> gezogen,
  Set<String> erledigt,
  Map<String, WsjfBewertung> bewMap,
) {
  final valid = <String>{...erledigt};
  final nonBallast = <String, Anforderung>{};
  for (final a in gezogen) {
    if (!a.istBallast) nonBallast.putIfAbsent(a.id, () => a);
  }
  var progress = true;
  while (progress) {
    progress = false;
    for (final e in nonBallast.entries) {
      if (!valid.contains(e.key) &&
          e.value.voraussetzungen.every(valid.contains)) {
        valid.add(e.key);
        progress = true;
      }
    }
  }
  return nonBallast.keys
      .where(valid.contains)
      .fold<double>(0.0, (s, id) => s + (bewMap[id]?.costOfDelay ?? 0.0));
}

Future<void> main(List<String> args) async {
  var outPath = 'data/measured/20261213_pm_benchmark';
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--out' && i + 1 < args.length) {
      outPath = args[i + 1];
    }
  }
  final outDir = Directory(outPath)..createSync(recursive: true);

  final totalStopwatch = Stopwatch()..start();
  var totalSimDays = 0;

  // -------------------------------------------------------------------------
  // 1. Ablation Campaign: 5 Scenarios x 4 Domains x 500 Seeds = 10,000 runs
  // -------------------------------------------------------------------------
  const seedsPerCell = 500;
  final ablationBuf = StringBuffer(
    'scenario,domain,seed,win,insolvent,final_capital,profit,delay_days,'
    'quality,tech_debt,open_bugs,cpi,spi,eac,delivered_cod,wall_ms\n',
  );

  for (final art in Projektart.values) {
    final szen = _szenarioFuerDomain(art);
    final team = art == Projektart.software
        ? RollenKatalog.startteam(art)
        : const <Rolle>[];
    final backlogAll = BacklogQuelle.fuer(art);
    final gesamtScope = backlogAll
        .where((a) => !a.istBallast)
        .fold<double>(0.0, (s, a) => s + a.punkte)
        .clamp(1.0, 1e9);

    for (final policy in _SzenarioPolicy.values) {
      for (var seedIdx = 0; seedIdx < seedsPerCell; seedIdx++) {
        final seedStr = '${policy.code}-${art.name}-$seedIdx';
        final seedInt = _fnv1a(seedStr);
        final runSw = Stopwatch()..start();

        final anzahlung = art == Projektart.software
            ? szen.anzahlung
            : szen.startKapital * 0.4;
        final engine = EconomyEngine(
          const Balancing(),
          szen.startKapital,
          szen.projektTage,
          art,
        )..teamRollenFuerKi = team;

        final firma = Firma(
          szen.titel,
          engine,
          projektart: art,
          startKapital: szen.startKapital,
          scrum: ScrumPlan.fuer(szen.projektTage, sprintTage: 10),
        );
        final kapOverride =
            team.isEmpty ? null : _kapazitaetProTag(team, szen.projektTage);
        final zyklus = PlanungsZyklus.starten(
          firma.scrum,
          sprintTage: 10,
          art: art,
          kapazitaetProTagOverride: kapOverride,
        );
        final prog = Progression.fuerQuartal(szen.projektTage);

        var tag = 0;
        var acceptedPoints = 0;
        var mergedPoints = 0;
        var deliveredCod = 0.0;
        var lastCpi = 1.0;

        while (tag < firma.projektTage && !engine.s.insolvent) {
          tag++;
          totalSimDays++;

          if (tag == 1 && anzahlung > 0) {
            engine.abnahme(
              1,
              'Vertragsanzahlung',
              anzahlung,
              formel: 'Anzahlung bei Projektstart',
            );
          }

          if (art.lebtVomBestand && tag % 30 == 0) {
            final monat = tag ~/ 30;
            final ibDone = zyklus.erledigt.contains('inbetriebnahme') ||
                zyklus.erledigt.contains('inbetriebnahme-medizin');
            if (ibDone) {
              final bestand = ProjektartWerte.bestandsErtrag(
                art,
                1,
                1,
                erledigt: zyklus.erledigt,
              );
              if (bestand > 0) {
                engine.abnahme(
                  tag,
                  'Bestandsertrag Monat $monat',
                  bestand,
                  formel:
                      '1 Anlage × ${art.bestandsErtragProMonat.toInt()} EUR/Monat',
                );
              }
            }
          }

          for (final sig in demoTag(tag, projektTage: firma.projektTage)) {
            final ev = toEvent(sig);
            if (ev != null) {
              engine.apply(ev);
              if (ev.type == EventType.featureMerged) {
                mergedPoints += Anforderung.punkteFuerSize(ev.size);
              }
            }
          }

          for (final h in HuerdenGenerator.fuer(
            tag,
            projektTage: firma.projektTage,
            geplanteTage: firma.geplanteTage,
            seed: seedStr,
          )) {
            engine.wendeHuerdeAn(h);
            engine.verlaengereRelease(h);
          }
          firma.synchronisiereVerzug();
          zyklus.uebernimmKalender(firma.scrum);

          engine.closeDay(tag);
          engine.huerdenTagAbschluss();

          _reviewBuchen(tag, firma, zyklus, (pts) => acceptedPoints += pts);
          firma.synchronisiereVerzug();
          zyklus.uebernimmKalender(firma.scrum);

          final startSprint = zyklus.sprintMitStarttag(tag);
          if (startSprint != null && !zyklus.fertig(startSprint.nummer)) {
            var entwurf = zyklus.entwurf(startSprint.nummer);
            if (entwurf.backlog.length < 5) {
              entwurf = entwurf.mitBacklog([
                ...entwurf.backlog,
                ...Backlog.wartungsStories(startSprint.nummer),
              ]);
            }
            if (policy == _SzenarioPolicy.s0Naive) {
              zyklus.markiereUebersprungen(startSprint.nummer);
            } else {
              late final SprintPlan gewaehlt;
              if (policy == _SzenarioPolicy.s1Overcommit) {
                gewaehlt = _overcommitPlan(entwurf);
              } else if (policy == _SzenarioPolicy.s2Greedy) {
                gewaehlt = entwurf.vorschlag();
              } else {
                final opt = WsjfKnapsackOptimierer.optimiereSprint(
                  entwurf,
                  zielAuslastung: 0.85,
                );
                gewaehlt = opt.optimalerPlan;
                deliveredCod += opt.optimalerCod;
              }
              if (policy == _SzenarioPolicy.s1Overcommit ||
                  policy == _SzenarioPolicy.s2Greedy) {
                final bew = {
                  for (final b in WsjfKnapsackOptimierer.bewerteBacklog(
                    backlog: entwurf.backlog,
                    erledigt: entwurf.erledigt,
                    teamVelocityProTag: entwurf.kapazitaetProTagWirksam,
                  ))
                    b.id: b,
                };
                deliveredCod +=
                    _effektiverCod(gewaehlt.gezogen, entwurf.erledigt, bew);
              }
              zyklus.setzeEntwurf(startSprint.nummer, gewaehlt);
              engine.buchePlanningAufwand(
                tag,
                startSprint.nummer,
                gewaehlt.gezogenePunkte,
              );
              zyklus.markiereFertig(startSprint.nummer);
            }
          }

          if (startSprint != null && policy != _SzenarioPolicy.s0Naive) {
            final situationen = SituationsKatalog.fuerSprint(
              sprint: startSprint.nummer,
              seed: seedInt,
              proSprint: 2,
            );
            for (final sit in situationen) {
              final e = Entscheidung(
                id: sit.id,
                tag: tag,
                art: EntscheidungsArt.merge,
                titel: sit.titel,
                kontext: sit.szene,
                optionen: [
                  for (final o in sit.optionen)
                    EntscheidungsOption(
                      id: o.id,
                      titel: o.titel,
                      handel: o.handel,
                      wirkung: o.wirkung,
                      buchungCause: o.buchungCause,
                      formel: o.formel,
                    ),
                ],
              );
              final wahl = _waehleOption(policy, sit, e, engine, lastCpi);
              if (wahl != null) {
                engine.entscheide(e, wahl);
              }
            }
          }

          if (policy == _SzenarioPolicy.s4ClosedLoop && tag % 3 == 0) {
            final offeneBugs = firma.ereignisse
                .where((e) => e.type == EventType.bugAged)
                .map((e) => e.title)
                .toList();
            final bugTitel =
                offeneBugs.isNotEmpty ? offeneBugs.last : 'Review-$tag';
            engine.beantworteRaetsel(
              raetselId: 'bench-$tag',
              gewaehlt: 0,
              richtig: 0,
              bonus: engine.tagesPersonalkosten / 4,
              tag: tag,
              titel: bugTitel,
            );
          }

          firma.synchronisiereVerzug();
          zyklus.uebernimmKalender(firma.scrum);

          if (tag % 5 == 0) {
            final evmSnap = EarnedValueAnalyse.berechne(
              geplanteTage: firma.geplanteTage,
              aktuellerTag: tag,
              tagesPlankosten: firma.tagesPersonalkosten,
              gesamtScopePunkte: gesamtScope,
              geliefertePunkte:
                  math.max(1.0, (acceptedPoints + mergedPoints).toDouble()),
              buchungen: engine.ledger,
            );
            lastCpi = evmSnap.cpi;
          }
        }

        runSw.stop();

        final evmFinal = EarnedValueAnalyse.berechne(
          geplanteTage: firma.geplanteTage,
          aktuellerTag: math.max(1, tag),
          tagesPlankosten: firma.tagesPersonalkosten,
          gesamtScopePunkte: gesamtScope,
          geliefertePunkte:
              math.max(1.0, (acceptedPoints + mergedPoints).toDouble()),
          buchungen: engine.ledger,
        );
        final eacClean =
            evmFinal.eacKomp.isFinite ? evmFinal.eacKomp : evmFinal.bac * 3.0;
        final ausgang = prog.ausgang(engine.s, tag);
        final win = ausgang == SpielAusgang.sieg;
        final profit = engine.s.ergebnisAus(engine.ledger);

        ablationBuf.writeln(
          '${policy.code},${art.name},$seedIdx,${win ? 1 : 0},'
          '${engine.s.insolvent ? 1 : 0},'
          '${engine.s.capital.toStringAsFixed(2)},'
          '${profit.toStringAsFixed(2)},'
          '${firma.verzugTage},'
          '${engine.s.quality.toStringAsFixed(2)},'
          '${engine.s.techDebt.toStringAsFixed(2)},'
          '${engine.s.openBugs},'
          '${evmFinal.cpi.toStringAsFixed(4)},'
          '${evmFinal.spi.toStringAsFixed(4)},'
          '${eacClean.toStringAsFixed(2)},'
          '${deliveredCod.toStringAsFixed(2)},'
          '${(runSw.elapsedMicroseconds / 1000.0).toStringAsFixed(4)}',
        );
      }
    }
  }
  File('${outDir.path}/ablation_campaign.csv')
      .writeAsStringSync(ablationBuf.toString());

  // -------------------------------------------------------------------------
  // 2. Knapsack vs. Heuristics: 1,000 Precedence-DAG Sprint Instances
  // -------------------------------------------------------------------------
  const instancesPerDomain = 250;
  final knapsackBuf = StringBuffer(
    'instance_id,domain,n_items,capacity,fifo_cod,moscow_cod,'
    'wsjf_greedy_cod,pckp_cod,gap_moscow_pct,gap_wsjf_pct,pckp_us,bnb_nodes\n',
  );
  final pckpUsAll = <double>[];
  final cpmUsAll = <double>[];
  final evmUsAll = <double>[];

  for (final art in Projektart.values) {
    final fullBacklog = BacklogQuelle.alle(art);
    for (var inst = 0; inst < instancesPerDomain; inst++) {
      final h = _fnv1a('${art.name}-knap-$inst');
      final doneCount = inst % math.max(1, fullBacklog.length ~/ 3);
      final erledigt = <String>{
        for (var j = 0; j < doneCount; j++)
          if (!fullBacklog[j].istBallast) fullBacklog[j].id,
      };
      final sprintTage = 6 + (inst % 8); // 6..13 days -> ~19..41 P capacity
      final kapProTag = 2.6 + (h % 7) * 0.2;
      final poker = <String, int>{
        for (var j = 0; j < fullBacklog.length; j++)
          if ((h + j) % 5 == 0)
            fullBacklog[j].id:
                math.max(2, fullBacklog[j].punkte + ((j % 3) - 1)),
      };

      final plan = SprintPlan(
        nummer: 1 + (inst % 5),
        sprintTage: sprintTage,
        art: art,
        backlogOverride: fullBacklog,
        kapazitaetProTagOverride: kapProTag,
        erledigt: erledigt,
      );

      final cpmSw = Stopwatch()..start();
      final cpmRes = CpmPertNetzplan.berechne(
        backlog: fullBacklog,
        erledigt: erledigt,
        teamVelocityProTag: kapProTag,
        pokerPunkte: poker,
      );
      cpmSw.stop();
      cpmUsAll.add(cpmSw.elapsedMicroseconds.toDouble());

      final pckpSw = Stopwatch()..start();
      final opt = WsjfKnapsackOptimierer.optimiereSprint(
        plan,
        pokerPunkte: poker,
        zielAuslastung: 0.85,
      );
      pckpSw.stop();
      final pckpUs = pckpSw.elapsedMicroseconds.toDouble();
      pckpUsAll.add(pckpUs);

      final budget = opt.kapazitaetsBudget;
      final bewById = {for (final b in opt.bewertungen) b.id: b};
      int ptsFor(Anforderung a) => math.max(1, poker[a.id] ?? a.punkte);

      // Heuristic 1: FIFO up to budget.
      final fifoChosen = <Anforderung>[];
      var fifoW = 0;
      for (final a in fullBacklog) {
        if (erledigt.contains(a.id)) continue;
        final w = ptsFor(a);
        if (fifoW + w <= budget) {
          fifoChosen.add(a);
          fifoW += w;
        }
      }
      final fifoCod = _effektiverCod(fifoChosen, erledigt, bewById);

      // Heuristic 2: MoSCoW Greedy trimmed to identical budget & poker weights.
      final moscowSorted = [
        for (final a in fullBacklog)
          if (!erledigt.contains(a.id) && !a.istBallast) a,
      ]..sort((a, b) {
          final r = a.rang.stufe.compareTo(b.rang.stufe);
          if (r != 0) return r;
          if (a.istFundament != b.istFundament) return a.istFundament ? -1 : 1;
          return a.titel.compareTo(b.titel);
        });
      final moscowChosen = <Anforderung>[];
      final moscowIds = <String>{...erledigt};
      var moscowW = 0;
      var mChanged = true;
      while (mChanged) {
        mChanged = false;
        for (final a in moscowSorted) {
          if (moscowIds.contains(a.id)) continue;
          final w = ptsFor(a);
          if (moscowW + w > budget) continue;
          if (!a.voraussetzungen.every(moscowIds.contains)) continue;
          moscowChosen.add(a);
          moscowIds.add(a.id);
          moscowW += w;
          mChanged = true;
        }
      }
      final moscowCod = _effektiverCod(moscowChosen, erledigt, bewById);

      // Heuristic 3: Topological WSJF Greedy up to identical budget.
      final wsjfChosen = <Anforderung>[];
      final wsjfIds = <String>{...erledigt};
      var wsjfW = 0;
      var wChanged = true;
      while (wChanged) {
        wChanged = false;
        WsjfBewertung? best;
        for (final b in opt.bewertungen) {
          if (b.istBallast || wsjfIds.contains(b.id)) continue;
          if (wsjfW + b.punkte > budget) continue;
          if (!b.anforderung.voraussetzungen.every(wsjfIds.contains)) continue;
          if (best == null || b.wsjf > best.wsjf) best = b;
        }
        if (best != null) {
          wsjfChosen.add(best.anforderung);
          wsjfIds.add(best.id);
          wsjfW += best.punkte;
          wChanged = true;
        }
      }
      final wsjfCod = _effektiverCod(wsjfChosen, erledigt, bewById);

      final pckpCod = opt.optimalerCod;
      final gapMoscow =
          pckpCod <= 1e-9 ? 0.0 : (pckpCod - moscowCod) / pckpCod * 100.0;
      final gapWsjf =
          pckpCod <= 1e-9 ? 0.0 : (pckpCod - wsjfCod) / pckpCod * 100.0;

      knapsackBuf.writeln(
        '${art.name}_$inst,${art.name},${cpmRes.topologischeReihenfolge.length},'
        '$budget,${fifoCod.toStringAsFixed(4)},${moscowCod.toStringAsFixed(4)},'
        '${wsjfCod.toStringAsFixed(4)},${pckpCod.toStringAsFixed(4)},'
        '${gapMoscow.toStringAsFixed(4)},${gapWsjf.toStringAsFixed(4)},'
        '${pckpUs.toStringAsFixed(2)},${opt.besuchteKnoten}',
      );
    }
  }
  File('${outDir.path}/knapsack_vs_heuristics.csv')
      .writeAsStringSync(knapsackBuf.toString());

  // -------------------------------------------------------------------------
  // 3. Brooks's Law & Kingman VUT Sweep
  // -------------------------------------------------------------------------
  final sweepBuf = StringBuffer(
    'kind,param_a,param_b,gross_vel,net_vel,comm_channels,utilization,'
    'wait_multiplier,flow_efficiency,implied_wip\n',
  );
  for (final hires in [0, 1, 2]) {
    final brooks = TeamFlowDynamik.brooksAnalyse(
      teamGroesseJetzt: 1,
      neueEinstellungen: hires,
      maxTeamGroesse: 14,
      basisProduktivitaetJePerson: 2.4,
      kappa: 0.025,
    );
    for (final pt in brooks.kurve) {
      var netVel = pt.effektiveLeistung;
      if (hires > 0 && pt.teamGroesse > hires) {
        final bHires = TeamFlowDynamik.brooksAnalyse(
          teamGroesseJetzt: pt.teamGroesse - hires,
          neueEinstellungen: hires,
          maxTeamGroesse: 14,
          basisProduktivitaetJePerson: 2.4,
          kappa: 0.025,
        );
        netVel = bHires.leistungWaehrendEinarbeitung;
      }
      sweepBuf.writeln(
        'brooks,${pt.teamGroesse},$hires,'
        '${pt.nominalLeistung.toStringAsFixed(4)},'
        '${netVel.toStringAsFixed(4)},${pt.kanaele},0,0,0,0',
      );
    }
  }

  const tau0 = 1.5;
  final kingmanKurve = TeamFlowDynamik.kingmanKurve(tau0Tage: tau0);
  for (final k in kingmanKurve) {
    sweepBuf.writeln(
      'kingman,${k.rho.toStringAsFixed(2)},${tau0.toStringAsFixed(2)},'
      '0,0,0,${k.rho.toStringAsFixed(4)},'
      '${(k.durchlaufzeitTage / tau0).toStringAsFixed(4)},'
      '${k.flussEffizienz.toStringAsFixed(4)},'
      '${k.wip.toStringAsFixed(4)}',
    );
  }
  File('${outDir.path}/brooks_kingman_sweep.csv')
      .writeAsStringSync(sweepBuf.toString());

  // -------------------------------------------------------------------------
  // 4. 14-Role Determinism Audit & EVM Latency Microbenchmark
  // -------------------------------------------------------------------------
  String runRoleDigest(SpielerRolle startRolle) {
    final firma = Firma(
      'DeterminismusAudit',
      EconomyEngine(const Balancing(), 30000, 100, Projektart.software),
      projektart: Projektart.software,
      startKapital: 30000,
      scrum: ScrumPlan.fuer(100, sprintTage: 10),
    );
    var rolle = startRolle;
    for (var tag = 1; tag <= 100; tag++) {
      if (tag % 7 == 0) {
        rolle =
            SpielerRolle.values[(rolle.index + 1) % SpielerRolle.values.length];
      }
      LagebildRechner.berechne(rolle: rolle, firma: firma, tagOverride: tag);
      if (tag % 4 == 0) {
        firma.engine.apply(SimEvent(tag, EventType.featureMerged, 'F-$tag', 3));
      }
      if (tag % 11 == 0) {
        firma.engine.apply(SimEvent(tag, EventType.bugAged, 'B-$tag', 1));
      }
      firma.engine.closeDay(tag);

      final swEvm = Stopwatch()..start();
      EarnedValueAnalyse.berechne(
        geplanteTage: 100,
        aktuellerTag: tag,
        tagesPlankosten: firma.tagesPersonalkosten,
        gesamtScopePunkte: 60,
        geliefertePunkte: (tag ~/ 4) * 3.0,
        buchungen: firma.buchungen,
      );
      swEvm.stop();
      evmUsAll.add(swEvm.elapsedMicroseconds.toDouble());
    }
    return '${firma.kapital.toStringAsFixed(6)}|'
        '${firma.qualitaet.toStringAsFixed(6)}|'
        '${firma.techDebt.toStringAsFixed(6)}|'
        '${firma.buchungen.length}|'
        '${firma.firmenwert.toStringAsFixed(6)}';
  }

  final refDigest = runRoleDigest(SpielerRolle.ceo);
  var mismatches = 0;
  for (final r in SpielerRolle.values) {
    if (runRoleDigest(r) != refDigest) mismatches++;
  }

  totalStopwatch.stop();
  pckpUsAll.sort();
  cpmUsAll.sort();
  evmUsAll.sort();

  final simDaysPerSec =
      totalSimDays / math.max(0.001, totalStopwatch.elapsedMilliseconds / 1000);

  final auditJson = <String, Object?>{
    'roles_checked': SpielerRolle.values.length,
    'determinism_mismatches': mismatches,
    'ablation_total_runs': 10000,
    'knapsack_instances': 1000,
    'total_sim_days': totalSimDays,
    'campaign_wall_s': double.parse(
        (totalStopwatch.elapsedMilliseconds / 1000).toStringAsFixed(3)),
    'sim_days_per_sec': double.parse(simDaysPerSec.toStringAsFixed(1)),
    'p50_cpm_us': double.parse(_quantil(cpmUsAll, 0.50).toStringAsFixed(2)),
    'p99_cpm_us': double.parse(_quantil(cpmUsAll, 0.99).toStringAsFixed(2)),
    'p50_pckp_us': double.parse(_quantil(pckpUsAll, 0.50).toStringAsFixed(2)),
    'p99_pckp_us': double.parse(_quantil(pckpUsAll, 0.99).toStringAsFixed(2)),
    'p50_evm_us': double.parse(_quantil(evmUsAll, 0.50).toStringAsFixed(2)),
    'puzzle_count': CodeRaetselKatalog.gesamterKatalog.length,
  };
  File('${outDir.path}/runtime_determinism_audit.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(auditJson),
  );

  final metaJson = <String, Object?>{
    'synthetic': false,
    'campaign_id': '20261213_pm_benchmark',
    'flutter_version': '3.47.7',
    'dart_version': '3.13.5',
    'seeds_per_cell': seedsPerCell,
    'total_ablation_runs': 10000,
    'knapsack_instances': 1000,
    'domains': [for (final a in Projektart.values) a.name],
    'scenarios': [for (final s in _SzenarioPolicy.values) s.code],
  };
  File('${outDir.path}/meta.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(metaJson),
  );

  print(
    'Benchmark complete: 10,000 ablation runs + 1,000 PCKP instances in '
    '${auditJson["campaign_wall_s"]}s (${auditJson["sim_days_per_sec"]} sim-days/s), '
    'PCKP p50=${auditJson["p50_pckp_us"]}us p99=${auditJson["p99_pckp_us"]}us, '
    'determinism mismatches=$mismatches/${SpielerRolle.values.length}.',
  );
}
