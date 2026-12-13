// ignore_for_file: avoid_print
// MESSUNG: die ganze Kette in EINEM Durchlauf.
//
// Nach drei Einzelmessungen, die je einen Fehler gefunden haben, misst
// diese Datei alles zusammen. Die Fragen:
//
//   1. Deckt der Auftrag den Backlog ab — inklusive der Fundamente, die
//      der Kunde stillschweigend erwartet?
//   2. Welche Auslastung entsteht bei welcher Periode?
//   3. Welche Periode empfiehlt die Regel, und passt sie zur Projektart?
//   4. Was passiert mit dem Geld: Auftragswert, Fixkosten, Gewinn?
//   5. Ist das Projekt ueberhaupt gewinnbar — oder frisst die Zeit den
//      Auftrag auf?
//
// Jede Zahl hier ist gerechnet. Keine ist gesetzt.

import 'package:gitquest/core/kapazitaet.dart';
import 'package:gitquest/core/kunde.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/projektart.dart';

void main() {
  print('==============================================');
  print(' 1. DECKUNG — MIT Voraussetzungen');
  print('==============================================');
  for (final art in Projektart.values) {
    final tage = art.empfohleneTage;
    final a = Kunde.fuer(art, tage);
    final gesamt = BacklogQuelle.gesamtPunkte(art);
    print('');
    print('${art.bezeichnung} (Periode $tage Tage)');
    print('  Backlog gesamt              ${gesamt.toString().padLeft(4)} P');
    print('  nur genannte Items          '
        '${a.auftragsPunkte.toString().padLeft(4)} P');
    print('  + stille Grundlagen         '
        '${a.punkteMitVoraussetzungen.toString().padLeft(4)} P '
        '= ${(a.deckung * 100).toStringAsFixed(0)}% des Backlogs');
    print('  davon verlangt (Muss)       '
        '${a.verlangtePunkte.toString().padLeft(4)} P');
    print('  nicht verlangt              '
        '${a.unverlangtePunkte.toString().padLeft(4)} P');
    print('  stille Grundlagen           ${a.stilleGrundlagen}');
  }

  print('');
  print('==============================================');
  print(' 2. AUSLASTUNG — welche Periode ist richtig?');
  print('==============================================');
  print('');
  print('  ${"Projektart".padRight(18)} ${"Tage".padLeft(5)} '
      '${"Bedarf/Tag".padLeft(11)} ${"Auslastung".padLeft(11)}  Urteil');
  for (final art in Projektart.values) {
    final a = Kunde.fuer(art, art.empfohleneTage);
    for (final tage in [30, 40, 50, 60, 80, 90, 120]) {
      final bedarf = Kapazitaet.bedarfProTag(a, tage);
      final last = Kapazitaet.erreichteAuslastung(a, tage);
      final u = last > 1.05
          ? 'UNMOEGLICH (${(last * 100).toStringAsFixed(0)}%)'
          : last > 0.9
              ? 'eng — Druck'
              : last > 0.6
                  ? 'spuerbar'
                  : 'bequem';
      print('  ${art.bezeichnung.padRight(18)} ${tage.toString().padLeft(5)} '
          '${bedarf.toStringAsFixed(2).padLeft(11)} '
          '${(last * 100).toStringAsFixed(0).padLeft(10)}%  $u');
    }
    print('');
  }

  print('==============================================');
  print(' 3. WAS DIE REGEL EMPFIEHLT');
  print('==============================================');
  print('');
  print('  Spiel leistet ${Kapazitaet.punkteProTag} P/Tag. '
      'Ein 10-Tage-Sprint = ${Kapazitaet.punkteProTag * 10} P.');
  print('');
  for (final art in Projektart.values) {
    final a = Kunde.fuer(art, art.empfohleneTage);
    for (final aus in Auslastung.values) {
      final tage = Kapazitaet.empfohleneTage(a, auslastung: aus);
      final spr = Kapazitaet.sprintKapazitaet(a, tage, auslastung: aus);
      print('  ${art.bezeichnung.padRight(18)} ${aus.name.padRight(11)} '
          '-> ${tage.toString().padLeft(3)} Tage, '
          '${spr.toStringAsFixed(1).padLeft(5)} P/Sprint');
    }
    print('');
  }

  print('==============================================');
  print(' 4. GELD — ist das Projekt gewinnbar?');
  print('==============================================');
  print('');
  final fixSoftware = ProjektartWerte.fixkosten(Projektart.software, 220);
  final fixMaschine = ProjektartWerte.fixkosten(Projektart.maschine, 220);
  print('  Fixkosten/Tag: Software ${fixSoftware.toStringAsFixed(0)} EUR, '
      'Maschine ${fixMaschine.toStringAsFixed(0)} EUR');
  print('');
  print('  ${"Projektart".padRight(18)} ${"Tage".padLeft(5)} '
      '${"Auftragswert".padLeft(13)} ${"Fixkosten".padLeft(11)} '
      '${"Ueberschuss".padLeft(12)}  Urteil');
  for (final art in Projektart.values) {
    final tage = art.empfohleneTage;
    final a = Kunde.fuer(art, tage);
    final wert = Terminverhandlung.auftragsWert(art, a);
    final fixGesamt = (art.istMaschine ? fixMaschine : fixSoftware) * tage;
    final ueberschuss = wert - fixGesamt;
    print('  ${art.bezeichnung.padRight(18)} ${tage.toString().padLeft(5)} '
        '${wert.toStringAsFixed(0).padLeft(12)} EUR '
        '${fixGesamt.toStringAsFixed(0).padLeft(10)} EUR '
        '${ueberschuss.toStringAsFixed(0).padLeft(11)} EUR  '
        '${ueberschuss > 0 ? "traegt sich" : "VERLUST"}');
  }
  print('');
  print('  Startkapital: 10.000 EUR');
  print('  Rechne dazu Huerdenkosten und den Verzug — die Fixkosten laufen');
  print('  auch an Tagen weiter, an denen nichts fertig wird.');
}
