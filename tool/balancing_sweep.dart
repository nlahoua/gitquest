// Breite Parameter-Suche — Stichproben-Grid ueber die Hebel.
//
// Ziel: die Kombination finden, die die Zielwerte des Balancing-Passes
// trifft (Sieg gutes Spiel 30-40%, Insolvenz 15-25%, Entscheidungshebel
// messbar, Knapp rettbar, Tech-Debt-60k nicht toedlich, Rang S erreichbar).
//
// Aufruf: dart run tool/balancing_sweep.dart
// Reiner Dart, keine Flutter-Abhaengigkeit.

import 'dart:math';

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/progression.dart';

import 'balancing_tune_sim.dart';

/// Ein Kandidat des breiten Sweeps (Balancing + Zielschwellen).
class Kandidat {
  final String name;
  final TuningsKandidat t;
  const Kandidat(this.name, this.t);
}

void main() {
  // WICHTIG: gleicher Umfang und gleiche Seed-Folge wie die echte
  // Auswertung (tool/simulation_1000.dart). Sonst optimiert der Sweep auf
  // eine kleine Stichprobe, die die spätere Verteilung nicht trifft
  // (genau das passierte: 16 Runs zeigten 15,9 % Insolvenz, 1008 Runs 40,9 %).
  final runs = int.tryParse(const String.fromEnvironment('SWEEP_RUNS')) ?? 42;
  final szenarien = <Szenario>[
    const Szenario('Normal (10k, Q60, R50)'),
    const Szenario('Knapp (3k, Q45, R35, 3 Bugs)',
        startKapital: 3000,
        startQualitaet: 45,
        startReputation: 35,
        startBugs: 3),
    const Szenario('Tech-Debt-lastig (60k, Q50, 70k Kapital)',
        startKapital: 70000, startQualitaet: 50, startDebt: 60000),
    const Szenario('Traumstart (25k, Q80, R70)',
        startKapital: 25000, startQualitaet: 80, startReputation: 70),
  ];

  // Grid ueber die wichtigsten Hebel. Bewusst grob (Zeitbudget), der
  // Harness soll die Richtung zeigen; die Feinjustage macht der Sieger.
  final kandidaten = <Kandidat>[];
  for (final fix in [420.0, 460.0, 500.0]) {
    for (final qErtrag in [2.5, 3.5, 5.0]) {
      for (final rufRabatt in [0.3, 0.4]) {
        for (final qErhalt in [1.0, 1.5]) {
          for (final zb in [2]) {
            final b = Balancing(
              tagesFixkosten: fix,
              qualitaetsErtrag: qErtrag,
              fixkostenReputationsRabatt: rufRabatt,
              refactoringErloes: 1.0,
              grossauftragReputationsGewicht: 1.0,
              qualitaetsErhalt: qErhalt,
            );
            final name = 'fix$fix q$qErtrag ruf$rufRabatt h$qErhalt';
            kandidaten.add(Kandidat(
              name,
              TuningsKandidat(name, b, zielQualitaet: 62, zielBugs: zb),
            ));
          }
        }
      }
    }
  }

  print('=== SWEEP ${kandidaten.length} KANDIDATEN x ${szenarien.length} '
      'SZENARIEN x $runs ===\n');

  final ergebnisse = <_B>[];
  for (final k in kandidaten) {
    ergebnisse.add(_messe(k, szenarien, runs));
  }
  ergebnisse.sort((a, b) => a.abw.compareTo(b.abw));
  for (final e in ergebnisse.take(15)) {
    print('${e.k.name.padRight(42)} abw ${e.abw.toStringAsFixed(1).padLeft(6)} '
        '| siegGut ${e.siegGut.toStringAsFixed(0).padLeft(3)}% '
        '| ins ${e.ins.toStringAsFixed(0).padLeft(3)}% '
        '| perfVsRush ${e.iPerf.toStringAsFixed(0)}/${e.iRush.toStringAsFixed(0)} '
        '${e.iPerf <= e.iRush ? 'OK' : 'X '} '
        '| passiv<S ${e.sPassiv.toStringAsFixed(3)}<${e.sAktiv.toStringAsFixed(3)} '
        '${e.passivOk ? 'OK' : 'X '} '
        '| knapp ${e.knapp.toStringAsFixed(0)}% '
        '| td ${e.td.toStringAsFixed(0)}% '
        '| S ${e.rangS ? 'ja' : 'nein'}');
  }

  // Detailsieger
  final sieger = ergebnisse.first;
  print('\n=== SIEGER: ${sieger.k.name} ===');
  print('  Siegquote gutes Spiel: ${sieger.siegGut.toStringAsFixed(1)}%');
  print('  Insolvenz gesamt     : ${sieger.ins.toStringAsFixed(1)}%');
  for (final sp in Spieler.values) {
    final s = sieger.proSp[sp]!;
    print(
        '  ${sp.name.padRight(15)}: ins ${s.insolv.toStringAsFixed(0).padLeft(3)}% '
        'sieg ${s.sieg.toStringAsFixed(0).padLeft(3)}% '
        'score ${s.score.toStringAsFixed(3)} '
        'kap ${s.kap.toStringAsFixed(0).padLeft(7)} q ${s.q.toStringAsFixed(0)}');
  }
  for (final ps in sieger.proSz.entries) {
    print('  ${ps.key.padRight(42)} ins ${ps.value.insolv.toStringAsFixed(0)}% '
        'sieg ${ps.value.sieg} ro ${ps.value.raenge}');
  }
}

