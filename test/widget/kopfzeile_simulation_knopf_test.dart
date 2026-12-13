// AN-03: Der Simulations-MODUS ist nicht mehr in der Kopfzeile, sondern im
// Menue (hier: in den Einstellungen) erreichbar.
//
// WARUM DER FRUEHERE TEST ERSETZT WURDE:
//   Bis AN-03 verlangte dieser Test, dass der Simulations-Knopf in der
//   Kopfzeile auf 360 px sichtbar und klickbar ist. AN-03 verschiebt den
//   eigenen Modus bewusst AUS der Kopfzeile: die Simulation wird jetzt an
//   drei Stellen BERAET (Planning, Teamwahl, Situation mit Chance), und der
//   eigene Modus bleibt fuer Lehre und Neugier — im Menue, nicht in der
//   Leiste ueber dem Spiel. Der Test haelt daher JETZT fest:
//     1. Der Kopfzeilen-Knopf ist WEG (die Kopfzeile ist entlastet).
//     2. Der Modus ist aus dem Menue (Einstellungen) erreichbar und oeffnet
//        das volle Simulations-Overlay.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

void main() {
  testWidgets('AN-03: der Simulations-Knopf ist NICHT mehr in der Kopfzeile',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
    await tester.pumpAndSettle();

    // Der eigene Modus hat den Platz in der Kopfzeile abgegeben.
    expect(find.byKey(const Key('simulation-knopf')), findsNothing,
        reason: 'Der Kopfzeilen-Knopf muss seit AN-03 verschwunden sein');
  });

  testWidgets(
      'AN-03: der Modus ist aus dem Menue erreichbar und oeffnet '
      'das Simulations-Overlay', (tester) async {
    // WARUM HOCH: Die Einstellungen sind eine lange ListView; die
    // Simulations-Karte steht unten und wird erst gebaut, wenn sie in den
    // sichtbaren Bereich kommt. Ein hoher Test-Rahmen bringt sie ins Bild.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
    await tester.pumpAndSettle();

    // Das Menue ist der Einstellungen-Untertab im Firma-Bereich —
    // dort sitzt seit AN-03 die Karte fuer den eigenen Modus.
    await tester.tap(find.byKey(const Key('bereich-firma')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('firma-untertab-3')));
    await tester.pumpAndSettle();

    final karte = find.byKey(const Key('menue-simulation'));
    expect(karte, findsOneWidget, reason: 'Simulations-Karte fehlt im Menue');

    // Die Karte muss erreichbar sein — ggf. dorthin scrollen.
    await tester.ensureVisible(karte);
    await tester.pumpAndSettle();

    final knopf = find.byKey(const Key('simulation-modus-oeffnen'));
    expect(knopf, findsOneWidget);
    await tester.tap(knopf);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('simulation')), findsOneWidget);
    expect(find.text('Monte-Carlo-Simulation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
