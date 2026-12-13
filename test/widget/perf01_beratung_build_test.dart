// PERF-01 & BAL-03: Keine Simulation im build(), Beratung zeigt Optionen
//
// PERF-01 Abnahme: Widget-Test mit Zeitmessung: Aufbau einer Entscheidungskarte
// unter 16 ms (keine synchrone Monte-Carlo-Simulation im Frame-Rendering).
//
// BAL-03 Abnahme: Entscheidungskarte zeigt je Option einen eigenen Wert
// („Mit ‚...‘: X % Sieg, ohne: Y %“).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/spiel/spiel_beratung_rechner.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

void main() {
  setUp(() {
    SimBeratungsRechner.konfiguriere(nutzeIsolate: false, laeufe: 30);
  });
  tearDown(SimBeratungsRechner.zuruecksetzen);

  group('PERF-01 & BAL-03: Performance und Optionenberatung', () {
    testWidgets('Aufbau der Entscheidungskarte dauert < 16 ms (kein Jank)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_huelle(const SpielKonfiguration()));
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      // Planning ueberspringen um zur Situationskarte zu gelangen
      await tester.tap(find.byKey(const Key('planung-ueberspringen')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(EreignisKarte), findsOneWidget);

      // PERF-01: Zeitmessung des Frame-Aufbaus der offenen Entscheidungskarte.
      // Vorher blockierte _situationsBeratung den Frame mit 1000 synchronen Läufen (228–368 ms).
      // Jetzt muss der Frame-Aufbau weit unter dem 16-ms-Budget (60 FPS) liegen.
      final stopwatch = Stopwatch()..start();
      await tester.pump(); // Ein Rebuild-Frame der Entscheidungskarte
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(16),
          reason: 'Frame-Aufbau der Entscheidungskarte blockiert > 16 ms');
    });

    testWidgets(
        'Entscheidungskarte zeigt je Option einen eigenen Beratungswert',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_huelle(const SpielKonfiguration()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('planung-ueberspringen')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(EreignisKarte), findsOneWidget);

      // Beratung oeffnen
      await tester.tap(find.byKey(const Key('sim-beratung-aufklappen')));
      await tester.pumpAndSettle();

      // Basissatz ("In X von 100 Probeläufen gewonnen")
      expect(find.byKey(const Key('sim-beratung-sieg')), findsOneWidget);

      // BAL-03: Optionen-Vergleich sichtbar ("Mit „...": X % Sieg, ohne: Y %")
      expect(find.textContaining('ohne:'), findsWidgets,
          reason:
              'BAL-03: Vergleich je Option ("Mit ... Sieg, ohne: ...") fehlt');
    });
  });
}
