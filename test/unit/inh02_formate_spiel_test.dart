// INH-02: Alle Aufgabenformate auch im Spiel, mit genug Auswahl.
//
// Anforderungen:
// 1. Katalogzählung je Format >= 15 Aufgaben über 3 Stufen verteilt.
// 2. Review-Anfragen im Spiel ziehen aus dem Gesamtkatalog.
// 3. Über 40 Anfragen einer Partie kommen mindestens 4 verschiedene Formate vor.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';

void main() {
  group('INH-02 — Aufgabenformate im Spiel & Katalog-Auswahl', () {
    test(
        'Katalogzählung je Format beträgt mindestens 15 Aufgaben über 3 Stufen',
        () {
      final ordnen = CodeRaetselKatalog.ordnenAufgaben;
      final luecke = CodeRaetselKatalog.lueckenAufgaben;
      final wert = CodeRaetselKatalog.wertVerfolgenAufgaben;
      final version = CodeRaetselKatalog.versionVergleichAufgaben;
      final tests = CodeRaetselKatalog.testAuswahlAufgaben;

      expect(ordnen.length, greaterThanOrEqualTo(15));
      expect(luecke.length, greaterThanOrEqualTo(15));
      expect(wert.length, greaterThanOrEqualTo(15));
      expect(version.length, greaterThanOrEqualTo(15));
      expect(tests.length, greaterThanOrEqualTo(15));

      for (final liste in [ordnen, luecke, wert, version, tests]) {
        expect(
            liste.where((r) => r.stufe == 1).length, greaterThanOrEqualTo(4));
        expect(
            liste.where((r) => r.stufe == 2).length, greaterThanOrEqualTo(4));
        expect(
            liste.where((r) => r.stufe == 3).length, greaterThanOrEqualTo(4));
      }
    });

    test('über 40 Review-Anfragen einer Partie kommen mindestens 4 Formate vor',
        () {
      final themen = [
        'Variablen',
        'Bedingungen',
        'Schleifen',
        'Listen und Indizes',
        'Funktionen',
        'Git Flow',
        'Fehlersuche & Randwerte',
      ];

      final beantwortet = <String>{};
      final formate = <AufgabenFormat>{};

      for (var tag = 1; tag <= 40; tag++) {
        final thema = themen[tag % themen.length];
        final stufe = (tag % 3) + 1;
        final raetsel = CodeRaetselKatalog.waehleFuerStory(
          storyTitel: 'Story Ticket #$tag: $thema Implementierung',
          themenTag: thema,
          tag: tag,
          stufe: stufe,
          seed: 'inh02_seed_partie',
          beantwortet: beantwortet,
        );

        expect(raetsel, isNotNull, reason: 'Tag $tag liefert kein Rätsel');
        beantwortet.add(raetsel!.id);
        formate.add(raetsel.effektivesFormat);
      }

      // Mindestens 4 unterschiedliche Formate müssen vertreten sein
      expect(
        formate.length,
        greaterThanOrEqualTo(4),
        reason: 'Formate im Spiel waren nur: $formate',
      );
    });
  });
}
