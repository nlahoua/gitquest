// Simulation 1000 — headless Monte-Carlo gegen die ECHTE Spiel-Engine.
//
// Ziel: Einschaetzung, was fuer den Mehrwert bei der Zielgruppe fehlt.
// Es wird NICHT die UI, sondern der Kern (EconomyEngine + Progression +
// Entscheidungen) tausendfach durchgespielt, mit mehreren Spielertypen
// ("Strategien") und mehreren Ausgangssituationen.
//
// Aufruf: dart run tool/simulation_1000.dart
// Reiner Dart, keine Flutter-Abhaengigkeit.

import 'dart:math';

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/progression.dart';

/// Ein Spielertyp: eine simple Entscheidungs-Policy.
enum Spieler {
  // Immer alles sofort durchdruecken: viel Geld, schlechte Qualitaet.
  rusher,
  // Immer aufraeumen/refactorn/reviewen: gute Qualitaet, wenig Geld.
  perfektionist,
  // Reagiert nur auf Bug-/Review-Signale, mergt aggressiv.
  pragmatiker,
  // Waehlt die Option mit dem besten kurzfristigen Kapital-Delta.
  gierig,
  // Spiegelt einen unerfahrenen Spieler: wechselt zufaellig.
  zufall,
  // Merkt nicht, dass es Entscheidungen gibt (Idle-Spieler, alte Version).
  passiv,
}

/// Eine Ausgangssituation.
class Szenario {
  final String name;
  final double startKapital;
  final double startQualitaet;
  final double startReputation;
  final int startBugs;
  final double startDebt;
  final int projektTage;
  const Szenario(this.name,
      {this.startKapital = 10000,
      this.startQualitaet = 60,
      this.startReputation = 50,
      this.startBugs = 0,
      this.startDebt = 0,
      this.projektTage = 90});
}

/// Ergebnis eines einzelnen Durchlaufs.
class Lauf {
  final double kapital;
  final double qualitaet;
  final double reputation;
  final int bugs;
  final double debt;
  final double firmenwert;
  final int entscheidungen;
  final int tag;
  final bool insolvent;
  final SpielAusgang ausgang;
  final String rang;
  final double score;
  final int ledgerEintraege;
  const Lauf(
      this.kapital,
      this.qualitaet,
      this.reputation,
      this.bugs,
      this.debt,
      this.firmenwert,
      this.entscheidungen,
      this.tag,
      this.insolvent,
      this.ausgang,
      this.rang,
      this.score,
      this.ledgerEintraege);
}

/// Baut eine deterministische Ereignis-Folge (GitHub-Signale) fuer ein
/// Projekt. seed steuert die Streuung, gleiche seed => gleicher Lauf.
List<SimEvent> signalFolge(int seed, int projektTage, int startBugs) {
  final rnd = Random(seed);
  final events = <SimEvent>[];
  final featureNamen = [
    'Login',
    'Suche',
    'Export',
    'Dashboard',
    'Onboarding',
    'Zahlung',
    'Profil',
    'Report',
  ];
  for (var tag = 1; tag <= projektTage; tag++) {
    // ~1.2 PRs/Tag, Groesse S(1)/M(2)/L(3)
    final anzahlPrs = rnd.nextDouble() < 0.35 ? 2 : 1;
    for (var i = 0; i < anzahlPrs; i++) {
      final size = 1 + rnd.nextInt(3);
      events.add(SimEvent(tag, EventType.featureMerged,
          '${featureNamen[rnd.nextInt(featureNamen.length)]}-$tag', size));
    }
    // Reviews
    if (rnd.nextDouble() < 0.7) {
      events.add(SimEvent(tag, EventType.reviewDone, 'Review-$tag', 1));
    }
    // Neue Bugs
    if (rnd.nextDouble() < 0.25) {
      events.add(
          SimEvent(tag, EventType.bugAged, 'Bug-$tag', 1 + rnd.nextInt(2)));
    }
    // Bugfixes
    if (rnd.nextDouble() < 0.2) {
      events.add(SimEvent(tag, EventType.bugFixed, 'Fix-$tag', 1));
    }
    // CI rot
    if (rnd.nextDouble() < 0.08) {
      events.add(SimEvent(tag, EventType.ciRed, 'CI-$tag', 1));
    }
    // Release alle 14 Tage
    if (tag % 14 == 0) {
      events.add(SimEvent(tag, EventType.release, 'Release-$tag', 1));
    }
    // Tech-Debt-Aufnahme
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.techDebt, 'Debt-$tag', 1));
    }
    // Refactoring
    if (rnd.nextDouble() < 0.06) {
      events.add(SimEvent(tag, EventType.refactoring, 'Refactor-$tag', 1));
    }
    // Security-Alarm
    if (rnd.nextDouble() < 0.03) {
      events.add(SimEvent(tag, EventType.securityAlarm, 'Sec-$tag', 1));
    }
    // Grossauftrag
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.bigOrder, 'Order-$tag', 1));
    }
    // Rueckruf
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.reverted, 'Revert-$tag', 1));
    }
  }
  return events;
}

