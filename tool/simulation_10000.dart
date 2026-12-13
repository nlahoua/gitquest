// Simulation 10000 — headless Monte-Carlo gegen die ECHTE Spiel-Engine.
//
// AUFTRAG (kritische Pruefung): 10.000 Durchlaeufe des KERNS
// (EconomyEngine + Progression + Entscheidungen, rein Dart). Es wird
// NICHT die UI, sondern der Kern durchgespielt.
//
// WICHTIG EINORDNUNG:
//   * Das hier prueft NUR den Kern. Die echten Flutter-Widgets (Dialoge,
//     Takt-Puls, Navigationsleiste, Post-Frame-Hook, _pruefeAutoPause)
//     sind headless NICHT ausfuehrbar. Deren Zustandslogik wird separat
//     geprueft (lib/core/takt.dart, HuerdenSichtbarkeit) bzw. nur statisch
//     gelesen (lib/main.dart).
//   * Deterministisch (SIM-01): feste Seeds, kein DateTime.now(), kein
//     ungeseedetes Random.
//
// Aufruf: dart run tool/simulation_10000.dart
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
  final List<EntscheidungsWirkung> entscheidungGew;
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
      this.ledgerEintraege,
      this.entscheidungGew);
}

/// Die beobachtete Kapitalwirkung EINER getroffenen Entscheidung.
///
/// Zwei Anteile: `optionsDelta` ist die Optionswirkung selbst (z. B. +1800
/// fuer "jetzt mergen"), `konsequenz` ist der mit der Option verbundene
/// Kapitaleffekt, der NICHT in der Optionswirkung steht (der merge-abhaengige
/// Erloes, den der Spieler kassiert, weil er den PR durchgezogen hat).
class EntscheidungsWirkung {
  final String optionsId;
  final double optionsDelta;
  final double konsequenz;
  double get betrag => optionsDelta + konsequenz;
  const EntscheidungsWirkung(
      this.optionsId, this.optionsDelta, this.konsequenz);
}

