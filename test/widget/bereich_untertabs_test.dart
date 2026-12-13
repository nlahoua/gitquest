// VER-05: Team und Firma sind echte Bereiche mit Untertabs.
//
// Abnahme: Ein Widget-Test tippt jeden der acht Untertabs an und findet
// seinen Key; kein `UnterKopf` mit Zurück-Pfeil auf Bereichsebene.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

Widget _huelle() => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: const SpielShell(konfig: SpielKonfiguration.schnell),
    );

void main() {
  testWidgets('Team-Bereich hat vier Untertabs und keinen Zurück-Pfeil',
      (tester) async {
    await tester.pumpWidget(_huelle());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bereich-team')));
    await tester.pumpAndSettle();

    // Die vier Team-Untertabs sind vorhanden und antippbar.
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('team-untertab-$i')), findsOneWidget,
          reason: 'Team-Untertab $i fehlt');
    }
    // Kein Zurück-Pfeil auf Bereichsebene.
    expect(find.byKey(const Key('zurueck')), findsNothing);

    // Antippen wechselt den Inhalt: Regeln zeigt die Regel-Leiste.
    await tester.tap(find.byKey(const Key('team-untertab-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('team-regel-leiste')), findsOneWidget);
    expect(find.byKey(const Key('team-regel-merge')), findsOneWidget);

    // Kalender zeigt den Scrum-Kalender.
    await tester.tap(find.byKey(const Key('team-untertab-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Quartal im Überblick'), findsWidgets);

    // Zeremonien zeigt die kommenden Termine.
    await tester.tap(find.byKey(const Key('team-untertab-3')));
    await tester.pumpAndSettle();
    expect(find.text('Zeremonien'), findsWidgets);

    // Zurück zur Besetzung.
    await tester.tap(find.byKey(const Key('team-untertab-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('team-aenderungen')), findsOneWidget);
  });

  testWidgets('Firma-Bereich hat vier Untertabs und keinen Zurück-Pfeil',
      (tester) async {
    await tester.pumpWidget(_huelle());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bereich-firma')));
    await tester.pumpAndSettle();

    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('firma-untertab-$i')), findsOneWidget,
          reason: 'Firma-Untertab $i fehlt');
    }
    expect(find.byKey(const Key('zurueck')), findsNothing);

    // Ziele (Standard).
    expect(find.text('Quartalsziele'), findsOneWidget);

    // Analyse.
    await tester.tap(find.byKey(const Key('firma-untertab-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('analyse-liste')), findsOneWidget);

    // Prognose (Simulation).
    await tester.tap(find.byKey(const Key('firma-untertab-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Simulation'), findsWidgets);

    // Einstellungen.
    await tester.tap(find.byKey(const Key('firma-untertab-3')));
    await tester.pumpAndSettle();
    expect(find.text('Einstellungen'), findsWidgets);
  });
}
