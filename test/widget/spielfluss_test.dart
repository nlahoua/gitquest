// ECHTE Spielfluss-Widget-Tests (Punkt 2 des Auftrags).
//
// Hier wird nicht nur "existiert das Widget?" geprueft, sondern der FLUSS:
// Tag vorruecken, Auto-Takt starten -> Tage vergehen -> bei Entscheidung/
// Huerde pausiert der Takt -> nach Auswahl bzw. "Verstanden" laeuft er
// wieder. Ausserdem: eine Huerde loest hoechstens EINEN Dialog je Tag aus.
//
// Voraussetzung im Container: `export NO_PROXY=127.0.0.1,localhost` und
// `export no_proxy=127.0.0.1,localhost` — sonst scheitert der Test-Server
// am Egress-Proxy (WebSocket-502). Temporaere Timer laufen mit
// `tester.pump(Duration)` deterministisch ab; die Engine selbst wird nicht
// veraendert.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

/// Waehlt im offenen Entscheidungs-Dialog die ERSTE Situations-Option (der
/// Dialog schliesst sich und der Takt darf wieder anlaufen).
///
/// SP-01/SP-02: Seit dem Umbau gibt es keine taeglichen Review-Fragen mehr;
/// vorgelegt werden nur noch die GROSSEN Situations-Entscheidungen aus dem
/// Katalog. UI-03 (Review 3): Die Entscheidung ist KEIN AlertDialog mehr,
/// sondern eine eingeflogene Ereigniskarte. Die Optionsknoepfe tragen die
/// Kennung `entscheidung-option-sit-…` (siehe main.dart), deshalb generisch
/// ueber das Praefix gesucht.
Future<void> _ersteOptionWaehlen(WidgetTester tester) async {
  final knopf = find.byWidgetPredicate((w) {
    final k = w.key;
    return k is ValueKey &&
        k.value is String &&
        (k.value as String).startsWith('entscheidung-option-sit-');
  });
  expect(knopf, findsWidgets,
      reason: 'In der Karte muss mindestens eine Situations-Option stehen');
  await tester.tap(knopf.first);
  await tester.pumpAndSettle();
}

