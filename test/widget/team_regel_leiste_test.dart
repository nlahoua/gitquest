// SD-01: Die Team-Regeln sind sichtbar UND umschaltbar, und eine Aenderung
// gilt ab dem naechsten Tag.
//
// ABNAHME: Die Leiste ist in jeder Spielansicht erreichbar; ein Umschalten
// ist moeglich; die neue Haltung wirkt im naechsten `closeDay` (Hauptbuch).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/team_regeln.dart';
import 'package:gitquest/main.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

void main() {
  group('SD-01 — die Team-Regeln-Leiste', () {
    testWidgets('ist in der Spielansicht sichtbar und traegt die drei Regeln',
        (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
      await tester.pumpAndSettle();

      // NAV-03: Die Team-Regeln sind in den Team-Bereich gewandert.
      // VER-05: ... und liegen dort im Untertab „Regeln".
      await tester.tap(find.byKey(const Key('bereich-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('team-untertab-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('team-regel-leiste')), findsOneWidget);
      expect(find.byKey(const Key('team-regel-merge')), findsOneWidget);
      expect(find.byKey(const Key('team-regel-bug')), findsOneWidget);
      expect(find.byKey(const Key('team-regel-review')), findsOneWidget);
    });

    testWidgets('ist umschaltbar und aendert die Haltung', (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
      await tester.pumpAndSettle();

      // NAV-03: Die Team-Regeln sind in den Team-Bereich gewandert.
      // VER-05: ... und liegen dort im Untertab „Regeln".
      await tester.tap(find.byKey(const Key('bereich-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('team-untertab-1')));
      await tester.pumpAndSettle();

      final shell = tester.state<State<SpielShell>>(find.byType(SpielShell));
      // ignore: avoid_dynamic_calls
      final firma = (shell as dynamic).firma;
      final vorher = firma.teamRegeln.haltung(Regelart.merge);

      await tester.tap(find.byKey(const Key('team-regel-merge')));
      await tester.pumpAndSettle();

      final nachher = firma.teamRegeln.haltung(Regelart.merge);
      expect(nachher, isNot(equals(vorher)),
          reason: 'Ein Tipp auf den Chip muss die Haltung umschalten.');
    });

    testWidgets('die neue Haltung wirkt ab dem naechsten Tag im Hauptbuch',
        (tester) async {
      // Groesserer Test-Rahmen: die Phasen-Skins sind auf echte Geraete
      // ausgelegt; 800x600 ist fuer den Planungs-Skin knapp.
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
      await tester.pumpAndSettle();

      // NAV-03: Die Team-Regeln sind in den Team-Bereich gewandert.
      // VER-05: ... und liegen dort im Untertab „Regeln".
      await tester.tap(find.byKey(const Key('bereich-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('team-untertab-1')));
      await tester.pumpAndSettle();

      // Eine Regel auf "schnell" stellen (Kapital>0-Effekt), dann einen Tag
      // vorruecken und pruefen, dass eine Team-Regel-Zeile entstand.
      await tester.tap(find.byKey(const Key('team-regel-merge')));
      await tester.pumpAndSettle();

      // Am Tag 1 steht zuerst das Planning — beiseitelegen, dann Tag ziehen.
      final zurueck = find.byKey(const Key('zurueck'));
      if (zurueck.evaluate().isNotEmpty) {
        await tester.tap(zurueck.first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const Key('naechsterTag')));
      await tester.pumpAndSettle();

      final shell = tester.state<State<SpielShell>>(find.byType(SpielShell));
      // ignore: avoid_dynamic_calls
      final firma = (shell as dynamic).firma;
      final regelZeilen = firma.buchungen
          .where((b) => (b.art as LedgerArt) == LedgerArt.teamRegel)
          .toList();
      expect(regelZeilen, isNotEmpty,
          reason: 'Die geaenderte Regel muss ab dem naechsten Tag gebucht '
              'werden.');
    });
  });
}