class _S {
  final double insolv, sieg, score, kap, q;
  const _S(this.insolv, this.sieg, this.score, this.kap, this.q);
}

class _GK {
  final double insolv;
  final int sieg;
  final Map<String, int> raenge;
  const _GK(this.insolv, this.sieg, this.raenge);
}

class _B {
  final Kandidat k;
  final double abw;
  final double siegGut, ins, iPerf, iRush, sPassiv, sAktiv, knapp, td;
  final bool passivOk, rangS;
  final Map<Spieler, _S> proSp;
  final Map<String, _GK> proSz;
  const _B(
      this.k,
      this.abw,
      this.siegGut,
      this.ins,
      this.iPerf,
      this.iRush,
      this.sPassiv,
      this.sAktiv,
      this.knapp,
      this.td,
      this.passivOk,
      this.rangS,
      this.proSp,
      this.proSz);
}

_B _messe(Kandidat k, List<Szenario> szenarien, int runs) {
  final proSp = <Spieler, List<Lauf>>{};
  final proSz = <String, List<Lauf>>{};
  final gute = <Lauf>[];
  for (final sz in szenarien) {
    final szL = <Lauf>[];
    for (final sp in Spieler.values) {
      for (var i = 0; i < runs; i++) {
        final l =
            simuliere(sz, sp, i * 7919 + sp.index * 31 + sz.name.length, k.t);
        proSp.putIfAbsent(sp, () => []).add(l);
        szL.add(l);
        if (sp == Spieler.perfektionist ||
            sp == Spieler.zufall ||
            sp == Spieler.pragmatiker) {
          gute.add(l);
        }
      }
    }
    proSz[sz.name] = szL;
  }
  double quote(List<Lauf> l, bool Function(Lauf) f) =>
      100 * l.where(f).length / l.length;

  final siegGut = quote(gute, (Lauf l) => l.ausgang == SpielAusgang.sieg);
  final alle = [for (final v in proSp.values) ...v];
  final ins = quote(alle, (Lauf l) => l.insolvent);

  _S spS(Spieler sp) {
    final l = proSp[sp]!;
    return _S(
      quote(l, (Lauf x) => x.insolvent),
      quote(l, (Lauf x) => x.ausgang == SpielAusgang.sieg),
      mittel(l.map((Lauf x) => x.score).toList()),
      mittel(l.map((Lauf x) => x.kapital).toList()),
      mittel(l.map((Lauf x) => x.qualitaet).toList()),
    );
  }

  final iPerf = spS(Spieler.perfektionist).insolv;
  final iRush = spS(Spieler.rusher).insolv;
  final sPassiv = spS(Spieler.passiv).score;
  final aktiv = [
    Spieler.rusher,
    Spieler.perfektionist,
    Spieler.pragmatiker,
    Spieler.gierig,
    Spieler.zufall,
  ];
  final sAktiv = mittel([for (final sp in aktiv) spS(sp).score]);
  final passivSieg = spS(Spieler.passiv).sieg;
  final aktivSieg = mittel([for (final sp in aktiv) spS(sp).sieg]);
  final passivOk = sPassiv < sAktiv && passivSieg < aktivSieg;

  // Knapp-Szenario nur mit "gutem Spiel" messen.
  final knappGutReal = mittel([
    for (final sp in [
      Spieler.perfektionist,
      Spieler.zufall,
      Spieler.pragmatiker
    ])
      _knappQuote(sp, proSp),
  ]);

  final tdSz = proSz['Tech-Debt-lastig (60k, Q50, 70k Kapital)']!;
  final td = quote(tdSz, (Lauf l) => l.insolvent);
  final rangS =
      proSz.values.any((List<Lauf> l) => l.any((Lauf x) => x.rang == 'S'));

  double abw = 0;
  abw += _band(siegGut, 30, 40) * 2;
  abw += _band(ins, 15, 25) * 2;
  abw += max(0, iPerf - iRush) / 10;
  abw += max(0, sPassiv - sAktiv + 0.03) * 10;
  abw += max(0, knappGutReal - 55) / 10;
  abw += max(0, td - 85) / 10;
  if (!rangS) abw += 4;

  return _B(k, abw, siegGut, ins, iPerf, iRush, sPassiv, sAktiv, knappGutReal,
      td, passivOk, rangS, {
    for (final sp in Spieler.values) sp: spS(sp)
  }, {
    for (final e in proSz.entries)
      e.key: _GK(
        quote(e.value, (l) => l.insolvent),
        e.value.where((l) => l.ausgang == SpielAusgang.sieg).length,
        _raenge(e.value),
      )
  });
}

/// Insolvenzquote EINES Spielertyps im Knapp-Szenario.
/// [proSp] enthaelt ALLE Szenarien; hier wird der Anteil geschaetzt, der
/// aus dem Knapp-Szenario stammt (Index-Bereich der letzten Runs).
double _knappQuote(Spieler sp, Map<Spieler, List<Lauf>> proSp) {
  // Der Knapp-Anteil ist 1/4 aller Laeufe eines Spielers (4 Szenarien).
  final alle = proSp[sp]!;
  final proSz = alle.length ~/ 4;
  final knapp = alle.sublist(proSz, proSz * 2);
  return 100 * knapp.where((l) => l.insolvent).length / knapp.length;
}

Map<String, int> _raenge(List<Lauf> l) {
  final m = <String, int>{};
  for (final x in l) {
    m[x.rang] = (m[x.rang] ?? 0) + 1;
  }
  return m;
}

double _band(double v, double lo, double hi) {
  if (v < lo) return lo - v;
  if (v > hi) return v - hi;
  return 0;
}
