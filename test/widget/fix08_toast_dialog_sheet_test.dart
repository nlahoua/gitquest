// FIX-08: Meldungen verdecken keine Auflösung.
//
// Abnahme:
// Widget-Test: eine Auszeichnung während eines offenen Sheets erscheint erst nach dem Schließen.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/ui/komponenten/ticker.dart';
import 'package:gitquest/ui/komponenten/toast.dart';

Widget _huelle() => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: const SpielShell(
        konfig: SpielKonfiguration.schnell,
      ),
    );

void main() {
  group('FIX-08: Toasts warten bei offenem Sheet oder Dialog', () {
    testWidgets(
        'eine Auszeichnung während eines offenen Sheets erscheint erst nach dem Schließen',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();

      final shellFinder = find.byType(SpielShell);
      expect(shellFinder, findsOneWidget);
      final shellState = tester.state(shellFinder) as dynamic;
      final BuildContext shellContext = tester.element(shellFinder);

      // Öffne ein modales Bottom-Sheet (wie z. B. das RaetselSheet)
      showModalBottomSheet<void>(
        context: shellContext,
        builder: (ctx) => const SizedBox(
          key: Key('offenes-sheet'),
          height: 300,
          child: Text('Sheet-Inhalt'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offenes-sheet')), findsOneWidget);

      // Während das Sheet offen ist, wird eine Auszeichnung ausgelöst
      shellState.toastZeigenFuerTest(
        'Auszeichnung freigeschaltet\nErste Lieferung',
        Meldestufe.erfolg,
      );
      await tester.pump(const Duration(milliseconds: 150));

      // Das Sheet darf nicht durch einen Toast verdeckt werden
      expect(find.byType(Toast), findsNothing,
          reason:
              'Während das Sheet offen ist, darf kein Toast gerendert werden.');

      // Nun schließt der Spieler das Sheet
      Navigator.of(tester.element(find.byKey(const Key('offenes-sheet'))))
          .pop();
      await tester.pumpAndSettle();

      // Nach dem Schließen des Sheets erscheint die Auszeichnung
      expect(find.byType(Toast), findsOneWidget,
          reason: 'Nach dem Schließen des Sheets muss der Toast erscheinen.');
      expect(
          find.textContaining('Auszeichnung freigeschaltet'), findsOneWidget);
    });

    testWidgets(
        'ein Toast während eines offenen Dialogs erscheint erst nach dem Schließen',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();

      final shellFinder = find.byType(SpielShell);
      final shellState = tester.state(shellFinder) as dynamic;
      final BuildContext shellContext = tester.element(shellFinder);

      // Öffne einen Dialog (wie z. B. Entscheidungs- oder Insolvenz-Dialog)
      showDialog<void>(
        context: shellContext,
        builder: (ctx) => const AlertDialog(
          key: Key('offener-dialog'),
          title: Text('Entscheidung'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offener-dialog')), findsOneWidget);

      // Toast wird während des offenen Dialogs ausgelöst
      shellState.toastZeigenFuerTest(
        'Auszeichnung freigeschaltet\nPolster aufgebaut',
        Meldestufe.erfolg,
      );
      await tester.pump(const Duration(milliseconds: 150));

      // Toast darf den Dialog nicht überlagern
      expect(find.byType(Toast), findsNothing,
          reason:
              'Während der Dialog offen ist, darf kein Toast gerendert werden.');

      // Schließe den Dialog
      Navigator.of(tester.element(find.byKey(const Key('offener-dialog'))))
          .pop();
      await tester.pumpAndSettle();

      // Nach dem Schließen erscheint der Toast
      expect(find.byType(Toast), findsOneWidget);
      expect(find.textContaining('Polster aufgebaut'), findsOneWidget);
    });
  });
}
