// Tests fuer #114 — Projektende mit Abschluss; Report, Berater und
// Einstellungen sind im Spiel erreichbar.
//
// Vorher endete das Spiel ohne Auswertung: der Knopf zeigte "Release steht!"
// und war deaktiviert. abschluss.dart, berater.dart, settings_skin.dart und
// token_speicher.dart waren gebaut und getestet, aber aus lib/main.dart nicht
// erreichbar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

/// Beantwortet eine offene Entscheidung. Seit den Spaß-Strategien (#121)
/// oeffnet sich alle paar Tage eine MODALE Karte, die den Weiter-Knopf
/// verdeckt. Ohne Antwort staut sich der Tageslauf und der Abschluss wird
/// nie erreicht. Hier wird jeweils die ERSTE Option geklickt (die Wahl
/// selbst ist nicht Pruefgegenstand dieses Tests).
///
/// UI-03 (Review 3): die Entscheidung/Huerde ist eine [EreignisKarte], kein
/// AlertDialog — gesucht wird daher generisch nach jedem Button in der Karte
/// bzw. nach den Options-Keys.
Future<void> _entscheidungBeantworten(WidgetTester tester) async {
  final karte = find.byType(EreignisKarte);
  if (karte.evaluate().isEmpty) return;
  final option = find.descendant(
    of: karte,
    matching: find.byWidgetPredicate(
      (w) =>
          w is ElevatedButton ||
          w is OutlinedButton ||
          w is TextButton ||
          // Welle 9 (AAA-VIS-08): Die Rettungs-Optionen (Insolvenz-Karte)
          // sind jetzt Kit-[SpielKnopf] statt Material-TextButtons. Ohne
          // diesen Zweig findet der Helfer die Option nicht mehr und der
          // Tageslauf staut sich an der Insolvenz-Karte.
          w is SpielKnopf ||
          (w.key is ValueKey &&
              ((w.key as ValueKey).value is String) &&
              (((w.key as ValueKey).value as String)
                      .startsWith('huerde-option-') ||
                  ((w.key as ValueKey).value as String)
                      .startsWith('entscheidung-option-'))),
    ),
  );
  if (option.evaluate().isEmpty) return;
  await tester.tap(option.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Verlaesst das Sprint-Planning-Overlay (A), falls es offen ist. Seit A
/// oeffnet es sich am Starttag JEDES Sprints (Tag 1, 11, 21, ...) als eigenes
/// Overlay UEBER dem "Naechster Tag"-Knopf. Ohne dieses Wegklicken staut
/// sich der Tageslauf an Tag 11 und das Projektende wird nie erreicht.
Future<void> _planungVerlassen(WidgetTester tester) async {
  final zurueck = find.byKey(const Key('zurueck'));
  if (zurueck.evaluate().isEmpty) return;
  await tester.tap(zurueck.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}

void main() {
  group('#114 Einstellungen sind aus dem Spiel erreichbar', () {
    testWidgets('Zahnrad in der Kopfzeile oeffnet die Einstellungen',
        (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
      await tester.pumpAndSettle();

      // NAV-03: Einstellungen sind in den Bereich Firma gewandert.
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();

      // VER-05: Einstellungen sind ein Untertab des Firma-Bereichs.
      await tester.tap(find.byKey(const Key('firma-untertab-3')));
      await tester.pumpAndSettle();

      // UX-11: Im Spiel nur Spieleinstellungen (kein Berater/Base-URL).
      expect(find.text('Base-URL'), findsNothing);
      expect(find.text('Animationen an'), findsOneWidget);

      // Und wieder zurueck ins Spiel: den Bereich wechseln.
      await tester.tap(find.byKey(const Key('bereich-buero')));
      await tester.pumpAndSettle();
      expect(find.text('Base-URL'), findsNothing);
      expect(find.text('Weiter'), findsOneWidget);
    });
  });

  group('#114 Projektende oeffnet den Abschluss-Report', () {
    testWidgets('nach dem letzten Tag ist der Report sichtbar', (tester) async {
      // Grosse Flaeche: der Report ist lang (Ergebnis, Kostenblock,
      // Beratung, Lehren) und die Entscheidungs-Dialoge brauchen Platz.
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester
          .pumpWidget(_huelle(const SpielKonfiguration(projektTage: 40)));
      await tester.pumpAndSettle();

      int klicks = 0;
      while (klicks < 400) {
        if (find.text('Projektabschluss').evaluate().isNotEmpty) break;
        await _entscheidungBeantworten(tester);
        await _planungVerlassen(tester);
        // Am Projektende wechselt der Knopf den TEXT zu "Abschluss ansehen",
        // behaelt aber den Key `naechsterTag`. Deshalb ueber den KEY pruefen —
        // die alte Textsuche ("Naechster Tag") brach hier ab und der
        // Abschluss wurde nie geoeffnet.
        if (find.byKey(const Key('naechsterTag')).evaluate().isEmpty) break;
        await tester.tap(find.byKey(const Key('naechsterTag')),
            warnIfMissed: false);
        await tester.pumpAndSettle();
        klicks++;
      }

      expect(find.text('Projektabschluss'), findsOneWidget);
      // Ergebnis, Verzug und eine Beratung sind da.
      expect(find.textContaining('Ergebnis'), findsWidgets);
      expect(find.textContaining('Verzug:'), findsWidgets);
      expect(find.text('Beratung'), findsOneWidget);
      // Eine offene Entscheidung kann den Report ueberdecken und jede
      // Scroll-Geste abfangen — erst beantworten.
      await _entscheidungBeantworten(tester);
      // Mindestens eine Lehre (Lehren-Kopf existiert immer). Die Lehren
      // stehen unten in der Report-ListView — dorthin scrollen. Die
      // ListView der Abschluss-Ansicht ist die EINZIGE im Report.
      // NICHT auf das Zentrum der ListView ziehen: dort liegt der schwebende
      // Takt-Knopf (FAB) und faengt die Geste ab. Daher links oben ziehen.
      var lehrenGefunden = false;
      for (int i = 0; i < 8 && !lehrenGefunden; i++) {
        if (find.text('Lehren').evaluate().isNotEmpty) {
          lehrenGefunden = true;
          break;
        }
        await tester.dragFrom(
          const Offset(100, 120),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('Lehren'), findsOneWidget);

      // Zurueck ins Spiel ist moeglich. Eine offene Entscheidung kann den
      // Zurueck-Knopf verdecken — erst beantworten.
      await _entscheidungBeantworten(tester);
      await tester.tap(find.byKey(const Key('zurueck')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Projektabschluss'), findsNothing);
    });
  });
}
