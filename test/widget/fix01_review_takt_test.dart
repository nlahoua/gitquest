// FIX-01: Review-Aufgaben im Spiel takten.
//
// Abnahmekriterien:
// - an Tag 0 ohne Merge keine Anfrage (zeigt Leerzustand mit Akademie-Knopf)
// - nach einem Merge genau eine Anfrage
// - die nächste frühestens am Folgetag
// - nach drei im Sprint keine weitere bis zum nächsten Sprint
// - eine offene Anfrage verfällt nach 3 Spieltagen
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/tool_skin_2.dart';

Widget _app(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  group('FIX-01 — Review-Aufgaben im Spiel takten', () {
    testWidgets(
        'an Tag 0 ohne Merge keine Anfrage — Leerzustand mit Akademie-Knopf',
        (tester) async {
      final eng = EconomyEngine();
      final firma = Firma('Testfirma', eng, dayOf90: 0);
      var akademieGeoeffnet = false;

      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 0,
        seed: 'test-seed',
        onAkademieOeffnen: () => akademieGeoeffnet = true,
      )));
      await tester.pumpAndSettle();

      // Keine Anfrage-Karte
      expect(find.byKey(const Key('code-review-anfrage')), findsNothing);

      // Leerzustand mit offiziellem Text
      expect(find.text('Nächste Review-Anfrage nach dem nächsten Merge'),
          findsOneWidget);

      // Knopf zur Akademie vorhanden und antippbar
      final btn = find.byKey(const Key('code-review-akademie-knopf'));
      expect(btn, findsOneWidget);
      await tester.tap(btn);
      expect(akademieGeoeffnet, isTrue);
    });

    testWidgets('nach einem Merge genau eine Anfrage vorhanden',
        (tester) async {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
      final firma = Firma('Testfirma', eng, dayOf90: 1);

      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 1,
        seed: 'test-seed',
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);
      expect(find.text('Review-Anfrage: Auth-Flow'), findsOneWidget);
      expect(find.text('Öffnen'), findsOneWidget);
    });

    testWidgets(
        'nach Beantwortung an Tag 1 keine weitere Anfrage am selben Tag',
        (tester) async {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Zweiter-PR', 2));
      final firma = Firma('Testfirma', eng, dayOf90: 1);

      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 1,
        seed: 'test-seed',
        onRaetselBeantwortet: (id, gewaehlt, richtig, bonus) {
          firma.engine.beantworteRaetsel(
            raetselId: id,
            gewaehlt: gewaehlt,
            richtig: richtig,
            bonus: bonus,
            tag: 1,
            titel: 'Auth-Flow',
            anfrageTag: 1,
          );
        },
      )));
      await tester.pumpAndSettle();

      // Erstes Rätsel lösen (Format-unabhängig)
      await tester.tap(find.text('Öffnen'));
      await tester.pumpAndSettle();
      while (find.byKey(const Key('trace-schritt')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('trace-schritt')));
        await tester.pumpAndSettle();
      }
      final optFinder = find.byKey(const Key('raetsel-option-0'));
      if (optFinder.evaluate().isNotEmpty) {
        await tester.tap(optFinder);
      } else {
        final lineFinder = find.byKey(const Key('code-zeile-1'));
        if (lineFinder.evaluate().isNotEmpty) {
          await tester.tap(lineFinder);
        } else {
          await tester.tap(find.byKey(const Key('raetsel-kein-fehler')));
        }
      }
      await tester.pumpAndSettle();

      // Nach der Antwort: keine weitere Anfrage an Tag 1 (frühestens am Folgetag)
      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 1,
        seed: 'test-seed',
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('code-review-anfrage')), findsNothing);
      expect(find.text('Nächste Review-Anfrage nach dem nächsten Merge'),
          findsOneWidget);
    });

    testWidgets(
        'nach drei Anfragen im Sprint keine weitere bis zum nächsten Sprint',
        (tester) async {
      final eng = EconomyEngine();
      // 4 Merges in Sprint 1 (Tage 1, 2, 3, 4 bei 10 Tagen/Sprint)
      eng.apply(const SimEvent(1, EventType.featureMerged, 'PR-1', 2));
      eng.apply(const SimEvent(2, EventType.featureMerged, 'PR-2', 2));
      eng.apply(const SimEvent(3, EventType.featureMerged, 'PR-3', 2));
      eng.apply(const SimEvent(4, EventType.featureMerged, 'PR-4', 2));

      // Spieler beantwortet die ersten 3
      eng.beantworteRaetsel(
          raetselId: 'CR-001',
          gewaehlt: 0,
          richtig: 0,
          bonus: 100,
          tag: 1,
          titel: 'PR-1',
          anfrageTag: 1);
      eng.beantworteRaetsel(
          raetselId: 'CR-002',
          gewaehlt: 0,
          richtig: 0,
          bonus: 100,
          tag: 2,
          titel: 'PR-2',
          anfrageTag: 2);
      eng.beantworteRaetsel(
          raetselId: 'CR-003',
          gewaehlt: 0,
          richtig: 0,
          bonus: 100,
          tag: 3,
          titel: 'PR-3',
          anfrageTag: 3);

      final firma = Firma('Testfirma', eng, dayOf90: 4);

      // An Tag 4 (noch in Sprint 1): Takt sperrt weitere Anfragen (max 3/Sprint)
      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 4,
        seed: 'test-seed',
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('code-review-anfrage')), findsNothing);
      expect(find.text('Nächste Review-Anfrage nach dem nächsten Merge'),
          findsOneWidget);

      // In Sprint 2 (Tag 11) mit neuem Merge: wieder genau eine Anfrage
      eng.apply(const SimEvent(11, EventType.featureMerged, 'PR-Sprint2', 2));
      final firmaSprint2 = Firma('Testfirma', eng, dayOf90: 11);

      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firmaSprint2,
        untertab: 'codeReview',
        tag: 11,
        seed: 'test-seed',
      )));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);
      expect(find.text('Review-Anfrage: PR-Sprint2'), findsOneWidget);
    });

    testWidgets('eine offene Anfrage verfällt nach drei Spieltagen',
        (tester) async {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
      final firma = Firma('Testfirma', eng);

      // Tag 1 (Tag des Merges): offen
      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 1,
        seed: 'test-seed',
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);

      // Tag 4 (3 Spieltage später): noch offen
      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 4,
        seed: 'test-seed',
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);

      // Tag 5 (4 Spieltage später): verfallen
      await tester.pumpWidget(_app(EntwicklungSkin(
        firma: firma,
        untertab: 'codeReview',
        tag: 5,
        seed: 'test-seed',
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('code-review-anfrage')), findsNothing);
      expect(find.text('Nächste Review-Anfrage nach dem nächsten Merge'),
          findsOneWidget);
    });
  });
}
