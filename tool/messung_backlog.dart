// ignore_for_file: avoid_print
// MESSUNG: Backlog-Umfang, Rangstufen, Ballast, Fundament-Abhaengigkeiten.
import 'package:gitquest/core/backlog.dart';

void main() {
  print('Backlog Sprint 1 (${Backlog.sprint1.length} Eintraege):');
  for (final a in Backlog.sprint1) {
    final teile = <String>[
      a.groesse.padRight(1),
      '${a.punkte}P',
      a.rang.bezeichnung.padRight(7),
      a.titel.padRight(30),
      if (a.istBug) '[Bug]',
      if (a.istFundament) '[Fundament]',
      if (a.istBallast) '[Ballast]',
      if (a.voraussetzungen.isNotEmpty) '<- ${a.voraussetzungen.join(', ')}',
    ];
    print('  ${teile.where((t) => t.isNotEmpty).join(' ')}');
  }
  const plan = SprintPlan();
  print('');
  print('GESAMT: ${Backlog.gesamtPunkte} P '
      '(Features ${Backlog.punkteVon(istBug: false)} P, '
      'Bugs ${Backlog.punkteVon(istBug: true)} P)');
  print('KAPAZITAET: ${plan.kapazitaet} P bei ${plan.sprintTage} Tagen '
      '(${SprintPlan.kapazitaetProTag} P/Tag)');
  print('Verhaeltnis: '
      '${(Backlog.gesamtPunkte / plan.kapazitaet).toStringAsFixed(2)}x');
  print('');
  print('Punkte je Rang:');
  for (final r in Rang.values) {
    print('  ${r.bezeichnung.padRight(8)} ${Backlog.punkteVonRang(r)} P');
  }
  print('  Ballast  ${Backlog.ballastPunkte} P (Wert = 0)');
  print('');
  print('--- Planungsprobe: nur Muss + Soll bis Kapazitaet ---');
  var p = const SprintPlan();
  for (final a in Backlog.sprint1) {
    if (a.rang.stufe > Rang.soll.stufe) continue;
    if (p.gezogenePunkte + a.punkte > p.kapazitaet) continue;
    p = p.mitZug(a);
  }
  print('  gezogen: ${p.gezogeneIds.join(', ')}');
  print('  ${p.gezogenePunkte}/${p.kapazitaet} P -> ${p.urteil}');
}