/// Waehlt eine Option je nach Spielertyp.
String? waehleOption(Spieler sp, Entscheidung e, Random rnd) {
  final now = e.optionen;
  switch (sp) {
    case Spieler.passiv:
      return null; // ignoriert die Entscheidung komplett
    case Spieler.rusher:
      // bevorzugt merge-artige "jetzt" Optionen, meidet Zeitkosten
      return _ohneZeitkosten(now, bevorzugtSchnell: true);
    case Spieler.perfektionist:
      // bevorzugt Optionen mit hoher Qualitaet/Refactoring (Zeit erlaubt)
      return _besteQualitaet(now);
    case Spieler.pragmatiker:
      // bei Bugs: fixen; sonst mergen
      if (e.art == EntscheidungsArt.bugfix) {
        return _finde(now, ['fixen']);
      }
      return _ohneZeitkosten(now, bevorzugtSchnell: true);
    case Spieler.gierig:
      return _besterKapital(now);
    case Spieler.zufall:
      return now[rnd.nextInt(now.length)].id;
  }
}

String _finde(List<EntscheidungsOption> o, List<String> ids) {
  for (final x in o) {
    if (ids.contains(x.id)) return x.id;
  }
  return o.first.id;
}

String _ohneZeitkosten(List<EntscheidungsOption> o,
    {required bool bevorzugtSchnell}) {
  final ohneTag = o.where((x) => x.wirkung.tage == 0).toList();
  final pool = ohneTag.isEmpty ? o : ohneTag;
  // bei mehreren: die mit mehr Kapital
  pool.sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
  return pool.first.id;
}

String _besteQualitaet(List<EntscheidungsOption> o) {
  final s = [...o]
    ..sort((a, b) => b.wirkung.qualitaet.compareTo(a.wirkung.qualitaet));
  return s.first.id;
}

String _besterKapital(List<EntscheidungsOption> o) {
  final s = [...o]
    ..sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
  return s.first.id;
}

/// Ein Durchlauf.
Lauf simuliere(Szenario sz, Spieler sp, int seed) {
  final rnd = Random(seed ^ 0x9E3779B9);
  final engine = EconomyEngine(const Balancing(), sz.startKapital);
  engine.s.setzeFuerEngine(
    quality: sz.startQualitaet,
    reputation: sz.startReputation,
    openBugs: sz.startBugs,
    debt: sz.startDebt,
  );
  final prog = Progression.fuerQuartal(sz.projektTage);
  final events = signalFolge(seed, sz.projektTage, sz.startBugs);

  var tag = 0;
  var idx = 0;
  while (tag < sz.projektTage && !engine.s.insolvent) {
    tag++;
    // Ereignisse des Tages anwenden
    while (idx < events.length && events[idx].day == tag) {
      engine.apply(events[idx]);
      idx++;
    }
    // Spieler-Entscheidungen: an festen Tagen je Art
    if (tag % 7 == 0) {
      final wahl = waehleOption(
          sp,
          EntscheidungsKatalog.featureOderRefactoring(tag, 'Feature-$tag'),
          rnd);
      if (wahl != null) {
        engine.entscheide(
            EntscheidungsKatalog.featureOderRefactoring(tag, 'Feature-$tag'),
            wahl);
      }
    }
    if (tag % 10 == 3) {
      final e = EntscheidungsKatalog.bugOderAussitzen(tag, 'Bug-$tag');
      final wahl = waehleOption(sp, e, rnd);
      if (wahl != null) engine.entscheide(e, wahl);
    }
    if (tag % 5 == 2) {
      final e = EntscheidungsKatalog.reviewQualitaet(tag, 'PR-$tag');
      final wahl = waehleOption(sp, e, rnd);
      if (wahl != null) engine.entscheide(e, wahl);
    }
    engine.closeDay(tag);
  }

  final s = engine.s;
  final ausgang = prog.ausgang(s, tag);
  return Lauf(
    s.capital,
    s.quality,
    s.reputation,
    s.openBugs,
    s.debt,
    s.firmenwert,
    s.entscheidungenAnzahl,
    tag,
    s.insolvent,
    ausgang,
    ausgang == SpielAusgang.niederlage ? 'D' : prog.rang(s),
    prog.score(s),
    engine.ledger.length,
  );
}

// ---------- Statistik ----------
double mittel(List<double> v) =>
    v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;

double median(List<double> v) {
  if (v.isEmpty) return 0;
  final s = [...v]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
}

double p(List<double> v, double q) {
  if (v.isEmpty) return 0;
  final s = [...v]..sort();
  final i = ((s.length - 1) * q).round();
  return s[i];
}

