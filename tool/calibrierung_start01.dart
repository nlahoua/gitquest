// Kalibrierung START-01 — sweep der vier Hebel gegen die ECHTE Schleife.
//
// Findet, welche Kombination aus (Team, Anzahlung, Schonfrist, frühe Abnahme)
// das Ziel erreicht: der PLANENDE Spieler (plant jeden Sprint, mittlere
// Optionen) erreicht Tag 45 in >= 80 % und gewinnt >= 40 %.
//
// Aufruf: dart run tool/calibrierung_start01.dart

import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/situationen.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/demo_signale.dart';

/// Eine Partie mit Hebel-Knöpfen. [profil] 0=passiv, 1=planend, 2=geübt.
class Lauf {
  final int tag;
  final bool insolvent;
  final SpielAusgang ausgang;
  const Lauf(this.tag, this.insolvent, this.ausgang);
}

Lauf partiere({
  required int profil,
  required String seed,
  required List<Rolle> team,
  required double startKapital,
  required double anzahlung,
  required bool schoneSprint1,
  required int projektTage,
}) {
  final engine = EconomyEngine(
    const Balancing(),
    startKapital,
    projektTage,
    Projektart.software,
  );
  final firma = Firma('Erstes Produkt', engine,
      projektart: Projektart.software,
      scrum: ScrumPlan.fuer(projektTage, sprintTage: 10));
  engine.teamRollenFuerKi = team;
  final kapazitaet = team.isEmpty ? null : _kap(team, projektTage);
  final zyklus = PlanungsZyklus.starten(firma.scrum,
      sprintTage: 10,
      art: Projektart.software,
      kapazitaetProTagOverride: kapazitaet);

  // Anzahlung bei Vertragsstart — Geld am Tag 1 (vor dem ersten Tag).
  if (anzahlung > 0) {
    engine.abnahme(0, 'Anzahlung', anzahlung,
        formel: 'Anzahlung bei Vertragsstart');
  }

  final prog = Progression.fuerQuartal(projektTage);
  var tag = 0;
  final seedInt = _seedInt(seed);

  while (tag < firma.projektTage && !engine.s.insolvent) {
    tag++;
    for (final sig in demoTag(tag, projektTage: firma.projektTage)) {
      final ev = toEvent(sig);
      if (ev != null) engine.apply(ev);
    }
    // Schonfrist Sprint 1: keine Huerden in den ersten 10 Tagen.
    final huerden = schoneSprint1 && tag <= 10
        ? const <Huerde>[]
        : HuerdenGenerator.fuer(tag,
            projektTage: firma.projektTage,
            geplanteTage: firma.geplanteTage,
            seed: seed);
    for (final h in huerden) {
      engine.wendeHuerdeAn(h);
      engine.verlaengereRelease(h);
    }
    firma.synchronisiereVerzug();
    zyklus.uebernimmKalender(firma.scrum);
    engine.closeDay(tag);
    engine.huerdenTagAbschluss();
    final s = zyklus.sprintMitReviewtag(tag);
    if (s != null && !zyklus.reviewGebucht(s.nummer)) {
      final plan = zyklus.entwurf(s.nummer);
      engine.bucheReviewErgebnis(tag, plan);
      engine.bucheSchaetzfehler(tag, plan,
          xs: [for (final p in zyklus.beleg) p.x],
          ys: [for (final p in zyklus.beleg) p.y]);
      zyklus.markiereReviewGebucht(s.nummer);
      zyklus.uebernimmErfahrung(s.nummer, plan.gezogen);
    }
    final st = zyklus.sprintMitStarttag(tag);
    if (st != null && !zyklus.fertig(st.nummer)) {
      if (profil == 0) {
        zyklus.markiereUebersprungen(st.nummer);
      } else {
        final v = zyklus.entwurf(st.nummer).vorschlag();
        zyklus.setzeEntwurf(st.nummer, v);
        engine.buchePlanningAufwand(tag, st.nummer, v.gezogenePunkte);
        zyklus.markiereFertig(st.nummer);
      }
    }
    if (st != null && profil != 0) {
      for (final si in SituationsKatalog.fuerSprint(
          sprint: st.nummer, seed: seedInt, proSprint: 2)) {
        final e = Entscheidung(
            id: si.id,
            tag: tag,
            art: EntscheidungsArt.merge,
            titel: si.titel,
            kontext: si.szene,
            optionen: [
              for (final o in si.optionen)
                EntscheidungsOption(
                    id: o.id,
                    titel: o.titel,
                    handel: o.handel,
                    wirkung: o.wirkung,
                    buchungCause: o.buchungCause,
                    formel: o.formel)
            ]);
        final w = e.optionen
            .firstWhere((o) => o.id.endsWith('-mitte'),
                orElse: () => e.optionen.first)
            .id;
        engine.entscheide(e, w);
      }
    }
  }
  return Lauf(tag, engine.s.insolvent, prog.ausgang(engine.s, tag));
}

