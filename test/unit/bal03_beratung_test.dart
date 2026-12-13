import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/core/sim_beratung.dart';

void main() {
  group('BAL-03: Beratung zeigt aktuelle Lage und Wirkung der Optionen', () {
    test(
        'Zwei Staende mit unterschiedlicher Kasse liefern unterschiedliche Beratungen',
        () {
      const standKnapp = SimSzenario(
        'Stand Knapp',
        startKapital: 1000,
        startQualitaet: 60,
        startReputation: 50,
        startTag: 10,
        projektTage: 45,
      );

      const standKomfortabel = SimSzenario(
        'Stand Komfortabel',
        startKapital: 30000,
        startQualitaet: 60,
        startReputation: 50,
        startTag: 10,
        projektTage: 45,
      );

      final beratungKnapp = SimBeratungswerk.berate(
        szenario: standKnapp,
        laeufe: 100,
      );

      final beratungKomfortabel = SimBeratungswerk.berate(
        szenario: standKomfortabel,
        laeufe: 100,
      );

      // Komfortabler Stand muss signifikant hoehere Siegchance und anderes Kapitalband haben
      expect(beratungKomfortabel.siegAnteil,
          greaterThan(beratungKnapp.siegAnteil));
      expect(beratungKomfortabel.kapitalP10,
          greaterThan(beratungKnapp.kapitalP10));
    });

    test('Entscheidungs-Optionen liefern je Option einen eigenen Beratungswert',
        () {
      const basis = SimSzenario(
        'Aktuelle Lage',
        startKapital: 10000,
        startQualitaet: 50,
        startReputation: 50,
        startTag: 15,
        projektTage: 45,
      );

      // Option 1: Teurer Fix (+Qualitaet, -Kasse)
      const wirkung1 = OptionsWirkung(
        kapital: -6000,
        qualitaet: 25,
      );

      // Option 2: Schneller Kompromiss (+Kasse, -Qualitaet, +Debt)
      const wirkung2 = OptionsWirkung(
        kapital: 4000,
        qualitaet: -20,
        debt: 2000,
      );

      final beratung1 = SimBeratungswerk.berateOption(
        basis: basis,
        wirkung: wirkung1,
        laeufe: 100,
      );

      final beratung2 = SimBeratungswerk.berateOption(
        basis: basis,
        wirkung: wirkung2,
        laeufe: 100,
      );

      // Die beiden Optionen fuehren zu unterschiedlichen Beratungsergebnissen
      expect(beratung1.siegAnteil, isNot(equals(beratung2.siegAnteil)));
      expect(beratung1.kapitalP10, isNot(equals(beratung2.kapitalP10)));
    });
  });
}
