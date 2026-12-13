// Widget-Tests fuer den Simulationsmodus (SIM-MC-01).
//
// Sie pruefen die BEDIENUNG, nicht die Statistik (die deckt
// monte_carlo_test.dart ab): die Auswahl von Szenario/Spieler, das Starten
// und dass die drei Aussagen (Ausgang, Kapital, Ueberleben) danach sichtbar
// sind.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/render/simulation_skin.dart';

Widget _huelle(Widget child) => MaterialApp(
      home: Scaffold(body: child),
    );

/// Wartet, bis der RECHEN-ISOLATE fertig ist (SIM-MC-03).
///
/// WARUM kein blosses pumpAndSettle: Seit der Umbau auf einen separaten
/// Thread laeuft die Rechnung echt asynchron — pumpAndSettle wartet nur auf
/// Animationen, nicht auf den Isolate. Wir pumpen daher, bis das Ergebnis
/// da ist (der Fortschrittsbalken verschwindet) oder das Zeitlimit greift.
Future<void> _rechnenAbwarten(WidgetTester tester) async {
  // Der Isolate meldet in ECHTER Zeit — wir muessen die Event-Loop laufen
  // lassen, nicht nur Frames pumpen. runAsync gibt dem Test die reale Uhr
  // und laesst den SendPort feuern.
  for (var i = 0; i < 200; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    if (find.byKey(const Key('sim-urteil')).evaluate().isNotEmpty) break;
  }
  // Noch Frames pumpen, damit das Endergebnis gezeichnet ist.
  for (var j = 0; j < 10; j++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
}

void main() {
  final szenarien = [
    const SimSzenario('Aktuell', projektTage: 30),
    const SimSzenario('Knapp',
        startKapital: 8000, startQualitaet: 45, projektTage: 30),
  ];

  testWidgets('zeigt Kopf, Auswahl und Platzhalter vor dem Start',
      (tester) async {
    await tester.pumpWidget(_huelle(SimulationSkin(
      szenarien: szenarien,
      standardSzenario: szenarien.first,
      laeufe: 15,
    )));
    expect(find.byKey(const Key('simulation')), findsOneWidget);
    expect(find.text('Monte-Carlo-Simulation'), findsOneWidget);
    expect(find.byKey(const Key('sim-starten')), findsOneWidget);
    // Vor dem Start: kein Urteil, aber der Platzhalter.
    expect(find.byKey(const Key('sim-urteil')), findsNothing);
  });

  testWidgets('nach dem Start erscheinen die drei Aussagen', (tester) async {
    await tester.pumpWidget(_huelle(SimulationSkin(
      szenarien: szenarien,
      standardSzenario: szenarien.first,
      laeufe: 15,
    )));
    await tester.tap(find.byKey(const Key('sim-starten')));
    await _rechnenAbwarten(tester);

    expect(find.byKey(const Key('sim-urteil')), findsOneWidget);
    expect(find.byKey(const Key('sim-ausgang')), findsOneWidget);
    expect(find.byKey(const Key('sim-kapital')), findsOneWidget);
    // Die drei Ausgangs-Beschriftungen sind sichtbar.
    expect(find.text('Sieg'), findsOneWidget);
    expect(find.text('Niederlage'), findsOneWidget);
    // Der Ueberlebens-Graph liegt weiter unten — hinscrollen.
    await tester.scrollUntilVisible(
      find.byKey(const Key('sim-ueberleben')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('sim-ueberleben')), findsOneWidget);
  });

  testWidgets('Szenario- und Spielerwahl sind bedienbar', (tester) async {
    await tester.pumpWidget(_huelle(SimulationSkin(
      szenarien: szenarien,
      standardSzenario: szenarien.first,
      laeufe: 12,
    )));
    // Szenario wechseln.
    await tester.tap(find.byKey(const Key('sim-szenario-Knapp')));
    await tester.pumpAndSettle();
    // Spielertyp wechseln.
    await tester.tap(find.byKey(const Key('sim-spieler-rusher')));
    await tester.pumpAndSettle();
    // Starten — es darf nicht abstuerzen.
    await tester.tap(find.byKey(const Key('sim-starten')), warnIfMissed: false);
    await _rechnenAbwarten(tester);
    expect(find.byKey(const Key('sim-urteil')), findsOneWidget);
  });

  testWidgets('kein RenderFlex-Overflow auf Handybreite', (tester) async {
    tester.view.physicalSize = const Size(390, 844); // Pixel-artige Breite
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_huelle(SimulationSkin(
      szenarien: szenarien,
      standardSzenario: szenarien.first,
      laeufe: 20,
    )));
    await tester.tap(find.byKey(const Key('sim-starten')));
    await _rechnenAbwarten(tester);
    expect(tester.takeException(), isNull);
  });
}