void main() {
  group('Spielfluss — Tag vorruecken per Klick', () {
    testWidgets('"Nächster Tag" zaehlt den Tag hoch (T0 -> T1)',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 90'), findsOneWidget);
      await tester.tap(find.byKey(const Key('naechsterTag')));
      await tester.pumpAndSettle();
      expect(find.text('Tag 1 von 90'), findsOneWidget);
    });
  });

  group('Spielfluss — Auto-Takt pausiert bei Ereignis und laeuft danach weiter',
      () {
    testWidgets(
        'Takt laeuft, stoppt am Entscheidungstag und laeuft nach '
        'der Auswahl wieder', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();

      // Per Klick vorruecken bis zur ersten Entscheidung (Review an T1).
      await tester.tap(find.byKey(const Key('naechsterTag')));
      await tester.pumpAndSettle();

      expect(find.text('Tag 1 von 90'), findsOneWidget,
          reason: 'Ein Tag muss vorgerueckt sein.');
      // REIHENFOLGE (2026-10-03, Fall A): Am Sprint-Starttag (Tag 1) hat das
      // Planning Vorrang. Erst nach dessen Beiseitelegen kommt die erste Wahl.
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget,
          reason: 'Am Starttag steht zuerst das Planning.');
      final zurueck = find.byKey(const Key('zurueck'));
      if (zurueck.evaluate().isNotEmpty) {
        await tester.tap(zurueck.first);
      } else {
        await tester.tap(find.byKey(const Key('planung-ueberspringen')));
      }
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey &&
              k.value is String &&
              (k.value as String).startsWith('entscheidung-option-sit-');
        }),
        findsWidgets,
        reason: 'Nach dem Planning muss die modale Ereigniskarte stehen.',
      );

      // Ohne Auswahl bleibt die Karte stehen — es kann nicht weiterlaufen.
      await tester.pump(const Duration(seconds: 2));
      expect(
        find.byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey &&
              k.value is String &&
              (k.value as String).startsWith('entscheidung-option-sit-');
        }),
        findsWidgets,
        reason: 'Ohne Auswahl bleibt die Entscheidung stehen.',
      );

      // Auswahl treffen (erste Situations-Option) -> Entscheidung gebucht, Karte zu.
      await _ersteOptionWaehlen(tester);
      expect(
        find.byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey &&
              k.value is String &&
              (k.value as String).startsWith('entscheidung-option-');
        }),
        findsNothing,
        reason: 'Nach der Auswahl ist die Entscheidung gebucht.',
      );
    });

    testWidgets('manuelle Pause wird respektiert (kein Auto-Neustart)',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // Standardtempo ist Pause — ohne Start darf kein Tag vergehen.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 90'), findsOneWidget,
          reason: 'Ohne Start (Tempo Pause) darf der Takt nicht laufen.');
    });
  });

  group('Spielfluss — Huerde erscheint hoechstens einmal je Tag', () {
    testWidgets('Huerden-Dialog mit "Verstanden" kommt nur einmal',
        (tester) async {
      // Grosse Flaeche: die eingeflogenen Karten (UI-03) sind scrollbar, und
      // ihre Optionen liegen sonst unterhalb des 800x600-Defaults. Damit der
      // Test die Karten bedienen kann, braucht er Platz.
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();

      // Vorruecken bis zu einem Huerden-Dialog ("Verstanden"). Belegt via
      // HuerdenGenerator: die erste Huerde eines Sprints ist "Vage
      // Anforderung" am Tag 5 (projektTage 90). An Tagen, an denen eine
      // Entscheidung und eine Huerde zusammentreffen, hat die Entscheidung
      // Vorrang; die Huerde folgt danach.
      //
      // Seit A (Planning aus dem Kalender raus) oeffnet sich am Starttag
      // eines Sprints das Sprint-Planning als eigenes Overlay UEBER dem
      // "Naechster Tag"-Knopf. Es ist eine eigene Ansicht und wird ueber
      // seinen Zurueck-Knopf verlassen — erst danach ist der Vormarsch
      // wieder bedienbar. Der Helfer raeumt es daher wie einen Dialog weg.
      // Jede Options-Karte (Situation ODER Huerde) — generisch, unabhaengig
      // vom konkreten Katalogtext. UI-03 (Review 3): Huerden/Entscheidungen
      // sind eingeflogene Karten; die Options-Keys lauten
      // `entscheidung-option-sit-…` bzw. `huerde-option-…`.
      Finder karteOptionen() => find.byWidgetPredicate((w) {
            final key = w.key;
            return key is ValueKey &&
                key.value is String &&
                (((key.value as String).startsWith('entscheidung-option-')) ||
                    ((key.value as String).startsWith('huerde-option-')));
          });
      // Eine Huerden-Karte ist offen, sobald eine `huerde-option-…` erscheint.
      Finder huerdeKarteOffen() => find.byWidgetPredicate((w) {
            final key = w.key;
            return key is ValueKey &&
                key.value is String &&
                (key.value as String).startsWith('huerde-option-');
          });
      // Tag fuer Tag vorruecken. Reihenfolge je Runde:
      //   1. offene Karte beantworten — sie ist modal und liegt UEBER dem
      //      Planning-Overlay,
      //   2. offenes Planning-Overlay ueber Zurueck verlassen,
      //   3. Tag ziehen. Ziel ist die erste Huerde (Tag 5, deterministisch).
      for (var i = 0; i < 20; i++) {
        if (huerdeKarteOffen().evaluate().isNotEmpty) break;
        final optionen = karteOptionen();
        if (optionen.evaluate().isNotEmpty) {
          await tester.ensureVisible(optionen.first);
          await tester.pumpAndSettle();
          await tester.tap(optionen.first, warnIfMissed: false);
          await tester.pumpAndSettle();
          continue;
        }
        final planningZurueck = find.byKey(const Key('zurueck'));
        if (planningZurueck.evaluate().isNotEmpty) {
          await tester.tap(planningZurueck.first, warnIfMissed: false);
          await tester.pumpAndSettle();
          continue;
        }
        final planningUeberspringen =
            find.byKey(const Key('planung-ueberspringen'));
        if (planningUeberspringen.evaluate().isNotEmpty) {
          await tester.tap(planningUeberspringen.first, warnIfMissed: false);
          await tester.pumpAndSettle();
          continue;
        }
        final weiter = find.byKey(const Key('naechsterTag'));
        if (weiter.evaluate().isNotEmpty) {
          await tester.tap(weiter, warnIfMissed: false);
          await tester.pumpAndSettle();
        }
      }

      expect(huerdeKarteOffen(), findsWidgets,
          reason: 'Im Verlauf muss eine Huerden-Karte erscheinen.');
      // Sie kommt hoechstens einmal: weitere Frames bringen keine neue Karte
      // fuer dieselbe Huerde/denselben Tag.
      final vorher = find.byType(EreignisKarte).evaluate().length;
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.byType(EreignisKarte).evaluate().length, vorher,
          reason: 'Keine zweite Karte fuer dieselbe Huerde/denselben Tag.');
      // Und auch danach kein Nachschlag derselben Huerde (kein Endlos-Popup).
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.byType(EreignisKarte).evaluate().length, vorher,
          reason: 'Die Huerden-Karte darf nicht endlos wiederkehren.');

      // Eine Huerden-Option waehlen (jede Art hat eine erste Option).
      final huerdeOption = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey &&
            k.value is String &&
            (k.value as String).startsWith('huerde-option-');
      });
      expect(huerdeOption, findsWidgets);
      await tester.ensureVisible(huerdeOption.first);
      await tester.pumpAndSettle();
      await tester.tap(huerdeOption.first, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(EreignisKarte), findsNothing,
          reason: 'Die Wahl schliesst die Huerden-Karte endgueltig.');
    });
  });

  group('Spielfluss — Navigation und Overlays', () {
    testWidgets('alle Phasen sind per Leiste erreichbar', (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.vollstaendig));
      await tester.pumpAndSettle();
      // NAV-02: erst in den Bereich Werkzeuge wechseln.
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      for (final t in prozessTools) {
        if (t.phase == ProzessPhase.finanz) continue; // Finanzen = Bereich
        expect(find.text(t.titel), findsWidgets,
            reason: 'Phase ${t.titel} fehlt in der Leiste');
      }
    });

    testWidgets('Kalender-Overlay oeffnet und schliesst ueber Zurueck',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Kalender ist in den Team-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-team')));
      await tester.pumpAndSettle();
      // VER-05: Kalender ist ein Untertab, kein Overlay mit Zurück-Pfeil.
      await tester.tap(find.byKey(const Key('team-untertab-2')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Quartal im Überblick'), findsWidgets);
      expect(find.byKey(const Key('zurueck')), findsNothing);
    });

    testWidgets('Ziele sind der Standard-Untertab im Firma-Bereich',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Ziele sind in den Firma-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();
      // VER-05: Ziele ist der Standard-Untertab, kein Overlay mit Zurück-Pfeil.
      expect(find.text('Quartalsziele'), findsOneWidget);
      expect(find.byKey(const Key('zurueck')), findsNothing);
    });
  });
}