double _kap(List<Rolle> team, int tage) {
  var summe = 0.0;
  for (var t = 0; t < tage; t++) {
    for (final r in team) {
      summe += r.punkteProTag * (t < 8 ? 0.4 : 1.0);
    }
  }
  return summe / tage;
}

int _seedInt(String s) {
  var h = 0;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h;
}

void main() {
  const n = 400;
  const projektTage = 90;
  final stabil = Teamkatalog.fuer(Teamstrategie.stabil, Projektart.software,
          projektTage: projektTage)
      .mitglieder
      .map((m) => m.rolle)
      .toList();
  final startteam = RollenKatalog.startteam(Projektart.software);

  void probe(String name, List<Rolle> team, double startKapital,
      double anzahlung, bool schone) {
    var tag45 = 0, sieg = 0, ins = 0;
    final insTage = <int>[];
    for (var i = 0; i < n; i++) {
      final l = partiere(
        profil: 1, // planend
        seed: 'lauf-$i',
        team: team,
        startKapital: startKapital,
        anzahlung: anzahlung,
        schoneSprint1: schone,
        projektTage: projektTage,
      );
      if (l.tag >= 45) tag45++;
      if (l.ausgang == SpielAusgang.sieg) sieg++;
      if (l.insolvent) {
        ins++;
        insTage.add(l.tag);
      }
    }
    insTage.sort();
    final med = insTage.isEmpty ? '—' : insTage[insTage.length ~/ 2].toString();
    print('$name: Tag45=${(tag45 / n * 100).toStringAsFixed(0)}% '
        'Sieg=${(sieg / n * 100).toStringAsFixed(0)}% '
        'Ins=${(ins / n * 100).toStringAsFixed(0)}% (med $med)');
  }

  print('Planend, $n Läufe je Kombination, 90 Tage');
  print('--- Baseline ---');
  probe('Startteam(3) 10k, kein Hebel', startteam, 10000, 0, false);
  probe('Stabil(2) 10k, kein Hebel', stabil, 10000, 0, false);
  print('--- Einzelhebel ---');
  probe('Startteam(3) 10k + Anzahlung 6k', startteam, 10000, 6000, false);
  probe('Startteam(3) 10k + Schonfrist', startteam, 10000, 0, true);
  probe('Stabil(2) 10k + Anzahlung 6k', stabil, 10000, 6000, false);
  probe('Stabil(2) 10k + Schonfrist', stabil, 10000, 0, true);
  print('--- Kombinationen ---');
  probe('Stabil(2) + Anzahlung 6k + Schonfrist', stabil, 10000, 6000, true);
  probe('Stabil(2) + Anzahlung 8k + Schonfrist', stabil, 10000, 8000, true);
  probe('Startteam(3) + Anzahlung 10k + Schonfrist', startteam, 10000, 10000,
      true);
  probe('Stabil(2) + Anzahlung 12k + Schonfrist', stabil, 10000, 12000, true);
}
