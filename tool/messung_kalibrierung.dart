// OEK-14/KALIBRIERUNG: das Messwerkzeug der letzten Welle.
//
// WARUM ES DIESES WERKZEUG GIBT:
//   Die Kalibrierung darf nicht "aus dem Bauch" justiert werden. Dieses
//   Werkzeug misst GENAU die Kennzahlen, die die Waechter halten:
//     * B9  — Insolvenzquote gesamt (Zielband 8..30 %) und Siegquote gutes
//             Spiel (Zielband > 25 .. < 50 %),
//     * B10 — Siegquote gutes Spiel in der 50-%-Spanne um das Ziel 35 %
//             (17,5 .. 52,5 %) und der gefuehrte erste Sprint,
//     * B12 — die neuen Achsen (Team/KI) sind NICHT betroffen, weil hier
//             nur die Fixkosten-/Ertragsseite des Balancing gedreht wird.
//   Ausserdem zeigt es die Ursache: Ertrag je Tag gegen Kosten je Tag, damit
//   eine Aenderung begruendet ist und nicht geraten (SIM-01: feste Seeds,
//   kein DateTime, kein ungeeedetes Random).
import 'dart:math';

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/vertrag.dart';

/// Eine gewaehlte Besetzung, die ALLE Laeufe mitnehmen (MEC-05-Pfad).
List<Rolle>? gTeam;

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
  final double kapitalEnde;
  final int tage;
  const Erg(this.ins, this.ausgang, this.score, this.rang, this.kapitalEnde,
      this.tage);
}