String fmt(double d) => d.toStringAsFixed(0);

/// Spielertypen, die "gutes Spiel" repraesentieren (Ziel 1).
const guteSpieler = [
  Spieler.perfektionist,
  Spieler.zufall,
  Spieler.pragmatiker
];

/// Aktive Spielertypen (alles ausser [Spieler.passiv]) — fuer den
/// Entscheidungshebel (Ziel 3).
const aktiveSpieler = [
  Spieler.rusher,
  Spieler.perfektionist,
  Spieler.pragmatiker,
  Spieler.gierig,
  Spieler.zufall,
];

void main() {
  const runs = 1000;
  // Vier Ausgangssituationen: Normal, pleite-nah, High-Debt, Traumstart.
  final szenarien = <Szenario>[
    const Szenario('Normal (10k, Q60, R50)'),
    const Szenario('Knapp (3k, Q45, R35, 3 Bugs)',
        startKapital: 3000,
        startQualitaet: 45,
        startReputation: 35,
        startBugs: 3),
    // BALANCING-PASS 2026-10-02: Das Debt-Szenario war mit Kapital 10k /
    // Debt 60k instantan zahlungsunfaehig (Eigenkapital -50k => Insolvenz
    // am Tag 0, vor jeder Entscheidung). Es konnte deshalb nur 100 %
    // toedlich sein. Jetzt deckt das Startkapital die Schulden knapp
    // (Eigenkapital > 0), sodass Refactoring/BigOrder echte Auswege sind.
    const Szenario('Tech-Debt-lastig (60k, Q50, 70k Kapital)',
        startKapital: 70000, startQualitaet: 50, startDebt: 60000),
    const Szenario('Traumstart (25k, Q80, R70)',
        startKapital: 25000, startQualitaet: 80, startReputation: 70),
  ];

  final alle = <Lauf>[];
  final proSpieler = <Spieler, List<Lauf>>{};

  print('=== SIMULATION $runs LAEUFE ===\n');
  for (final sz in szenarien) {
    for (final sp in Spieler.values) {
      final laeufe = <Lauf>[];
      final proRun = (runs / (szenarien.length * Spieler.values.length)).ceil();
      for (var k = 0; k < proRun; k++) {
        final l = simuliere(sz, sp, k * 7919 + sp.index * 31 + sz.name.length);
        laeufe.add(l);
        alle.add(l);
        proSpieler.putIfAbsent(sp, () => []).add(l);
      }
      final insolv = laeufe.where((l) => l.insolvent).length;
      final raenge = <String, int>{};
      for (final l in laeufe) {
        raenge[l.rang] = (raenge[l.rang] ?? 0) + 1;
      }
      print(
          '--- ${sz.name} | Spieler: ${sp.name} (${laeufe.length} Laeufe) ---');
      print(
          '  Kapital   : mittel ${fmt(mittel(laeufe.map((l) => l.kapital).toList()))}'
          '  median ${fmt(median(laeufe.map((l) => l.kapital).toList()))}'
          '  p10 ${fmt(p(laeufe.map((l) => l.kapital).toList(), 0.1))}'
          '  p90 ${fmt(p(laeufe.map((l) => l.kapital).toList(), 0.9))}');
      print(
          '  Qualitaet : mittel ${mittel(laeufe.map((l) => l.qualitaet).toList()).toStringAsFixed(1)}'
          '  median ${median(laeufe.map((l) => l.qualitaet).toList()).toStringAsFixed(1)}');
      print(
          '  Firmenwert: mittel ${fmt(mittel(laeufe.map((l) => l.firmenwert).toList()))}');
      print(
          '  Bugs      : mittel ${mittel(laeufe.map((l) => l.bugs.toDouble()).toList()).toStringAsFixed(1)}');
      print(
          '  Debt      : mittel ${fmt(mittel(laeufe.map((l) => l.debt).toList()))}');
      print(
          '  Entscheid.: mittel ${mittel(laeufe.map((l) => l.entscheidungen.toDouble()).toList()).toStringAsFixed(1)}');
      print(
          '  Insolvenz : $insolv / ${laeufe.length} (${(100 * insolv / laeufe.length).toStringAsFixed(0)}%)');
      print('  Raenge    : $raenge');
      print('');
    }
  }

  // Gesamtbild
  print('=== GESAMT (${alle.length} Laeufe) ===');
  final insolvGes = alle.where((l) => l.insolvent).length;
  final sieg = alle.where((l) => l.ausgang == SpielAusgang.sieg).length;
  final offen = alle.where((l) => l.ausgang == SpielAusgang.offen).length;
  final nieder = alle.where((l) => l.ausgang == SpielAusgang.niederlage).length;
  print(
      '  Insolvenzquote : ${(100 * insolvGes / alle.length).toStringAsFixed(1)}%');
  print('  Sieg / Offen / Niederlage : $sieg / $offen / $nieder');
  print(
      '  Entscheidungen je Lauf: mittel ${mittel(alle.map((l) => l.entscheidungen.toDouble()).toList()).toStringAsFixed(1)}'
      '  min ${alle.map((l) => l.entscheidungen).reduce(min)}'
      '  max ${alle.map((l) => l.entscheidungen).reduce(max)}');
  print(
      '  Kapital p10/p50/p90 : ${fmt(p(alle.map((l) => l.kapital).toList(), 0.1))}'
      ' / ${fmt(p(alle.map((l) => l.kapital).toList(), 0.5))}'
      ' / ${fmt(p(alle.map((l) => l.kapital).toList(), 0.9))}');
  print(
      '  Score mittel : ${mittel(alle.map((l) => l.score).toList()).toStringAsFixed(3)}');
  print(
      '  Ledger-Buchungen mittel : ${mittel(alle.map((l) => l.ledgerEintraege.toDouble()).toList()).toStringAsFixed(0)}');

  // Vergleich Spielertypen (alle Szenarien zusammen)
  print('\n=== SPIELERTYPEN IM VERGLEICH (alle Szenarien) ===');
  for (final sp in Spieler.values) {
    final l = proSpieler[sp]!;
    final iq = 100 * l.where((x) => x.insolvent).length / l.length;
    print(
        '  ${sp.name.padRight(15)} | Kapital ${fmt(mittel(l.map((x) => x.kapital).toList())).padLeft(7)}'
        ' | Q ${mittel(l.map((x) => x.qualitaet).toList()).toStringAsFixed(1).padLeft(5)}'
        ' | Wert ${fmt(mittel(l.map((x) => x.firmenwert).toList())).padLeft(8)}'
        ' | Insolv ${iq.toStringAsFixed(0).padLeft(3)}%'
        ' | Entsch ${mittel(l.map((x) => x.entscheidungen.toDouble()).toList()).toStringAsFixed(1)}'
        ' | Score ${mittel(l.map((x) => x.score).toList()).toStringAsFixed(2)}');
  }

  // Zielkennzahlen des Balancing-Passes (Ziel 1-6).
  print('\n=== ZIELKENNZAHLEN (Balancing-Pass 2026-10-02) ===');
  final gut = <Lauf>[for (final sp in guteSpieler) ...proSpieler[sp]!];
  final siegGut = 100 *
      gut.where((l) => l.ausgang == SpielAusgang.sieg).length /
      gut.length;
  final insGes = 100 * alle.where((l) => l.insolvent).length / alle.length;
  final sPassiv =
      mittel(proSpieler[Spieler.passiv]!.map((x) => x.score).toList());
  final sAktiv = mittel([
    for (final sp in aktiveSpieler)
      mittel(proSpieler[sp]!.map((x) => x.score).toList()),
  ]);
  final siegPassiv = proSpieler[Spieler.passiv]!
      .where((l) => l.ausgang == SpielAusgang.sieg)
      .length;
  final iPerf = 100 *
      proSpieler[Spieler.perfektionist]!.where((l) => l.insolvent).length /
      proSpieler[Spieler.perfektionist]!.length;
  final iRush = 100 *
      proSpieler[Spieler.rusher]!.where((l) => l.insolvent).length /
      proSpieler[Spieler.rusher]!.length;
  print(
      '  Siegquote gutes Spiel     : ${siegGut.toStringAsFixed(1)}%  (Ziel 30-40%)');
  print(
      '  Insolvenzquote gesamt     : ${insGes.toStringAsFixed(1)}%  (Ziel 15-25%)');
  print('  Perfektionist vs Rusher   : '
      '${iPerf.toStringAsFixed(0)}% vs ${iRush.toStringAsFixed(0)}%  '
      '${iPerf <= iRush ? 'OK (gutes Spiel nicht schlechter)' : 'VERLETZT'}');
  print('  Passiv-Score vs Aktiv Ø   : '
      '${sPassiv.toStringAsFixed(3)} vs ${sAktiv.toStringAsFixed(3)}  '
      '${sPassiv < sAktiv ? 'OK (Entscheidungen haben Hebel)' : 'VERLETZT'}');
  print('  Siege Passiv              : $siegPassiv  (Ziel: weniger als aktiv)');
  print('  Rang S erreichbar         : '
      '${alle.any((l) => l.rang == 'S') ? 'JA' : 'NEIN'}');
  print('  Raenge gesamt             : '
      '${_raenge(alle)}');
}

Map<String, int> _raenge(List<Lauf> l) {
  final m = <String, int>{};
  for (final x in l) {
    m[x.rang] = (m[x.rang] ?? 0) + 1;
  }
  return m;
}
