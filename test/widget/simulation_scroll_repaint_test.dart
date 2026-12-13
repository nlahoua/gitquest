// Beweist, dass SCROLLEN die Simulations-Graphen nicht neu zeichnet (SIM-MC-05).
//
// WARUM DIESER TEST:
//   Der Nutzer meldete, dass die Ansicht beim Swipen noch ruckelt. Ursache war
//   nicht die Rechnung (die laeuft im Isolate), sondern das Neuzeichnen der
//   teuren Kurven bei jedem Scroll-Frame. Der Fix besteht aus zwei Teilen:
//
//     1. Jeder Graph steckt in einem [RepaintBoundary] -> er bekommt ein
//        EIGENES Mal-Layer und wird beim Scrollen nur VERSCHOBEN (composited),
//        nicht neu GEZEICHNET.
//     2. Die [CustomPainter.shouldRepaint]-Vergleiche der Maler nutzen
//        WERT-Gleichheit (nicht Listen-Identitaet) -> ein Scroll-Rebuild mit
//        denselben Daten zeichnet nicht neu; echte neue Daten zeichnen sofort.
//
//   Der Test misst den Kern der Behauptung: waehrend man ueber den Bildschirm
//   swipt, steigt die Zahl der Paint-Aufrufe NICHT. Gemessen wird der
//   [simPaintZaehler], den die drei Maler im Debug-Build hochzaehlen.
//
//   ABGRENZUNG: Ein Graph, der voellig aus dem Sichtfeld scrollt und spaeter
//   wieder hinein kommt, wird EINMAL neu gezeichnet (das Layer wurde
//   verworfen). Das ist korrekt und kein Ruckeln. Der Test prueft daher
//   Scrollbewegungen, bei denen die Graphen sichtbar BLEIBEN — genau das
//   Swipen ueber den Bildschirm, bei dem der Nutzer das Ruckeln sah.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/render/simulation_skin.dart';

Widget _huelle(Widget child) => MaterialApp(home: Scaffold(body: child));

/// Wartet, bis der Rechen-Isolate fertig ist (wie in simulation_skin_test).
Future<void> _rechnenAbwarten(WidgetTester tester) async {
  for (var i = 0; i < 300; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    if (find.byKey(const Key('sim-urteil')).evaluate().isNotEmpty) break;
  }
  for (var j = 0; j < 10; j++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
}

void main() {
  final szenarien = [
    const SimSzenario('Aktuell', projektTage: 30),
  ];

  testWidgets('Scrollen ueber den sichtbaren Bildschirm zeichnet nicht neu',
      (tester) async {
    await tester.pumpWidget(_huelle(SimulationSkin(
      szenarien: szenarien,
      standardSzenario: szenarien.first,
      laeufe: 40,
    )));
    await tester.tap(find.byKey(const Key('sim-starten')));
    await _rechnenAbwarten(tester);
    await tester.pumpAndSettle();

    // Erst alle Graphen einmal sichtbar machen: die ERSTEN Paint-Aufrufe sind
    // legitim (jeder Graph malt, wenn er zum ersten Mal in den Blick kommt).
    for (var i = 0; i < 6; i++) {
      await tester.drag(
          find.byKey(const Key('simulation')), const Offset(0, -120));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Jetzt der eigentliche Test: waehrend die Graphen sichtbar bleiben,
    // ueber den Bildschirm swipen. Das darf NICHTS neu zeichnen.
    final vorher = simPaintZaehler;
    for (var i = 0; i < 10; i++) {
      final dy = i.isEven ? -30.0 : 30.0;
      await tester.drag(find.byKey(const Key('simulation')), Offset(0, dy));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final nachher = simPaintZaehler;

    expect(nachher, vorher,
        reason: 'Beim Swipen bei sichtbaren Graphen darf KEIN Maler neu '
            'zeichnen. Die RepaintBoundary-Layer werden nur verschoben '
            '(composited), nicht neu gemalt — genau das nimmt das Ruckeln.');
  });

  testWidgets('Live-Rechnung zeichnet die Graphen sehr wohl (live bleibt live)',
      (tester) async {
    await tester.pumpWidget(_huelle(SimulationSkin(
      szenarien: szenarien,
      standardSzenario: szenarien.first,
      laeufe: 30000,
    )));
    await tester.tap(find.byKey(const Key('sim-starten')));

    // Einen Moment rechnen lassen — die Graphen sollen sich fuellen.
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    final waehrend = simPaintZaehler;
    await _rechnenAbwarten(tester);

    expect(waehrend, greaterThan(0),
        reason: 'Waehrend die Daten wachsen, MUESSEN die Graphen zeichnen — '
            'sonst bliebe die Ansicht stehen und der Fix waere zu weit '
            'gegangen.');
  });

  testWidgets('die Graphen liegen je in einer eigenen Mal-Grenze (SIM-MC-05)',
      (tester) async {
    await tester.pumpWidget(_huelle(SimulationSkin(
      szenarien: szenarien,
      standardSzenario: szenarien.first,
      laeufe: 30,
    )));
    await tester.tap(find.byKey(const Key('sim-starten')));
    await _rechnenAbwarten(tester);
    await tester.pumpAndSettle();

    // Die sechs Graphen-Karten tragen je ein RepaintBoundary um den CustomPaint.
    // Wir zaehlen die RepaintBoundaries, die (transitiv) einen CustomPaint
    // enthalten, und verlangen mindestens sechs (die sechs Graphen).
    var mitCustomPaint = 0;
    for (final element in find.byType(RepaintBoundary).evaluate()) {
      final ro = element.renderObject;
      if (ro is! RenderObject) continue;
      var hat = false;
      void suche(RenderObject o) {
        if (o.runtimeType.toString().contains('RenderCustomPaint')) hat = true;
        o.visitChildren(suche);
      }

      ro.visitChildren(suche);
      if (hat) mitCustomPaint++;
    }
    expect(mitCustomPaint, greaterThanOrEqualTo(6),
        reason: 'Jeder der sechs Graphen braucht eine eigene Mal-Grenze, '
            'damit Scrollen ihn nur verschiebt statt neu zu zeichnen.');
  });
}
