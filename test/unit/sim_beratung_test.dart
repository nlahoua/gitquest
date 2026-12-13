// Tests fuer die Simulations-Beratung (AN-03).
//
// WAS HIER FESTGEHALTEN WIRD — und warum:
//   Die Beratung ist der Kern der drei Einbauorte (Planning, Teamwahl,
//   Situation mit Chance). Sie muss drei Dinge leisten:
//     1. Sie liefert die zwei Aussagen — Siegchance UND p10/p90.
//     2. Sie ist DETERMINISTISCH (SIM-01): gleiche Eingabe, gleiches
//        Ergebnis. Kein Wuerfel.
//     3. Sie ist SCHNELL: die 1000-Lauf-Beratung steht in unter 2 s. Das
//        ist die Abnahme ("Die drei Einbauorte zeigen Siegchance und
//        p10/p90 des Endkapitals in unter 2 s") — hier gemessen.
//
// Reiner Dart, keine Flutter-Abhaengigkeit.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/ki.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/sim_beratung.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/spiel_beratung_rechner.dart';

void main() {
  const szenario = SimSzenario('Test', projektTage: 30);

  group('SimBeratung — die zwei Aussagen', () {
    test('liefert Siegchance in [0,1] und geordnetes p10 <= p90', () {
      final b = SimBeratungswerk.berate(szenario: szenario, laeufe: 200);
      expect(b.siegAnteil, inInclusiveRange(0.0, 1.0));
      expect(b.kapitalP10, lessThanOrEqualTo(b.kapitalP90));
      expect(b.laeufe, 200);
    });

    test('der Kurzsatz nennt die Siegchance in Prozent', () {
      final b = SimBeratungswerk.berate(szenario: szenario, laeufe: 200);
      expect(b.kurzSatz, 'Mit diesem Plan: ${b.siegProzent} % Sieg');
      expect(b.kurzSatz, contains('% Sieg'));
    });

    test('1000 Laeufe ist der Standard der Beratung', () {
      expect(SimBeratungswerk.standardLaeufe, 1000);
      expect(SimBeratungswerk.grosseLaufzahl, 100000);
      final b = SimBeratungswerk.berate(szenario: szenario);
      expect(b.laeufe, 1000);
    });

    test('eine laeufe kleiner als eins wird auf einen Lauf angehoben', () {
      // Kein Absturz, kein leerer Nenner — der Randfall ist ehrlich gekappt.
      final b = SimBeratungswerk.berate(szenario: szenario, laeufe: 0);
      expect(b.laeufe, 1);
    });
  });

  group('SimBeratung — Determinismus (SIM-01)', () {
    test('gleiche Eingabe ergibt exakt gleiche Beratung', () {
      final a = SimBeratungswerk.berate(szenario: szenario, laeufe: 150);
      final b = SimBeratungswerk.berate(szenario: szenario, laeufe: 150);
      expect(a.siegAnteil, b.siegAnteil);
      expect(a.kapitalP10, b.kapitalP10);
      expect(a.kapitalP90, b.kapitalP90);
      expect(a.siegProzent, b.siegProzent);
    });

    test('verschiedene Spieler ergeben verschiedene Beratungen moeglich', () {
      // Der Rusher und der Perfektionist spielen verschieden — mindestens
      // die Endkapital-Perzentile duerfen sich unterscheiden. (Exakte Werte
      // sind Balancing, hier geht es nur um „die Policy wirkt".)
      final rusher = SimBeratungswerk.berate(
          szenario: szenario, spieler: SimSpieler.rusher, laeufe: 150);
      final perf = SimBeratungswerk.berate(
          szenario: szenario, spieler: SimSpieler.perfektionist, laeufe: 150);
      expect(
          rusher.kapitalP10 == perf.kapitalP10 &&
              rusher.kapitalP90 == perf.kapitalP90,
          isFalse);
    });
  });

  group('SimBeratungswerk.berateTeam — Einbauort Teamwahl', () {
    test('die Besetzung wandert in das Szenario (Rollen + Abo)', () {
      final rollen = RollenKatalog.startteam(Projektart.software);
      final b = SimBeratungswerk.berateTeam(
        basis: szenario,
        rollen: rollen,
        ki: const KiAbo(KiAusrichtung.ersatz, 1),
        laeufe: 100,
      );
      expect(b.laeufe, 100);
      expect(b.szenario.teamRollen.length, rollen.length);
      expect(b.szenario.ki, isNotNull);
      // Das Basis-Szenario bleibt unveraendert (Werttypen, kein Teilen).
      expect(b.szenario.projektTage, szenario.projektTage);
      expect(b.szenario.startKapital, szenario.startKapital);
    });

    test('dieselbe Besetzung ergibt dieselbe Beratung (Determinismus)', () {
      final rollen = RollenKatalog.startteam(Projektart.software);
      final a = SimBeratungswerk.berateTeam(
          basis: szenario, rollen: rollen, ki: null, laeufe: 120);
      final b = SimBeratungswerk.berateTeam(
          basis: szenario, rollen: rollen, ki: null, laeufe: 120);
      expect(a.siegAnteil, b.siegAnteil);
      expect(a.kapitalP10, b.kapitalP10);
      expect(a.kapitalP90, b.kapitalP90);
    });
  });

  group('SimBeratung — Laufzeit (Abnahme: unter 2 s)', () {
    test('die 1000-Lauf-Beratung steht in unter 2 Sekunden', () {
      // WARUM DAS HIER GEMESSEN WIRD:
      //   Die Abnahme verlangt, dass die drei Einbauorte die Beratung in
      //   unter 2 s zeigen. Die Anzeige ist billig; teuer ist die Rechnung.
      //   Also messen wir genau sie. 2000 ms ist die harte Grenze; auf
      //   einer langsamen CI-Maschine darf die Zeit grosszuegig sein.
      final uhr = Stopwatch()..start();
      final b = SimBeratungswerk.berate(
        szenario: const SimSzenario('Zeit', projektTage: 90),
      );
      uhr.stop();
      expect(b.laeufe, 1000);
      // ignore: avoid_print
      print('AN-03: 1000-Lauf-Beratung in ${uhr.elapsedMilliseconds} ms');
      expect(uhr.elapsedMilliseconds, lessThan(2000),
          reason: 'Die Beratung muss in unter 2 s stehen '
              '(war ${uhr.elapsedMilliseconds} ms)');
    });

    test('ARC-06: SimBeratungsRechner rechnet ueber compute im echten Isolate',
        () async {
      SimBeratungsRechner.zuruecksetzen();
      final b = await SimBeratungsRechner.berechneSimBeratungAsync(
        szenario,
        laeufe: 100,
        nutzeIsolate: true,
      );
      expect(b.laeufe, 100);
      expect(b.siegAnteil, inInclusiveRange(0.0, 1.0));

      final teamB = await SimBeratungsRechner.berechneTeamBeratungAsync(
        basis: szenario,
        rollen: RollenKatalog.startteam(Projektart.software),
        ki: null,
        laeufe: 50,
        nutzeIsolate: true,
      );
      expect(teamB.laeufe, 50);

      final sitB = await SimBeratungsRechner.berechneSituationsBeratungAsync(
        basis: szenario,
        optionen: const [
          EntscheidungsOption(
            id: 'opt-a',
            titel: 'Option A',
            handel: 'A',
            wirkung: OptionsWirkung(kapital: -200, qualitaet: 4),
            buchungCause: 'A',
            formel: 'A',
          ),
        ],
        laeufe: 50,
        nutzeIsolate: true,
      );
      expect(sitB.basis.laeufe, 50);
      expect(sitB.optionen, hasLength(1));
    });
  });
}
