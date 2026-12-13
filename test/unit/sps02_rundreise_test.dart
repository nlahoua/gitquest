// SPS-02: Rundreise-Test fuer Spielstand.
//
// Prueft, dass alles, was das Spiel beeinflusst (Kasse, Tageskosten,
// Team-Aenderungen, Akademie-Stand, Tag, Qualitaet, etc.), im Spielstand
// serialisiert und beim Fortsetzen in einer neuen Instanz exakt
// wiederhergestellt wird.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/main.dart';

void main() {
  group('SPS-02: Vollstaendige Spielstand-Rundreise', () {
    test(
        'Speichert und rekonstruiert Team-Aenderungen, Akademie-Stand und Kern-Werte',
        () {
      final engine =
          EconomyEngine(const Balancing(), 15000, 45, Projektart.software);
      final firma = Firma(
        'Rundreise GmbH',
        engine,
        projektart: Projektart.software,
        startKapital: 15000,
        scrum: ScrumPlan.fuer(45, sprintTage: 10),
      );

      // 1. Tag und Kern-Zustand simulieren
      firma.engine.s.setzeFuerEngine(
        capital: 18500,
        reputation: 68,
        quality: 74,
        debt: 500,
        techDebt: 12,
        openBugs: 2,
        merged: 5,
        reverted: 1,
        reviews: 4,
        ciGreen: true,
        huerden: 3,
        verloreneTage: 1,
        blockiert: false,
        releaseVerzug: 0,
        projektTage: 45,
        zeremonienErsparnis: 200,
      );

      final zyklus = PlanungsZyklus.starten(firma.scrum,
          sprintTage: 10, art: Projektart.software);
      zyklus.setzeEntwurf(
          1, zyklus.entwurf(1).mitZug(zyklus.entwurf(1).backlog.first));

      // 2. Team-Aenderungen vornehmen (Aufstockung + Entlassung)
      final seniorRolle =
          RollenKatalog.alle.firstWhere((r) => r.id == 'senior');
      final juniorRolle =
          RollenKatalog.alle.firstWhere((r) => r.id == 'junior');

      var teamAenderungen = const TeamAenderungen();
      teamAenderungen =
          teamAenderungen.plusAufstockung(Aufstockung(seniorRolle, 5));
      teamAenderungen =
          teamAenderungen.plusEntlassung(Entlassung(juniorRolle, 12));

      // 3. Akademie-Fortschritt
      const akademie = LernpfadFortschritt(
        aktuelleStufe: 2,
        einstufungAbsolviert: true,
        einstufungPunkte: 8,
        geloesteAufgaben: {'CR-001', 'CR-002'},
        freigeschalteteModule: {'git-basics', 'clean-code'},
        fehlerStapel: {'CR-003'},
        wiederholteFehlerAnzahl: 1,
        weiterbildungsEntscheidungen: 2,
      );

      // 4. Spielstand serialisieren
      final standVorher = Spielstand.aus(
        firmenname: 'Rundreise GmbH',
        projektart: Projektart.software,
        startKapital: 15000,
        projektTage: 45,
        sprintTage: 10,
        mitDailies: true,
        mitTutorial: false,
        tag: 15,
        phaseIndex: 2,
        firma: firma,
        zyklus: zyklus,
        offeneEntscheidungen: ['merge-15-architektur'],
        teamAenderungen: teamAenderungen,
        akademieFortschritt: akademie,
        startTeam: [seniorRolle, juniorRolle],
      );

      final jsonString = standVorher.toJsonString();

      // 5. In neue Instanz laden (Rundreise ueber JSON-Text)
      final standNachher = Spielstand.ausJsonString(jsonString);
      expect(standNachher, isNotNull);

      // 6. Vergleichen
      expect(standNachher!.firmenname, equals('Rundreise GmbH'));
      expect(standNachher.tag, equals(15));
      expect(standNachher.phaseIndex, equals(2));
      expect(standNachher.kapital, equals(18500));
      expect(standNachher.quality, equals(74));
      expect(standNachher.reputation, equals(68));
      expect(standNachher.debt, equals(500));
      expect(standNachher.techDebt, equals(12));

      // Team-Aenderungen pruefen
      expect(standNachher.teamAenderungen.aufstockungen.length, equals(1));
      expect(standNachher.teamAenderungen.aufstockungen.first.rolle.id,
          equals('senior'));
      expect(
          standNachher.teamAenderungen.aufstockungen.first.eintritt, equals(5));
      expect(standNachher.teamAenderungen.entlassungen.length, equals(1));
      expect(standNachher.teamAenderungen.entlassungen.first.rolle.id,
          equals('junior'));
      expect(
          standNachher.teamAenderungen.entlassungen.first.austritt, equals(12));
      expect(standNachher.teamAenderungen.zusatzProTag,
          equals(teamAenderungen.zusatzProTag));
      expect(standNachher.teamAenderungen.abfindungen,
          equals(teamAenderungen.abfindungen));

      // Startteam pruefen
      expect(standNachher.startTeam, isNotNull);
      final teamIds = [for (final r in standNachher.startTeam!) r.id];
      expect(teamIds, equals(['senior', 'junior']));

      // Akademie-Fortschritt pruefen
      expect(standNachher.akademieFortschritt.aktuelleStufe, equals(2));
      expect(standNachher.akademieFortschritt.einstufungAbsolviert, isTrue);
      expect(standNachher.akademieFortschritt.einstufungPunkte, equals(8));
      expect(standNachher.akademieFortschritt.geloesteAufgaben,
          containsAll(['CR-001', 'CR-002']));
      expect(standNachher.akademieFortschritt.freigeschalteteModule,
          containsAll(['git-basics', 'clean-code']));
      expect(standNachher.akademieFortschritt.fehlerStapel, contains('CR-003'));
      expect(
          standNachher.akademieFortschritt.wiederholteFehlerAnzahl, equals(1));
      expect(standNachher.akademieFortschritt.weiterbildungsEntscheidungen,
          equals(2));

      // Firma und Zyklus wiederherstellen
      final firmaWieder = standNachher.firmaWiederherstellen();
      expect(firmaWieder.kapital, equals(18500));
      expect(firmaWieder.engine.s.quality, equals(74));

      final zyklusWieder = standNachher.zyklusWiederherstellen();
      expect(zyklusWieder.bekannteSprints, isNotEmpty);
    });

    test(
        'ARC-01: SpielSitzung.toJson() und ausJson() uebertragen den vollstaendigen Zustand',
        () {
      final engine =
          EconomyEngine(const Balancing(), 15000, 45, Projektart.software);
      final firma = Firma(
        'Sitzung Rundreise AG',
        engine,
        projektart: Projektart.software,
        startKapital: 15000,
        scrum: ScrumPlan.fuer(45, sprintTage: 10),
      );
      final zyklus = PlanungsZyklus.starten(firma.scrum,
          sprintTage: 10, art: Projektart.software);

      final seniorRolle =
          RollenKatalog.alle.firstWhere((r) => r.id == 'senior');
      final teamAenderungen =
          const TeamAenderungen().plusAufstockung(Aufstockung(seniorRolle, 5));
      const akademie =
          LernpfadFortschritt(aktuelleStufe: 2, geloesteAufgaben: {'CR-001'});

      final sitzung = SpielSitzung(
        firmenname: 'Sitzung Rundreise AG',
        firma: firma,
        zyklus: zyklus,
        tag: 14,
        teamAenderungen: teamAenderungen,
        akademieFortschritt: akademie,
        startTeam: [seniorRolle],
      );

      final json = sitzung.toJson(phaseIndex: 2);
      final geladen = SpielSitzung.ausJson(json);

      expect(geladen, isNotNull);
      expect(geladen!.firmenname, equals('Sitzung Rundreise AG'));
      expect(geladen.tag, equals(14));
      expect(geladen.teamAenderungen.aufstockungen.length, equals(1));
      expect(geladen.akademieFortschritt.aktuelleStufe, equals(2));
      expect(geladen.startTeam.first.id, equals('senior'));
    });

    testWidgets(
      'ARC-05: SpielShell nutzt SpielSitzung als einzige Quelle und stellt den Zustand identisch wieder her',
      (tester) async {
        final speicher = SpeicherImSpeicher();
        const konfig = SpielKonfiguration(
          firmenname: 'Shell Sitzung GmbH',
          projektart: Projektart.software,
          projektTage: 45,
          sprintTage: 10,
          mitTutorial: false,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: SpielShell(
              konfig: konfig,
              spielstandSpeicher: speicher,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Einen Spieltag vorruecken — loest _nachZugSichern() ueber _sitzung.zuSpielstand() aus
        await tester.tap(find.byKey(const Key('naechsterTag')));
        await tester.pumpAndSettle();

        final jsonText = await speicher.lies();
        expect(jsonText, isNotNull);
        final gespeicherterStand = Spielstand.ausJsonString(jsonText!);
        expect(gespeicherterStand, isNotNull);
        expect(gespeicherterStand!.tag, equals(1));
        expect(gespeicherterStand.firmenname, equals('Shell Sitzung GmbH'));

        // Neue SpielShell mit geladenem Spielstand instanziieren
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: SpielShell(
              key: const ValueKey('wiederhergestellt'),
              konfig: konfig,
              startStand: gespeicherterStand,
              spielstandSpeicher: speicher,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tag 1 von 45'), findsOneWidget);
      },
    );
  });
}
