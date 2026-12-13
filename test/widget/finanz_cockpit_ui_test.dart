// DAR-01 (Review 5): Das Finanz-Cockpit im HUD — sichtbar und bedienbar.
//
// Die Abnahme verlangt zwei Dinge:
//   * Kasse UND Ergebnis stehen auf dem Hauptbildschirm,
//   * ein Tipp oeffnet die Firmenakte.
// Beides prueft dieser Test an der echten Spiel-Shell.
//
// Kein Golden: geprueft wird Verhalten (Keys + Texte), nicht Pixel.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/finanz_cockpit.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

void main() {
  group('DAR-01 — Finanz-Cockpit im HUD', () {
    testWidgets('die vier Geldzahlen stehen im Kopf', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Das Cockpit liegt im Finanzen-Bereich.
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('finanz-cockpit')), findsOneWidget);
      // Kasse UND Ergebnis gleichzeitig — genau das verlangt die Abnahme.
      expect(find.byKey(const Key('cockpit-kasse')), findsOneWidget);
      expect(find.byKey(const Key('cockpit-reichweite')), findsOneWidget);
      expect(find.byKey(const Key('cockpit-ergebnis')), findsOneWidget);
      expect(find.byKey(const Key('cockpit-forderungen')), findsOneWidget);

      // Die Beschriftungen sind Spieler-Text (echte deutsche Schreibweise).
      expect(find.textContaining('Kasse'), findsWidgets);
      expect(find.textContaining('Reichweite'), findsWidgets);
      expect(find.textContaining('Ergebnis (Monat)'), findsWidgets);
      expect(find.textContaining('Offene Forderungen'), findsWidgets);
    });

    testWidgets('ein Tipp oeffnet die Firmenakte', (tester) async {
      // NAV-03: Die Firmenakte liegt jetzt im Mittelbereich (zwischen Kopf
      // und Fusszeile). Auf dem Default-Viewport rutschen Bilanz und
      // Kapitalfluss unter die lazy-ListView-Grenze — deshalb hoher Rahmen.
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Das Cockpit liegt im Finanzen-Bereich.
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('firmenakte-sicht')), findsNothing);

      await tester.tap(find.byKey(const Key('finanz-cockpit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('firmenakte-sicht')), findsOneWidget);
      // UX-06: Jeder Reiter zeigt seinen eigenen Teil — Cockpit-Tipp fuehrt zu Geldfluss
      expect(find.byKey(const Key('firmenakte-kapitalfluss')), findsOneWidget);
      await tester.tap(find.text('GuV'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('firmenakte-guv')), findsOneWidget);
      await tester.tap(find.text('Bilanz'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('firmenakte-bilanz')), findsOneWidget);
      expect(find.text('Firmenakte'), findsWidgets);
    });

    testWidgets('die Firmenakte ist ein Untertab und laesst sich verlassen',
        (tester) async {
      // TAB-06: Firmenakte/Geldfluss ist kein Overlay mehr, sondern ein
      // Finanz-Untertab. Hoher Rahmen, damit GuV/Bilanz/Kapitalfluss gebaut
      // werden und nicht unter der lazy-ListView-Grenze liegen.
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('finanz-cockpit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('firmenakte-sicht')), findsOneWidget);
      expect(find.byKey(const Key('zurueck')), findsNothing);

      await tester.tap(find.text('Übersicht'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('firmenakte-sicht')), findsNothing);
      expect(find.byKey(const Key('finanz-cockpit')), findsOneWidget);
    });

    testWidgets('TAB-06 — Kasse in Kopfzeile und Uebersicht ist identisch',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();

      String textIn(Key key) => tester
          .widgetList<Text>(find.descendant(
            of: find.byKey(key),
            matching: find.byType(Text),
          ))
          .last
          .data!;

      final kopfZahl = RegExp(r'-?\d+')
          .firstMatch(
            textIn(const Key('kopf-kasse')).replaceAll('.', ''),
          )!
          .group(0);
      final cockpitZahl = RegExp(r'-?\d+')
          .firstMatch(
            textIn(const Key('cockpit-kasse')).replaceAll('.', ''),
          )!
          .group(0);
      expect(cockpitZahl, kopfZahl);
    });

    testWidgets('TAB-06 — Investitionen laufen im Finanz-Untertab',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Investitionen'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('investitionen-liste')), findsOneWidget);
      expect(find.byKey(const Key('zurueck')), findsNothing);
      expect(find.byKey(const Key('finanz-investitionen')), findsOneWidget);
    });

    testWidgets('die Kasse im Cockpit folgt dem Spieltag', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Das Cockpit liegt im Finanzen-Bereich.
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();

      String kasse() => tester
          .widgetList<Text>(find.descendant(
            of: find.byKey(const Key('cockpit-kasse')),
            matching: find.byType(Text),
          ))
          .last
          .data!;

      final vorher = kasse();
      await tester.tap(find.byKey(const Key('naechsterTag')));
      await tester.pumpAndSettle();
      // Tag 1 wechselt evtl. zur faelligen Planung; zurueck zu Finanzen
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();
      // Ein Spieltag bewegt die Kasse (Personal/Miete) — die Zahl lebt.
      expect(kasse(), isNot(vorher));
      expect(kasse(), contains('€'));
    });
  });

  group('DAR-01 — die Formatierung', () {
    test('eur() setzt Tausenderpunkte und kein Nachkomma', () {
      expect(FinanzCockpitLeiste.eur(1234.6), '1.235 €');
      expect(FinanzCockpitLeiste.eur(-2500), '−2.500 €');
      expect(FinanzCockpitLeiste.eur(0), '0 €');
    });
  });
}
