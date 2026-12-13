// Simulation Review 7 — headless Monte-Carlo der ECHTEN Spielschleife.
//
// WARUM DIESES TOOL (START-01 / QA-02):
//   `tool/simulation_10000.dart` prueft nur den vereinfachten KERN
//   (Signalfolge + Entscheidungs-Katalog) — NICHT die echte Partie mit
//   Sprint-Planung, Huerden, Team-Oekonomie, Scrum-Kalender und Review.
//   START-01 verlangt aber genau diese echte Partie: "ein Spieler, der
//   jeden Sprint plant und mittlere Optionen waehlt, erreicht Tag 45 in
//   >= 80 % und gewinnt >= 40 %". Das hier reproduziert den Tagesablauf
//   der Shell (`Spieltag.fuehreAus` + die Verdrahtung aus `spiel_shell.dart`
//   initState / _reviewBuchenWennFaellig / _entscheidungenVorlegen) als
//   reinen Dart — dieselbe Engine, dieselben Module, kein UI.
//
// DETERMINISMUS (SIM-01): jede Partie hat einen festen Seed; alle
// Kataloge (Signale, Huerden, Situationen) sind deterministisch. Kein
// ungeseedetes Random, kein DateTime.now().
//
// Aufruf: dart run tool/simulation_review7.dart

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/investitionen.dart';
import 'package:gitquest/core/kaffeepause.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/situationen.dart';
import 'package:gitquest/core/ueberraschungen.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/demo_signale.dart';

/// Die Spieler-Profile aus QA-02 und BAL-01.
enum Profil {
  /// Plant nicht, entscheidet nichts — der Idle-Spieler.
  passiv,

  /// Plant nur manchmal (jeden zweiten Sprint), wählt die mittlere Option.
  plantManchmal,

  /// Plant jeden Sprint, wählt aber riskante Optionen (kurzfristig Cash / hohe Debt).
  waehltRiskant,

  /// Plant jeden Sprint (Vorschlag), waehlt die mittlere Option.
  planend,

  /// Plant, waehlt nach Prognose, loest Raetsel (geuebt).
  geuebt,
}

/// Ergebnis EINER Partie.
class Ergebnis {
  final int tag;
  final bool insolvent;
  final SpielAusgang ausgang;
  final int entscheidungen;
  final int raetsel;
  final double kapital;
  final double qualitaet;
  final int bugs;
  final int sprintsGeplant;
  final int verzugTage;
  const Ergebnis(
      this.tag,
      this.insolvent,
      this.ausgang,
      this.entscheidungen,
      this.raetsel,
      this.kapital,
      this.qualitaet,
      this.bugs,
      this.sprintsGeplant,
      {this.verzugTage = 0});
}

/// Der stabile Int-Seed aus einer Zeichenkette (wie `_seedAlsInt` der Shell).
int _seedAlsInt(String seed) {
  var h = 0x811c9dc5;
  for (final c in seed.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7fffffff;
  }
  h ^= h >> 16;
  h = (h * 0x85ebca6b) & 0x7fffffff;
  h ^= h >> 13;
  h = (h * 0xc2b2ae35) & 0x7fffffff;
  h ^= h >> 16;
  return h;
}

