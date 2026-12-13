// ignore_for_file: avoid_print
// MESSUNG: Was kostet eine Planungs-Entscheidung wirklich?
// Vergleicht drei Spielweisen und zeitraegt die Buchungen am Tag 10.
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/planung.dart';

SprintPlan planAus(List<String> ids) {
  var p = const SprintPlan();
  for (final id in ids) {
    p = p.mitZug(Backlog.finde(id)!);
  }
  return p;
}

void pruefe(String name, List<String> ids) {
  final e = EconomyEngine(const Balancing(), 20000);
  final p = planAus(ids);
  final zeile = e.bucheReviewErgebnis(10, p);
  final kosten = e.ledger.fold(0.0, (a, b) => a + -b.amount);
  print('${name.padRight(34)} ${p.gezogenePunkte.toString().padLeft(3)}/'
      '${p.kapazitaet} P  ${p.urteil}');
  print('${' ' * 34} -> $zeile');
  print('${" " * 34} Hauptbuch: ${kosten.toStringAsFixed(0)} EUR '
      '(Kapital ${e.s.capital.toStringAsFixed(0)})');
}

void main() {
  print('Backlog gesamt ${Backlog.gesamtPunkte} P, Kapazitaet 32 P '
      '(${(Backlog.gesamtPunkte / 32).toStringAsFixed(2)}x)');
  print('');
  pruefe('sauber (Muss zuerst)', [
    'architektur',
    'ui-geruest',
    'auth-flow',
    'export-funktion',
    'edge-case-login',
  ]);
  pruefe('ueberzogen (+Ueberstunden)', [
    'architektur',
    'ui-geruest',
    'auth-flow',
    'export-funktion',
    'dashboard',
    'einstellungen',
  ]);
  pruefe('ohne Grundlage (Dashboard)', ['dashboard', 'einstellungen']);
  pruefe('mit Ballast', [
    'architektur',
    'ui-geruest',
    'auth-flow',
    'impressum',
    'logo',
  ]);
  pruefe('alles gezogen (worst case)', [
    for (final a in Backlog.sprint1) a.id,
  ]);
}
