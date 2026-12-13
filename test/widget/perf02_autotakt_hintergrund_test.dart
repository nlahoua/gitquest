import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/spiel/spiel_shell.dart';

void main() {
  group('PERF-02: Auto-Takt pausiert im Hintergrund', () {
    testWidgets(
        'Auto-Takt an -> Lebenszyklus paused -> 5 s -> Tag unveraendert, Takt pausiert',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const SpielShell(konfig: SpielKonfiguration.schnell),
      ));
      await tester.pumpAndSettle();

      // 1. Zeit-Sheet oeffnen
      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();

      // 2. Tempo waehlen aus Dropdown ('Schnell (1 s/Tag)')
      await tester.tap(find.byKey(const Key('taktTempo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Schnell (1 s/Tag)').last);
      await tester.pumpAndSettle();

      // 3. Takt starten
      final startKnopf = find.byKey(const Key('taktStartPause'));
      expect(startKnopf, findsOneWidget);
      await tester.tap(startKnopf);
      await tester.pump(const Duration(milliseconds: 200));

      // 4. In den Hintergrund wechseln (paused)
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      // Kassenstand und Tag festhalten
      final tagTextFinder = find.text('Tag 0 von 90');
      expect(tagTextFinder, findsOneWidget);

      // 5. 5 Sekunden Testzeit vergehen lassen
      await tester.pump(const Duration(seconds: 5));

      // 6. Tag ist weiterhin Tag 0 (Takt laeuft nicht heimlich im Hintergrund)
      expect(find.text('Tag 0 von 90'), findsOneWidget);

      // 7. Bei Rueckkehr bleibt er pausiert
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Tag 0 von 90'), findsOneWidget);
    });
  });
}