/// EINE Partie gegen die echte Schleife.
///
/// [profil] bestimmt Planung und Entscheidungen. [teamRollen] ist die
/// Besetzung (leer = Fallback-Fixkostenblock, sonst echte Tageskosten).
/// [seed] treibt Huerden-Auswahl und Situations-Katalog.
Ergebnis partiere({
  required Profil profil,
  required String seed,
  List<Rolle> team = const [],
  double startKapital = 10000,
  double anzahlung = 8000,
  int projektTage = 90,
  int sprintTage = 10,
  bool nutzeMomente = false,
}) {
  final engine = EconomyEngine(
    const Balancing(),
    startKapital,
    projektTage,
    Projektart.software,
  );
  final firma = Firma(
    'Erstes Produkt',
    engine,
    projektart: Projektart.software,
    scrum: ScrumPlan.fuer(projektTage, sprintTage: sprintTage),
  );
  // MEC-05: Die Besetzung haengt die Tageskosten an die Rollen (leer =
  // Fallback-Block, wie ohne explizite Teamwahl in der Shell).
  engine.teamRollenFuerKi = team;
  // TW-BRUECKE: die Kapazitaet folgt der gewaehlten Besetzung (nur wenn
  // wirklich gewaehlt; sonst Standardwert 3.2 P/Tag).
  final kapazitaetOverride =
      team.isEmpty ? null : _kapazitaet(team, projektTage);
  final zyklus = PlanungsZyklus.starten(
    firma.scrum,
    sprintTage: sprintTage,
    art: Projektart.software,
    kapazitaetProTagOverride: kapazitaetOverride,
  );

  final prog = Progression.fuerQuartal(projektTage);
  var tag = 0;
  var entscheidungen = 0;
  var raetsel = 0;
  var sprintsGeplant = 0;
  final seedInt = _seedAlsInt(seed);

  while (tag < firma.projektTage && !engine.s.insolvent) {
    tag++;

    // Vertragsanzahlung am ersten Tag (analog zur Shell)
    if (tag == 1 && anzahlung > 0) {
      engine.abnahme(
        1,
        'Vertragsanzahlung',
        anzahlung,
        formel: 'Anzahlung bei Projektstart',
      );
    }

    // (1) Signale des Tages — dieselbe Quelle wie die Shell.
    for (final sig in demoTag(tag, projektTage: firma.projektTage)) {
      final ev = toEvent(sig);
      if (ev != null) engine.apply(ev);
    }

    // (2) Huerden des Tages (+ Verzug-Sync + Kalender-Sync, wie die Shell).
    for (final h in HuerdenGenerator.fuer(
      tag,
      projektTage: firma.projektTage,
      geplanteTage: firma.geplanteTage,
      seed: seed,
    )) {
      engine.wendeHuerdeAn(h);
      engine.verlaengereRelease(h);
    }
    firma.synchronisiereVerzug();
    zyklus.uebernimmKalender(firma.scrum);

    // (3) Tagesabschluss.
    engine.closeDay(tag);
    engine.huerdenTagAbschluss();

    // (4) Review am Sprint-Ende (genau einmal je Sprint).
    _reviewBuchen(tag, firma, zyklus);

    firma.synchronisiereVerzug();
    zyklus.uebernimmKalender(firma.scrum);

    // (5) Planning am Sprint-Starttag.
    final startSprint = zyklus.sprintMitStarttag(tag);
    if (startSprint != null && !zyklus.fertig(startSprint.nummer)) {
      if (profil == Profil.passiv) {
        zyklus.markiereUebersprungen(startSprint.nummer);
      } else if (profil == Profil.plantManchmal &&
          (startSprint.nummer == 4 || startSprint.nummer == 7)) {
        // "plant manchmal": lässt einzelne Sprints ohne Planung laufen; die
        // Folgen bucht die Engine beim Sprint-Review (bucheReviewErgebnis).
        zyklus.markiereUebersprungen(startSprint.nummer);
      } else {
        final vorschlag = zyklus.entwurf(startSprint.nummer).vorschlag();
        zyklus.setzeEntwurf(startSprint.nummer, vorschlag);
        engine.buchePlanningAufwand(
          tag,
          startSprint.nummer,
          vorschlag.gezogenePunkte,
        );
        zyklus.markiereFertig(startSprint.nummer);
        sprintsGeplant++;
      }
    }

    // (6) Situations-Entscheidungen am Sprint-Starttag.
    if (startSprint != null && profil != Profil.passiv) {
      final situationen = SituationsKatalog.fuerSprint(
        sprint: startSprint.nummer,
        seed: seedInt,
        proSprint: 2,
      );
      for (final s in situationen) {
        final e = Entscheidung(
          id: s.id,
          tag: tag,
          art: EntscheidungsArt.merge,
          titel: s.titel,
          kontext: s.szene,
          optionen: [
            for (final o in s.optionen)
              EntscheidungsOption(
                id: o.id,
                titel: o.titel,
                handel: o.handel,
                wirkung: o.wirkung,
                buchungCause: o.buchungCause,
                formel: o.formel,
              ),
          ],
        );
        final wahl = _waehle(profil, s, e, engine);
        if (wahl != null && engine.entscheide(e, wahl)) {
          entscheidungen++;
        }
      }
    }
    firma.synchronisiereVerzug();
    zyklus.uebernimmKalender(firma.scrum);

    // (7) Raetsel: der geuebte Spieler loest sie (bonus ueber beantworteRaetsel).
    if (profil == Profil.geuebt && tag % 3 == 0) {
      final offeneBugs = firma.ereignisse
          .where((e) => e.type == EventType.bugAged)
          .map((e) => e.title)
          .toList();
      final bugTitel = offeneBugs.isNotEmpty ? offeneBugs.last : 'Review-$tag';
      final bonus = engine.tagesPersonalkosten / 4;
      if (engine.beantworteRaetsel(
        raetselId: 'review7-$tag',
        gewaehlt: 0,
        richtig: 0,
        bonus: bonus,
        tag: tag,
        titel: bugTitel,
      )) {
        raetsel++;
      }
    }

    // (8) BAL-10: Momente (Kaffeepause, Pflanze/Überraschung, Weiterbildung).
    if (nutzeMomente) {
      final moment = KaffeepauseKatalog.waehleFuerTag(tag: tag, seed: seed);
      firma.bucheKaffeepause(tag, moment.moralBonus);
      final ueb = UeberraschungsKatalog.fuerTag(tag, seed);
      firma.bucheUeberraschung(tag, ueb.stimmungsBonus);
      if (startSprint != null && engine.s.capital > 14000) {
        engine.investiere(
          InvestitionsKatalog.weiterbildung(tag),
          investieren: true,
        );
      }
    }
  }

  return Ergebnis(
    tag,
    engine.s.insolvent,
    prog.ausgang(engine.s, tag),
    entscheidungen,
    raetsel,
    engine.s.capital,
    engine.s.quality,
    engine.s.openBugs,
    sprintsGeplant,
    verzugTage: firma.verzugTage,
  );
}

