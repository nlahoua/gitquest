// FIX-04: „Sprint 1 planen“ führt ins echte Planning.
//
// Abnahmekriterium:
// Widget-Test: Tag 0, Tipp auf „Sprint 1 planen“, danach ist
// vorschlag-uebernehmen ohne Weiter-Tipp erreichbar.
// Werkzeuge › Planung › Sprint zeigt dasselbe Planning mit seinen Knöpfen,
// solange es offen ist.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

Widget _app([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

void main() {
  group('FIX-04 — Sprint 1 planen an Tag 0', () {
    testWidgets(
        'Tipp auf „Sprint 1 planen“ an Tag 0 öffnet Planning mit Vorschlag-Knopf',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // Tag 0: Heute-Karte zeigt "Sprint 1 planen"
      final planenKnopf = find.byKey(const Key('heute-hauptaktion'));
      expect(planenKnopf, findsOneWidget);
      expect(find.text('Sprint 1 planen'), findsOneWidget);

      // Tipp auf "Sprint 1 planen" OHNE vorherigen Weiter-Tipp
      await tester.tap(planenKnopf);
      await tester.pumpAndSettle();

      // vorschlag-uebernehmen ist sofort erreichbar
      final vorschlagFinder = find.byKey(const Key('vorschlag-uebernehmen'));
      expect(vorschlagFinder, findsAtLeastNWidgets(1));

      // Tipp auf "Vorschlag übernehmen" füllt den Sprint (oberstes aktives Widget)
      await tester.tap(vorschlagFinder.last);
      await tester.pumpAndSettle();

      // "Sprint starten" ist erreichbar und antippbar
      final startKnopf = find.byKey(const Key('planung-abschliessen'));
      expect(startKnopf, findsAtLeastNWidgets(1));
      await tester.tap(startKnopf.last);
      await tester.pumpAndSettle();

      // Nach Abschluss zurück im Büro, Planning abgeschlossen
      expect(find.byKey(const Key('heute-karte')), findsOneWidget);
    });

    testWidgets(
        'Werkzeuge › Planung › Sprint zeigt Planning mit Knöpfen, solange offen',
        (tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      // Wechsel zu Werkzeuge
      final werkzeugeTab = find.byKey(const Key('bereich-werkzeuge'));
      expect(werkzeugeTab, findsOneWidget);
      await tester.tap(werkzeugeTab);
      await tester.pumpAndSettle();

      // Wechsel zum Untertab "Sprint"
      final sprintTab = find.byKey(const Key('tab-sprint'));
      if (sprintTab.evaluate().isNotEmpty) {
        await tester.tap(sprintTab.first);
        await tester.pumpAndSettle();
      }

      // "Das Planning ist abgeschlossen" darf NICHT angezeigt werden
      expect(find.text('Das Planning ist abgeschlossen.'), findsNothing);

      // Knöpfe müssen vorhanden sein
      expect(find.byKey(const Key('vorschlag-uebernehmen')),
          findsAtLeastNWidgets(1));
      expect(find.byKey(const Key('planung-abschliessen')),
          findsAtLeastNWidgets(1));
    });
  });
}
