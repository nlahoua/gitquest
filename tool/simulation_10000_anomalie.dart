// Zusatz-Diagnose zur Simulation 10000 — isoliert die im Hauptlauf
// gefundenen Auffaelligkeiten, damit die Ursache belegbar ist.
//
//   ANOMALIE A: Insolvenz an Tag 1 (117 Laeufe) — welches Szenario, welcher
//               Spieler, und WARUM (vor der ersten Entscheidung?).
//   ANOMALIE B: "Laeufe ohne eine einzige Entscheidung" bei aktiven Spielern
//               — erfolgt die Insolvenz VOR dem ersten Entscheidungstag?
//   ANOMALIE C: Verzug kann NEGATIV sein (Projektende < 90) — nur durch
//               Insolvenz-Abbruch? Oder endet ein Lauf vorzeitig ohne Pleite?
//
// Aufruf: dart run tool/simulation_10000_anomalie.dart
// Reiner Dart.

import 'dart:math';

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';

// Dieselben Bausteine wie simulation_10000.dart, hier bewusst dupliziert,
// damit die Diagnose ohne gemeinsamen Import-Helfer laeuft.
enum Spieler { rusher, perfektionist, pragmatiker, gierig, zufall, passiv }

class Szenario {
  final String name;
  final double startKapital, startQualitaet, startReputation, startDebt;
  final int startBugs, projektTage;
  const Szenario(this.name,
      {this.startKapital = 10000,
      this.startQualitaet = 60,
      this.startReputation = 50,
      this.startBugs = 0,
      this.startDebt = 0,
      this.projektTage = 90});
}

List<SimEvent> signalFolge(int seed, int projektTage) {
  final rnd = Random(seed);
  final events = <SimEvent>[];
  const namen = [
    'Login',
    'Suche',
    'Export',
    'Dashboard',
    'Onboarding',
    'Zahlung',
    'Profil',
    'Report'
  ];
  for (var tag = 1; tag <= projektTage; tag++) {
    final n = rnd.nextDouble() < 0.35 ? 2 : 1;
    for (var i = 0; i < n; i++) {
      events.add(SimEvent(tag, EventType.featureMerged,
          '${namen[rnd.nextInt(namen.length)]}-$tag', 1 + rnd.nextInt(3)));
    }
    if (rnd.nextDouble() < 0.7) {
      events.add(SimEvent(tag, EventType.reviewDone, 'Review-$tag', 1));
    }
    if (rnd.nextDouble() < 0.25) {
      events.add(
          SimEvent(tag, EventType.bugAged, 'Bug-$tag', 1 + rnd.nextInt(2)));
    }
    if (rnd.nextDouble() < 0.2) {
      events.add(SimEvent(tag, EventType.bugFixed, 'Fix-$tag', 1));
    }
    if (rnd.nextDouble() < 0.08) {
      events.add(SimEvent(tag, EventType.ciRed, 'CI-$tag', 1));
    }
    if (tag % 14 == 0) {
      events.add(SimEvent(tag, EventType.release, 'Release-$tag', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.techDebt, 'Debt-$tag', 1));
    }
    if (rnd.nextDouble() < 0.06) {
      events.add(SimEvent(tag, EventType.refactoring, 'Refactor-$tag', 1));
    }
    if (rnd.nextDouble() < 0.03) {
      events.add(SimEvent(tag, EventType.securityAlarm, 'Sec-$tag', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.bigOrder, 'Order-$tag', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.reverted, 'Revert-$tag', 1));
    }
  }
  return events;
}

String _ohneZeit(List<EntscheidungsOption> o) {
  final ohne = o.where((x) => x.wirkung.tage == 0).toList();
  final pool = ohne.isEmpty ? o : ohne;
  pool.sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
  return pool.first.id;
}

String _besteQ(List<EntscheidungsOption> o) {
  final s = [...o]
    ..sort((a, b) => b.wirkung.qualitaet.compareTo(a.wirkung.qualitaet));
  return s.first.id;
}

String _besteK(List<EntscheidungsOption> o) {
  final s = [...o]
    ..sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
  return s.first.id;
}

String _finde(List<EntscheidungsOption> o, List<String> ids) {
  for (final x in o) {
    if (ids.contains(x.id)) return x.id;
  }
  return o.first.id;
}

