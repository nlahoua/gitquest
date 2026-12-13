// Gemeinsame Simulations-Bausteine fuer die Tuning-Werkzeuge
// (balancing_tune.dart, balancing_sweep.dart, simulation_1000.dart).
//
// Bewusst eine EIGENE Library (kein `part`), damit mehrere Werkzeuge sie
// importieren koennen, ohne dass der Code doppelt gepflegt wird.

import 'dart:math';

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/progression.dart';

/// Ein Kandidat des Parameter-Grids.
class TuningsKandidat {
  final String name;
  final Balancing b;
  final double zielKapital;
  final double zielQualitaet;
  final int zielBugs;
  final int zielEntscheidungen;
  final double techDebtMenge;
  final double refactoringGroesse;
  final bool startKapitalGekoppelt;

  const TuningsKandidat(
    this.name,
    this.b, {
    this.zielKapital = 32000,
    this.zielQualitaet = 75,
    this.zielBugs = 0,
    this.zielEntscheidungen = 10,
    this.techDebtMenge = 4000,
    this.refactoringGroesse = 2000,
    this.startKapitalGekoppelt = false,
  });
}

/// Arithmetisches Mittel.
double mittel(List<double> v) =>
    v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;

/// Ein Spielertyp: eine simple Entscheidungs-Policy.
enum Spieler {
  rusher,
  perfektionist,
  pragmatiker,
  gierig,
  zufall,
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
  final bool insolvent;
  final SpielAusgang ausgang;
  final String rang;
  final double score;
  const Lauf(
      this.kapital,
      this.qualitaet,
      this.reputation,
      this.bugs,
      this.debt,
      this.firmenwert,
      this.entscheidungen,
      this.insolvent,
      this.ausgang,
      this.rang,
      this.score);
}

