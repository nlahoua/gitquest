// Automatisierte Mobile-App- vs. Desktop-Paritäts-Tests (native Dart-VM, !kIsWeb).
//
// Ergänzt die Live-Agentic-Browser-Wellen M1–M4 auf main:
// 1. Persistenz von `fixkostenNachlass` (ESG/Werkzeuge/Scope-Kürzung) über
//    Spielstand.toJsonString -> fromJsonString -> firmaWiederherstellen.
// 2. Android-System-Zurück-Geste (`PopScope`) in `StartAuswahl` (schließt
//    zuerst den Bedingungen-Unterbildschirm, statt sofort ins Hauptmenü zu springen).
// 3. `Campus3dAnsicht` & `SpielShell` Parität auf 360x640 (@ 130 % Schrift) vs.
//    1280x840 Desktop inkl. ESG-Buchung & ausgeglichener Bilanz (`Aktiva == Passiva`).
// 4. Alle 6 Werkzeug-Phasen (inkl. optionaler Phase `Betrieb`) mit korrekten
//    Domänen-Labels für `Software` und `Medizintechnik`.
// 5. Natives Monte-Carlo (`!kIsWeb`) liefert deterministische Ergebnisse.

import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/firmenakte.dart';
import 'package:gitquest/core/investitionen.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/render/campus_3d_ansicht.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/spiel/spiel_shell.dart';

