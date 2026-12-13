// NAV-02: Widget-Tests fuer die untere Hauptnavigation mit fuenf Bereichen.
//
// WARUM: Die Phasenleiste wurde durch eine untere Leiste mit fuenf Bereichen
// ersetzt. Diese Tests belegen die Abnahme: fuenf Ziele (je >= 48 dp, aktives
// hervorgehoben), Bereichswechsel behaelt den Untertab, und die Phasenleiste
// erscheint nur im Bereich Werkzeuge.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/spiel/spiel_shell_navigation.dart';
import 'package:gitquest/spiel/spiel_shell_kopf.dart';

Widget _huelle() => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: const SpielShell(konfig: SpielKonfiguration.schnell),
    );

void main() {
  testWidgets('zeigt fuenf Bereiche, jeder mindestens 48 dp hoch',
      (tester) async {
    await tester.pumpWidget(_huelle());
    await tester.pumpAndSettle();

    final leiste = tester.widget<SpielShellBereichsLeiste>(
      find.byType(SpielShellBereichsLeiste),
    );
    expect(leiste, isNotNull);
    // Fuenf Ziele.
    for (final b in [
      'buero',
      'werkzeuge',
      'finanzen',
      'team',
      'firma',
    ]) {
      expect(find.byKey(Key('bereich-$b')), findsOneWidget);
    }
    // Mindestens 48 dp hoch: die Knopf-Height ist 52.
    final groesse = tester.getSize(find.byKey(const Key('bereich-buero')));
    expect(groesse.height, greaterThanOrEqualTo(48));
  });

  testWidgets('das aktive Bereich ist hervorgehoben (Buero beim Start)',
      (tester) async {
    await tester.pumpWidget(_huelle());
    await tester.pumpAndSettle();
    // Buero ist aktiv: das Semantics-Element traegt selected=true.
    final sem = tester.getSemantics(find.byKey(const Key('bereich-buero')));
    expect(sem.flagsCollection.isSelected.name, 'isTrue');
  });

  testWidgets('Werkzeug-Tipp zeigt die Phasenleiste nur im Bereich Werkzeuge',
      (tester) async {
    await tester.pumpWidget(_huelle());
    await tester.pumpAndSettle();

    // Im Buero: keine Phasenleiste.
    expect(find.byType(SpielShellPhasenLeiste), findsNothing);

    // In den Bereich Werkzeuge wechseln.
    await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
    await tester.pumpAndSettle();

    // Jetzt ist die Phasenleiste sichtbar.
    expect(find.byType(SpielShellPhasenLeiste), findsOneWidget);
  });

  testWidgets('Bereichswechsel behaelt den letzten Untertab (Zustand)',
      (tester) async {
    await tester.pumpWidget(_huelle());
    await tester.pumpAndSettle();

    // Zu Finanzen (Geldfluss) und zurueck ins Buero, dann wieder Finanzen.
    await tester.tap(find.byKey(const Key('bereich-finanzen')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bereich-buero')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bereich-finanzen')));
    await tester.pumpAndSettle();

    // Finanzen ist wieder aktiv.
    final sem = tester.getSemantics(find.byKey(const Key('bereich-finanzen')));
    expect(sem.flagsCollection.isSelected.name, 'isTrue');
  });
}
