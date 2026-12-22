import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/campus_katalog.dart';
import 'package:gitquest/core/campus_lagebild.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/investitionen.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/render/campus_3d_ansicht.dart';
import 'package:gitquest/spiel/spiel_shell.dart';

void _setWindow(
  WidgetTester tester, {
  double width = 1280,
  double height = 840,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

Firma _testFirma(Projektart art) => Firma(
      'CampusTest',
      EconomyEngine(const Balancing(), 25000, 90, art),
      dayOf90: 2,
      projektart: art,
    );

void main() {
  testWidgets(
      'Campus3dAnsicht rendert alle 4 Branchen ohne Overflow (360x640 @ 130 % und 1280x840)',
      (tester) async {
    for (final groesse in [(360.0, 640.0, 1.3), (1280.0, 840.0, 1.0)]) {
      _setWindow(tester, width: groesse.$1, height: groesse.$2);
      for (final art in Projektart.values) {
        final f = _testFirma(art);
        final snap = CampusLagebildRechner.berechne(firma: f, tag: 2);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(groesse.$3),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Campus3dAnsicht(
                snapshot: snap,
                verfuegbaresKapital: f.kapital,
                animiert: false,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          tester.takeException(),
          isNull,
          reason:
              'Kein Overflow für ${art.name} bei ${groesse.$1}x${groesse.$2}',
        );
        expect(find.byKey(const Key('campus-3d-ansicht')), findsOneWidget);
      }
    }
  });

  testWidgets(
      'Pin-Auswahl öffnet KPI-Karte mit 4 Basis-KPIs, Deep-Link und ESG-CTA funktionieren',
      (tester) async {
    _setWindow(tester, width: 1280, height: 840);
    final f = _testFirma(Projektart.software);
    final snap = CampusLagebildRechner.berechne(
      firma: f,
      tag: 2,
      gezogeneStoryIds: {'architektur'},
      sprintKapazitaet: 20,
      sprintGezogenePunkte: 14,
    );
    CampusZielArt? ziel;
    Investition? investiert;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Campus3dAnsicht(
            snapshot: snap,
            verfuegbaresKapital: f.kapital,
            animiert: false,
            onZielGewaehlt: (z) => ziel = z,
            onInvestieren: (inv) => investiert = inv,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    // KPI-Karte zeigt alle 4 Basis-KPIs
    expect(find.byKey(const Key('campus-kpi-karte')), findsOneWidget);
    expect(find.text('Auslastung'), findsOneWidget);
    expect(find.text('Zeitplan-Delta'), findsOneWidget);
    expect(find.text('Störungen'), findsOneWidget);
    expect(find.text('Fluktuation'), findsOneWidget);

    // Deep-Link CTA löst onZielGewaehlt aus
    final zielKnopf = find.byKey(const Key('campus-gewerk-ziel-knopf'));
    await tester.ensureVisible(zielKnopf);
    await tester.tap(zielKnopf);
    await tester.pump();
    expect(ziel, isNotNull);

    // ESG-Gewerk auswählen und Ausbau-CTA prüfen
    final esgChip = find.byKey(const Key('campus-chip-sw-esg'));
    await tester.ensureVisible(esgChip);
    await tester.tap(esgChip);
    await tester.pump(const Duration(milliseconds: 100));

    final esgKnopf = find.byKey(const Key('campus-esg-investieren-knopf'));
    expect(esgKnopf, findsOneWidget);
    await tester.ensureVisible(esgKnopf);
    await tester.tap(esgKnopf);
    await tester.pump();
    expect(investiert, isNotNull);
    expect(investiert!.art, InvestitionsArt.nachhaltigkeit);
  });

  testWidgets(
      'SpielShell: Hero-Campus öffnet Modal mit 3D-Campus und Team-Raum-Tab',
      (tester) async {
    _setWindow(tester, width: 1280, height: 840);
    await tester.pumpWidget(
      const MaterialApp(
        home: SpielShell(konfig: SpielKonfiguration.schnell),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    final hero = find.byKey(const Key('dashboard-campus-oeffnen'));
    expect(hero, findsOneWidget);
    await tester.tap(hero);
    // Zwei Pump-Schritte statt pumpAndSettle (laufender Campus-Ticker).
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const Key('campus-3d-ansicht')), findsOneWidget);

    // Umschalten auf Team-Raum erhält die bestehende BueroAnsicht (Pflanze)
    await tester.tap(find.byKey(const Key('buero-modus-teamraum')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('buero-easter-egg-pflanze')), findsOneWidget);
  });
}