/// Team-Kapazitaet aus der Besetzung (leer => null => Standard 3.2).
double _kapazitaet(List<Rolle> team, int projektTage) {
  if (team.isEmpty) return 0;
  var summe = 0.0;
  for (var t = 0; t < projektTage; t++) {
    for (final r in team) {
      // Vereinfachte Einarbeitung: die ersten 8 Tage nur 40 %.
      summe += r.punkteProTag * (t < 8 ? 0.4 : 1.0);
    }
  }
  return summe / projektTage;
}

/// Die Options-Wahl je Profil — rein nach beobachtbarem Spielzustand (BAL-09).
String? _waehle(
  Profil profil,
  Situation s,
  Entscheidung e,
  EconomyEngine engine,
) {
  switch (profil) {
    case Profil.passiv:
      return null;
    case Profil.plantManchmal:
    case Profil.planend:
      return e.optionen
          .firstWhere((o) => o.id.endsWith('-mitte'),
              orElse: () => e.optionen.first)
          .id;
    case Profil.waehltRiskant:
      if (engine.s.quality < 62 && engine.s.capital > 15000) {
        return e.optionen
            .firstWhere((o) => o.id.endsWith('-gruendlich'),
                orElse: () => e.optionen.first)
            .id;
      }
      if (engine.s.quality < 66 || engine.s.techDebt > 2300) {
        return e.optionen
            .firstWhere((o) => o.id.endsWith('-mitte'),
                orElse: () => e.optionen.first)
            .id;
      }
      return e.optionen
          .firstWhere((o) => o.id.endsWith('-schnell'),
              orElse: () => e.optionen.first)
          .id;
    case Profil.geuebt:
      if ((engine.s.techDebt > 400 || engine.s.quality < 84) &&
          engine.s.capital > 8000) {
        return e.optionen
            .firstWhere((o) => o.id.endsWith('-gruendlich'),
                orElse: () => e.optionen.first)
            .id;
      }
      return e.optionen
          .firstWhere((o) => o.id.endsWith('-mitte'),
              orElse: () => e.optionen.first)
          .id;
  }
}

/// Die Review-Buchung eines Sprints — 1:1 die Schritte aus
/// `_reviewBuchenWennFaellig` der Shell (ohne UI/Feedback).
void _reviewBuchen(int tag, Firma firma, PlanungsZyklus zyklus) {
  final s = zyklus.sprintMitReviewtag(tag);
  if (s == null) return;
  if (zyklus.reviewGebucht(s.nummer)) return;
  final plan = zyklus.entwurf(s.nummer);

  firma.engine.bucheReviewErgebnis(tag, plan);
  firma.engine.bucheSchaetzfehler(
    tag,
    plan,
    xs: [for (final p in zyklus.beleg) p.x],
    ys: [for (final p in zyklus.beleg) p.y],
  );

  final sprintBugs = [
    for (final e in firma.ereignisse)
      if (e.type == EventType.bugAged &&
          e.day >= s.startTag &&
          e.day <= s.endTag)
        e.title,
  ];
  final gate = firma.engine.beurteileSprint(plan, sprintBugs: sprintBugs);
  zyklus.setzeUrteil(s.nummer, gate);

  firma.engine.bucheSprintAbnahme(tag, s.nummer, gate.fertigePunkte);

  final imSprintGemeldet = [
    for (final e in firma.ereignisse)
      if (e.type == EventType.bugAged &&
          e.day >= s.startTag &&
          e.day <= s.endTag)
        e,
  ];
  firma.engine.reviewSchliesstSprintBugs(tag, imSprintGemeldet);
  firma.engine.eskaliereAlteBugs(tag, firma.sprintLaenge);

  zyklus.verbucheReviewErgebnis(s.nummer, gate);
  for (final sp in firma.scrum.sprints) {
    if (sp.nummer != s.nummer) zyklus.aktualisiereBacklog(sp.nummer);
  }
  zyklus.markiereReviewGebucht(s.nummer);
  zyklus.uebernimmErfahrung(s.nummer, plan.gezogen);
}