String? waehle(Spieler sp, Entscheidung e, Random rnd) {
  final o = e.optionen;
  switch (sp) {
    case Spieler.passiv:
      return null;
    case Spieler.rusher:
      return _ohneZeit(o);
    case Spieler.perfektionist:
      return _besteQ(o);
    case Spieler.pragmatiker:
      return e.art == EntscheidungsArt.bugfix
          ? _finde(o, ['fixen'])
          : _ohneZeit(o);
    case Spieler.gierig:
      return _besteK(o);
    case Spieler.zufall:
      return o[rnd.nextInt(o.length)].id;
  }
}

/// Detaillierter Einzellauf fuer die Diagnose.
class Detail {
  final int tag;
  final bool insolvent;
  final int entscheidungen;
  final int ersterEntscheidungstag;
  final double kapital;
  final double debt;
  final List<String> verletzungen;
  const Detail(this.tag, this.insolvent, this.entscheidungen,
      this.ersterEntscheidungstag, this.kapital, this.debt, this.verletzungen);
}

Detail lauf(Szenario sz, Spieler sp, int seed) {
  final rnd = Random(seed ^ 0x9E3779B9);
  final engine = EconomyEngine(const Balancing(), sz.startKapital);
  engine.s.setzeFuerEngine(
      quality: sz.startQualitaet,
      reputation: sz.startReputation,
      openBugs: sz.startBugs,
      debt: sz.startDebt);
  final events = signalFolge(seed, sz.projektTage);
  var tag = 0, idx = 0;
  final verletzungen = <String>[];
  int? ersterEntscheidungstag;
  while (tag < sz.projektTage && !engine.s.insolvent) {
    tag++;
    while (idx < events.length && events[idx].day == tag) {
      engine.apply(events[idx]);
      idx++;
    }
    if (tag % 7 == 0) {
      final e =
          EntscheidungsKatalog.featureOderRefactoring(tag, 'Feature-$tag');
      final w = waehle(sp, e, rnd);
      if (w != null) {
        engine.entscheide(e, w);
        ersterEntscheidungstag ??= tag;
      }
    }
    if (tag % 10 == 3) {
      final e = EntscheidungsKatalog.bugOderAussitzen(tag, 'Bug-$tag');
      final w = waehle(sp, e, rnd);
      if (w != null) {
        engine.entscheide(e, w);
        ersterEntscheidungstag ??= tag;
      }
    }
    if (tag % 5 == 2) {
      final e = EntscheidungsKatalog.reviewQualitaet(tag, 'PR-$tag');
      final w = waehle(sp, e, rnd);
      if (w != null) {
        engine.entscheide(e, w);
        ersterEntscheidungstag ??= tag;
      }
    }
    engine.closeDay(tag);
    // Kern-Invarianten je Tag pruefen (sofort, statt nur am Ende).
    final s = engine.s;
    if (s.quality < 0 || s.quality > 100) {
      verletzungen.add('Tag $tag Q=${s.quality}');
    }
    if (s.reputation < 0 || s.reputation > 100) {
      verletzungen.add('Tag $tag R=${s.reputation}');
    }
    if (s.debt < 0) verletzungen.add('Tag $tag Debt=${s.debt}');
    if (s.openBugs < 0) verletzungen.add('Tag $tag Bugs=${s.openBugs}');
    if (s.capital.isNaN || s.capital.isInfinite) {
      verletzungen.add('Tag $tag Kap=NaN/inf');
    }
    if (s.quality.isNaN || s.reputation.isNaN || s.debt.isNaN) {
      verletzungen.add('Tag $tag NaN');
    }
  }
  return Detail(
      tag,
      engine.s.insolvent,
      engine.s.entscheidungenAnzahl,
      ersterEntscheidungstag ?? -1,
      engine.s.capital,
      engine.s.debt,
      verletzungen);
}