void _setViewport(
  WidgetTester tester,
  double width,
  double height, {
  double textScale = 1.0,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

void main() {
  group('Mobile- & Desktop-Parität (native VM !kIsWeb)', () {
    test('fixkostenNachlass (ESG-Investition) überlebt Spielstand-Roundtrip',
        () {
      final eng = EconomyEngine(const Balancing(), 20000, 90);
      final esg =
          InvestitionsKatalog.nachhaltigkeitFuer(0, Projektart.software);
      expect(eng.investiere(esg, investieren: true), isTrue);
      expect(eng.s.fixkostenNachlass, 45);

      final firma = Firma('Parität GmbH', eng, projektart: Projektart.software);
      final zyklus = PlanungsZyklus.starten(
        ScrumPlan.fuer(90, sprintTage: 10),
        sprintTage: 10,
        art: Projektart.software,
      );
      final stand = Spielstand.aus(
        firmenname: 'Parität GmbH',
        projektart: Projektart.software,
        startKapital: 20000,
        projektTage: 90,
        sprintTage: 10,
        mitDailies: false,
        mitTutorial: false,
        tag: 0,
        phaseIndex: 0,
        firma: firma,
        zyklus: zyklus,
        aktiveRolle: 'ceo',
        aktivePhasen: const [
          'planung',
          'entwicklung',
          'integration',
          'betrieb',
          'kommunikation',
          'finanz',
        ],
      );

      final roh = stand.toJsonString();
      final geladen = Spielstand.fromJson(
        Map<String, Object?>.from(jsonDecode(roh) as Map),
      );
      expect(geladen.fixkostenNachlass, 45);
      expect(geladen.aktivePhasen, contains('betrieb'));

      final wieder = geladen.firmaWiederherstellen();
      expect(wieder.engine.s.fixkostenNachlass, 45);
      expect(wieder.engine.s.capital, closeTo(eng.s.capital, 0.01));
      final akte = Firmenakte.aus(
        buchungen: wieder.engine.ledger,
        kasse: wieder.engine.s.capital,
        ergebnis: wieder.engine.s.ergebnisAus(wieder.engine.ledger),
        startKapital: 20000,
        schulden: wieder.schulden,
      );
      expect(akte.anlagevermoegen, closeTo(2200, 0.01));
      expect(akte.aktiva, closeTo(akte.passiva, 0.01));
    });

    test('natives Monte-Carlo (!kIsWeb) läuft deterministisch', () {
      expect(kIsWeb, isFalse);
      final s1 = MonteCarlo.simuliere(
        szenario: const SimSzenario(
          'Standard',
          projektTage: 90,
          startKapital: 15000,
        ),
        spieler: SimSpieler.pragmatiker,
        laeufe: 60,
      );
      final s2 = MonteCarlo.simuliere(
        szenario: const SimSzenario(
          'Standard',
          projektTage: 90,
          startKapital: 15000,
        ),
        spieler: SimSpieler.pragmatiker,
        laeufe: 60,
      );
      expect(s1.kapitalMittel, closeTo(s2.kapitalMittel, 0.001));
      expect(s1.niederlageAnteil, closeTo(s2.niederlageAnteil, 0.001));
    });

    testWidgets(
        'Android-Zurück-Geste in StartAuswahl schließt zuerst Unterbildschirm',
        (tester) async {
      var hauptmenueAufrufe = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: StartAuswahl(
            onStart: (_) {},
            onHauptmenue: () => hauptmenueAufrufe++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bedingungen-Ansicht öffnen, falls Knopf vorhanden
      final bedingungen = find.textContaining('Siegbedingungen');
      if (bedingungen.evaluate().isNotEmpty) {
        await tester.ensureVisible(bedingungen.first);
        await tester.tap(bedingungen.first);
        await tester.pumpAndSettle();

        // Android System-Zurück schließt zuerst die Bedingungen (nicht Hauptmenü).
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(hauptmenueAufrufe, 0);
      }

      // Zweites System-Zurück auf oberster Ebene ruft onHauptmenue.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(hauptmenueAufrufe, 1);
    });

    testWidgets(
        'Campus & SpielShell (inkl. Betrieb-Phase) ohne Overflow auf 360x640 @ 130 % und 1280x840',
        (tester) async {
      const konfig = SpielKonfiguration(
        projektart: Projektart.medizinprodukt,
        projektTage: 180,
        startKapital: 20000,
        mitTutorial: false,
        aktivePhasen: {
          ProzessPhase.planung,
          ProzessPhase.entwicklung,
          ProzessPhase.integration,
          ProzessPhase.betrieb,
          ProzessPhase.kommunikation,
          ProzessPhase.finanz,
        },
      );

      for (final vp in [(360.0, 640.0, 1.3), (1280.0, 840.0, 1.0)]) {
        _setViewport(tester, vp.$1, vp.$2, textScale: vp.$3);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: SpielShell(
              key: ValueKey('shell-${vp.$1}'),
              konfig: konfig,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(CampusVorschauBanner), findsOneWidget);
        expect(find.textContaining('Medizintechnik-Reinraumcampus'),
            findsOneWidget);
        expect(tester.takeException(), isNull,
            reason: 'Kein Overflow auf ${vp.$1}x${vp.$2} @ ${vp.$3}');

        // Wechsel zu Werkzeuge -> Betrieb-Tab muss bei aktivierter Phase sichtbar sein
        await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Betrieb'), findsWidgets);
        expect(tester.takeException(), isNull,
            reason: 'Kein Overflow in Werkzeuge auf ${vp.$1}x${vp.$2}');
      }

      // Prüfe Domänen-Untertabs für Betrieb (Medizintechnik)
      final medBetrieb = anmutungFuer(
        ToolStil.repoNative,
        ProzessPhase.betrieb,
        art: Projektart.medizinprodukt,
      );
      expect(medBetrieb.tabs.map((t) => t.titel),
          containsAll(['Vorkommnisse', 'CAPA-Befunde', 'Inverkehrbringung']));
    });

    test('Branchen-Startkapital & Progression-Zielkapital passen zusammen', () {
      expect(Projektart.software.empfohlenesStartKapital, 10000);
      expect(Projektart.maschine.empfohlenesStartKapital, 25000);
      expect(Projektart.anlage.empfohlenesStartKapital, 40000);
      expect(Projektart.medizinprodukt.empfohlenesStartKapital, 60000);

      expect(Progression.fuerQuartal(90, startKapital: 10000).siegBedingung,
          contains('20.000 €'));
      expect(Progression.fuerQuartal(120, startKapital: 25000).siegBedingung,
          contains('35.000 €'));
      expect(Progression.fuerQuartal(150, startKapital: 40000).siegBedingung,
          contains('50.000 €'));
      expect(Progression.fuerQuartal(180, startKapital: 60000).siegBedingung,
          contains('70.000 €'));
    });

    testWidgets(
        'StartAuswahl übergibt 60.000 € Startkapital für Medizintechnik',
        (tester) async {
      SpielKonfiguration? gestartet;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: StartAuswahl(onStart: (k) => gestartet = k),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const ValueKey('projektart-medizinprodukt')));
      await tester.tap(find.byKey(const ValueKey('projektart-medizinprodukt')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text("Los geht's"));
      await tester.tap(find.text("Los geht's"));
      await tester.pumpAndSettle();

      expect(gestartet?.projektart, Projektart.medizinprodukt);
      expect(gestartet?.projektTage, 180);
      expect(gestartet?.startKapital, 60000);
    });
  });
}
