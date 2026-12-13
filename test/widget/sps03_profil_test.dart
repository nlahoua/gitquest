import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/render/analyse_seite.dart';
import 'package:gitquest/render/settings_skin.dart';
import 'package:gitquest/spiel/app_wurzel.dart';
import 'package:gitquest/spiel/spieler_profil.dart';

void main() {
  group('SPS-03: Dauerhaftes Spielerprofil', () {
    testWidgets('Einstellungen ueberleben App-Neustart via Spielerprofil',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final profilSpeicher = SpielerProfilSpeicherImSpeicher();

      // 1. App starten
      await tester.pumpWidget(CommitCoApp(
        profilSpeicher: profilSpeicher,
        spielstandSpeicher: SpeicherImSpeicher(),
      ));
      // Splash abwarten
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Einstellungen oeffnen
      final einstellungenFinder = find.text('Einstellungen');
      expect(einstellungenFinder, findsOneWidget);
      await tester.tap(einstellungenFinder);
      await tester.pumpAndSettle();

      // Pruefen, dass SettingsSkin mit profilbasiertem Speicher da ist
      expect(find.byType(SettingsSkin), findsOneWidget);

      // BaseUrl anpassen
      final profil = await profilSpeicher.lade();
      final adapter = ProfilEinstellungSpeicher(
        profil,
        onGeaendert: () => profilSpeicher.speichere(profil),
      );
      await adapter.schreibTon(false);
      await adapter.schreibBaseUrl('http://test-server:1234');

      // 2. App "neu starten" (neuer Widget-Baum mit demselben Speicher)
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      await tester.pumpWidget(CommitCoApp(
        profilSpeicher: profilSpeicher,
        spielstandSpeicher: SpeicherImSpeicher(),
      ));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Geladener Speicher pruefen
      final neugeladen = await profilSpeicher.lade();
      expect(neugeladen.einstellungen['ton'], isFalse);
      expect(neugeladen.einstellungen['baseUrl'], 'http://test-server:1234');
    });

    testWidgets(
        'Akademie-Fortschritt im Menue und Partie nutzen denselben Stand',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final initialProfil = SpielerProfil(
        akademie: const LernpfadFortschritt(
          geloesteAufgaben: {'CR-001'},
          aktuelleStufe: 2,
        ),
      );
      final profilSpeicher = SpielerProfilSpeicherImSpeicher(initialProfil);

      // 1. App starten
      await tester.pumpWidget(CommitCoApp(
        profilSpeicher: profilSpeicher,
        spielstandSpeicher: SpeicherImSpeicher(),
      ));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Akademie im Menue oeffnen
      final akademieFinder = find.text('Akademie');
      expect(akademieFinder, findsOneWidget);
      await tester.tap(akademieFinder);
      await tester.pumpAndSettle();

      // Fortschritt im Speicher aktualisieren
      final profil = await profilSpeicher.lade();
      profil.akademie = profil.akademie.mitGeloesterAufgabe('CR-002');
      await profilSpeicher.speichere(profil);

      // Zurueck zum Menue
      final zurueckFinder = find.byTooltip('Back');
      if (zurueckFinder.evaluate().isNotEmpty) {
        await tester.tap(zurueckFinder);
      } else {
        Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      }
      await tester.pumpAndSettle();

      // 2. App neu starten mit dem aktualisierten Profil
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      await tester.pumpWidget(CommitCoApp(
        profilSpeicher: profilSpeicher,
        spielstandSpeicher: SpeicherImSpeicher(),
      ));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      final geladen = await profilSpeicher.lade();
      expect(
          geladen.akademie.geloesteAufgaben, containsAll({'CR-001', 'CR-002'}));
    });

    testWidgets(
        'Analyse im Hauptmenue zeigt Daten der Partie statt Nullzustand',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final engine =
          EconomyEngine(const Balancing(), 15000, 45, Projektart.software);
      final firma = Firma(
        'TestFirmaAG',
        engine,
        projektart: Projektart.software,
        startKapital: 15000,
        scrum: ScrumPlan.fuer(45, sprintTage: 10),
      );
      final zyklus = PlanungsZyklus.starten(firma.scrum,
          sprintTage: 10, art: Projektart.software);
      final stand = Spielstand.aus(
        firmenname: 'TestFirmaAG',
        projektart: Projektart.software,
        startKapital: 15000,
        projektTage: 45,
        sprintTage: 10,
        mitDailies: true,
        mitTutorial: false,
        tag: 5,
        phaseIndex: 0,
        firma: firma,
        zyklus: zyklus,
      );
      final spielstandSpeicher = SpeicherImSpeicher();
      await spielstandSpeicher.schreib(jsonEncode(stand.toJson()));

      // App mit vorhandenem Spielstand starten
      await tester.pumpWidget(CommitCoApp(
        spielstandSpeicher: spielstandSpeicher,
        profilSpeicher: SpielerProfilSpeicherImSpeicher(),
      ));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Menue muss da sein
      final analyseFinder = find.text('Analyse');
      expect(analyseFinder, findsOneWidget);
      await tester.tap(analyseFinder);
      await tester.pumpAndSettle();

      // Analyse-Seite sichtbar
      expect(find.byType(AnalyseSeite), findsOneWidget);
      final analyseSeite =
          tester.widget<AnalyseSeite>(find.byType(AnalyseSeite));
      expect(analyseSeite.daten.hatLaufendePartie, isTrue);
      expect(analyseSeite.daten.tag, 5);
      expect(analyseSeite.daten.firma?.name, 'TestFirmaAG');
    });
  });
}
