// ignore_for_file: avoid_print
// MESSUNG: die drei Teamstrategien durchgerechnet.
//
// Die Frage, die diese Messung beantwortet:
//   Ist das billige, fluktuierende Team wirklich billiger?
//
// Gemessen wird nicht der Stundensatz, sondern was am Ende zaehlt:
//   * Gesamtleistung ueber die Projektzeit (mit Einarbeitung und Wechsel)
//   * Personalkosten (bezahlt wird Anwesenheit, nicht Leistung)
//   * Kosten je wirklich geleistetem Punkt
//   * Verlust durch Einarbeitung
//
// Erwartung (damit sie pruefbar ist): Das billige Team hat den
// NIEDRIGSTEN Stundensatz und die HOECHSTEN Kosten je Punkt.

import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/vertrag.dart';

void eichung(String name, double wert, String einheit) {
  print(
      '  ${name.padRight(34)} ${wert.toStringAsFixed(2).padLeft(10)} $einheit');
}

void main() {
  for (final art in Projektart.values) {
    final tage = art.empfohleneTage;
    print('==================================================');
    print(' ${art.bezeichnung}  —  Projektzeit $tage Tage');
    print('==================================================');
    print('');

    final zeilen = <List<String>>[];
    for (final st in Teamstrategie.values) {
      final team = Teamkatalog.fuer(st, art, projektTage: tage);
      zeilen.add([
        st.bezeichnung,
        '${RollenKatalog.durchschnittsSatz(team.alleRollen).toStringAsFixed(0)} EUR/h',
        '${team.koepfeAm(0)}',
        team.gesamtPunkte.toStringAsFixed(0),
        '${(team.verlustAnteil * 100).toStringAsFixed(0)}%',
        '${team.personalkosten.toStringAsFixed(0)} EUR',
        '${team.euroProPunkt.toStringAsFixed(0)} EUR/P',
        '${team.wechselAnzahl}',
      ]);
    }

    const kopf = [
      'Strategie',
      'Satz',
      'Start',
      'Punkte',
      'Verlust',
      'Personalkosten',
      'EUR/P',
      'Wechsel',
    ];
    print('  ${kopf[0].padRight(22)} ${kopf[1].padLeft(9)} '
        '${kopf[2].padLeft(5)} ${kopf[3].padLeft(7)} '
        '${kopf[4].padLeft(8)} ${kopf[5].padLeft(15)} '
        '${kopf[6].padLeft(11)} ${kopf[7].padLeft(8)}');
    for (final z in zeilen) {
      print('  ${z[0].padRight(22)} ${z[1].padLeft(9)} '
          '${z[2].padLeft(5)} ${z[3].padLeft(7)} '
          '${z[4].padLeft(8)} ${z[5].padLeft(15)} '
          '${z[6].padLeft(11)} ${z[7].padLeft(8)}');
    }
    print('');

    // Der Kern der Lektion: das billigste Team je Stunde gegen das
    // guenstigste je Punkt.
    final teams = {
      for (final st in Teamstrategie.values)
        st: Teamkatalog.fuer(st, art, projektTage: tage),
    };
    final billigsterSatz =
        teams.entries.reduce((a, b) => a.value.satz <= b.value.satz ? a : b);
    final billigsterPunkt = teams.entries
        .reduce((a, b) => a.value.euroProPunkt <= b.value.euroProPunkt ? a : b);

    print('  Billigster Stundensatz: ${billigsterSatz.key.bezeichnung} '
        '(${billigsterSatz.value.satz.toStringAsFixed(0)} EUR/h)');
    print('  Billigster je Punkt:    ${billigsterPunkt.key.bezeichnung} '
        '(${billigsterPunkt.value.euroProPunkt.toStringAsFixed(0)} EUR/P)');
    print('');

    for (final st in Teamstrategie.values) {
      final t = teams[st]!;
      print('  ${st.bezeichnung}');
      print('    ${t.urteil()}');
      print('');
    }

    // Leistungsverlauf: wo bricht das fluktuierende Team ein?
    final billig = teams[Teamstrategie.billig]!;
    final stabil = teams[Teamstrategie.stabil]!;
    print('  Tagesleistung an ausgewaehlten Tagen:');
    for (final tag in [0, 5, 10, 25, 30, 40, 55, 60]) {
      if (tag >= tage) continue;
      print('    Tag ${tag.toString().padLeft(3)}: '
          'stabil ${stabil.leistungAmTag(tag).toStringAsFixed(2)} P  '
          '| billig ${billig.leistungAmTag(tag).toStringAsFixed(2)} P  '
          '| Einarbeitung: ${billig.inEinarbeitungAm(tag)} Personen');
    }
    print('');
  }
}
