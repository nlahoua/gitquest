// ignore_for_file: avoid_print
// MESSUNG: Sind die Kunden-Termine haltbar?
//
// Der Kunde nennt drei Termine. Der Spieler muss entscheiden, ob er sie
// zusagt. Damit diese Entscheidung eine echte ist, muss gelten:
//   * die Termine sind ERREICHBAR (sonst ist der Auftrag unannehmbar)
//   * die Termine sind NICHT BEQUEM (sonst gibt es keinen Druck)
//
// Gerechnet wird in Punkten. Die Kapazitaet liegt bei 32 P je 10-Tage-
// Sprint; der Kunde denkt in Sprints, also ist die Frage: reicht die
// Kapazitaet bis zu jedem Termin, um dessen zugesagte Items zu liefern?

import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/kunde.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/projektart.dart';

String punkte(Projektart art, List<String> ids) {
  var s = 0;
  for (final id in ids) {
    final a = BacklogQuelle.finde(art, id);
    if (a != null) s += a.punkte;
  }
  return '$s P';
}

void main() {
  for (final art in Projektart.values) {
    final tage = art.empfohleneTage;
    const sprint = 10;
    final kapProSprint = const SprintPlan().kapazitaet;
    final auftrag = Kunde.fuer(art, tage, sprintTage: sprint);

    print('');
    print(
        '=== ${art.bezeichnung} ($tage Tage, ${auftrag.forderungen.length} Forderungen) ===');
    print('  Auftragspunkte gesamt (Muss+Soll): ${auftrag.auftragsPunkte} P');
    print('  Backlog gesamt:                    '
        '${BacklogQuelle.gesamtPunkte(art)} P');

    print('');
    print(
        '  Termin      Tag  Sprints  Kapazitaet  zugesagt   Auslastung  Urteil');
    for (var i = 0; i < auftrag.meilensteine.length; i++) {
      final m = auftrag.meilensteine[i];
      final bis = m.tag ~/ sprint;
      final kap = bis * kapProSprint;
      final zugesagt = m.punkte(art);
      final last = kap == 0 ? 0.0 : zugesagt / kap;
      final urteil = last > 1.0
          ? 'UNMOEGLICH'
          : last > 0.85
              ? 'knapp — Druck'
              : last > 0.5
                  ? 'machbar'
                  : 'bequem';
      print('  ${m.titel.padRight(28)} '
          '${m.tag.toString().padLeft(3)}  '
          '${bis.toString().padLeft(3)}  '
          '${kap.toString().padLeft(6)} P  '
          '${zugesagt.toString().padLeft(7)} P  '
          '${(last * 100).toStringAsFixed(0).padLeft(8)}%  $urteil');
    }

    // Kumulativ: bis zum Endtermin muss der GANZE Auftrag stehen.
    final letzter = auftrag.meilensteine.last;
    final kapGesamt = (letzter.tag ~/ sprint) * kapProSprint;
    print('');
    print('  Bis Release (Tag ${letzter.tag}): Kapazitaet $kapGesamt P, '
        'Auftrag ${auftrag.auftragsPunkte} P '
        '= ${(auftrag.auftragsPunkte / kapGesamt * 100).toStringAsFixed(0)}%');
  }

  print('');
  print('=== Was der Auftrag wert ist ===');
  for (final art in Projektart.values) {
    final a = Kunde.fuer(art, art.empfohleneTage);
    final wert = Terminverhandlung.auftragsWert(art, a);
    print('  ${art.bezeichnung.padRight(22)} '
        '${a.auftragsPunkte.toString().padLeft(3)} P -> '
        '${wert.toStringAsFixed(0).padLeft(8)} EUR');
  }

  print('');
  print('=== Preis des Verhandelns (Endtermin bleibt!) ===');
  for (final art in Projektart.values) {
    final a0 = Kunde.fuer(art, art.empfohleneTage);
    for (final tage in [5, 10, 20]) {
      final a1 = Terminverhandlung.verschiebe(a0, 0, tage);
      final r = Terminverhandlung.gesamtRabatt(a1);
      final wert0 = Terminverhandlung.auftragsWert(art, a0);
      final wert1 = Terminverhandlung.auftragsWert(art, a1);
      print(
          '  ${art.bezeichnung.padRight(20)} +${tage.toString().padLeft(2)} Tage '
          '-> Rabatt ${(r * 100).toStringAsFixed(1).padLeft(4)}%  '
          '${wert0.toStringAsFixed(0)} -> ${wert1.toStringAsFixed(0)} EUR '
          '(minus ${(wert0 - wert1).toStringAsFixed(0)})');
    }
  }
}
