import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/situationen.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/demo_signale.dart';

void main() {
  final engine =
      EconomyEngine(const Balancing(), 10000.0, 90, Projektart.software);
  final firma = Firma('Erstes Produkt', engine,
      projektart: Projektart.software,
      scrum: ScrumPlan.fuer(90, sprintTage: 10));
  final team = RollenKatalog.startteam(Projektart.software);
  engine.teamRollenFuerKi = team;
  final zyklus = PlanungsZyklus.starten(firma.scrum,
      sprintTage: 10, art: Projektart.software);

  print('Team-Tagessatz: '
      '${team.fold(0.0, (s, r) => s + 8 * r.stundensatz).toStringAsFixed(0)} EUR/Tag');
  var tag = 0;
  while (tag < firma.projektTage && !engine.s.insolvent) {
    tag++;
    for (final sig in demoTag(tag, projektTage: firma.projektTage)) {
      final ev = toEvent(sig);
      if (ev != null) engine.apply(ev);
    }
    for (final h in HuerdenGenerator.fuer(tag,
        projektTage: firma.projektTage,
        geplanteTage: firma.geplanteTage,
        seed: 'lauf-0-planend')) {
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
      final v = zyklus.entwurf(st.nummer).vorschlag();
      zyklus.setzeEntwurf(st.nummer, v);
      engine.buchePlanningAufwand(tag, st.nummer, v.gezogenePunkte);
      zyklus.markiereFertig(st.nummer);
      for (final si in SituationsKatalog.fuerSprint(
          sprint: st.nummer, seed: 0, proSprint: 2)) {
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
    if (engine.s.insolvent) {
      print('INSOLVENT an Tag $tag');
      break;
    }
  }
  print('Endtag: $tag, Kasse: ${engine.s.capital.toStringAsFixed(0)}');
  final byArt = <LedgerArt, double>{};
  for (final b in engine.ledger) {
    byArt[b.art] = (byArt[b.art] ?? 0) + b.amount;
  }
  print('--- Hauptbuch nach Art ---');
  final rows = byArt.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  for (final e in rows) {
    print('  ${e.key.name}: ${e.value.toStringAsFixed(0)}');
  }
}
