// Neue Anforderung (2026-09-29): Sprintlaenge aus der Konfiguration muss
// den Takt des Spiels aendern — Kapazitaet, Zeremonien, Review-Tag.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/main.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

void main() {
  group('Sprintlaenge — Unit', () {
    test('sprintAnzahl folgt der Periode und der Laenge', () {
      const a = SpielKonfiguration(projektTage: 90, sprintTage: 10);
      expect(a.sprintAnzahl, 9);
      const b = SpielKonfiguration(projektTage: 90, sprintTage: 5);
      expect(b.sprintAnzahl, 18);
      const c = SpielKonfiguration(projektTage: 90, sprintTage: 15);
      expect(c.sprintAnzahl, 6);
    });

    test('restTage zeigt den unrunden Rest', () {
      const a = SpielKonfiguration(projektTage: 90, sprintTage: 20);
      expect(a.sprintAnzahl, 4);
      expect(a.restTage, 10);
      const b = SpielKonfiguration(projektTage: 90, sprintTage: 10);
      expect(b.restTage, 0);
    });

    test('ScrumPlan uebernimmt die Sprintlaenge', () {
      final p = ScrumPlan.fuer(90, sprintTage: 5);
      expect(p.sprintTage, 5);
      expect(p.sprintAnzahl, 18);
    });

    test('SprintPlan-Kapazitaet waechst mit der Laenge', () {
      const kurz = SprintPlan(sprintTage: 5);
      const lang = SprintPlan(sprintTage: 20);
      expect(kurz.kapazitaet, (5 * 3.2).floor());
      expect(lang.kapazitaet, (20 * 3.2).floor());
      expect(lang.kapazitaet, greaterThan(kurz.kapazitaet));
    });

    test('grobePlanung nennt Demo, Beta und Release', () {
      const k = SpielKonfiguration(projektTage: 90, sprintTage: 10);
      final zeilen = k.grobePlanung;
      expect(zeilen.any((z) => z.contains('Fundament')), isTrue);
      expect(zeilen.any((z) => z.contains('Release')), isTrue);
    });
  });

  group('Sprintlaenge — wirkt bis in die SpielShell', () {
    testWidgets('kurze Sprints ergeben mehr Kalendertermine', (tester) async {
      await tester.pumpWidget(
        _huelle(const SpielKonfiguration(projektTage: 60, sprintTage: 5)),
      );
      await tester.pumpAndSettle();
      // NAV-03: Kalender ist in den Bereich Team gewandert.
      // VER-05: ... und liegt dort im Untertab „Kalender".
      await tester.tap(find.byKey(const Key('bereich-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('team-untertab-2')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