void main(List<String> args) {
  final n = args.isNotEmpty ? int.tryParse(args.first) ?? 1000 : 1000;
  const startKapital = 10000.0;
  const projektTage = 90;
  // Die Besetzung des empfohlenen Einstiegs: das uebliche Startteam der
  // Projektart Software (Senior + Entwickler + Junior = 1.264 EUR/Tag,
  // der Tagessatz aus dem Review-Beleg).
  final team = RollenKatalog.startteam(Projektart.software);

  void bericht(Profil profil, String name, List<Rolle> teamRollen) {
    final ergebnisse = <Ergebnis>[];
    for (var i = 0; i < n; i++) {
      ergebnisse.add(partiere(
        profil: profil,
        seed: 'lauf-$i-$name',
        team: teamRollen,
        startKapital: startKapital,
        projektTage: projektTage,
      ));
    }
    final tag45 = ergebnisse.where((e) => e.tag >= 45).length;
    final sieg = ergebnisse.where((e) => e.ausgang == SpielAusgang.sieg).length;
    final insolvent = ergebnisse.where((e) => e.insolvent).length;
    final insTage =
        ergebnisse.where((e) => e.insolvent).map((e) => e.tag).toList()..sort();
    final medianIns = insTage.isEmpty
        ? '—'
        : insTage[(insTage.length / 2).floor()].toString();
    final entsch =
        ergebnisse.map((e) => e.entscheidungen).reduce((a, b) => a + b) / n;
    final kap = ergebnisse.map((e) => e.kapital).reduce((a, b) => a + b) / n;
    final qual = ergebnisse.map((e) => e.qualitaet).reduce((a, b) => a + b) / n;
    final gewinner =
        ergebnisse.where((e) => e.ausgang == SpielAusgang.sieg).toList();
    final kapitaeleGewinner = gewinner.map((e) => e.kapital).toList()..sort();
    final medianKapitalGewinner = kapitaeleGewinner.isEmpty
        ? 0.0
        : kapitaeleGewinner[(kapitaeleGewinner.length / 2).floor()];
    final verzug =
        ergebnisse.map((e) => e.verzugTage).reduce((a, b) => a + b) / n;
    final verzugGewinner = gewinner.map((e) => e.verzugTage).toList()..sort();
    final medianVerzugGewinner = verzugGewinner.isEmpty
        ? 0
        : verzugGewinner[(verzugGewinner.length / 2).floor()];
    print('=== $name ($n Läufe) ===');
    print('  Tag 45 erreicht: ${(tag45 / n * 100).toStringAsFixed(1)} %');
    print('  Siegquote:       ${(sieg / n * 100).toStringAsFixed(1)} %');
    print('  Insolvenz:       ${(insolvent / n * 100).toStringAsFixed(1)} % '
        '(medianer Tag $medianIns)');
    print('  Entscheidungen/Tag: ${entsch.toStringAsFixed(2)}');
    print(
        '  Ø Kapital: ${kap.toStringAsFixed(0)} EUR (Median Gewinner: ${medianKapitalGewinner.toStringAsFixed(0)} EUR)');
    print(
        '  Ø Qualität: ${qual.toStringAsFixed(1)}, Ø Bugs: ${(ergebnisse.map((e) => e.bugs).reduce((a, b) => a + b) / n).toStringAsFixed(1)}, Ø Verzug: ${verzug.toStringAsFixed(1)} Tage (Median Gewinner: $medianVerzugGewinner Tage)');
  }

  print('Review 7 — echte Schleife, Erstes Produkt (Software, 90 Tage, '
      '${startKapital.toStringAsFixed(0)} EUR, Startteam 1.264 EUR/Tag)');
  print('');
  bericht(Profil.passiv, 'passiv (plant nicht)', team);
  print('');
  bericht(Profil.plantManchmal, 'plant manchmal (jeder 2. Sprint)', team);
  print('');
  bericht(Profil.waehltRiskant, 'wählt riskant (Cash-fokussiert)', team);
  print('');
  bericht(Profil.planend, 'planend (Vorschlag + mittlere Option)', team);
  print('');
  bericht(Profil.geuebt, 'geübt (Prognose + Rätsel)', team);
}
