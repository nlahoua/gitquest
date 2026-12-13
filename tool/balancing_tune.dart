// Balancing-Tuning-Harness — datengetriebene Parameter-Suche.
//
// Der Harness spielt die ECHTE Engine headless mit mehreren Parameter-Sets
// und vergleicht sie gegen die Zielwerte des Balancing-Passes:
//   - Siegquote gutes Spiel (perfektionist/zufall/pragmatiker) 30-40%
//   - Insolvenzquote gesamt 15-25%
//   - Perfektionist NIE haeufiger insolvent als Rusher
//   - Passiv-Spieler schlechter als alle aktiven Typen (Score UND Siege)
//   - Knapp-Szenario mit gutem Spiel deutlich unter 83% Insolvenz
//   - Tech-Debt-60k nicht 100% toedlich
//   - Rang S mindestens einmal erreichbar
//
// Aufruf: dart run tool/balancing_tune.dart
// Reiner Dart, keine Flutter-Abhaengigkeit.

import 'package:gitquest/core/economy.dart';

import 'balancing_tune_sim.dart';

// (Die Klasse `TuningsKandidat` lebt in balancing_tune_sim.dart, damit alle
// Werkzeuge sie teilen.)

// ---------- Statistik ----------
void main(List<String> args) {
  const runsProKombi = 24;
  final szenarien = <Szenario>[
    const Szenario('Normal (10k, Q60, R50)'),
    const Szenario('Knapp (3k, Q45, R35, 3 Bugs)',
        startKapital: 3000,
        startQualitaet: 45,
        startReputation: 35,
        startBugs: 3),
    // BALANCING-PASS 2026-10-02: Das Debt-Szenario war zuvor mit
    // Kapital 10k / Debt 60k instantan zahlungsunfaehig (Eigenkapital -50k,
    // Insolvenz am Tag 0, BEVOR irgendein Ereignis oder eine Entscheidung
    // greifen konnte). Damit war es strukturell 100% toedlich — kein
    // Balancing kann das heilen. Nun startet es mit einem Kapital, das die
    // Schulden gerade noch deckt (Eigenkapital > 0), sodass Refactoring
    // und Grossauftraege tatsaechlich ein Ausweg sind (Ziel 5).
    const Szenario('Tech-Debt-lastig (60k, Q50, 70k Kapital)',
        startKapital: 70000, startQualitaet: 50, startDebt: 60000),
    const Szenario('Traumstart (25k, Q80, R70)',
        startKapital: 25000, startQualitaet: 80, startReputation: 70),
  ];

  final kandidaten = <TuningsKandidat>[
    // Referenz: altes Verhalten, neue Zielschwellen.
    const TuningsKandidat('ALT (nur Ziele gesenkt)', Balancing()),
    // Stufe 1: Fixkosten runter, Qualitaet/Reputation gekoppelt.
    const TuningsKandidat(
      'A: Fixkosten 150, Q-Ertrag 1.0, Ruf-Rabatt 0.3',
      Balancing(
        tagesFixkosten: 150,
        qualitaetsErtrag: 1.0,
        fixkostenReputationsRabatt: 0.3,
      ),
    ),
    // Stufe 2: zusaetzlich Refactoring-Erloes + BigOrder am Ruf.
    const TuningsKandidat(
      'B: A + Refactoring-Erloes 1.0, BigOrder-Ruf 0.5',
      Balancing(
        tagesFixkosten: 150,
        qualitaetsErtrag: 1.0,
        fixkostenReputationsRabatt: 0.3,
        refactoringErloes: 1.0,
        grossauftragReputationsGewicht: 0.5,
      ),
    ),
    // Stufe 3: staerkerer Hebel — hohe Qualitaet deutlich lohnender.
    const TuningsKandidat(
      'C: Fixkosten 130, Q-Ertrag 1.6, Ruf-Rabatt 0.4, Refactor 1.5, BigOrder 0.8',
      Balancing(
        tagesFixkosten: 130,
        qualitaetsErtrag: 1.6,
        fixkostenReputationsRabatt: 0.4,
        refactoringErloes: 1.5,
        grossauftragReputationsGewicht: 0.8,
      ),
    ),
    // Stufe 4: zusaetzlich Tech-Debt-Zins runter und Ziele milder.
    const TuningsKandidat(
      'D: C + Zins 0.03, Ziel K30k Q70 E8',
      Balancing(
        tagesFixkosten: 130,
        qualitaetsErtrag: 1.6,
        fixkostenReputationsRabatt: 0.4,
        refactoringErloes: 1.5,
        grossauftragReputationsGewicht: 0.8,
        techDebtZins: 0.03,
      ),
      zielKapital: 30000,
      zielQualitaet: 70,
      zielEntscheidungen: 8,
    ),
    // Stufe 5: Fixkosten moderat hoch halten (Spiel fordernd) aber
    // grosszuegige Qualitaets-Erloese.
    const TuningsKandidat(
      'E: Fixkosten 180, Q-Ertrag 2.0, Ruf-Rabatt 0.35, Refactor 2.0, BigOrder 1.0',
      Balancing(
        tagesFixkosten: 180,
        qualitaetsErtrag: 2.0,
        fixkostenReputationsRabatt: 0.35,
        refactoringErloes: 2.0,
        grossauftragReputationsGewicht: 1.0,
      ),
      zielKapital: 32000,
      zielQualitaet: 75,
      zielEntscheidungen: 10,
    ),
  ];

  print('=== BALANCING-TUNING ${kandidaten.length} KANDIDATEN x '
      '${szenarien.length} SZENARIEN x $runsProKombi LAEUFE ===\n');

  final bewertungen = <String, Bewertung>{};
  for (final k in kandidaten) {
    final ergebnis = messeKandidat(k, szenarien, runsProKombi);
    bewertungen[k.name] = ergebnis;
    _druckeKandidat(k, ergebnis);
  }

  _druckeRangliste(bewertungen);
  _druckeSiegerDetail(bewertungen, kandidaten);
}

