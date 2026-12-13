// Widget-Tests: Splash und Hauptmenue (PROF-01 / P1+P2).
//
// WARUM DIESE TESTS:
//   Die App startet seit PROF-01 NICHT mehr in die Startauswahl, sondern
//   zeigt zuerst einen kurzen Marken-Splash und danach ein Hauptmenue. Diese
//   Tests halten den neuen Einstieg fest:
//     * der Splash erscheint und verschwindet wieder,
//     * das Menue zeigt seine Eintraege,
//     * "Neues Spiel" fuehrt in die Startauswahl,
//     * "Spiel fortsetzen" erscheint NUR, wenn ein offener Stand existiert,
//     * "Abschluss ansehen" erscheint NUR bei einem beendeten Stand (SE-06).
//
// DETERMINISMUS (SIM-01): Der Splash rechnet nichts; die Tests warten nur
// auf seinen Callback. Kein Echtzeit-DateTime, keine Zufallswerte.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/hauptmenue.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/render/splash.dart';

/// Pumpt begrenzt, bis [ziel] im Baum ist (oder das Zeitlimit greift).
/// Noetig fuer CommitCoApp: der Splash hat einen AnimationController
/// (Dauerschleife), `pumpAndSettle` liefe in den Timeout.
Future<void> _pumpBis(WidgetTester tester, Finder ziel) async {
  for (int i = 0; i < 80; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (ziel.evaluate().isNotEmpty) return;
  }
}

Widget _echteApp({SpielstandSpeicher? speicher}) =>
    CommitCoApp(spielstandSpeicher: speicher ?? SpeicherImSpeicher());

void main() {
  group('Splash — Grundverhalten', () {
    testWidgets('zeigt Markenname und Claim', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: SplashAnsicht(onFertig: () {}),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Commit & Co.'), findsOneWidget);
      expect(find.text('Euer Repo ist eine Firma.'), findsOneWidget);
      // Das Markenmotiv (geometrisch, kein Asset) ist da.
      expect(find.byType(MarkenMotiv), findsOneWidget);
    });

    testWidgets('meldet sich genau einmal, wenn der Aufbau durch ist',
        (tester) async {
      var fertig = 0;
      await tester.pumpWidget(MaterialApp(
        home: SplashAnsicht(
          dauer: const Duration(milliseconds: 300),
          onFertig: () => fertig++,
        ),
      ));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(fertig, 1);
      // Kein zweiter Ruf nach weiterem Pumpen.
      await tester.pump(const Duration(milliseconds: 200));
      expect(fertig, 1);
    });
  });

  group('Hauptmenue — Eintraege', () {
    testWidgets('zeigt alle Kern-Eintraege ohne Stand', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        home: Hauptmenue(
          onNeuesSpiel: () {},
          onEinstellungen: () {},
          onUeber: () {},
          onFreischaltungen: () {},
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Commit & Co.'), findsOneWidget);
      expect(find.text('Neues Spiel'), findsOneWidget);
      expect(find.text('Einstellungen'), findsOneWidget);
      expect(find.text('Über / Version'), findsOneWidget);
      expect(find.text('Freischaltungen'), findsOneWidget);
      // Ohne Stand: kein Fortsetzen, kein Abschluss.
      expect(find.text('Spiel fortsetzen'), findsNothing);
      expect(find.text('Abschluss ansehen'), findsNothing);
    });

    testWidgets('zeigt Fortsetzen und Abschluss, wenn gesetzt', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        home: Hauptmenue(
          onNeuesSpiel: () {},
          onFortsetzen: () {},
          onAbschluss: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Spiel fortsetzen'), findsOneWidget);
      expect(find.text('Abschluss ansehen'), findsOneWidget);
    });

    testWidgets('Kacheln rufen ihre Callbacks', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      var neu = 0;
      await tester.pumpWidget(MaterialApp(
        home: Hauptmenue(onNeuesSpiel: () => neu++),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menue-neues-spiel')));
      await tester.pumpAndSettle();
      expect(neu, 1);
    });
  });

  group('Einstieg über die echte App (Splash -> Menue -> Auswahl)', () {
    testWidgets('Splash erscheint und verschwindet, dann kommt das Menue',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_echteApp());
      // Zuerst der Splash (ein Frame nach dem Laden).
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(SplashAnsicht), findsOneWidget);

      // Nach dem Aufbau: das Menue.
      await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));
      expect(find.byType(SplashAnsicht), findsNothing);
      expect(find.text('Neues Spiel'), findsOneWidget);
    });

    testWidgets('"Neues Spiel" fuehrt zur Startauswahl', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));
      await tester.tap(find.byKey(const Key('menue-neues-spiel')));
      await tester.pumpAndSettle();

      expect(find.text("Los geht's"), findsOneWidget);
      expect(find.text('Firma einrichten'), findsOneWidget);
    });

    testWidgets('ohne Stand gibt es kein Fortsetzen im Menue', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));
      expect(find.byKey(const Key('menue-fortsetzen')), findsNothing);
    });
  });
}
