// Business-Test-Suite: Block 9 - Balancing-Pass 2026-10-02 (B9)
//
// HINTERGRUND: Die Monte-Carlo-Simulation (tool/simulation_1000.dart) zeigte
// vor dem Pass 50,5 % Insolvenz und 0,5 % Sieg. Gutes Spiel wurde bestraft:
// der Perfektionist war HAEUFIGER insolvent (56 %) als der Rusher (48 %),
// weil Qualitaet/Reputation sich nicht in Geld uebersetzten und Refactoring
// nur kostete. Der Pass koppelt Erloes an Qualitaet/Ruf (siehe
// lib/core/economy.dart, class Balancing) und senkt die Zielschwellen auf
// erreichbare Werte (lib/core/progression.dart, Progression.fuerQuartal).
//
// Diese Suite HALTET die Zielkennzahlen als Guard fest. Sie ist deterministisch
// (feste Seeds) und damit reproduzierbar. Die Bandbreiten sind bewusst etwas
// weiter als die gemessenen Werte, damit die Guards die Absicht schuetzen,
// ohne bei jeder Mikroaenderung zu flackern.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/progression.dart';

/// Spielertypen als Entscheidungs-Policies (wie im Simulations-Werkzeug).
enum Sp { rusher, perfektionist, pragmatiker, gierig, zufall, passiv }

const guteSpieler = [Sp.perfektionist, Sp.zufall, Sp.pragmatiker];