/// Druckt die VORHER/NACHHER-Tabelle fuer den besten Kandidaten.
void _druckeSiegerDetail(
    Map<String, Bewertung> b, List<TuningsKandidat> kandidaten) {
  final name = b.entries
      .reduce(
          (a, c) => a.value.zielAbweichung <= c.value.zielAbweichung ? a : c)
      .key;
  final e = b[name]!;
  print('\n=== BESTER KANDIDAT: $name ===');
  print('  Spielertyp      | Insolv |  Sieg |  Score | Kapital | Qualitaet');
  for (final sp in Spieler.values) {
    final k = e.proSpieler[sp]!;
    print('  ${sp.name.padRight(15)} | '
        '${k.insolvenzquote.toStringAsFixed(0).padLeft(5)}% | '
        '${k.siegquote.toStringAsFixed(0).padLeft(4)}% | '
        '${k.score.toStringAsFixed(3)} | '
        '${k.kapital.toStringAsFixed(0).padLeft(7)} | '
        '${k.qualitaet.toStringAsFixed(1).padLeft(5)}');
  }
  print('\n  Szenario-Kennzahlen:');
  for (final eintrag in e.proSzenario.entries) {
    final g = eintrag.value;
    print('    ${eintrag.key.padRight(45)} '
        'Insolv ${g.insolvenzquote.toStringAsFixed(0).padLeft(3)}%  '
        'Sieg ${g.sieg}  Raenge ${g.raenge}');
  }
  print('');
}

// (Die Klasse `Bewertung` lebt in balancing_tune_sim.dart — geteilt mit dem
// Sweep-Werkzeug.)

void _druckeKandidat(TuningsKandidat k, Bewertung e) {
  print('--- ${k.name} ---');
  print('  Siegquote gutes Spiel : '
      '${e.gesamt.siegquoteGutesSpiel.toStringAsFixed(1)}%  (Ziel 30-40%)');
  print('  Insolvenz gesamt      : '
      '${e.gesamt.insolvenzquote.toStringAsFixed(1)}%  (Ziel 15-25%)');
  final iPerf = e.proSpieler[Spieler.perfektionist]!.insolvenzquote;
  final iRush = e.proSpieler[Spieler.rusher]!.insolvenzquote;
  print('  Insolv Perfektionist  : ${iPerf.toStringAsFixed(1)}%  '
      'vs Rusher ${iRush.toStringAsFixed(1)}%  '
      '${iPerf <= iRush ? 'OK' : 'VERLETZT'}');
  final sPassiv = e.proSpieler[Spieler.passiv]!.score;
  final sAktiv = _aktivScore(e.proSpieler);
  print('  Passiv-Score          : ${sPassiv.toStringAsFixed(3)}  '
      'vs Aktiv Ø ${sAktiv.toStringAsFixed(3)}  '
      '${sPassiv < sAktiv ? 'OK' : 'VERLETZT'}');
  print('  Knapp-Insolvenz (gut) : ${e.knappRettbar.toStringAsFixed(1)}%  '
      '(Ziel <<83%)');
  print('  Tech-Debt 60k toedlich: '
      '${e.techDebtToedlich.toStringAsFixed(1)}%  (Ziel <100%)');
  print('  Rang S erreichbar     : ${e.rangSErreichbar ? 'JA' : 'NEIN'}');
  print('  Zielwert-Abweichung   : ${e.zielAbweichung.toStringAsFixed(2)} '
      '(kleiner = besser)');
  print('');
}

double _aktivScore(Map<Spieler, SpielerKennzahlen> m) {
  final aktiv = [
    Spieler.rusher,
    Spieler.perfektionist,
    Spieler.pragmatiker,
    Spieler.gierig,
    Spieler.zufall,
  ];
  return mittel([for (final s in aktiv) m[s]!.score]);
}

void _druckeRangliste(Map<String, Bewertung> b) {
  print('\n=== RANGLISTE (niedrigere Ziel-Abweichung = besser) ===');
  final eintraege = b.entries.toList()
    ..sort((a, c) => a.value.zielAbweichung.compareTo(c.value.zielAbweichung));
  for (final e in eintraege) {
    final v = e.value;
    print('  ${e.key.padRight(58)} '
        'abw ${v.zielAbweichung.toStringAsFixed(2)}  '
        'sieg ${v.gesamt.siegquoteGutesSpiel.toStringAsFixed(0)}%  '
        'ins ${v.gesamt.insolvenzquote.toStringAsFixed(0)}%');
  }
}
