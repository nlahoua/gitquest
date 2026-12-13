import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/render/hauptmenue.dart';
import 'package:gitquest/spiel/app_wurzel.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/spiel/spieler_profil.dart';

void main() {
  group(
      'BUG-02: Verlassen fuehrt zurueck ins Hauptmenue und behaelt Spielstand',
      () {
    testWidgets(
        'Einstieg 1 (Direkt aus Menue): Zurueck -> Verlassen -> Hauptmenue & Spielstand erhalten',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Vorhandener Spielstand
      final engine =
          EconomyEngine(const Balancing(), 15000, 45, Projektart.software);
      final firma = Firma(
        'AlphaGmbH',
        engine,
        projektart: Projektart.software,
        startKapital: 15000,
        scrum: ScrumPlan.fuer(45, sprintTage: 10),
      );
      final zyklus = PlanungsZyklus.starten(firma.scrum,
          sprintTage: 10, art: Projektart.software);
      final stand = Spielstand.aus(
        firmenname: 'AlphaGmbH',
        projektart: Projektart.software,
        startKapital: 15000,
        projektTage: 45,
        sprintTage: 10,
        mitDailies: true,
        mitTutorial: false,
        tag: 7,
        phaseIndex: 0,
        firma: firma,
        zyklus: zyklus,
      );

      final speicher = SpeicherImSpeicher();
      await speicher.schreib(jsonEncode(stand.toJson()));

      await tester.pumpWidget(CommitCoApp(
        spielstandSpeicher: speicher,
        profilSpeicher: SpielerProfilSpeicherImSpeicher(),
      ));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Menue ist da -> 'Spiel fortsetzen'
      final fortsetzenFinder = find.text('Spiel fortsetzen');
      expect(fortsetzenFinder, findsOneWidget);
      await tester.tap(fortsetzenFinder);
      await tester.pumpAndSettle();

      // SpielShell aktiv
      expect(find.byType(SpielShell), findsOneWidget);

      // Zurueck-Geste im Buero
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Dialog "Spiel verlassen?"
      expect(find.text('Spiel verlassen?'), findsOneWidget);
      expect(
        find.text(
            'Zurück zum Hauptmenü? Der laufende Spielstand bleibt erhalten.'),
        findsOneWidget,
      );

      // "Verlassen" tippen
      final verlassenKnopf =
          find.byKey(const Key('spiel-verlassen-bestaetigen'));
      expect(verlassenKnopf, findsOneWidget);
      await tester.tap(verlassenKnopf);
      await tester.pumpAndSettle();

      // 1. Hauptmenue wieder sichtbar
      expect(find.byType(Hauptmenue), findsOneWidget);

      // 2. Keine SpielShell mehr im Baum
      expect(find.byType(SpielShell), findsNothing);

      // 3. Spielstand ist weiterhin vorhanden und nicht geloescht!
      final geladenerText = await speicher.lies();
      expect(geladenerText, isNotNull);
      final geladenerStand = Spielstand.fromJson(jsonDecode(geladenerText!));
      expect(geladenerStand.firmenname, 'AlphaGmbH');
      expect(geladenerStand.tag, 7);
    });

    testWidgets('Sichtbarer Weg ins Hauptmenue ueber Firma -> Einstellungen',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final engine =
          EconomyEngine(const Balancing(), 15000, 45, Projektart.software);
      final firma = Firma(
        'BetaGmbH',
        engine,
        projektart: Projektart.software,
        startKapital: 15000,
        scrum: ScrumPlan.fuer(45, sprintTage: 10),
      );
      final zyklus = PlanungsZyklus.starten(firma.scrum,
          sprintTage: 10, art: Projektart.software);
      final stand = Spielstand.aus(
        firmenname: 'BetaGmbH',
        projektart: Projektart.software,
        startKapital: 15000,
        projektTage: 45,
        sprintTage: 10,
        mitDailies: true,
        mitTutorial: false,
        tag: 21, // sprint >= 2 (tag >= 20) -> Firma sichtbar
        phaseIndex: 0,
        firma: firma,
        zyklus: zyklus,
      );

      final speicher = SpeicherImSpeicher();
      await speicher.schreib(jsonEncode(stand.toJson()));

      await tester.pumpWidget(CommitCoApp(
        spielstandSpeicher: speicher,
        profilSpeicher: SpielerProfilSpeicherImSpeicher(),
      ));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      await tester.tap(find.text('Spiel fortsetzen'));
      await tester.pumpAndSettle();

      expect(find.byType(SpielShell), findsOneWidget);

      // Wechsel zu Bereich Firma
      final firmaNav = find.byKey(const Key('bereich-firma'));
      expect(firmaNav, findsOneWidget);
      await tester.tap(firmaNav);
      await tester.pumpAndSettle();

      // Untertab Einstellungen
      final einstellungenTab = find.text('Einstellungen');
      expect(einstellungenTab, findsWidgets);
      await tester.tap(einstellungenTab.first);
      await tester.pumpAndSettle();

      // Hauptmenue-Knopf muss da sein
      final hauptmenueKnopf = find.byKey(const Key('hauptmenue-knopf'));
      expect(hauptmenueKnopf, findsOneWidget);

      // Antippen
      await tester.tap(hauptmenueKnopf);
      await tester.pumpAndSettle();

      // Dialog bestaetigen
      expect(find.text('Spiel verlassen?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('spiel-verlassen-bestaetigen')));
      await tester.pumpAndSettle();

      // Zurueck im Hauptmenue
      expect(find.byType(Hauptmenue), findsOneWidget);
      expect(find.byType(SpielShell), findsNothing);
    });

    testWidgets(
        'Sichtbarer Weg ins Hauptmenue ueber Kopfzeile-Menue (jederzeit)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final engine =
          EconomyEngine(const Balancing(), 15000, 45, Projektart.software);
      final firma = Firma(
        'GammaGmbH',
        engine,
        projektart: Projektart.software,
        startKapital: 15000,
        scrum: ScrumPlan.fuer(45, sprintTage: 10),
      );
      final zyklus = PlanungsZyklus.starten(firma.scrum,
          sprintTage: 10, art: Projektart.software);
      final stand = Spielstand.aus(
        firmenname: 'GammaGmbH',
        projektart: Projektart.software,
        startKapital: 15000,
        projektTage: 45,
        sprintTage: 10,
        mitDailies: true,
        mitTutorial: false,
        tag: 2, // Beliebiger Tag / Sprint 1
        phaseIndex: 0,
        firma: firma,
        zyklus: zyklus,
      );

      final speicher = SpeicherImSpeicher();
      await speicher.schreib(jsonEncode(stand.toJson()));

      await tester.pumpWidget(CommitCoApp(
        spielstandSpeicher: speicher,
        profilSpeicher: SpielerProfilSpeicherImSpeicher(),
      ));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      await tester.tap(find.text('Spiel fortsetzen'));
      await tester.pumpAndSettle();

      expect(find.byType(SpielShell), findsOneWidget);

      // Kopfzeilen-Menue ist da
      final kopfMenue = find.byKey(const Key('kopf-menue'));
      expect(kopfMenue, findsOneWidget);

      // Antippen
      await tester.tap(kopfMenue);
      await tester.pumpAndSettle();

      // VK-05: Menue-Symbol oeffnet Auswahlsheet -> "Spiel verlassen" waehlen
      final menueVerlassen = find.byKey(const Key('menue-verlassen'));
      if (menueVerlassen.evaluate().isNotEmpty) {
        await tester.tap(menueVerlassen);
        await tester.pumpAndSettle();
      }

      // Dialog bestaetigen
      expect(find.text('Spiel verlassen?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('spiel-verlassen-bestaetigen')));
      await tester.pumpAndSettle();

      // Zurueck im Hauptmenue
      expect(find.byType(Hauptmenue), findsOneWidget);
      expect(find.byType(SpielShell), findsNothing);
    });
  });
}