Erg lauf({
  required int seed,
  required Sp sp,
  double kapital = 10000,
  double qualitaet = 60,
  double reputation = 50,
  int bugs = 0,
  double debt = 0,
  Balancing b = const Balancing(),
  bool mitLedger = false,
  List<Rolle>? team,
}) {
  final rnd = Random(seed);
  final engine = EconomyEngine(b, kapital);
  final besetzung = team ?? gTeam;
  if (besetzung != null) engine.teamRollenFuerKi = besetzung;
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
  if (mitLedger) {
    final ein = <LedgerArt, double>{};
    final aus = <LedgerArt, double>{};
    for (final e in engine.ledger) {
      if (!wirkungVon(e.art).kasse) continue;
      if (e.amount >= 0) {
        ein[e.art] = (ein[e.art] ?? 0) + e.amount;
      } else {
        aus[e.art] = (aus[e.art] ?? 0) + e.amount.abs();
      }
    }
    print(
        '  Einnahmen: ${ein.entries.map((e) => '${e.key.name}=${e.value.toStringAsFixed(0)}').join(', ')}');
    print(
        '  Ausgaben : ${aus.entries.map((e) => '${e.key.name}=${e.value.toStringAsFixed(0)}').join(', ')}');
  }
  return Erg(s.insolvent, prog.ausgang(s, t), prog.score(s), prog.rang(s),
      s.capital, t);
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

/// B9: vier Szenarien fuer ALLE Spielertypen (wie test/business/b9).
List<Erg> b9Alle(Balancing b) => [
      for (final sp in Sp.values) ...stapel(sp, b: b),
      for (final sp in Sp.values)
        ...stapel(sp,
            b: b,
            kapital: 3000,
            qualitaet: 45,
            reputation: 35,
            bugs: 3,
            nameLen: 33),
      for (final sp in Sp.values)
        ...stapel(sp,
            b: b, kapital: 70000, qualitaet: 50, debt: 60000, nameLen: 39),
      for (final sp in Sp.values)
        ...stapel(sp,
            b: b, kapital: 25000, qualitaet: 80, reputation: 70, nameLen: 25),
    ];

/// B9: gutes Spiel ueber dieselben vier Szenarien.
List<Erg> b9Gut(Balancing b) => [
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

/// B10: gutes Spiel im Standardszenario (60 Seeds x 3 Spieler).
List<Erg> b10Gut(Balancing b) => [
      for (var i = 0; i < 60; i++)
        for (final sp in guteSpieler)
          lauf(seed: i * 7919 + sp.index * 31 + 21, sp: sp, b: b),
    ];

void bericht(String name, Balancing b) {
  final alle = b9Alle(b);
  final gut = b9Gut(b);
  final b10 = b10Gut(b);
  final ins = quote(alle, (e) => e.ins);
  final sieg = quote(gut, (e) => e.ausgang == SpielAusgang.sieg);
  final sieg10 = quote(b10, (e) => e.ausgang == SpielAusgang.sieg);
  final mittelTage =
      alle.map((e) => e.tage).reduce((a, c) => a + c) / alle.length;
  final perf = quote(stapel(Sp.perfektionist, b: b), (e) => e.ins);
  final rush = quote(stapel(Sp.rusher, b: b), (e) => e.ins);
  final knapp = [
    for (final sp in guteSpieler)
      for (var i = 0; i < 60; i++)
        lauf(
            seed: 2000 + i * 7919,
            sp: sp,
            b: b,
            kapital: 3000,
            qualitaet: 45,
            reputation: 35,
            bugs: 3),
  ];
  final knappIns = quote(knapp, (e) => e.ins);
  final knappSieg = quote(knapp, (e) => e.ausgang == SpielAusgang.sieg);
  final td = [
    for (var i = 0; i < 50; i++)
      lauf(
          seed: 3000 + i * 7919,
          sp: Sp.perfektionist,
          b: b,
          kapital: 70000,
          qualitaet: 50,
          debt: 60000),
  ];
  final tdIns = quote(td, (e) => e.ins);
  final raenge = <String, int>{};
  for (final e in alle) {
    raenge[e.rang] = (raenge[e.rang] ?? 0) + 1;
  }
  print('--- $name');
  print('  Fixkosten/Tag (Ruf 50): ${b.fixkostenBei(50).toStringAsFixed(0)}');
  print('  B9 Insolvenz : ${ins.toStringAsFixed(1)} %   (Zielband 8..30)');
  print(
      '  B9 Sieg gut  : ${sieg.toStringAsFixed(1)} %   (Zielband >25 .. <50)');
  print(
      '  B10 Sieg gut : ${sieg10.toStringAsFixed(1)} %   (Toleranz 17,5 .. 52,5)');
  print(
      '  Perf ${perf.toStringAsFixed(1)} <= Rush ${rush.toStringAsFixed(1)} + 5');
  print(
      '  Knapp Insolvenz ${knappIns.toStringAsFixed(1)} % (< 83), Knapp Siege '
      '${knappSieg.toStringAsFixed(1)} %');
  print('  TechDebt-60k Insolvenz ${tdIns.toStringAsFixed(1)} % (< 100)');
  print('  Raenge: $raenge');
  print('  mittlere Spieltage bis Ende: ${mittelTage.toStringAsFixed(1)}');
}

void main(List<String> args) {
  // Der Ursachenblick: EIN Durchlauf mit Hauptbuch-Aufstellung.
  print('=== Ursache: ein Durchlauf (Seed 21, Pragmatiker) ===');
  final e = lauf(seed: 21, sp: Sp.pragmatiker, mitLedger: true);
  print('  Ende: Kapital ${e.kapitalEnde.toStringAsFixed(0)}, Tage ${e.tage}, '
      'Ausgang ${e.ausgang.name}, insolvent ${e.ins}');
  print('');

  if (args.isEmpty) {
    bericht('IST (Balancing())', const Balancing());
    return;
  }
  if (args.first == 'team') {
    final t = Teamkatalog.fuer(Teamstrategie.realistisch, Projektart.software,
        projektTage: 90);
    gTeam = [for (final m in t.mitglieder) m.rolle];
    final lohn = gTeam!.fold<double>(0, (s, r) => s + 8 * r.stundensatz);
    print('=== Mit gewaehlter Besetzung (realistisch, Software) ===');
    print('  Rollen: ${gTeam!.map((r) => r.id).join(", ")}');
    print('  Personal/Tag: ${lohn.toStringAsFixed(0)} EUR + Miete '
        '${(120 * (1 - 0.3 * 50 / 100)).toStringAsFixed(0)} EUR');
    print('');
    bericht('Mit Team (realistisch)', const Balancing());
    return;
  }
  if (args.first == 'sweep') {
    for (final fix in [800.0, 850.0]) {
      bericht('Sweep tagesFixkosten $fix',
          Balancing(tagesFixkosten: fix, mieteProTag: fix * 120 / 460));
    }
    return;
  }
  bericht('Kandidat ${args.first}',
      Balancing(tagesFixkosten: double.parse(args.first), mieteProTag: 120));
}
