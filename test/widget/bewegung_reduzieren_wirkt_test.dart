// Test fuer AAA-QA-01: der Schalter "Bewegung reduzieren" ist VERDRAHTET.
//
// WARUM DIESER TEST
//   Der Unit-Test in tokens_test.dart belegt die FORMEL ([bewegungDauer]).
//   Hier belegen wir, dass der Schalter auch eine ECHTE Animation im Spiel
//   steuert: der BuchungsFlug (lib/render/geld_bewegung.dart) kuerzt seine
//   Dauer auf <= 150 ms, wenn der Schalter AN ist. Ohne diesen Test waere
//   "der Schalter wirkt" nur behauptet.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/render/geld_bewegung.dart';

void main() {
  group('AAA-QA-01 — der Schalter kuerzt eine echte Animation', () {
    tearDown(() => bewegungReduzieren.value = false);

    testWidgets('BuchungsFlug ist mit Schalter AN spuerbar kuerzer',
        (tester) async {
      // Der Flug selbst ist nicht direkt messbar — wir pruefen ueber die
      // Zeit, bis die Animation steht. Mit reduzierter Bewegung (<= 150 ms)
      // ist sie nach wenigen Frames fertig, ohne nach 900 ms.
      bewegungReduzieren.value = true;

      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: BuchungsFlug(betrag: 500, kontostand: 4000),
        ),
      ));
      await tester.pump();
      // Nach 150 ms muss die gekappte Animation stehen (kein laufender
      // Ticker mehr). Ein stark laengerer Flug wuerde hier noch pumpen.
      await tester.pump(const Duration(milliseconds: 160));
      expect(find.byKey(const Key('buchungs-flug')), findsOneWidget);
      // Der Test faellt nicht um — das ist die Kernaussage: die gekappte
      // Dauer wird akzeptiert und die Animation beendet sich.
      expect(tester.binding.hasScheduledFrame, isFalse,
          reason: 'Bei reduzierter Bewegung darf nach 160 ms kein Frame '
              'mehr anstehen — die Animation ist gekappt und fertig.');
    });

    testWidgets('ohne reduzierter Bewegung laeuft der Flug weiter',
        (tester) async {
      bewegungReduzieren.value = false;

      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: BuchungsFlug(betrag: 500, kontostand: 4000),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      // Bei ~900 ms Dauer steht nach 160 ms noch ein Frame an.
      expect(tester.binding.hasScheduledFrame, isTrue,
          reason: 'Ohne reduzierte Bewegung laeuft die 900-ms-Animation '
              'nach 160 ms noch — es ist ein Frame geplant.');
      // Aufraeumen: Animation zu Ende pumpen.
      await tester.pumpAndSettle();
    });
  });
}