/// Baut eine deterministische Ereignis-Folge (GitHub-Signale) fuer ein
/// Projekt. seed steuert die Streuung, gleiche seed => gleicher Lauf.
List<SimEvent> signalFolge(int seed, int projektTage) {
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
    final anzahlPrs = rnd.nextDouble() < 0.35 ? 2 : 1;
    for (var i = 0; i < anzahlPrs; i++) {
      final size = 1 + rnd.nextInt(3);
      events.add(SimEvent(tag, EventType.featureMerged,
          '${featureNamen[rnd.nextInt(featureNamen.length)]}-$tag', size));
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

String? waehleOption(Spieler sp, Entscheidung e, Random rnd) {
  final now = e.optionen;
  switch (sp) {
    case Spieler.passiv:
      return null;
    case Spieler.rusher:
      return _ohneZeitkosten(now);
    case Spieler.perfektionist:
      return _besteQualitaet(now);
    case Spieler.pragmatiker:
      if (e.art == EntscheidungsArt.bugfix) return _finde(now, ['fixen']);
      return _ohneZeitkosten(now);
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

String _ohneZeitkosten(List<EntscheidungsOption> o) {
  final ohneTag = o.where((x) => x.wirkung.tage == 0).toList();
  final pool = ohneTag.isEmpty ? o : ohneTag;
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

/// Ein Durchlauf mit einem gegebenen Kandidaten (Balancing + Ziele).
Lauf simuliere(Szenario sz, Spieler sp, int seed, TuningsKandidat k) {
  final rnd = Random(seed ^ 0x9E3779B9);
  final startKapital =
      k.startKapitalGekoppelt ? max(sz.startKapital, 6000.0) : sz.startKapital;
  final engine = EconomyEngine(k.b, startKapital);
  engine.s.setzeFuerEngine(
    quality: sz.startQualitaet,
    reputation: sz.startReputation,
    openBugs: sz.startBugs,
    debt: sz.startDebt,
  );
  final prog = Progression.fuerQuartal(
    sz.projektTage,
    zielKapital: k.zielKapital,
    zielQualitaet: k.zielQualitaet,
    zielBugs: k.zielBugs,
    zielEntscheidungen: k.zielEntscheidungen,
  );
  final events = signalFolge(seed, sz.projektTage);

  var tag = 0;
  var idx = 0;
  while (tag < sz.projektTage && !engine.s.insolvent) {
    tag++;
    while (idx < events.length && events[idx].day == tag) {
      engine.apply(events[idx]);
      idx++;
    }
    if (tag % 7 == 0) {
      final e =
          EntscheidungsKatalog.featureOderRefactoring(tag, 'Feature-$tag');
      final wahl = waehleOption(sp, e, rnd);
      if (wahl != null) engine.entscheide(e, wahl);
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
    s.insolvent,
    ausgang,
    ausgang == SpielAusgang.niederlage ? 'D' : prog.rang(s),
    prog.score(s),
  );
}

class GesamtKennzahlen {
  final int laeufe;
  final double siegquoteGutesSpiel;
  final double insolvenzquote;
  final double score;
  final int sieg;
  final Map<String, int> raenge;
  const GesamtKennzahlen(this.laeufe, this.siegquoteGutesSpiel,
      this.insolvenzquote, this.score, this.sieg, this.raenge);
}

class SpielerKennzahlen {
  final double insolvenzquote;
  final double siegquote;
  final double score;
  final double kapital;
  final double qualitaet;
  const SpielerKennzahlen(this.insolvenzquote, this.siegquote, this.score,
      this.kapital, this.qualitaet);
}

/// Ergebnis der Bewertung eines Kandidaten gegen die Zielwerte.
class Bewertung {
  final GesamtKennzahlen gesamt;
  final Map<Spieler, SpielerKennzahlen> proSpieler;
  final Map<String, GesamtKennzahlen> proSzenario;
  final Map<String, Map<Spieler, SpielerKennzahlen>> szenarioProSpieler;
  final double zielAbweichung;
  final bool perfektionistSchlechterAlsRusher;
  final bool passivSchlechterAlsAktiv;
  final double knappRettbar;
  final double techDebtToedlich;
  final bool rangSErreichbar;
  const Bewertung(
    this.gesamt,
    this.proSpieler,
    this.proSzenario,
    this.szenarioProSpieler,
    this.zielAbweichung,
    this.perfektionistSchlechterAlsRusher,
    this.passivSchlechterAlsAktiv,
    this.knappRettbar,
    this.techDebtToedlich,
    this.rangSErreichbar,
  );
}

Bewertung messeKandidat(
    TuningsKandidat k, List<Szenario> szenarien, int runsProKombi) {
  final alle = <Lauf>[];
  final proSpieler = <Spieler, List<Lauf>>{};
  final proSzenario = <String, List<Lauf>>{};
  final szenarioProSpieler = <String, Map<Spieler, SpielerKennzahlen>>{};

  for (final sz in szenarien) {
    final szLaeufe = <Lauf>[];
    final szSp = <Spieler, SpielerKennzahlen>{};
    for (final sp in Spieler.values) {
      final laeufe = <Lauf>[];
      for (var i = 0; i < runsProKombi; i++) {
        final l =
            simuliere(sz, sp, i * 7919 + sp.index * 31 + sz.name.length, k);
        laeufe.add(l);
        alle.add(l);
        szLaeufe.add(l);
        proSpieler.putIfAbsent(sp, () => []).add(l);
      }
      szSp[sp] = _spielerKennzahlen(laeufe);
    }
    proSzenario[sz.name] = szLaeufe;
    szenarioProSpieler[sz.name] = szSp;
  }

  final gesamt = _gesamtKennzahlen(alle);
  final spK = {
    for (final e in proSpieler.entries) e.key: _spielerKennzahlen(e.value)
  };
  final szenz = {
    for (final e in proSzenario.entries) e.key: _gesamtKennzahlen(e.value)
  };

  // Siegquote "gutes Spiel" = perfektionist/zufall/pragmatiker.
  final guteSpieler = [
    Spieler.perfektionist,
    Spieler.zufall,
    Spieler.pragmatiker,
  ];
  final guteSpiele = <Lauf>[
    for (final sp in guteSpieler) ...proSpieler[sp]!,
  ];
  final siegquoteGut = 100 *
      guteSpiele.where((l) => l.ausgang == SpielAusgang.sieg).length /
      guteSpiele.length;

  // Ziel-Abweichung: wie weit weg von den Zielbaendern.
  double abw = 0;
  abw += _band(siegquoteGut, 30, 40) * 2;
  abw += _band(gesamt.insolvenzquote, 15, 25) * 2;
  final iPerf = spK[Spieler.perfektionist]!.insolvenzquote;
  final iRush = spK[Spieler.rusher]!.insolvenzquote;
  abw += max(0, iPerf - iRush) / 10;
  final sPassiv = spK[Spieler.passiv]!.score;
  final sAktiv = aktivScore(spK);
  abw += max(0, sPassiv - sAktiv + 0.05) * 10;
  final knapp = szenarioProSpieler['Knapp (3k, Q45, R35, 3 Bugs)']!;
  final knappGut = mittel([
    knapp[Spieler.perfektionist]!.insolvenzquote,
    knapp[Spieler.zufall]!.insolvenzquote,
    knapp[Spieler.pragmatiker]!.insolvenzquote,
  ]);
  abw += max(0, knappGut - 60) / 20;
  final td = szenarioProSpieler['Tech-Debt-lastig (60k, Q50, 70k Kapital)']!;
  final tdToedlich = td[Spieler.perfektionist]!.insolvenzquote;
  abw += max(0, tdToedlich - 90) / 10;
  if (!gesamt.raenge.containsKey('S')) abw += 5;

  return Bewertung(
    gesamt,
    spK,
    szenz,
    szenarioProSpieler,
    abw,
    iPerf <= iRush,
    sPassiv < sAktiv,
    knappGut,
    tdToedlich,
    gesamt.raenge.containsKey('S'),
  );
}

/// Durchschnitts-Score der aktiven Spielertypen.
double aktivScore(Map<Spieler, SpielerKennzahlen> m) {
  final aktiv = [
    Spieler.rusher,
    Spieler.perfektionist,
    Spieler.pragmatiker,
    Spieler.gierig,
    Spieler.zufall,
  ];
  return mittel([for (final s in aktiv) m[s]!.score]);
}

double _band(double v, double lo, double hi) {
  if (v < lo) return lo - v;
  if (v > hi) return v - hi;
  return 0;
}

GesamtKennzahlen _gesamtKennzahlen(List<Lauf> laeufe) {
  final n = laeufe.length;
  final sieg = laeufe.where((l) => l.ausgang == SpielAusgang.sieg).length;
  final insolv = laeufe.where((l) => l.insolvent).length;
  final raenge = <String, int>{};
  for (final l in laeufe) {
    raenge[l.rang] = (raenge[l.rang] ?? 0) + 1;
  }
  return GesamtKennzahlen(
    n,
    100 * sieg / n, // Platzhalter: "gutes Spiel"-Quote steht in _Bewertung
    100 * insolv / n,
    mittel(laeufe.map((l) => l.score).toList()),
    sieg,
    raenge,
  );
}

SpielerKennzahlen _spielerKennzahlen(List<Lauf> laeufe) => SpielerKennzahlen(
      100 * laeufe.where((l) => l.insolvent).length / laeufe.length,
      100 *
          laeufe.where((l) => l.ausgang == SpielAusgang.sieg).length /
          laeufe.length,
      mittel(laeufe.map((l) => l.score).toList()),
      mittel(laeufe.map((l) => l.kapital).toList()),
      mittel(laeufe.map((l) => l.qualitaet).toList()),
    );
