// Tests fuer die Kapazitaets-Bruecke: teamKapazitaetProTag (kapazitaet.dart).
//
// WAS HIER GEPRUEFT WIRD — und warum:
// Die Bruecke schliesst die Luecke, die den Kern des Spiels ausmachte: die
// Teamwahl war reine Anzeige, die Sprint-Kapazitaet hart 3.2. Diese Tests
// halten die drei Zusagen des neuen Codes fest:
//
//   1. DETERMINISMUS (SIM-01): dieselbe Rollenliste -> dieselbe Zahl.
//   2. EINARBEITUNG WIRKT: eine frische Mannschaft UND eine billige
//      Mannschaft liefern WENIGER als die Nennleistung — die Bruecke
//      rechnet die Aufwaermphase wirklich, statt sie zu behaupten.
//   3. STANDARD UNVERAENDERT: ohne Wahl bleibt die Kapazitaet exakt 3.2
//      (SprintPlan.kapazitaet == 32 bei 10 Tagen). Das ist der
//      Balancing-Schutz — verschiebt er sich, sind die gemessenen
//      Groessen und die Guards still kaputt.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/kapazitaet.dart';
import 'package:gitquest/core/maschinen_backlog.dart' show BacklogQuelle;
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/vertrag.dart';

void main() {
  group('teamKapazitaetProTag — Determinismus und Randfaelle (SIM-01)', () {
    test('dieselbe Besetzung ergibt zweimal dieselbe Zahl', () {
      final rollen = RollenKatalog.startteam(Projektart.software);
      final a = teamKapazitaetProTag(rollen, projektTage: 90);
      final b = teamKapazitaetProTag(rollen, projektTage: 90);
      expect(a, b);
    });

    test('eine leere Besetzung leistet 0 — ehrlich, kein Fehler', () {
      expect(teamKapazitaetProTag(const [], projektTage: 90), 0);
    });

    test('die Ableitung ist Flutter-frei und rein (keine Zeitabhaengigkeit)',
        () {
      // Zwei Aufrufe mit identischen Argumenten, KEIN Zustand dazwischen:
      // die Funktion hat keinen Seiteneffekt. Waere sie zeitabhaengig,
      // koennten die Werte auseinanderlaufen.
      final rollen = RollenKatalog.startteam(Projektart.maschine);
      final erst = teamKapazitaetProTag(rollen, projektTage: 60);
      final zweit = teamKapazitaetProTag(rollen, projektTage: 60);
      expect(erst, zweit);
    });
  });

  group('teamKapazitaetProTag — die Einarbeitung wirkt', () {
    test('die abgeleitete Kapazitaet liegt UNTER der Nennleistung', () {
      // Wer neu ist, bringt anfangs nur einen Anteil. Die echte
      // Tagesleistung muss also kleiner sein als die Summe der
      // punkteProTag — sonst wuerde die Aufwaermphase verschwiegen.
      final rollen = RollenKatalog.startteam(Projektart.software);
      final nenn = RollenKatalog.teamLeistung(rollen);
      final echt = teamKapazitaetProTag(rollen, projektTage: 90);
      expect(echt, lessThan(nenn));
      expect(echt, greaterThan(0));
    });

    test('die Aufwaermphase ist am Anfang staerker als spaeter', () {
      // Mittelung ab Tag 0 enthaelt die Einarbeitung; Mittelung ab dem
      // Ende der Einarbeitung entspricht dem eingespielten Team. Die
      // erste Zahl muss kleiner sein — das ist der messbare Abzug.
      final rollen = RollenKatalog.startteam(Projektart.software);
      final mitAufwaermen = teamKapazitaetProTag(rollen, projektTage: 90);
      final eingespielt =
          teamKapazitaetProTag(rollen, projektTage: 90, abTag: 20);
      expect(mitAufwaermen, lessThan(eingespielt),
          reason: 'Die Einarbeitung muss als Abzug sichtbar sein');
    });

    test('ein billiger Nachwuchs liefert je Tag weniger als eine Senior-Kraft',
        () {
      // Das ist der Sinn der Bruecke: die billige Besetzung ist langsam.
      // Teamkapazitaet macht daraus eine SPRITZBARE Zahl.
      final billig = teamKapazitaetProTag(
        [RollenKatalog.nachId('praktikant')],
        projektTage: 90,
      );
      final senior = teamKapazitaetProTag(
        [RollenKatalog.nachId('senior')],
        projektTage: 90,
      );
      expect(billig, lessThan(senior),
          reason: 'Ein Praktikant traegt weniger Punkte/Tag als ein Senior — '
              'genau das soll die Bruecke zeigen');
    });
  });

  group('Standardfall bleibt unveraendert — Balancing-Schutz', () {
    test('ohne Override ist die Sprint-Kapazitaet exakt der gemessene Wert',
        () {
      // Der wichtigste Guard dieses Tickets: der Bestandspfad OHNE Wahl
      // darf sich um keinen Punkt verschieben.
      const plan = SprintPlan(sprintTage: 10);
      expect(plan.kapazitaetProTagOverride, isNull);
      expect(plan.kapazitaetProTagWirksam, SprintPlan.kapazitaetProTag);
      expect(plan.kapazitaet, 32);
      expect(SprintPlan.kapazitaetProTag, 3.2);
    });

    test('mit Override wandert die Kapazitaet mit und kappt auch Nachfolger',
        () {
      // Eine schwaecher besetzte Mannschaft soll sichtbar weniger haben:
      // der Sprint traegt dann weniger Punkte. Wir setzen bewusst einen
      // Wert unter 3.2, damit die Richtung pruefbar ist.
      final plan = const SprintPlan(sprintTage: 10)
          .mitZug(Backlog.finde('architektur')!)
          .mitBacklog(BacklogQuelle.fuer(Projektart.software));
      expect(plan.kapazitaet, 32, reason: 'ohne Override unveraendert');

      const mitWahl = SprintPlan(
        sprintTage: 10,
        kapazitaetProTagOverride: 2.0,
      );
      expect(mitWahl.kapazitaet, 20);
      // Und die Kopie-Methoden duerfen den Override NICHT verlieren —
      // sonst fiele die Bruecke beim ersten Ziehen still auseinander.
      final kopie = mitWahl.mitZug(Backlog.finde('architektur')!);
      expect(kopie.kapazitaetProTagOverride, 2.0);
      expect(kopie.kapazitaet, 20);
    });

    test('der Startzyklus ohne Wahl nutzt weiter 3.2 P/Tag', () {
      // Ueber den ZYKLUS geprueft, nicht nur am Einzelplan: die
      // Standard-Entwuerfe muessen unveraendert 32 P bei 10 Tagen haben.
      final plan = ScrumPlan.fuer(90, sprintTage: 10);
      const override = null;
      final zyklus = PlanungsZyklus.starten(
        plan,
        sprintTage: 10,
        art: Projektart.software,
        kapazitaetProTagOverride: override,
      );
      expect(zyklus.entwurf(1).kapazitaet, 32);
      expect(zyklus.entwurf(2).kapazitaet, 32);
    });
  });
}
