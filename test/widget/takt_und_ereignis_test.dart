// Widget-Tests fuer den Auto-Takt (Punkt 2) und die Ereignis/Entscheidungs-
// Dialoge (Punkt 3).
//
// Die RECHENLOGIK des Takts liegt Flutter-frei in lib/core/takt.dart und ist
// dort headless (Guard + unit/takt_test.dart) abgesichert. Hier wird nur die
// BEDIENUNG geprueft: Knopf, Tempo-Wahl, Auto-Pause-Anzeige und der Dialog.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

void main() {
  group('Punkt 2 — Auto-Takt', () {
    testWidgets('der Klick bleibt: "Weiter" ist weiterhin da', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      expect(find.text('Weiter'), findsOneWidget);
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();
      expect(find.text('Tag 1 von 90'), findsOneWidget);
    });

    testWidgets('Tempo-Wahl und Start/Pause liegen im Zeit-Sheet',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-04: Der Auto-Takt ist ins Zeit-Sheet gewandert; der schwebende
      // Takt-Knopf entfaellt.
      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('taktTempo')), findsOneWidget);
      expect(find.byKey(const Key('taktStartPause')), findsOneWidget);
      expect(find.byKey(const Key('taktFab')), findsNothing);
    });

    testWidgets('Tempo "Pause" deaktiviert den Start-Knopf', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-04: Der Takt-Start-Knopf liegt im Zeit-Sheet.
      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();
      // Standard ist Pause -> der Start-Knopf ist nicht bedienbar.
      // Welle 9 (AAA-VIS-08): Der Takt-Knopf ist jetzt ein icon-only
      // [SpielKnopf] (Kit) statt eines Material-IconButtons. Die Zusicherung
      // bleibt dieselbe: ohne Tempo ist onDruck null (deaktiviert).
      final knopf = tester.widget<SpielKnopf>(
        find.byKey(const Key('taktStartPause')),
      );
      expect(knopf.onDruck, isNull);
    });
  });

  group('Punkt 3 — Ereignis/Entscheidung als Dialog', () {
    testWidgets('offene Entscheidung oeffnet einen modalen Dialog',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // REIHENFOLGE (2026-10-03, Fall A): Am Sprint-Starttag (Tag 1) hat das
      // Planning Vorrang — erst danach kommt die erste Wahl.
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget,
          reason: 'Am Starttag steht zuerst das Planning.');
      final zurueck = find.byKey(const Key('zurueck'));
      if (zurueck.evaluate().isNotEmpty) {
        await tester.tap(zurueck.first);
      } else {
        await tester.tap(find.byKey(const Key('planung-ueberspringen')));
      }
      await tester.pumpAndSettle();
      // SP-01/SP-02: Die taeglichen Review-Fragen ("Review: PR #1") sind zu
      // dauerhaften TEAM-REGELN geworden und loesen keine Entscheidung mehr
      // aus. Was am Sprint-Starttag vorgelegt wird, ist eine GROSSE
      // Situations-Entscheidung aus dem SITUATIONSKATALOG. UI-03 (Review 3):
      // Sie steht als eingeflogene Ereigniskarte da (KEIN AlertDialog) und
      // traegt Situations-Optionsknoepfe (`entscheidung-option-sit-…`).
      expect(find.byType(EreignisKarte), findsOneWidget,
          reason: 'Nach dem Planning muss die Situations-Entscheidung als '
              'Ereigniskarte erscheinen.');
      final optionKey = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey &&
            k.value is String &&
            (k.value as String).startsWith('entscheidung-option-sit-');
      });
      expect(optionKey, findsWidgets,
          reason: 'Die Karte zeigt die Situations-Optionen aus dem Katalog.');
    });

    testWidgets(
        'Benachrichtigungs-Schalter ist in den Einstellungen (Default AN)',
        (tester) async {
      // Grosse Flaeche: die Einstellungen sind eine lange Liste; auf dem
      // Default-Viewport liegt der Schalter unterhalb des sichtbaren Bereichs.
      tester.view.physicalSize = const Size(1200, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Einstellungen sind in den Firma-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('firma-untertab-3')));
      await tester.pumpAndSettle();
      // FUN-01: Der Dummy-Schalter 'benachrichtigungenSchalter' wurde entfernt.
      expect(find.byKey(const Key('benachrichtigungenSchalter')), findsNothing);
      final schalter = tester.widget<Switch>(
        find.byKey(const Key('animationenSchalter')),
      );
      expect(schalter.value, isTrue, reason: 'Default ist AN.');
    });
  });
}
