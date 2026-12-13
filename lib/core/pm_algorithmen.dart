// PM-Algorithmen — deterministische Kernmodelle fuer Planung, Priorisierung,
// Controlling, Team-Flow und probabilistische Prognose.
//
// REINER DART-KERN (ARC-02): keine Flutter-Imports, kein dart:ui, kein dart:io,
// kein DateTime.now(), kein ungeseedetes Random().

import 'dart:collection';
import 'dart:math' as math;

import 'backlog.dart';
import 'economy.dart';
import 'git_flow.dart';
import 'schaetzung.dart';

part 'pm_algorithmen_teil_flow.dart';

// ---------------------------------------------------------------------------
// Gemeinsame reine Hilfsfunktionen
// ---------------------------------------------------------------------------

int _fnv1a32(String text) {
  var h = 0x811c9dc5;
  for (final code in text.codeUnits) {
    h = ((h ^ code) * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// Standardnormal-CDF via Abramowitz & Stegun (26.2.17, Fehler < 7.5e-8).
double _normalCdf(double x) {
  if (x.isNaN) return 0.5;
  if (x == double.infinity) return 1.0;
  if (x == double.negativeInfinity) return 0.0;
  final sign = x < 0 ? -1.0 : 1.0;
  final ax = x.abs();
  final t = 1.0 / (1.0 + 0.2316419 * ax);
  final poly = t *
      (0.319381530 +
          t *
              (-0.356563782 +
                  t * (1.781477937 + t * (-1.821255978 + t * 1.330274429))));
  final pdf = math.exp(-0.5 * ax * ax) / math.sqrt(2.0 * math.pi);
  final cdfPos = 1.0 - pdf * poly;
  return (sign >= 0 ? cdfPos : 1.0 - cdfPos).clamp(0.0, 1.0);
}

double _standardNormal(math.Random rng) {
  final u1 = math.max(1e-12, rng.nextDouble());
  return math.sqrt(-2.0 * math.log(u1)) *
      math.cos(2.0 * math.pi * rng.nextDouble());
}

double _quantil(List<double> sortiert, double q) {
  if (sortiert.isEmpty) return 0.0;
  if (sortiert.length == 1) return sortiert.first;
  final pos = (sortiert.length - 1) * q.clamp(0.0, 1.0);
  final lo = pos.floor();
  final hi = pos.ceil();
  return lo == hi
      ? sortiert[lo]
      : sortiert[lo] + (sortiert[hi] - sortiert[lo]) * (pos - lo);
}

double _cleanZero(double v) => v.abs() < 1e-12 ? 0.0 : v;

// ---------------------------------------------------------------------------
// 1. CpmPertNetzplan (CPM + PERT)
// ---------------------------------------------------------------------------

class CpmKnoten {
  final Anforderung anforderung;
  final double optimistischPunkte, wahrscheinlichPunkte, pessimistischPunkte;
  final double erwartetPunkte, sigmaPunkte, dauerTage, sigmaTage;
  final double es, ef, ls, lf, gesamtpuffer, freierPuffer;
  final List<String> vorgaenger, nachfolger;

  const CpmKnoten({
    required this.anforderung,
    required this.optimistischPunkte,
    required this.wahrscheinlichPunkte,
    required this.pessimistischPunkte,
    required this.erwartetPunkte,
    required this.sigmaPunkte,
    required this.dauerTage,
    required this.sigmaTage,
    required this.es,
    required this.ef,
    required this.ls,
    required this.lf,
    required this.gesamtpuffer,
    required this.freierPuffer,
    required this.vorgaenger,
    required this.nachfolger,
  });

  String get id => anforderung.id;
  double get tf => gesamtpuffer;
  double get ff => freierPuffer;
  bool get istKritisch => gesamtpuffer <= 1e-6;
}

class CpmErgebnis {
  final Map<String, CpmKnoten> knoten;
  final List<String> topologischeReihenfolge, kritischerPfad;
  final double gesamtDauerTage, sigmaKritischerPfad;
  final double p50Tage, p85Tage, p95Tage, pTermingerecht, teamVelocityProTag;
  final List<String> fehlendeVoraussetzungen, zyklusKnoten, ballastIds;
  final bool hatZyklus;

  const CpmErgebnis({
    required this.knoten,
    required this.topologischeReihenfolge,
    required this.kritischerPfad,
    required this.gesamtDauerTage,
    required this.sigmaKritischerPfad,
    required this.p50Tage,
    required this.p85Tage,
    required this.p95Tage,
    required this.pTermingerecht,
    required this.teamVelocityProTag,
    required this.fehlendeVoraussetzungen,
    required this.hatZyklus,
    required this.zyklusKnoten,
    required this.ballastIds,
  });
}

class _CpmWork {
  final Anforderung a;
  final List<String> preds = [];
  final List<String> succs = [];
  double o = 0, m = 0, p = 0, mu = 0, sigmaP = 0, d = 0, sigmaD = 0;
  double es = 0, ef = 0, ls = 0, lf = 0;
  _CpmWork(this.a);
}

abstract final class CpmPertNetzplan {
  static CpmErgebnis berechne({
    required List<Anforderung> backlog,
    Set<String> erledigt = const {},
    double teamVelocityProTag = 3.2,
    Map<String, int> pokerPunkte = const {},
    List<SchaetzPunkt> belegPunkte = const [],
    int zielTage = 90,
  }) {
    final vEff =
        teamVelocityProTag.isNaN ? 0.25 : math.max(0.25, teamVelocityProTag);

    final work = <String, _CpmWork>{};
    final ballastIds = <String>[];
    for (final a in backlog) {
      if (erledigt.contains(a.id)) continue;
      if (a.istBallast) {
        ballastIds.add(a.id);
        continue;
      }
      work.putIfAbsent(a.id, () => _CpmWork(a));
    }

    final inDeg = <String, int>{for (final id in work.keys) id: 0};
    final fehlende = <String>{};
    for (final entry in work.entries) {
      final seen = <String>{};
      for (final pre in entry.value.a.voraussetzungen) {
        if (!seen.add(pre) || erledigt.contains(pre)) continue;
        final preWork = work[pre];
        if (preWork == null) {
          fehlende.add(pre);
          continue;
        }
        entry.value.preds.add(pre);
        preWork.succs.add(entry.key);
        inDeg[entry.key] = inDeg[entry.key]! + 1;
      }
    }

    // Kahn's topologische Sortierung.
    final queue = Queue<String>.from(
      work.keys.where((id) => inDeg[id] == 0),
    );
    final topo = <String>[];
    while (queue.isNotEmpty) {
      final u = queue.removeFirst();
      topo.add(u);
      for (final v in work[u]!.succs) {
        final d = inDeg[v]! - 1;
        inDeg[v] = d;
        if (d == 0) queue.addLast(v);
      }
    }

    if (topo.length < work.length) {
      final unbesucht = work.keys.where((id) => !topo.contains(id)).toSet();
      final outDeg = <String, int>{
        for (final id in unbesucht)
          id: work[id]!.succs.where(unbesucht.contains).length,
      };
      final peelQ = Queue<String>.from(
        unbesucht.where((id) => outDeg[id] == 0),
      );
      final kern = Set<String>.of(unbesucht);
      while (peelQ.isNotEmpty) {
        final sink = peelQ.removeFirst();
        if (!kern.remove(sink)) continue;
        for (final pre in work[sink]!.preds) {
          if (!kern.contains(pre)) continue;
          outDeg[pre] = outDeg[pre]! - 1;
          if (outDeg[pre] == 0) peelQ.addLast(pre);
        }
      }
      return CpmErgebnis(
        knoten: const {},
        topologischeReihenfolge: List.unmodifiable(topo),
        kritischerPfad: const [],
        gesamtDauerTage: 0.0,
        sigmaKritischerPfad: 0.0,
        p50Tage: 0.0,
        p85Tage: 0.0,
        p95Tage: 0.0,
        pTermingerecht: 0.0,
        teamVelocityProTag: vEff,
        fehlendeVoraussetzungen: List.unmodifiable(fehlende.toList()),
        hatZyklus: true,
        zyklusKnoten: List.unmodifiable(
          work.keys.where(kern.contains).toList(),
        ),
        ballastIds: List.unmodifiable(ballastIds),
      );
    }

    if (work.isEmpty) {
      return CpmErgebnis(
        knoten: const {},
        topologischeReihenfolge: const [],
        kritischerPfad: const [],
        gesamtDauerTage: 0.0,
        sigmaKritischerPfad: 0.0,
        p50Tage: 0.0,
        p85Tage: 0.0,
        p95Tage: 0.0,
        pTermingerecht: _normalCdf(zielTage / 1e-6),
        teamVelocityProTag: vEff,
        fehlendeVoraussetzungen: const [],
        hatZyklus: false,
        zyklusKnoten: const [],
        ballastIds: List.unmodifiable(ballastIds),
      );
    }

    final belegXs = belegPunkte.length >= 3
        ? [for (final p in belegPunkte) p.x]
        : const <double>[];
    final belegYs = belegPunkte.length >= 3
        ? [for (final p in belegPunkte) p.y]
        : const <double>[];

    // PERT-3-Punkt & Forward Pass (ES, EF).
    var gesamtDauer = 0.0;
    for (final id in topo) {
      final w = work[id]!;
      w.m = (pokerPunkte[id] ?? w.a.punkte).toDouble();
      w.o = w.m * (w.a.istFundament ? 0.80 : 0.75);
      w.p = w.m *
          (1.35 +
              (w.a.istFundament ? 0.25 : 0.0) +
              (w.a.istBug ? 0.30 : 0.0) +
              0.08 * w.succs.length);
      if (belegXs.length >= 3) {
        final s = Schaetzgenauigkeit.fuer(
          xNeu: w.a.churn.toDouble(),
          fallbackPunkte: w.m,
          xs: belegXs,
          ys: belegYs,
        );
        w.p = math.max(w.p, w.m + s.range);
      }
      w.mu = (w.o + 4.0 * w.m + w.p) / 6.0;
      w.sigmaP = (w.p - w.o) / 6.0;
      w.d = w.mu / vEff;
      w.sigmaD = w.sigmaP / vEff;

      var es = 0.0;
      for (final pre in w.preds) {
        final preEf = work[pre]!.ef;
        if (preEf > es) es = preEf;
      }
      w.es = es;
      w.ef = es + w.d;
      if (w.ef > gesamtDauer) gesamtDauer = w.ef;
    }

    // Backward Pass (LF, LS).
    for (var i = topo.length - 1; i >= 0; i--) {
      final w = work[topo[i]]!;
      if (w.succs.isEmpty) {
        w.lf = gesamtDauer;
      } else {
        var lf = double.infinity;
        for (final s in w.succs) {
          if (work[s]!.ls < lf) lf = work[s]!.ls;
        }
        w.lf = lf;
      }
      w.ls = w.lf - w.d;
    }

    final knoten = <String, CpmKnoten>{};
    final kritischerPfad = <String>[];
    var sigmaCpSq = 0.0;
    for (final id in topo) {
      final w = work[id]!;
      final tf = _cleanZero(w.ls - w.es);
      var minSuccEs = gesamtDauer;
      if (w.succs.isNotEmpty) {
        minSuccEs = double.infinity;
        for (final s in w.succs) {
          if (work[s]!.es < minSuccEs) minSuccEs = work[s]!.es;
        }
      }
      final k = CpmKnoten(
        anforderung: w.a,
        optimistischPunkte: w.o,
        wahrscheinlichPunkte: w.m,
        pessimistischPunkte: w.p,
        erwartetPunkte: w.mu,
        sigmaPunkte: w.sigmaP,
        dauerTage: w.d,
        sigmaTage: w.sigmaD,
        es: w.es,
        ef: w.ef,
        ls: w.ls,
        lf: w.lf,
        gesamtpuffer: tf,
        freierPuffer: _cleanZero(minSuccEs - w.ef),
        vorgaenger: List.unmodifiable(w.preds),
        nachfolger: List.unmodifiable(w.succs),
      );
      knoten[id] = k;
      if (k.istKritisch) {
        kritischerPfad.add(id);
        sigmaCpSq += k.sigmaTage * k.sigmaTage;
      }
    }

    final sigmaCp = math.sqrt(sigmaCpSq);
    return CpmErgebnis(
      knoten: UnmodifiableMapView(knoten),
      topologischeReihenfolge: List.unmodifiable(topo),
      kritischerPfad: List.unmodifiable(kritischerPfad),
      gesamtDauerTage: gesamtDauer,
      sigmaKritischerPfad: sigmaCp,
      p50Tage: gesamtDauer,
      p85Tage: gesamtDauer + 1.036433 * sigmaCp,
      p95Tage: gesamtDauer + 1.644854 * sigmaCp,
      pTermingerecht: _normalCdf(
        (zielTage - gesamtDauer) / math.max(sigmaCp, 1e-6),
      ),
      teamVelocityProTag: vEff,
      fehlendeVoraussetzungen: List.unmodifiable(fehlende.toList()),
      hatZyklus: false,
      zyklusKnoten: const [],
      ballastIds: List.unmodifiable(ballastIds),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. WsjfKnapsackOptimierer (Reinertsen CoD/WSJF + Exact PCKP)
// ---------------------------------------------------------------------------

class WsjfBewertung {
  final Anforderung anforderung;
  final int punkte, entsperrteAnzahl;
  final double businessValue, timeCriticality, opportunityEnablement;
  final double costOfDelay, wsjf, gesamtpuffer;
  final bool istBallast;

  const WsjfBewertung({
    required this.anforderung,
    required this.punkte,
    required this.businessValue,
    required this.timeCriticality,
    required this.opportunityEnablement,
    required this.costOfDelay,
    required this.wsjf,
    required this.gesamtpuffer,
    required this.entsperrteAnzahl,
    required this.istBallast,
  });

  String get id => anforderung.id;
}

class KnapsackSprintErgebnis {
  final SprintPlan optimalerPlan;
  final List<WsjfBewertung> bewertungen;
  final double optimalerCod, aktuellerCod, vorschlagCod;
  final double optimalitaetsLueckeProzent;
  final int besuchteKnoten, kapazitaetsBudget;
  final bool exaktGeloest;

  const KnapsackSprintErgebnis({
    required this.optimalerPlan,
    required this.bewertungen,
    required this.optimalerCod,
    required this.aktuellerCod,
    required this.vorschlagCod,
    required this.optimalitaetsLueckeProzent,
    required this.besuchteKnoten,
    required this.kapazitaetsBudget,
    required this.exaktGeloest,
  });
}

abstract final class WsjfKnapsackOptimierer {
  static double _businessValue(Anforderung a) {
    if (a.istBallast) return 0.0;
    final basis = switch (a.rang) {
      Rang.muss => 10.0,
      Rang.soll => 6.5,
      Rang.kann => 3.5,
      Rang.spaeter => 1.5,
    };
    return basis + (a.istBug ? 2.0 : 0.0);
  }

  static List<WsjfBewertung> bewerteBacklog({
    required List<Anforderung> backlog,
    Set<String> erledigt = const {},
    Map<String, int> pokerPunkte = const {},
    double teamVelocityProTag = SprintPlan.kapazitaetProTag,
    CpmErgebnis? cpm,
  }) {
    final cpmErgebnis = cpm ??
        CpmPertNetzplan.berechne(
          backlog: backlog,
          erledigt: erledigt,
          teamVelocityProTag: teamVelocityProTag,
          pokerPunkte: pokerPunkte,
        );

    final offen = <Anforderung>[];
    final seen = <String>{};
    for (final a in backlog) {
      if (!erledigt.contains(a.id) && seen.add(a.id)) offen.add(a);
    }

    final aktivIds = {
      for (final a in offen)
        if (!a.istBallast) a.id
    };
    final succs = <String, List<String>>{for (final id in aktivIds) id: []};
    for (final a in offen) {
      if (a.istBallast) continue;
      for (final pre in a.voraussetzungen.toSet()) {
        if (aktivIds.contains(pre)) succs[pre]!.add(a.id);
      }
    }

    final bvMap = <String, double>{
      for (final a in offen) a.id: _businessValue(a),
    };
    final descMemo = <String, Set<String>>{};
    final visiting = <String>{};
    Set<String> descendants(String id) {
      final cached = descMemo[id];
      if (cached != null) return cached;
      if (!visiting.add(id)) return const <String>{};
      final res = <String>{};
      for (final s in succs[id] ?? const <String>[]) {
        res.add(s);
        res.addAll(descendants(s));
      }
      visiting.remove(id);
      return descMemo[id] = res;
    }

    return [
      for (final a in offen)
        () {
          final p = math.max(1, pokerPunkte[a.id] ?? a.punkte);
          if (a.istBallast) {
            return WsjfBewertung(
              anforderung: a,
              punkte: p,
              businessValue: 0.0,
              timeCriticality: 0.0,
              opportunityEnablement: 0.0,
              costOfDelay: 0.0,
              wsjf: 0.0,
              gesamtpuffer: 0.0,
              entsperrteAnzahl: 0,
              istBallast: true,
            );
          }
          final bv = bvMap[a.id]!;
          final tf = cpmErgebnis.knoten[a.id]?.gesamtpuffer ?? 0.0;
          final tc = 10.0 / (1.0 + 0.25 * math.max(0.0, tf));
          final desc = descendants(a.id);
          final unlocked =
              desc.fold<double>(0.0, (s, dId) => s + (bvMap[dId] ?? 0.0));
          final oe = (a.istFundament ? 5.0 : 0.0) + 0.35 * unlocked;
          final cod = bv + tc + oe;
          return WsjfBewertung(
            anforderung: a,
            punkte: p,
            businessValue: bv,
            timeCriticality: tc,
            opportunityEnablement: oe,
            costOfDelay: cod,
            wsjf: cod / p,
            gesamtpuffer: tf,
            entsperrteAnzahl: desc.length,
            istBallast: false,
          );
        }(),
    ];
  }

  static KnapsackSprintErgebnis optimiereSprint(
    SprintPlan plan, {
    Map<String, int> pokerPunkte = const {},
    double zielAuslastung = 0.85,
  }) {
    final budget = math.max(3, (plan.kapazitaet * zielAuslastung).floor());
    final bewertungen = bewerteBacklog(
      backlog: plan.backlog,
      erledigt: plan.erledigt,
      pokerPunkte: pokerPunkte,
      teamVelocityProTag: plan.kapazitaetProTagWirksam,
    );
    final bewById = {for (final b in bewertungen) b.id: b};
    final kandMap = {
      for (final b in bewertungen)
        if (!b.istBallast) b.id: b,
    };

    final inDeg = <String, int>{};
    final succs = <String, List<String>>{for (final id in kandMap.keys) id: []};
    final preds = <String, List<String>>{for (final id in kandMap.keys) id: []};
    for (final entry in kandMap.entries) {
      var fehltExtern = false;
      var deg = 0;
      for (final pre in entry.value.anforderung.voraussetzungen.toSet()) {
        if (plan.erledigt.contains(pre)) continue;
        if (!kandMap.containsKey(pre)) {
          fehltExtern = true;
          break;
        }
        preds[entry.key]!.add(pre);
        succs[pre]!.add(entry.key);
        deg++;
      }
      inDeg[entry.key] = fehltExtern ? 1000000 : deg;
    }

    final verfuegbar = [
      for (final id in kandMap.keys)
        if (inDeg[id] == 0) id,
    ];
    int cmpWsjf(String aId, String bId) {
      final a = kandMap[aId]!;
      final b = kandMap[bId]!;
      final c = b.wsjf.compareTo(a.wsjf);
      if (c != 0) return c;
      final c2 = b.costOfDelay.compareTo(a.costOfDelay);
      if (c2 != 0) return c2;
      final c3 = a.punkte.compareTo(b.punkte);
      return c3 != 0 ? c3 : a.id.compareTo(b.id);
    }

    final topoOrder = <WsjfBewertung>[];
    while (verfuegbar.isNotEmpty) {
      verfuegbar.sort(cmpWsjf);
      final u = verfuegbar.removeAt(0);
      topoOrder.add(kandMap[u]!);
      for (final v in succs[u]!) {
        inDeg[v] = inDeg[v]! - 1;
        if (inDeg[v] == 0) verfuegbar.add(v);
      }
    }

    final n = topoOrder.length;
    var besuchte = 0;
    var bestCod = 0.0;
    var bestSelection = <WsjfBewertung>[];
    // Nutzt zwei 30-Bit-Wortmasken (bis n <= 60) ohne 32-Bit-JS-Shift-Ueberlauf.
    final exakt = n <= 60;

    if (n == 0) {
      besuchte = 1;
    } else if (exakt) {
      final idxById = {for (var i = 0; i < n; i++) topoOrder[i].id: i};
      final weights = List<int>.generate(n, (i) => topoOrder[i].punkte);
      final cods = List<double>.generate(n, (i) => topoOrder[i].costOfDelay);
      final prereqLo = List<int>.filled(n, 0);
      final prereqHi = List<int>.filled(n, 0);
      final transLo = List<int>.filled(n, 0);
      final transHi = List<int>.filled(n, 0);

      for (var i = 0; i < n; i++) {
        var lo = 0;
        var hi = 0;
        for (final pre in preds[topoOrder[i].id]!) {
          final pIdx = idxById[pre]!;
          if (pIdx < 30) {
            lo |= 1 << pIdx;
          } else {
            hi |= 1 << (pIdx - 30);
          }
        }
        prereqLo[i] = lo;
        prereqHi[i] = hi;
      }
      for (var i = n - 1; i >= 0; i--) {
        var lo = 0;
        var hi = 0;
        for (final s in succs[topoOrder[i].id]!) {
          final sIdx = idxById[s]!;
          if (sIdx < 30) {
            lo |= 1 << sIdx;
          } else {
            hi |= 1 << (sIdx - 30);
          }
          lo |= transLo[sIdx];
          hi |= transHi[sIdx];
        }
        transLo[i] = lo;
        transHi[i] = hi;
      }

      // Warmstart mit topologischem WSJF-Greedy fuer enges Anfangs-Bound.
      var bestLo = 0;
      var bestHi = 0;
      {
        var wWarm = 0;
        var cWarm = 0.0;
        var loWarm = 0;
        var hiWarm = 0;
        var changed = true;
        while (changed) {
          changed = false;
          var pick = -1;
          for (var i = 0; i < n; i++) {
            final chosen = i < 30
                ? (loWarm & (1 << i)) != 0
                : (hiWarm & (1 << (i - 30))) != 0;
            if (chosen || wWarm + weights[i] > budget) continue;
            if ((loWarm & prereqLo[i]) != prereqLo[i] ||
                (hiWarm & prereqHi[i]) != prereqHi[i]) {
              continue;
            }
            if (pick == -1 || topoOrder[i].wsjf > topoOrder[pick].wsjf) {
              pick = i;
            }
          }
          if (pick != -1) {
            if (pick < 30) {
              loWarm |= 1 << pick;
            } else {
              hiWarm |= 1 << (pick - 30);
            }
            wWarm += weights[pick];
            cWarm += cods[pick];
            changed = true;
          }
        }
        bestCod = cWarm;
        bestLo = loWarm;
        bestHi = hiWarm;
      }

      final byWsjfDesc = List<int>.generate(n, (i) => i)
        ..sort((i, j) {
          final c = topoOrder[j].wsjf.compareTo(topoOrder[i].wsjf);
          return c != 0 ? c : i.compareTo(j);
        });

      double lpBound(int idx, int remCap, double curCod, int bLo, int bHi) {
        var ub = curCod;
        var cap = remCap;
        if (cap <= 0) return ub;
        for (final j in byWsjfDesc) {
          if (j < idx) continue;
          final isBlocked =
              j < 30 ? (bLo & (1 << j)) != 0 : (bHi & (1 << (j - 30))) != 0;
          if (isBlocked) continue;
          final w = weights[j];
          if (w <= cap) {
            ub += cods[j];
            cap -= w;
            if (cap == 0) break;
          } else {
            ub += cods[j] * (cap / w);
            break;
          }
        }
        return ub;
      }

      const maxKnoten = 50000;
      void dfs(int idx, int curW, double curCod, int cLo, int cHi, int bLo,
          int bHi) {
        if (besuchte >= maxKnoten) return;
        besuchte++;
        if (curCod > bestCod + 1e-11) {
          bestCod = curCod;
          bestLo = cLo;
          bestHi = cHi;
        }
        if (idx >= n) return;
        if (lpBound(idx, budget - curW, curCod, bLo, bHi) <= bestCod + 1e-11) {
          return;
        }
        final isBlocked =
            idx < 30 ? (bLo & (1 << idx)) != 0 : (bHi & (1 << (idx - 30))) != 0;
        final w = weights[idx];
        if (!isBlocked &&
            (cLo & prereqLo[idx]) == prereqLo[idx] &&
            (cHi & prereqHi[idx]) == prereqHi[idx] &&
            curW + w <= budget) {
          final nextLo = idx < 30 ? (cLo | (1 << idx)) : cLo;
          final nextHi = idx < 30 ? cHi : (cHi | (1 << (idx - 30)));
          dfs(idx + 1, curW + w, curCod + cods[idx], nextLo, nextHi, bLo, bHi);
        }
        dfs(
          idx + 1,
          curW,
          curCod,
          cLo,
          cHi,
          bLo | transLo[idx],
          bHi | transHi[idx],
        );
      }

      dfs(0, 0, 0.0, 0, 0, 0, 0);
      bestSelection = [
        for (var i = 0; i < n; i++)
          if (i < 30
              ? (bestLo & (1 << i)) != 0
              : (bestHi & (1 << (i - 30))) != 0)
            topoOrder[i],
      ];
    } else {
      final chosen = <String>{};
      var weight = 0;
      var changed = true;
      while (changed) {
        changed = false;
        WsjfBewertung? pick;
        for (final cand in topoOrder) {
          if (chosen.contains(cand.id) || weight + cand.punkte > budget) {
            continue;
          }
          if (!preds[cand.id]!.every(chosen.contains)) continue;
          if (pick == null || cand.wsjf > pick.wsjf) pick = cand;
        }
        if (pick != null) {
          chosen.add(pick.id);
          weight += pick.punkte;
          bestCod += pick.costOfDelay;
          bestSelection.add(pick);
          besuchte++;
          changed = true;
        }
      }
    }

    final optimalerPlan = SprintPlan(
      nummer: plan.nummer,
      sprintTage: plan.sprintTage,
      art: plan.art,
      gezogen: [for (final s in bestSelection) s.anforderung],
      backlogOverride: plan.backlogOverride,
      kapazitaetProTagOverride: plan.kapazitaetProTagOverride,
      erledigt: plan.erledigt,
    );

    final aktuellerCod = _effektiverCod(plan.gezogen, plan.erledigt, bewById);
    final vorschlagCod =
        _effektiverCod(plan.vorschlag().gezogen, plan.erledigt, bewById);
    final luecke = bestCod <= 1e-9
        ? 0.0
        : math.max(0.0, (bestCod - vorschlagCod) / bestCod * 100.0);

    return KnapsackSprintErgebnis(
      optimalerPlan: optimalerPlan,
      bewertungen: List.unmodifiable(bewertungen),
      optimalerCod: bestCod,
      aktuellerCod: aktuellerCod,
      vorschlagCod: vorschlagCod,
      optimalitaetsLueckeProzent: luecke,
      besuchteKnoten: besuchte,
      kapazitaetsBudget: budget,
      exaktGeloest: exakt,
    );
  }

  static double _effektiverCod(
    List<Anforderung> gezogen,
    Set<String> erledigt,
    Map<String, WsjfBewertung> bewById,
  ) {
    final nichtBallast = <String, Anforderung>{};
    for (final a in gezogen) {
      if (!a.istBallast) nichtBallast.putIfAbsent(a.id, () => a);
    }
    final gueltig = <String>{...erledigt};
    var progress = true;
    while (progress) {
      progress = false;
      for (final e in nichtBallast.entries) {
        if (!gueltig.contains(e.key) &&
            e.value.voraussetzungen.every(gueltig.contains)) {
          gueltig.add(e.key);
          progress = true;
        }
      }
    }
    return nichtBallast.keys
        .where(gueltig.contains)
        .fold<double>(0.0, (s, id) => s + (bewById[id]?.costOfDelay ?? 0.0));
  }
}

// ---------------------------------------------------------------------------
// 3. EarnedValueAnalyse (EVM)
// ---------------------------------------------------------------------------

class EvmTagesPunkt {
  final int tag;
  final double pv, ev, ac, sv, cv, spi, cpi;

  const EvmTagesPunkt({
    required this.tag,
    required this.pv,
    required this.ev,
    required this.ac,
    required this.sv,
    required this.cv,
    required this.spi,
    required this.cpi,
  });
}

class EvmBericht {
  final int geplanteTage, aktuellerTag;
  final double bac, pv, ev, ac, sv, cv, spi, cpi;
  final double eacCpi, eacKomp, etc, vac, tcpi;
  final List<EvmTagesPunkt> verlauf;

  const EvmBericht({
    required this.geplanteTage,
    required this.aktuellerTag,
    required this.bac,
    required this.pv,
    required this.ev,
    required this.ac,
    required this.sv,
    required this.cv,
    required this.spi,
    required this.cpi,
    required this.eacCpi,
    required this.eacKomp,
    required this.etc,
    required this.vac,
    required this.tcpi,
    required this.verlauf,
  });
}

abstract final class EarnedValueAnalyse {
  static EvmBericht berechne({
    required int geplanteTage,
    required int aktuellerTag,
    required double tagesPlankosten,
    required double gesamtScopePunkte,
    required double geliefertePunkte,
    required List<LedgerEntry> buchungen,
    Map<int, double>? geliefertePunkteJeTag,
  }) {
    final tagePlan = math.max(1, geplanteTage);
    final tagJetzt = math.max(0, aktuellerTag);
    final double bac = tagePlan.toDouble() * math.max(0.0, tagesPlankosten);
    final hatTagesMap =
        geliefertePunkteJeTag != null && geliefertePunkteJeTag.isNotEmpty;

    double pvFuerTag(int t) => bac * (t / tagePlan).clamp(0.0, 1.0);
    double evAusPunkten(double punkte) => gesamtScopePunkte <= 0
        ? 0.0
        : bac * (punkte / gesamtScopePunkte).clamp(0.0, 1.0);

    double acBisTag(int t) {
      var sum = 0.0;
      for (final b in buchungen) {
        if (b.day > t || b.amount >= 0) continue;
        if ((buchungswirkung[b.art] ?? const Buchungswirkung()).erfolg) {
          sum += -b.amount;
        }
      }
      return sum;
    }

    final verlauf = <EvmTagesPunkt>[];
    var kumPts = 0.0;
    for (var t = 1; t <= tagJetzt; t++) {
      final pvT = pvFuerTag(t);
      kumPts = hatTagesMap
          ? kumPts + (geliefertePunkteJeTag[t] ?? 0.0)
          : (tagJetzt <= 0 ? 0.0 : geliefertePunkte * (t / tagJetzt));
      final evT = evAusPunkten(kumPts);
      final acT = acBisTag(t);
      verlauf.add(EvmTagesPunkt(
        tag: t,
        pv: pvT,
        ev: evT,
        ac: acT,
        sv: evT - pvT,
        cv: evT - acT,
        spi: pvT <= 0 ? 1.0 : evT / pvT,
        cpi: acT <= 0 ? 1.0 : evT / acT,
      ));
    }

    final pv = pvFuerTag(tagJetzt);
    final ev = evAusPunkten(geliefertePunkte);
    final ac = acBisTag(tagJetzt);
    final spi = pv <= 0 ? 1.0 : ev / pv;
    final cpi = ac <= 0 ? 1.0 : ev / ac;
    final eacCpi =
        cpi >= 0.05 ? bac / cpi : ac + (bac - ev) / math.max(0.05, cpi);
    final eacKomp = ac + (bac - ev) / math.max(0.05, cpi * spi);
    final restArbeit = math.max(0.0, bac - ev);
    final restBudget = bac - ac;

    return EvmBericht(
      geplanteTage: tagePlan,
      aktuellerTag: tagJetzt,
      bac: bac,
      pv: pv,
      ev: ev,
      ac: ac,
      sv: ev - pv,
      cv: ev - ac,
      spi: spi,
      cpi: cpi,
      eacCpi: eacCpi,
      eacKomp: eacKomp,
      etc: math.max(0.0, eacCpi - ac),
      vac: bac - eacCpi,
      tcpi: restArbeit <= 0
          ? 0.0
          : (restBudget <= 1e-9 ? double.infinity : restArbeit / restBudget),
      verlauf: List.unmodifiable(verlauf),
    );
  }
}