void main() {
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

  print('=== ANOMALIE-DIAGNOSE ===\n');

  // --- A: Insolvenz an Tag 1 — Aufschluesselung ---
  print('--- A) Insolvenz sehr frueh (Tag <= 2) ---');
  final frueh = <String, int>{};
  final fruehBsp = <String, Detail>{};
  var alleVerletzungen = 0;
  var fruehBeispiele = 0;
  for (final sz in szenarien) {
    for (final sp in Spieler.values) {
      for (var k = 0; k < 417; k++) {
        final seed = k * 7919 + sp.index * 31 + sz.name.length;
        final d = lauf(sz, sp, seed);
        alleVerletzungen += d.verletzungen.length;
        if (d.insolvent && d.tag <= 2) {
          final key = '${sz.name} | ${sp.name}';
          frueh[key] = (frueh[key] ?? 0) + 1;
          fruehBsp.putIfAbsent(key, () => d);
          if (fruehBeispiele < 6 && d.verletzungen.isNotEmpty) {
            print('  BSP($key): tag=${d.tag} entsch=${d.entscheidungen} '
                '1.Entscheidungstag=${d.ersterEntscheidungstag} '
                'kap=${d.kapital.toStringAsFixed(0)} debt=${d.debt.toStringAsFixed(0)}');
            fruehBeispiele++;
          }
        }
      }
    }
  }
  final fruehGesamt = frueh.values.fold(0, (a, b) => a + b);
  print('  Fruehe Insolvenzen (Tag<=2) gesamt: $fruehGesamt');
  frueh.forEach((k, v) => print('    $k: $v'));
  print(
      '  Davon Entscheidungen vor der Pleite (Bsp oben): erster Entscheidungstag');
  print('  Kern-Invarianten-Verletzungen ueber ALLE Laeufe: $alleVerletzungen');

  // --- B: aktive Spieler ohne Entscheidung ---
  print('\n--- B) Aktive Spieler ohne eine Entscheidung ---');
  for (final sp in [
    Spieler.rusher,
    Spieler.perfektionist,
    Spieler.pragmatiker,
    Spieler.gierig,
    Spieler.zufall
  ]) {
    for (final sz in szenarien) {
      for (var k = 0; k < 417; k++) {
        final seed = k * 7919 + sp.index * 31 + sz.name.length;
        final d = lauf(sz, sp, seed);
        if (d.entscheidungen == 0) {
          print(
              '    ${sp.name} | ${sz.name}: tag=${d.tag} insolvent=${d.insolvent} '
              'kap=${d.kapital.toStringAsFixed(0)} debt=${d.debt.toStringAsFixed(0)}');
          break; // je Zelle ein Beispiel genuegt
        }
      }
    }
  }

  // --- C: Verzug negativ? Ende ohne Insolvenz vor Projektende? ---
  print('\n--- C) Vorzeitiges Ende OHNE Insolvenz ---');
  var vorzeitigOhnePleite = 0;
  for (final sz in szenarien) {
    for (final sp in Spieler.values) {
      for (var k = 0; k < 417; k++) {
        final seed = k * 7919 + sp.index * 31 + sz.name.length;
        final d = lauf(sz, sp, seed);
        if (!d.insolvent && d.tag < sz.projektTage) {
          vorzeitigOhnePleite++;
          if (vorzeitigOhnePleite <= 5) {
            print(
                '    ${sp.name} | ${sz.name}: tag=${d.tag} (Ziel ${sz.projektTage})');
          }
        }
      }
    }
  }
  print(
      '  Laeufe, die OHNE Pleite vor dem Projektende stoppen: $vorzeitigOhnePleite');

  // --- D: Zell-Bilanz der Grenzfaelle (rusher/passiv) ---
  print('\n--- D) Grenzfall-Bilanz: rusher vs passiv je Szenario ---');
  for (final sz in szenarien) {
    for (final sp in [Spieler.rusher, Spieler.passiv]) {
      var ins = 0, n = 0;
      var kapSum = 0.0;
      for (var k = 0; k < 417; k++) {
        final seed = k * 7919 + sp.index * 31 + sz.name.length;
        final d = lauf(sz, sp, seed);
        n++;
        if (d.insolvent) ins++;
        kapSum += d.kapital;
      }
      print(
          '  ${sz.name} | ${sp.name}: Insolvenz ${(100 * ins / n).toStringAsFixed(1)}%'
          ' | mittleres Kapital ${(kapSum / n).toStringAsFixed(0)}');
    }
  }
}
