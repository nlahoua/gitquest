// MEC-06 (Review 5): Die Simulation berät zur LIQUIDITAET.
//
// WARUM: Die Beratung sagte bisher nur, WIE OFT man gewinnt und wie hoch das
// ENDkapital ausfaellt. Wer vor einer Entscheidung steht, braucht aber die
// andere Frage: „Wird es UNTERWEGS knapp?" Ein Plan mit gutem Endschnitt kann
// in Woche 3 zahlungsunfaehig sein — das Ende sieht man dann nie.
//
// Der Test nagelt fest:
//   * Der engste Kassenstand und sein Tag kommen aus DEMSELBEN Lauf wie
//     Siegchance und Kapitalband (kein zweiter Rechenweg).
//   * Ein gesunder Plan braucht keinen Puffer, ein knapper Plan schon.
//   * Determinismus (SIM-01): gleiche Eingabe, gleiche Aussage.
//
// Reine Logik — kein UI, kein Geraet.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/core/sim_beratung.dart';

void main() {
  group('MEC-06 — Liquiditaets-Beratung', () {
    test('der engste Stand und sein Tag stammen aus dem Lauf', () {
      final b = SimBeratungswerk.berate(
        szenario: const SimSzenario('Test', startKapital: 100000),
        laeufe: 30,
      );
      expect(b.laeufe, 30);
      expect(b.engsterTag, greaterThanOrEqualTo(1));
      expect(b.engsterTag, lessThanOrEqualTo(b.szenario.projektTage));
      expect(b.engsteKasse, lessThanOrEqualTo(b.kapitalP90));
    });

    test('ein gut gefuellter Plan braucht keinen Puffer', () {
      final b = SimBeratungswerk.berate(
        szenario: const SimSzenario('Reich', startKapital: 200000),
        laeufe: 30,
      );
      expect(b.niederlageAnteil, 0);
      expect(b.brauchtPuffer, isFalse);
      expect(b.engsteKasse, greaterThan(0));
    });

    test('ein knapper Plan geht unterwegs unter den Nullpunkt', () {
      final b = SimBeratungswerk.berate(
        szenario: const SimSzenario('Knapp', startKapital: 800),
        laeufe: 30,
      );
      expect(b.niederlageAnteil, greaterThan(0),
          reason: 'Das Startkapital traegt die Anlaufkosten nicht.');
      expect(b.engsteKasse, lessThanOrEqualTo(0));
    });

    test('der Satz nennt die Zahl — und warnt nur, wenn es noetig ist', () {
      final gesund = SimBeratungswerk.berate(
        szenario: const SimSzenario('Reich', startKapital: 200000),
        laeufe: 20,
      );
      expect(gesund.liquiditaetsSatz, contains('Engster Stand'));
      expect(gesund.liquiditaetsSatz, isNot(contains('Puffer')));

      // Der Warnfall direkt gesetzt — so prueft der Test die ANZEIGE, ohne
      // von einem zufaelligen Simulationsverlauf abzuhaengen.
      const knapp = SimBeratung(
        siegAnteil: 0.2,
        kapitalP10: -100,
        kapitalP90: 5000,
        laeufe: 100,
        szenario: SimSzenario('X'),
        spieler: SimSpieler.pragmatiker,
        engsteKasse: -450,
        engsterTag: 27,
        niederlageAnteil: 0.3,
      );
      expect(knapp.brauchtPuffer, isTrue);
      expect(knapp.liquiditaetsSatz, contains('Puffer'));
      expect(knapp.liquiditaetsSatz, contains('27'));
    });

    test('Determinismus (SIM-01): gleiche Beratung, gleiche Aussage', () {
      const sz = SimSzenario('Fix', startKapital: 20000);
      final a = SimBeratungswerk.berate(szenario: sz, laeufe: 30);
      final b = SimBeratungswerk.berate(szenario: sz, laeufe: 30);
      expect(a.engsteKasse, b.engsteKasse);
      expect(a.engsterTag, b.engsterTag);
      expect(a.niederlageAnteil, b.niederlageAnteil);
    });

    test('die alten Aussagen bleiben unveraendert (kein Rueckschritt)', () {
      const sz = SimSzenario('Alt', startKapital: 20000);
      final b = SimBeratungswerk.berate(szenario: sz, laeufe: 30);
      expect(b.siegAnteil, inInclusiveRange(0.0, 1.0));
      expect(b.kapitalP10, lessThanOrEqualTo(b.kapitalP90));
      expect(b.kurzSatz, contains('% Sieg'));
    });
  });
}