/// Rechnet die Kapitalwirkung eines Merge-Ledgers nach (Formel 0.1 * U * f_R
/// * f_Q * size). Nur fuer die Instrumentierung — die Buchung selbst macht
/// die Engine.
double _mergeBetrag(int size, double reputation, double quality, Balancing b) {
  final fR = 0.5 + reputation / 100;
  final fQ = (0.5 + (quality / 100) * b.qualitaetsGewicht + 0.2) *
      b.qualitaetsBonus(quality);
  return b.basisWert * fR * fQ * size * 0.1;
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
  final entscheidungen = <EntscheidungsWirkung>[];
  while (tag < sz.projektTage && !engine.s.insolvent) {
    tag++;
    // Ereignisse des Tages anwenden. Die Ledger-Laenge VOR den Ereignissen
    // erlaubt die Zuordnung des Tages-Merges zur Schnellzug-Option.
    final bookLenVorTag = engine.ledger.length;
    while (idx < events.length && events[idx].day == tag) {
      engine.apply(events[idx]);
      idx++;
    }
    final zahlVor = engine.s.capital;
    final qualVor = engine.s.quality;
    final rufVor = engine.s.reputation;
    final mergeSize = _mergeSizeOf(engine.ledger, bookLenVorTag);

    // Spieler-Entscheidungen: an festen Tagen je Art
    String? gewaehlt;
    if (tag % 7 == 0) {
      final wahl = waehleOption(
          sp,
          EntscheidungsKatalog.featureOderRefactoring(tag, 'Feature-$tag'),
          rnd);
      if (wahl != null) {
        gewaehlt = wahl;
        engine.entscheide(
            EntscheidungsKatalog.featureOderRefactoring(tag, 'Feature-$tag'),
            wahl);
      }
    }
    if (tag % 10 == 3) {
      final e = EntscheidungsKatalog.bugOderAussitzen(tag, 'Bug-$tag');
      final wahl = waehleOption(sp, e, rnd);
      if (wahl != null) {
        gewaehlt = wahl;
        engine.entscheide(e, wahl);
      }
    }
    if (tag % 5 == 2) {
      final e = EntscheidungsKatalog.reviewQualitaet(tag, 'PR-$tag');
      final wahl = waehleOption(sp, e, rnd);
      if (wahl != null) {
        gewaehlt = wahl;
        engine.entscheide(e, wahl);
      }
    }
    // Instrumentierung: der Merge-Erloes des Tages, der durch die
    // "jetzt mergen"-Option ausgeloest wurde. Der Options-Kapitalwert steht
    // bereits im Ledger (art=entscheidung) und wird hier NICHT erneut gezaehlt;
    // `konsequenz` misst den Anteil, der über den Neutral-Ruf (50) hinausgeht.
    if (gewaehlt == 'jetzt-mergen' && mergeSize > 0) {
      final betrag = _mergeBetrag(mergeSize, rufVor, qualVor, engine.b);
      final neutral = _mergeBetrag(mergeSize, 50.0, qualVor, engine.b);
      entscheidungen
          .add(EntscheidungsWirkung(gewaehlt!, 1800.0, betrag - neutral));
    } else if (gewaehlt != null) {
      entscheidungen
          .add(EntscheidungsWirkung(gewaehlt, engine.s.capital - zahlVor, 0));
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
    entscheidungen,
  );
}

/// Die Groesse des Merge, der in diesem Tag gebucht wurde (size aus dem
/// Formelfeld "size=<n>"), oder 0, wenn kein Merge vorkam.
int _mergeSizeOf(List<LedgerEntry> ledger, int abIndex) {
  for (var i = ledger.length - 1; i >= abIndex; i--) {
    final l = ledger[i];
    if (l.art != LedgerArt.merge) continue;
    final m = RegExp(r'size=([0-9]+)').firstMatch(l.formula);
    if (m != null) return int.parse(m.group(1)!);
  }
  return 0;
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

/// Spielertypen, die "gutes Spiel" repraesentieren.
const guteSpieler = [
  Spieler.perfektionist,
  Spieler.zufall,
  Spieler.pragmatiker
];

/// Aktive Spielertypen (alles ausser [Spieler.passiv]).
const aktiveSpieler = [
  Spieler.rusher,
  Spieler.perfektionist,
  Spieler.pragmatiker,
  Spieler.gierig,
  Spieler.zufall,
];

void main() {
  const runs = 10000;

  // TAG-1-INSOLVENZ-FIX (2026-10-03):
  // Das Szenario "Knapp" startete mit 3 000 Kapital. Beleg (Tool-Messung,
  // 4000 Seeds, Q45/R35/3 Bugs, ohne jede Spielerreaktion): 181/4000 Laeufe
  // waren am TAG 1 (vor der ersten Entscheidung) insolvent, weitere 157/4000
  // am Tag 2 durch ein techDebt-Signal (+4000 Schuld), das VOR der ersten
  // Reaktionsmoeglichkeit gebucht wurde. Ein aussichtsloser Start darf den
  // Spieler nicht unbeeinflussbar in die Insolvenz zwingen.
  // Loesung: Startwerte fair machen (Variante b) — das Startkapital so
  // waehlen, dass Tag 1 fuer JEDEN Seed ueberlebbar ist (Schwelle belegt:
  // >=5 000 -> 0 Tag-1-Pleiten). "Knapp" bleibt spuerbar enger als "Normal"
  // (10k), ist aber nicht mehr strukturell toedlich. Die ENGINE-Regel
  // (Insolvenz = Eigenkapital <= 0) bleibt unveraendert.
  final szenarien = <Szenario>[
    const Szenario('Normal (10k, Q60, R50)'),
    const Szenario('Knapp (8k, Q45, R35, 3 Bugs)',
        startKapital: 8000,
        startQualitaet: 45,
        startReputation: 35,
        startBugs: 3),
    const Szenario('Tech-Debt-lastig (60k, Q50, 70k Kapital)',
        startKapital: 70000, startQualitaet: 50, startDebt: 60000),
    const Szenario('Traumstart (25k, Q80, R70)',
        startKapital: 25000, startQualitaet: 80, startReputation: 70),
  ];

  final alle = <Lauf>[];
  final proSpieler = <Spieler, List<Lauf>>{};
  final proSzenarioSpieler = <String, Map<Spieler, List<Lauf>>>{};

  print('=== SIMULATION $runs LAEUFE (KERN, rein Dart) ===\n');
  // Verteilung: 10000 Laeufe GLEICHMAESSIG auf Szenarien x Spielertypen
  // (6 Spieler * 4 Szenarien = 24 Zellen; 10000/24 = 416.67 -> ceil 417,
  // dadurch 10008 Laeufe). Das ist die ehrliche, exakte Aufteilung.
  final proZelle = (runs / (szenarien.length * Spieler.values.length)).ceil();

  for (final sz in szenarien) {
    proSzenarioSpieler[sz.name] = {};
    for (final sp in Spieler.values) {
      final laeufe = <Lauf>[];
      for (var k = 0; k < proZelle; k++) {
        final l = simuliere(sz, sp, k * 7919 + sp.index * 31 + sz.name.length);
        laeufe.add(l);
        alle.add(l);
        proSpieler.putIfAbsent(sp, () => []).add(l);
      }
      proSzenarioSpieler[sz.name]![sp] = laeufe;
      final insolv = laeufe.where((l) => l.insolvent).length;
      final raenge = <String, int>{};
      for (final l in laeufe) {
        raenge[l.rang] = (raenge[l.rang] ?? 0) + 1;
      }
      final kap = laeufe.map((l) => l.kapital).toList();
      final qual = laeufe.map((l) => l.qualitaet).toList();
      final ruf = laeufe.map((l) => l.reputation).toList();
      final bugs = laeufe.map((l) => l.bugs.toDouble()).toList();
      final debt = laeufe.map((l) => l.debt).toList();
      final wert = laeufe.map((l) => l.firmenwert).toList();
      final ent = laeufe.map((l) => l.entscheidungen.toDouble()).toList();
      final led = laeufe.map((l) => l.ledgerEintraege.toDouble()).toList();
      final tage = laeufe.map((l) => l.tag.toDouble()).toList();
      final siege = laeufe.where((l) => l.ausgang == SpielAusgang.sieg).length;
      final offen = laeufe.where((l) => l.ausgang == SpielAusgang.offen).length;
      print(
          '--- ${sz.name} | Spieler: ${sp.name} (${laeufe.length} Laeufe) ---');
      print(
          '  Kapital   : mittel ${fmt(mittel(kap))} median ${fmt(median(kap))}'
          ' p10 ${fmt(p(kap, 0.1))} p90 ${fmt(p(kap, 0.9))}'
          ' min ${fmt(kap.reduce(min))} max ${fmt(kap.reduce(max))}');
      print('  Qualitaet : mittel ${mittel(qual).toStringAsFixed(1)}'
          ' median ${median(qual).toStringAsFixed(1)}'
          ' min ${qual.reduce(min).toStringAsFixed(1)} max ${qual.reduce(max).toStringAsFixed(1)}');
      print('  Ruf       : mittel ${mittel(ruf).toStringAsFixed(1)}'
          ' min ${ruf.reduce(min).toStringAsFixed(1)} max ${ruf.reduce(max).toStringAsFixed(1)}');
      print('  Bugs      : mittel ${mittel(bugs).toStringAsFixed(2)}'
          ' p10 ${p(bugs, 0.1).toStringAsFixed(0)} p90 ${p(bugs, 0.9).toStringAsFixed(0)}'
          ' max ${bugs.reduce(max).toStringAsFixed(0)}');
      print(
          '  Debt      : mittel ${fmt(mittel(debt))} median ${fmt(median(debt))}'
          ' p90 ${fmt(p(debt, 0.9))} max ${fmt(debt.reduce(max))}');
      print(
          '  Firmenwert: mittel ${fmt(mittel(wert))} p10 ${fmt(p(wert, 0.1))} p90 ${fmt(p(wert, 0.9))}');
      print(
          '  Entscheid.: mittel ${mittel(ent).toStringAsFixed(1)} min ${ent.reduce(min).toStringAsFixed(0)} max ${ent.reduce(max).toStringAsFixed(0)}');
      print(
          '  Ledger    : mittel ${mittel(led).toStringAsFixed(0)} min ${led.reduce(min).toStringAsFixed(0)} max ${led.reduce(max).toStringAsFixed(0)}');
      print(
          '  Projektend: mittel ${mittel(tage).toStringAsFixed(1)} min ${tage.reduce(min).toStringAsFixed(0)} max ${tage.reduce(max).toStringAsFixed(0)} (Verzug ${(mittel(tage) - sz.projektTage).toStringAsFixed(1)})');
      print(
          '  Insolvenz : $insolv / ${laeufe.length} (${(100 * insolv / laeufe.length).toStringAsFixed(1)}%)');
      print(
          '  Sieg/Offen: $siege / $offen (${(100 * siege / laeufe.length).toStringAsFixed(1)}% / ${(100 * offen / laeufe.length).toStringAsFixed(1)}%)');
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
  // ENTSCHEIDUNGS-WIRKUNG (2026-10-03): Der Vergleich der beiden Merge-Optionen
  // des 1-Tages-Schnellzugs "jetzt mergen" und "erst refactoring". Der schnelle
  // Weg bringt +1800 EUR SOFORT, aber [schnellzugRisiko] teurere Nacharbeit und
  // 2 Rufpunkte weniger bzw. -2 statt -1 beim schnellen Review. Bei mittlerem
  // Ruf (50) ist der Erwartungswert der schnellen Option NEGATIV: sie ist eine
  // echte, aber riskante Strategie. Ohne diese Instrumentierung ist die
  // Balancing-Absicht nicht als Zahl belegbar.
  final entscheidungGew = alle
      .expand((l) => l.entscheidungGew)
      .fold<Map<String, double>>({}, (m, e) {
    m[e.optionsId] = (m[e.optionsId] ?? 0) + e.betrag;
    return m;
  });
  print('  Entscheidungs-Oekonomie (Summe ueber ${alle.length} Laeufe):');
  for (final e in entscheidungGew.entries) {
    print('    ${e.key.padRight(14)} ${fmt(e.value).padLeft(10)} EUR');
  }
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
    final siegq =
        100 * l.where((x) => x.ausgang == SpielAusgang.sieg).length / l.length;
    print(
        '  ${sp.name.padRight(15)} | Kapital ${fmt(mittel(l.map((x) => x.kapital).toList())).padLeft(7)}'
        ' | Q ${mittel(l.map((x) => x.qualitaet).toList()).toStringAsFixed(1).padLeft(5)}'
        ' | Wert ${fmt(mittel(l.map((x) => x.firmenwert).toList())).padLeft(8)}'
        ' | Insolv ${iq.toStringAsFixed(1).padLeft(5)}%'
        ' | Sieg ${siegq.toStringAsFixed(1).padLeft(5)}%'
        ' | Entsch ${mittel(l.map((x) => x.entscheidungen.toDouble()).toList()).toStringAsFixed(1)}'
        ' | Score ${mittel(l.map((x) => x.score).toList()).toStringAsFixed(2)}');
  }

  // ---- ANOMALIE-SCAN -----------------------------------------------------
  //
  // Kritische Suche nach Fehlern im KERN. Jede gefundene Auffaelligkeit wird
  // gezaehlt und mit einem Beispiel-Lauf ausgegeben.
  print('\n=== ANOMALIE-SCAN ($runs Laeufe, alle Zellen) ===');
  var anomalien = 0;
  void melde(String text) {
    anomalien++;
    print('  ANOMALIE: $text');
  }

  // (a) Insolvenz am Tag 0/1 (vor bzw. mit der ersten Entscheidung).
  final insTag0 = alle.where((l) => l.insolvent && l.tag == 0).length;
  final insTag1 = alle.where((l) => l.insolvent && l.tag == 1).length;
  if (insTag0 > 0) melde('Insolvenz an Tag 0: $insTag0 Laeufe');
  if (insTag1 > 0) melde('Insolvenz an Tag 1: $insTag1 Laeufe');

  // (b) NaN / unendlich / negative Extremwerte.
  int nanCount = 0, infCount = 0;
  for (final l in alle) {
    for (final v in [
      l.kapital,
      l.qualitaet,
      l.reputation,
      l.debt,
      l.firmenwert,
      l.score
    ]) {
      if (v.isNaN) nanCount++;
      if (v.isInfinite) infCount++;
    }
  }
  if (nanCount > 0) melde('NaN-Werte: $nanCount');
  if (infCount > 0) melde('Unendliche Werte: $infCount');

  // (c) Qualitaet/Ruf ausserhalb [0, 100].
  final qOut = alle.where((l) => l.qualitaet < 0 || l.qualitaet > 100).length;
  final rOut = alle.where((l) => l.reputation < 0 || l.reputation > 100).length;
  if (qOut > 0) melde('Qualitaet ausserhalb [0,100]: $qOut');
  if (rOut > 0) melde('Ruf ausserhalb [0,100]: $rOut');

  // (d) Negative Schulden / negative Bugs (multiset seitige Untergrenze).
  final debtNeg = alle.where((l) => l.debt < 0).length;
  final bugsNeg = alle.where((l) => l.bugs < 0).length;
  if (debtNeg > 0) melde('Negative Schulden: $debtNeg');
  if (bugsNeg > 0) melde('Negative Bugs: $bugsNeg');

  // (e) Unendliches Spiel (kein Projektende) bei nicht-insolventem Lauf.
  final keinEnde = alle.where((l) => !l.insolvent && l.tag < 90).length;
  if (keinEnde > 0) {
    melde('Nicht-insolvent, aber Projektende nicht erreicht: $keinEnde');
  }

  // (f) Siegquote 0% oder 100% in einer Zelle.
  for (final sz in szenarien) {
    for (final sp in Spieler.values) {
      final l = proSzenarioSpieler[sz.name]![sp]!;
      final s = l.where((x) => x.ausgang == SpielAusgang.sieg).length;
      if (s == 0) {
        print('  HINWEIS: Zelle [${sz.name} | ${sp.name}] hat Siegquote 0%.');
      } else if (s == l.length) {
        melde('Zelle [${sz.name} | ${sp.name}] hat Siegquote 100%.');
      }
    }
  }

  // (g) Entscheidungen = 0 bei aktivem Spieler (Policy liefert nie Option).
  for (final sp in aktiveSpieler) {
    final l = proSpieler[sp]!;
    final ent0 = l.where((x) => x.entscheidungen == 0).length;
    if (ent0 > 0) {
      melde('${sp.name}: $ent0 Laeufe ohne eine einzige Entscheidung');
    }
  }

  // (h) Score ausserhalb [0,1].
  final scoreOut = alle.where((l) => l.score < 0 || l.score > 1).length;
  if (scoreOut > 0) melde('Score ausserhalb [0,1]: $scoreOut');

  if (anomalien == 0) {
    print(
        '  KEINE Zahlen-Anomalie gefunden (NaN/inf/Grenzen/Ende/Doppelzustand).');
  }
  print('  Anomalien gezaehlt: $anomalien');

  // ---- ROLLEN-BILANZ: gewinnt/verliert ein Typ strukturell? --------------
  print('\n=== STRUKTUR-BILANZ je Spielertyp (alle Szenarien) ===');
  for (final sp in Spieler.values) {
    final l = proSpieler[sp]!;
    final ins = 100 * l.where((x) => x.insolvent).length / l.length;
    final sieg =
        100 * l.where((x) => x.ausgang == SpielAusgang.sieg).length / l.length;
    final off =
        100 * l.where((x) => x.ausgang == SpielAusgang.offen).length / l.length;
    final dom = ins >= 95
        ? ' strukturell IMMER pleite'
        : (sieg + off >= 99 ? ' strukturell IMMER ueberlebend' : '');
    print(
        '  ${sp.name.padRight(15)} Insolvenz ${ins.toStringAsFixed(1).padLeft(5)}%'
        ' | Sieg ${sieg.toStringAsFixed(1).padLeft(5)}% | Offen ${off.toStringAsFixed(1).padLeft(5)}%$dom');
  }

  // ---- ZIELKENNZAHLEN ----------------------------------------------------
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

  // ---- KRITIK: Sonderfall passiv (Anteil mehrerer Randbedingungen) -------
  print('\n=== KRITISCHE RANDNOTIZ ===');
  final passivOhneSieg = proSpieler[Spieler.passiv]!
      .where((l) => l.ausgang != SpielAusgang.sieg)
      .length;
  print(
      '  Passiv ohne Sieg: $passivOhneSieg / ${proSpieler[Spieler.passiv]!.length}');
  final rueck = alle.where((l) => l.kapital < 0).length;
  print('  Laeufe mit negativem Endkapital: $rueck');
  final hoheDebt = alle.where((l) => l.debt > 100000).length;
  print('  Laeufe mit Debt > 100k: $hoheDebt');
}
