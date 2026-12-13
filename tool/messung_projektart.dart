// ignore_for_file: avoid_print
// MESSUNG: Software gegen Maschinenbau — Aufwand und Ertrag.
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/projektart.dart';

void zeile(String label, Object a, Object b) => print(
    '  ${label.padRight(26)} ${a.toString().padLeft(12)} ${b.toString().padLeft(14)}');

void main() {
  const s = SprintPlan(art: Projektart.software);
  const m = SprintPlan(art: Projektart.maschine);
  print(
      '${" ".padRight(28)} ${"Software".padLeft(12)} ${"Maschine".padLeft(14)}');
  print('-' * 56);
  zeile('Positionen im Backlog', Backlog.sprint1.length,
      MaschinenBacklog.alle.length);
  zeile('Punkte gesamt', Backlog.gesamtPunkte, MaschinenBacklog.gesamtPunkte);
  zeile('davon Fundamente', Backlog.punkteVonRang(Rang.muss) - 10,
      MaschinenBacklog.fundamentPunkte);
  zeile(
      'Ueberdeckung',
      '${(Backlog.gesamtPunkte / s.kapazitaet).toStringAsFixed(2)}x',
      '${(MaschinenBacklog.gesamtPunkte / m.kapazitaet).toStringAsFixed(2)}x');
  zeile('Sprint-Kapazitaet', '${s.kapazitaet} P', '${m.kapazitaet} P');
  zeile('Ertragsfaktor', 'x${Projektart.software.ertragsFaktor}',
      'x${Projektart.maschine.ertragsFaktor}');
  zeile('Huerden-Faktor', 'x${Projektart.software.huerdenFaktor}',
      'x${Projektart.maschine.huerdenFaktor}');
  zeile('Fixkosten-Faktor', 'x${Projektart.software.fixkostenFaktor}',
      'x${Projektart.maschine.fixkostenFaktor}');
  zeile('Zeremonien-Faktor', 'x${Projektart.software.zeremonienFaktor}',
      'x${Projektart.maschine.zeremonienFaktor}');
  zeile('empfohlene Tage', Projektart.software.empfohleneTage,
      Projektart.maschine.empfohleneTage);

  print('');
  print('--- Beispiel-Ertrag je verkaufter Einheit (Grundwert 1000 EUR) ---');
  for (final art in Projektart.values) {
    print('  ${art.bezeichnung.padRight(22)} '
        '${ProjektartWerte.ertrag(art, 1000).toStringAsFixed(0)} EUR');
  }
  print('');
  print('--- Beispiel-Huerdenkosten (Grundwert 1000 EUR) ---');
  for (final art in Projektart.values) {
    print('  ${art.bezeichnung.padRight(22)} '
        '${ProjektartWerte.huerdenKosten(art, 1000).toStringAsFixed(0)} EUR');
  }
}
