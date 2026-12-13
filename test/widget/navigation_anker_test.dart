// NAV-01: Widget-Tests fuer den Navigationszustand in der Spiel-Shell.
//
// WARUM: NAV-01 ersetzt zwoelf boolesche Flags durch EINEN Navigationszustand.
// Diese Tests belegen die Abnahme: (1) in lib/spiel/ gibt es kein `_…Offen`-
// Feld mehr fuer ein Navigationsziel, (2) jedes Ziel oeffnet genau eine
// Ansicht, (3) die Zurueck-Geste fuehrt eine Ebene hoeher.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/spiel/navigation.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/spiel/spiel_shell_ansichten.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

void main() {
  group('NAV-01 — kein _…Offen-Flag mehr', () {
    test('lib/spiel enthaelt keine _…Offen-Felder fuer Navigationsziele', () {
      final dir = Directory('lib/spiel');
      final files = dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      final verbotene = <String>[];
      for (final f in files) {
        final src = f.readAsStringSync();
        for (final name in const [
          '_kalenderOffen',
          '_zieleOffen',
          '_teamOffen',
          '_simulationOffen',
          '_analyseOffen',
          '_planungOffen',
          '_investitionenOffen',
          '_firmenakteOffen',
        ]) {
          final pattern = RegExp('bool\\s+$name\\s*=');
          if (pattern.hasMatch(src)) {
            verbotene.add('${f.path}: $name');
          }
        }
      }
      expect(verbotene, isEmpty,
          reason: 'Diese _…Offen-Felder muessen durch SpielNavigation ersetzt '
              'sein:\n${verbotene.join('\n')}');
    });
  });

  group('NAV-01 — jedes Ziel oeffnet genau eine Ansicht', () {
    testWidgets('Buero ist die Startansicht (genau eine Ansicht)',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-02: Das Buero ist ein Bereich der unteren Leiste.
      expect(find.byKey(const Key('bereich-buero')), findsOneWidget);
    });

    testWidgets('Werkzeug-Tipp zeigt genau eine Werkzeug-Ansicht',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-02: erst in den Bereich Werkzeuge wechseln.
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Planung').first);
      await tester.pumpAndSettle();
      expect(find.byType(PlanungMitFeed), findsOneWidget);
    });
  });

  group('NAV-01 — Zurueck-Geste geht eine Ebene hoeher', () {
    test('zurueck() geht Untertab -> Bereich -> Buero', () {
      var n = const SpielNavigation()
          .imBereich(Bereich.finanzen, untertab: 'geldfluss');
      n = n.zurueck();
      expect(n.bereich, Bereich.finanzen); // Bereich bleibt
      expect(n.untertab, isNull); // nur der Untertab faellt weg
      n = n.zurueck();
      expect(n.bereich, Bereich.buero);
    });

    test('zurueck() im Buero bleibt im Buero', () {
      const n = SpielNavigation();
      expect(n.zurueck(), n);
    });
  });
}
