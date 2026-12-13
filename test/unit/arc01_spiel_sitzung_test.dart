// ARC-01: Unit-Tests fuer SpielSitzung ohne Widget-Baum.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/spiel_sitzung.dart';

Huerde _testHuerde(int tag, String titel) => Huerde(
      day: tag,
      art: HuerdenArt.unklareSpezifikation,
      schwere: HuerdenSchwere.leicht,
      titel: titel,
      beschreibung: 'Beschreibung',
      warum: 'Warum',
      lektion: 'Lektion',
    );

void main() {
  group('ARC-01 — SpielSitzung headless Unit-Tests', () {
    late Firma testFirma;
    late PlanungsZyklus testZyklus;

    setUp(() {
      testFirma = Firma(
        'SitzungsGmbH',
        EconomyEngine(),
        dayOf90: 5,
        scrum: ScrumPlan.fuer(45, sprintTage: 10),
      );
      testZyklus = PlanungsZyklus.starten(
        testFirma.scrum,
        sprintTage: 10,
        art: Projektart.software,
      );
    });

    test('Initialisierung und Getter funktionieren ohne Widget-Baum', () {
      final sitzung = SpielSitzung(
        firmenname: 'SitzungsGmbH',
        firma: testFirma,
        zyklus: testZyklus,
        tag: 5,
        projektTage: 45,
      );

      expect(sitzung.tag, equals(5));
      expect(sitzung.firmenname, equals('SitzungsGmbH'));
      expect(sitzung.takt.laeuft, isFalse);
      expect(sitzung.leichteHuerdenFeed, isEmpty);
      expect(sitzung.teamAenderungen.aufstockungen, isEmpty);
      expect(sitzung.teamAenderungen.entlassungen, isEmpty);
      expect(sitzung.akademieFortschritt.aktuelleStufe, equals(1));
    });

    test('Mutationen loesen notifyListeners aus', () {
      final sitzung = SpielSitzung(
        firmenname: 'SitzungsGmbH',
        firma: testFirma,
        zyklus: testZyklus,
      );

      var benachrichtigt = 0;
      sitzung.addListener(() => benachrichtigt++);

      sitzung.setzeTag(6);
      expect(benachrichtigt, equals(1));
      expect(sitzung.tag, equals(6));

      // Selber Tag loest keine doppelte Benachrichtigung aus
      sitzung.setzeTag(6);
      expect(benachrichtigt, equals(1));

      // Huerde hinzufuegen
      sitzung.fuegeLeichteHuerdeHinzu(_testHuerde(6, 'Test Huerde'));
      expect(benachrichtigt, equals(2));
      expect(sitzung.leichteHuerdenFeed.length, equals(1));

      // Huerden-Feed leeren (BUG-01)
      sitzung.leereLeichteHuerdenFeed();
      expect(benachrichtigt, equals(3));
      expect(sitzung.leichteHuerdenFeed, isEmpty);

      // Team-Aenderung
      final rolle = RollenKatalog.alle.first;
      sitzung.aktualisiereTeam(
        sitzung.teamAenderungen.plusAufstockung(Aufstockung(rolle, 5)),
      );
      expect(benachrichtigt, equals(4));
      expect(sitzung.teamAenderungen.aufstockungen.length, equals(1));
    });

    test('Feed-Begrenzung schuetzt vor unbegrenztem Wachstum (BUG-01)', () {
      final sitzung = SpielSitzung(
        firmenname: 'SitzungsGmbH',
        firma: testFirma,
        zyklus: testZyklus,
      );

      for (var i = 0; i < 30; i++) {
        sitzung.fuegeLeichteHuerdeHinzu(
          _testHuerde(i, 'Huerde $i'),
          maxEintraege: 10,
        );
      }

      expect(sitzung.leichteHuerdenFeed.length, equals(10));
      expect(sitzung.leichteHuerdenFeed.last.titel, equals('Huerde 29'));
    });

    test(
        'Rundreise: SpielSitzung.toJson() und ausJson() stellen Zustand bitgleich her',
        () {
      final seniorRolle =
          RollenKatalog.alle.firstWhere((r) => r.id == 'senior');
      final sitzung = SpielSitzung(
        firmenname: 'Rundreise AG',
        firma: testFirma,
        zyklus: testZyklus,
        tag: 12,
        teamAenderungen: const TeamAenderungen()
            .plusAufstockung(Aufstockung(seniorRolle, 5)),
        akademieFortschritt: const LernpfadFortschritt(
          aktuelleStufe: 2,
          geloesteAufgaben: {'CR-001'},
        ),
        startTeam: [seniorRolle],
        startKapital: 20000,
        projektTage: 60,
      );

      final json = sitzung.toJson(phaseIndex: 1);
      final nachher = SpielSitzung.ausJson(json);

      expect(nachher, isNotNull);
      expect(nachher!.firmenname, equals('Rundreise AG'));
      expect(nachher.tag, equals(12));
      expect(nachher.teamAenderungen.aufstockungen.length, equals(1));
      expect(nachher.teamAenderungen.aufstockungen.first.rolle.id,
          equals('senior'));
      expect(nachher.akademieFortschritt.aktuelleStufe, equals(2));
      expect(nachher.akademieFortschritt.geloesteAufgaben, contains('CR-001'));
      expect(nachher.startTeam.length, equals(1));
    });
  });
}
