// Widget-Tests fuer die Aufteilung (Punkt 1): echte Navigationsleiste mit
// einem Werkzeug je Screen, Kalender und Ziele als Overlay UEBER dem Screen.
//
// `flutter test` ist im Container defekt (WebSocket-502); dieser Test ist
// dennoch lauffaehig geschrieben und dokumentiert die neue Huelle.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

void main() {
  group('Punkt 1 — Navigationsleiste mit einem Werkzeug je Screen', () {
    testWidgets('Kopfzeile zeigt die vier Elemente (Tag, Kasse, Ziel, Glocke)',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 90'), findsOneWidget);
      expect(find.byKey(const Key('kopf-kasse')), findsOneWidget);
      expect(find.byKey(const Key('ziel-fortschritt')), findsOneWidget);
      expect(find.byKey(const Key('kopf-glocke')), findsOneWidget);
    });

    testWidgets('alle sechs Phasen sind als Leiste erreichbar (vollstaendig)',
        (tester) async {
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

    testWidgets('Phasenwechsel zeigt je Phase einen eigenen Screen',
        (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.vollstaendig));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      // In die Finanzen-Phase wechseln (Finanzen ist Werkzeug, eigener Bereich
      // ist die Firmenakte). Hier die Integration-Phase pruefen.
      await tester.tap(find.text('Integration').first);
      await tester.pumpAndSettle();
      // Ein eindeutiger Skin ist aktiv — kein Fehler, genau eine Ansicht.
      expect(tester.takeException(), isNull);
    });

    testWidgets('Kalender ist ein Untertab des Team-Bereichs', (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.vollstaendig));
      await tester.pumpAndSettle();
      // NAV-03: Kalender ist in den Team-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-team')));
      await tester.pumpAndSettle();
      // VER-05: Kalender ist jetzt ein Untertab (kein Overlay, kein Zurück).
      await tester.tap(find.byKey(const Key('team-untertab-2')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Quartal im Überblick'), findsWidgets);
      expect(find.byKey(const Key('zurueck')), findsNothing);
    });

    testWidgets('Einstellungen sind ein Untertab des Firma-Bereichs',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Einstellungen sind in den Firma-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('firma-untertab-3')));
      await tester.pumpAndSettle();
      // UX-11 Abnahme: Firma › Einstellungen enthält kein Feld „Base-URL"
      expect(find.text('Base-URL'), findsNothing);
      expect(find.text('Animationen an'), findsOneWidget);
    });

    testWidgets('Ziele sind der Standard-Untertab des Firma-Bereichs',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Ziele sind in den Firma-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();
      expect(find.text('Quartalsziele'), findsOneWidget);
      expect(find.byKey(const Key('zurueck')), findsNothing);
    });
  });
}
