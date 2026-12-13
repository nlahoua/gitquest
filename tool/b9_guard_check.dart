// Direkter Lauf der B9-Assertions (Workaround fuer den haengenden Test-Host).
// Prueft dieselben Zielkennzahlen wie test/business/b9_balancing_test.dart.
import 'dart:math';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/progression.dart';

enum Sp { rusher, perfektionist, pragmatiker, gierig, zufall, passiv }

const guteSpieler = [Sp.perfektionist, Sp.zufall, Sp.pragmatiker];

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

class Erg {
  final bool ins;
  final SpielAusgang ausgang;
  final double score;
  final String rang;
  const Erg(this.ins, this.ausgang, this.score, this.rang);
}

Erg lauf(
    {required int seed,
    required Sp sp,
    double kapital = 10000,
    double qualitaet = 60,
    double reputation = 50,
    int bugs = 0,
    double debt = 0,
    Balancing b = const Balancing()}) {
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
  return Erg(s.insolvent, prog.ausgang(s, t), prog.score(s), prog.rang(s));
}

List<Erg> stapel(Sp sp,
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

double quote(List<Erg> l, bool Function(Erg) f) =>
    100 * l.where(f).length / l.length;

var fails = 0;
void check(String name, bool ok, String detail) {
  print('${ok ? '[OK]  ' : '[FAIL]'} $name  $detail');
  if (!ok) fails++;
}

void main() {
  const b = Balancing();
  print('=== B9-Guard-Pruefung (direkt) ===');

  check('Parameter: qualitaetsErtrag>0', b.qualitaetsErtrag > 0,
      '${b.qualitaetsErtrag}');
  check('Parameter: fixkostenReputationsRabatt>0',
      b.fixkostenReputationsRabatt > 0, '${b.fixkostenReputationsRabatt}');
  check(
      'Parameter: grossauftragReputationsGewicht>0',
      b.grossauftragReputationsGewicht > 0,
      '${b.grossauftragReputationsGewicht}');
  check('Parameter: qualitaetsErhalt>0', b.qualitaetsErhalt > 0,
      '${b.qualitaetsErhalt}');
  check('Parameter: tagesFixkosten>0 (kein Billig-Trick)', b.tagesFixkosten > 0,
      '${b.tagesFixkosten}');
  check(
      'Qualitaet zahlt: bonus(90)>bonus(20)',
      b.qualitaetsBonus(90) > b.qualitaetsBonus(20),
      '${b.qualitaetsBonus(90).toStringAsFixed(2)}>${b.qualitaetsBonus(20).toStringAsFixed(2)}');
  check(
      'Ruf senkt Kosten: fix(90)<fix(10)',
      b.fixkostenBei(90) < b.fixkostenBei(10),
      '${b.fixkostenBei(90).toStringAsFixed(0)}<${b.fixkostenBei(10).toStringAsFixed(0)}');

  // Vier Szenarien wie in tool/simulation_1000.dart, fuer ALLE Spielertypen.
  final alle = <Erg>[
    for (final sp in Sp.values) ...stapel(sp, b: b), // Normal
    for (final sp in Sp.values)
      ...stapel(sp,
          b: b,
          kapital: 3000,
          qualitaet: 45,
          reputation: 35,
          bugs: 3,
          nameLen: 33), // Knapp
    for (final sp in Sp.values)
      ...stapel(sp,
          b: b,
          kapital: 70000,
          qualitaet: 50,
          debt: 60000,
          nameLen: 39), // Tech-Debt
    for (final sp in Sp.values)
      ...stapel(sp,
          b: b,
          kapital: 25000,
          qualitaet: 80,
          reputation: 70,
          nameLen: 25), // Traumstart
  ];
  final gut = <Erg>[
    for (final sp in guteSpieler) ...stapel(sp, b: b),
    for (final sp in guteSpieler)
      ...stapel(sp,
          b: b,
          kapital: 3000,
          qualitaet: 45,
          reputation: 35,
          bugs: 3,
          nameLen: 33),
    for (final sp in guteSpieler)
      ...stapel(sp,
          b: b, kapital: 70000, qualitaet: 50, debt: 60000, nameLen: 39),
    for (final sp in guteSpieler)
      ...stapel(sp,
          b: b, kapital: 25000, qualitaet: 80, reputation: 70, nameLen: 25),
  ];
  final siegGut = quote(gut, (e) => e.ausgang == SpielAusgang.sieg);
  check('Siegquote gutes Spiel in (25,50)', siegGut > 25 && siegGut < 50,
      '${siegGut.toStringAsFixed(1)}%');
  final ins = quote(alle, (e) => e.ins);
  check('Insolvenz gesamt in (8,30)', ins > 8 && ins < 30,
      '${ins.toStringAsFixed(1)}%');

  final perf = quote(stapel(Sp.perfektionist, b: b), (e) => e.ins);
  final rush = quote(stapel(Sp.rusher, b: b), (e) => e.ins);
  check('Perfektionist <= Rusher+5', perf <= rush + 5, '$perf<=$rush');

  final passiv = stapel(Sp.passiv, b: b);
  final aktiv = [
    for (final sp in Sp.values)
      if (sp != Sp.passiv) ...stapel(sp, b: b)
  ];
  final sP = passiv.map((e) => e.score).reduce((a, c) => a + c) / passiv.length;
  final sA = aktiv.map((e) => e.score).reduce((a, c) => a + c) / aktiv.length;
  check('Passiv-Score < Aktiv-Score', sP < sA,
      '${sP.toStringAsFixed(3)}<${sA.toStringAsFixed(3)}');
  final siegP = passiv.where((e) => e.ausgang == SpielAusgang.sieg).length;
  final siegA = aktiv.where((e) => e.ausgang == SpielAusgang.sieg).length;
  check('Passiv-Siege < Aktiv-Siege', siegP < siegA, '$siegP<$siegA');
  check('Passiv-Siege == 0', siegP == 0, '$siegP');

  final knapp = [
    for (final sp in guteSpieler) ...[
      for (var i = 0; i < 60; i++)
        lauf(
            seed: 2000 + i * 7919,
            sp: sp,
            kapital: 3000,
            qualitaet: 45,
            reputation: 35,
            bugs: 3),
    ]
  ];
  final knappIns = quote(knapp, (e) => e.ins);
  check(
      'Knapp Insolvenz < 83', knappIns < 83, '${knappIns.toStringAsFixed(1)}%');
  check('Knapp gewinnbar (>=1 Sieg)',
      knapp.any((e) => e.ausgang == SpielAusgang.sieg), '');

  final td = [
    for (var i = 0; i < 50; i++)
      lauf(
          seed: 3000 + i * 7919,
          sp: Sp.perfektionist,
          kapital: 70000,
          qualitaet: 50,
          debt: 60000)
  ];
  final tdIns = quote(td, (e) => e.ins);
  check('TechDebt-60k nicht 100% toedlich', tdIns < 100,
      '${tdIns.toStringAsFixed(1)}%');
  check('TechDebt-60k: ueberlebt mind. 1', td.any((e) => !e.ins), '');

  final tot = lauf(seed: 1, sp: Sp.perfektionist, kapital: 10000, debt: 60000);
  check('Eigenkapital<=0 => Insolvenz (Regel bleibt)', tot.ins, '');

  final raenge = <String, int>{};
  for (final e in alle) {
    raenge[e.rang] = (raenge[e.rang] ?? 0) + 1;
  }
  check('Rang S erreichbar', raenge.containsKey('S'), '$raenge');
  check('>=3 verschiedene Raenge', raenge.keys.length >= 3,
      '${raenge.keys.length}');

  print('\n${fails == 0 ? 'ALLE PRUEFUNGEN GRUEN' : '$fails PRUEFUNGEN ROT'}');
}
