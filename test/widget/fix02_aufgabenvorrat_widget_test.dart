// FIX-02: Widget-Test: Ist alles gelöst, steht dort „Alle Review-Aufgaben gelöst“ und der Weg in die Akademie.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/tool_skin_2.dart';

Widget _app(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets(
      'wenn alle Aufgaben gelöst sind, erscheint „Alle Review-Aufgaben gelöst“',
      (tester) async {
    final eng = EconomyEngine();
    eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));

    // Alle 60 Rätsel als gelöst markieren
    for (final r in CodeRaetselKatalog.alle) {
      eng.markiereRaetselBeantwortet(r.id);
    }

    final firma = Firma('Testfirma', eng, dayOf90: 1);
    var akademieGeoeffnet = false;

    await tester.pumpWidget(_app(EntwicklungSkin(
      firma: firma,
      untertab: 'codeReview',
      tag: 1,
      seed: 'test-seed',
      onAkademieOeffnen: () => akademieGeoeffnet = true,
    )));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('code-review-anfrage')), findsNothing);
    expect(find.text('Alle Review-Aufgaben gelöst'), findsOneWidget);

    final btn = find.byKey(const Key('code-review-akademie-knopf'));
    expect(btn, findsOneWidget);
    await tester.tap(btn);
    expect(akademieGeoeffnet, isTrue);
  });
}