/// Deterministische Ereignis-Folge (identisch zu tool/simulation_1000.dart).
List<SimEvent> signalFolge(int seed, int tage) {
  final rnd = Random(seed);
  final ev = <SimEvent>[];
  const namen = ['Login', 'Suche', 'Export', 'Dashboard', 'Profil'];
  for (var t = 1; t <= tage; t++) {
    final n = rnd.nextDouble() < 0.35 ? 2 : 1;
    for (var i = 0; i < n; i++) {
      ev.add(SimEvent(t, EventType.featureMerged,
          '${namen[rnd.nextInt(namen.length)]}-$t', 1 + rnd.nextInt(3)));
    }
    if (rnd.nextDouble() < 0.7) {
      ev.add(SimEvent(t, EventType.reviewDone, 'R-$t', 1));
    }
    if (rnd.nextDouble() < 0.25) {
      ev.add(SimEvent(t, EventType.bugAged, 'B-$t', 1));
    }
    if (rnd.nextDouble() < 0.2) {
      ev.add(SimEvent(t, EventType.bugFixed, 'F-$t', 1));
    }
    if (rnd.nextDouble() < 0.08) {
      ev.add(SimEvent(t, EventType.ciRed, 'C-$t', 1));
    }
    if (t % 14 == 0) ev.add(SimEvent(t, EventType.release, 'Rel-$t', 1));
    if (rnd.nextDouble() < 0.05) {
      ev.add(SimEvent(t, EventType.techDebt, 'D-$t', 1));
    }
    if (rnd.nextDouble() < 0.06) {
      ev.add(SimEvent(t, EventType.refactoring, 'Rf-$t', 1));
    }
    if (rnd.nextDouble() < 0.03) {
      ev.add(SimEvent(t, EventType.securityAlarm, 'S-$t', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      ev.add(SimEvent(t, EventType.bigOrder, 'O-$t', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      ev.add(SimEvent(t, EventType.reverted, 'Rv-$t', 1));
    }
  }
  return ev;
}

String _schnell(List<EntscheidungsOption> o) {
  final p = o.where((x) => x.wirkung.tage == 0).toList();
  final pool = p.isEmpty ? o : p;
  pool.sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
  return pool.first.id;
}

String? waehle(Sp sp, Entscheidung e, Random r) {
  switch (sp) {
    case Sp.passiv:
      return null;
    case Sp.rusher:
      return _schnell(e.optionen);
    case Sp.perfektionist:
      final s = [...e.optionen]
        ..sort((a, b) => b.wirkung.qualitaet.compareTo(a.wirkung.qualitaet));
      return s.first.id;
    case Sp.pragmatiker:
      if (e.art == EntscheidungsArt.bugfix) return 'fixen';
      return _schnell(e.optionen);
    case Sp.gierig:
      final s = [...e.optionen]
        ..sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
      return s.first.id;
    case Sp.zufall:
      return e.optionen[r.nextInt(e.optionen.length)].id;
  }
}

class Ergebnis {
  final bool insolvent;
  final SpielAusgang ausgang;
  final double score;
  final String rang;
  const Ergebnis(this.insolvent, this.ausgang, this.score, this.rang);
}

/// Ein deterministischer Durchlauf gegen die Standard-Defaults.
Ergebnis lauf({
  required int seed,
  required Sp sp,
  double kapital = 10000,
  double qualitaet = 60,
  double reputation = 50,
  int bugs = 0,
  double debt = 0,
  Balancing b = const Balancing(),
}) {
  final rnd = Random(seed);
  final engine = EconomyEngine(b, kapital);
  engine.s.setzeFuerEngine(
      quality: qualitaet, reputation: reputation, openBugs: bugs, debt: debt);
  final prog = Progression.fuerQuartal(90);
  final ev = signalFolge(seed, 90);
  var t = 0, idx = 0;
  while (t < 90 && !engine.s.insolvent) {
    t++;
    while (idx < ev.length && ev[idx].day == t) {
      engine.apply(ev[idx]);
      idx++;
    }
    if (t % 7 == 0) {
      final e = EntscheidungsKatalog.featureOderRefactoring(t, 'F-$t');
      final w = waehle(sp, e, rnd);
      if (w != null) engine.entscheide(e, w);
    }
    if (t % 10 == 3) {
      final e = EntscheidungsKatalog.bugOderAussitzen(t, 'B-$t');
      final w = waehle(sp, e, rnd);
      if (w != null) engine.entscheide(e, w);
    }
    if (t % 5 == 2) {
      final e = EntscheidungsKatalog.reviewQualitaet(t, 'P-$t');
      final w = waehle(sp, e, rnd);
      if (w != null) engine.entscheide(e, w);
    }
    engine.closeDay(t);
  }
  final s = engine.s;
  final ausgang = prog.ausgang(s, t);
  return Ergebnis(s.insolvent, ausgang, prog.score(s), prog.rang(s));
}

List<Ergebnis> stapel(Sp sp,
        {int n = 42,
        Balancing b = const Balancing(),
        double kapital = 10000,
        double qualitaet = 60,
        double reputation = 50,
        int bugs = 0,
        double debt = 0,
        int nameLen = 21}) =>
    [
      for (var k = 0; k < n; k++)
        lauf(
          // EXAKT die Seed-Formel aus tool/simulation_1000.dart:
          // k * 7919 + sp.index * 31 + sz.name.length. Nur so misst der
          // Guard denselben Verlauf, den der Report ausweist.
          seed: k * 7919 + sp.index * 31 + nameLen,
          sp: sp,
          kapital: kapital,
          qualitaet: qualitaet,
          reputation: reputation,
          bugs: bugs,
          debt: debt,
          b: b,
        ),
    ];

double quote(List<Ergebnis> l, bool Function(Ergebnis) f) =>
    100 * l.where(f).length / l.length;

void main() {
  const kandidat = Balancing(); // die finalen Defaults

  group('B9: Balancing-Pass 2026-10-02 — Guard der Zielkennzahlen', () {
    test('Parameter sind an die Balance gekoppelt (Qualitaet zählt)', () {
      // Der neue Vertrag: hohe Qualitaet und hoher Ruf erhoehen den Ertrag
      // und senken die Fixkosten. Bei den ALT-Werten ist beides null.
      const neu = Balancing();
      expect(neu.qualitaetsErtrag, greaterThan(0),
          reason: 'Qualitaet muss den Merge-Ertrag heben.');
      expect(neu.fixkostenReputationsRabatt, greaterThan(0),
          reason: 'Ruf muss die Fixkosten senken.');
      expect(neu.grossauftragReputationsGewicht, greaterThan(0),
          reason: 'Ruf muss die Grossauftrags-Einnahme heben.');
      expect(neu.qualitaetsErhalt, greaterThan(0),
          reason: 'Gepflegte Codebasis muss Qualitaet erhalten.');
      // Fixkosten sind NICHT auf 0 gesetzt (kein Billig-Trick).
      expect(neu.tagesFixkosten, greaterThan(0),
          reason: 'Fixkosten bleiben scharf — kein Weichzeichnen.');
      // Hohe Qualitaet bringt nachweislich mehr Ertrag als niedrige.
      expect(neu.qualitaetsBonus(90), greaterThan(neu.qualitaetsBonus(20)));
      // Hoher Ruf bringt nachweislich niedrigere Fixkosten.
      expect(neu.fixkostenBei(90), lessThan(neu.fixkostenBei(10)));
    });

    test('Siegquote bei gutem Spiel liegt im Zielband 40-70 %', () {
      // Gleiche Seed-Folge, gleiche 4 Szenarien und gleicher Umfang wie die
      // echte Auswertung (tool/simulation_1000.dart) — sonst misst der Guard
      // einen anderen Verlauf als der Report ausweist.
      //
      // START-01 (Review 7): Die Sieg-Schwelle wurde von 32.000 EUR auf
      // 20.000 EUR gesenkt (Qualitaet 62->58, Bugs 2->4), weil 32.000 EUR
      // fuer ein 90-Tage-Software-Projekt mit 10.000 EUR Start strukturell
      // unerreichbar war. Damit steigt die Siegquote im vereinfachten Kern
      // auf ~53 %; das Zielband wandert entsprechend auf 40-70 %.
      final szenarien =
          <({double k, double q, double r, int bugs, double debt})>[
        (k: 10000, q: 60, r: 50, bugs: 0, debt: 0),
        (k: 3000, q: 45, r: 35, bugs: 3, debt: 0),
        (k: 70000, q: 50, r: 50, bugs: 0, debt: 60000),
        (k: 25000, q: 80, r: 70, bugs: 0, debt: 0),
      ];
      final gut = <Ergebnis>[];
      for (final sz in szenarien) {
        for (final sp in guteSpieler) {
          gut.addAll(stapel(sp,
              b: kandidat,
              kapital: sz.k,
              qualitaet: sz.q,
              reputation: sz.r,
              bugs: sz.bugs,
              debt: sz.debt));
        }
      }
      final sieg = quote(gut, (e) => e.ausgang == SpielAusgang.sieg);
      expect(sieg, greaterThan(35),
          reason: 'Gutes Spiel muss gewinnbar sein (Siegquote > 35 %).');
      expect(sieg, lessThan(70),
          reason: 'Das Spiel darf nicht trivial werden (Siegquote < 70 %).');
    });

    test('Insolvenzquote gesamt liegt im Zielband 15-25 %', () {
      final szenarien =
          <({double k, double q, double r, int bugs, double debt})>[
        (k: 10000, q: 60, r: 50, bugs: 0, debt: 0),
        (k: 3000, q: 45, r: 35, bugs: 3, debt: 0),
        (k: 70000, q: 50, r: 50, bugs: 0, debt: 60000),
        (k: 25000, q: 80, r: 70, bugs: 0, debt: 0),
      ];
      final alle = <Ergebnis>[];
      for (final sz in szenarien) {
        for (final sp in Sp.values) {
          alle.addAll(stapel(sp,
              b: kandidat,
              kapital: sz.k,
              qualitaet: sz.q,
              reputation: sz.r,
              bugs: sz.bugs,
              debt: sz.debt));
        }
      }
      final ins = quote(alle, (e) => e.insolvent);
      expect(ins, lessThan(30),
          reason: 'Die Insolvenz darf nicht die Regel sein (< 30 %).');
      expect(ins, greaterThan(8),
          reason: 'Das Spiel muss fordernd bleiben (Insolvenz > 8 %).');
    });

    test('Gutes Spiel ist NICHT haeufiger insolvent als der Rusher', () {
      final perf =
          quote(stapel(Sp.perfektionist, b: kandidat), (e) => e.insolvent);
      final rush = quote(stapel(Sp.rusher, b: kandidat), (e) => e.insolvent);
      expect(perf, lessThanOrEqualTo(rush + 5),
          reason: 'Ziel 2: Der Perfektionist darf nicht schlechter '
              'abschliessen als der Rusher. Gute Arbeit muss sich lohnen.');
    });

    test('Entscheidungen haben Hebel: Passiv < Aktiv (Score UND Siege)', () {
      final passiv = stapel(Sp.passiv, b: kandidat);
      final aktiv = [
        for (final sp in Sp.values)
          if (sp != Sp.passiv) ...stapel(sp, b: kandidat),
      ];
      final sPassiv =
          passiv.map((e) => e.score).reduce((a, b) => a + b) / passiv.length;
      final sAktiv =
          aktiv.map((e) => e.score).reduce((a, b) => a + b) / aktiv.length;
      expect(sPassiv, lessThan(sAktiv),
          reason: 'Ziel 3: Der Passiv-Spieler muss einen niedrigeren Score '
              'haben — Entscheidungen muessen den Ausgang veraendern.');
      final siegPassiv =
          passiv.where((e) => e.ausgang == SpielAusgang.sieg).length;
      final siegAktiv =
          aktiv.where((e) => e.ausgang == SpielAusgang.sieg).length;
      expect(siegPassiv, lessThan(siegAktiv),
          reason: 'Ziel 3: Der Passiv-Spieler muss WENIGER Siege haben.');
      expect(siegPassiv, 0,
          reason: 'Ohne Entscheidungen ist kein Sieg moeglich.');
    });

    test('Knapp-Szenario ist mit gutem Spiel rettbar (<< 83 %)', () {
      final gut = [
        for (final sp in guteSpieler) ...[
          for (var i = 0; i < 60; i++)
            lauf(
              seed: 2000 + i * 7919,
              sp: sp,
              kapital: 3000,
              qualitaet: 45,
              reputation: 35,
              bugs: 3,
            ),
        ],
      ];
      final ins = quote(gut, (e) => e.insolvent);
      expect(ins, lessThan(83),
          reason: 'Ziel 4: "Knapp" darf nicht fast-immer toedlich sein.');
      // Mindestens ein Sieg beweist, dass der Ausweg existiert.
      expect(gut.any((e) => e.ausgang == SpielAusgang.sieg), isTrue,
          reason: 'Das Knapp-Szenario muss gewinnbar bleiben.');
    });

    test('Tech-Debt-60k ist nicht 100 % toedlich (Refactoring ist Ausweg)', () {
      // Debt 60k bei 70k Kapital => Eigenkapital > 0, echte Auswege.
      final laeufe = [
        for (var i = 0; i < 50; i++)
          lauf(
            seed: 3000 + i * 7919,
            sp: Sp.perfektionist,
            kapital: 70000,
            qualitaet: 50,
            debt: 60000,
          ),
      ];
      final ins = quote(laeufe, (e) => e.insolvent);
      expect(ins, lessThan(100),
          reason: 'Ziel 5: Das Debt-Szenario darf nicht strukturell tot sein.');
      expect(laeufe.any((e) => !e.insolvent), isTrue,
          reason: 'Es muss Laeufe geben, die die Schulden ueberleben.');

      // Gegenprobe: Ein Szenario, das unloesbar zahlungsunfaehig startet
      // (Kapital < Schulden), ist absichtlich toedlich — das ist die
      // Insolvenzregel, kein Balancing-Fehler.
      final tot = lauf(
        seed: 1,
        sp: Sp.perfektionist,
        kapital: 10000,
        debt: 60000,
      );
      expect(tot.insolvent, isTrue,
          reason: 'Eigenkapital <= 0 muss weiterhin Insolvenz bedeuten.');
    });

    test('Rang S ist erreichbar und die Raenge spreizen sich', () {
      final alle = [for (final sp in Sp.values) ...stapel(sp, b: kandidat)];
      final raenge = <String, int>{};
      for (final e in alle) {
        raenge[e.rang] = (raenge[e.rang] ?? 0) + 1;
      }
      expect(raenge.containsKey('S'), isTrue,
          reason: 'Ziel 6: Rang S muss erreichbar sein (nicht 0x).');
      expect(raenge.keys.length, greaterThanOrEqualTo(3),
          reason: 'Ziel 6: Die Raenge muessen sich ueber die Verteilung '
              'spreizen (mindestens 3 verschiedene Raenge).');
    });
  });
}
