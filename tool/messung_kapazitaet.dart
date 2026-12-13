// ignore_for_file: avoid_print
// MESSUNG: die Kapazitaets-Regel durchgerechnet.
//
// Fragen, die diese Messung beantwortet:
//   1. Welche Auslastung entsteht bei den heutigen Forderungen?
//   2. Welche Periode EMPFIEHLT die Regel je Projektart?
//   3. Wie viele Punkte muss ein Sprint leisten, damit es knapp aufgeht?
//   4. Deckt der Auftrag den Backlog ab — oder bleibt die Haelfte liegen?
//
// Die Ausgabe ist die Entscheidungsgrundlage: keine Zahl hier ist
// gesetzt, jede folgt aus Auftrag und Zeit.

import 'package:gitquest/core/kapazitaet.dart';
import 'package:gitquest/core/kunde.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/projektart.dart';

void main() {
  print('=== 1. AUFTRAG GEGEN BACKLOG (Deckung) ===');
  print('');
  for (final art in Projektart.values) {
    final tage = art.empfohleneTage;
    final a = Kunde.fuer(art, tage);
    final gesamt = BacklogQuelle.gesamtPunkte(art);
    print('${art.bezeichnung} (Periode $tage Tage)');
    print('  Backlog gesamt        ${gesamt.toString().padLeft(4)} P');
    print('  Auftrag (Muss+Soll)   ${a.auftragsPunkte.toString().padLeft(4)} P '
        '= ${(Kapazitaet.abdeckung(a, art) * 100).toStringAsFixed(0)}% des Backlogs');
    print(
        '  davon Muss (verlangt) ${a.verlangtePunkte.toString().padLeft(4)} P');
    print(
        '  nicht verlangt        ${a.unverlangtePunkte.toString().padLeft(4)} P');
    print('');
  }

  print('=== 2. AUSLASTUNG BEI DEN HEUTIGEN FORDERUNGEN ===');
  print('');
  print('  ${"Projektart".padRight(20)} ${"Tage".padLeft(5)} '
      '${"Bedarf/Tag".padLeft(11)} ${"Auslastung".padLeft(11)}  Urteil');
  for (final art in Projektart.values) {
    for (final tage in [60, 90, 120, 150]) {
      final a = Kunde.fuer(art, tage);
      final bedarf = Kapazitaet.bedarfProTag(a, tage);
      final last = Kapazitaet.erreichteAuslastung(a, tage);
      print('  ${art.bezeichnung.padRight(20)} ${tage.toString().padLeft(5)} '
          '${bedarf.toStringAsFixed(2).padLeft(11)} '
          '${(last * 100).toStringAsFixed(0).padLeft(10)}%  '
          '${last > 1.05 ? "UNMOEGLICH" : last > 0.9 ? "eng — Druck" : last > 0.6 ? "spuerbar" : "bequem"}');
    }
    print('');
  }

  print('=== 3. WAS DIE REGEL EMPFIEHLT ===');
  print('');
  for (final art in Projektart.values) {
    final a = Kunde.fuer(art, art.empfohleneTage);
    for (final aus in Auslastung.values) {
      final tage = Kapazitaet.empfohleneTage(a, auslastung: aus);
      final spr = Kapazitaet.sprintKapazitaet(a, tage, auslastung: aus);
      print('  ${art.bezeichnung.padRight(20)} ${aus.name.padRight(11)} '
          '-> ${tage.toString().padLeft(3)} Tage, '
          '${spr.toStringAsFixed(1).padLeft(5)} P/Sprint');
    }
    print('');
  }

  print('=== 4. DIE KRITISCHE FRAGE: SPRINT-PUNKTE GEGEN TAGESSOLL ===');
  print('');
  print('  Das Spiel leistet ${Kapazitaet.punkteProTag} P/Tag = '
      '${Kapazitaet.punkteProTag * 10} P je 10-Tage-Sprint.');
  print('');
  print('  Wenn das Tagessoll KLEINER ist als der Bedarf, geht es nicht auf:');
  print('');
  for (final art in Projektart.values) {
    final a = Kunde.fuer(art, art.empfohleneTage);
    for (final aus in Auslastung.values) {
      final sollTag =
          Kapazitaet.sollProTag(a, art.empfohleneTage, auslastung: aus);
      final ok = sollTag >= Kapazitaet.punkteProTag;
      print('  ${art.bezeichnung.padRight(20)} ${aus.name.padRight(11)} '
          'Soll ${sollTag.toStringAsFixed(2).padLeft(5)} P/Tag  '
          '${ok ? "OK" : "zu wenig — Projekt unhaltbar"}');
    }
    print('');
  }
}
