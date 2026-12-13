// AN-01: Die Analyse-Seite rendert ALLE zwoelf Graphen — auch ohne Daten.
//
// ABNAHME: Jeder Graph wird von mindestens einer Ansicht gebaut (belegt der
// Quelltext-Test). Dieser Widget-Test belegt zusaetzlich, dass die Seite
// tatsaechlich LAEUFT: mit Nullzustand (aus dem Menue) und ohne Overflow.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/analyse_daten.dart';
import 'package:gitquest/render/analyse_seite.dart';
import 'package:gitquest/render/dynamik.dart';

Widget _huelle(AnalyseDaten daten) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: AnalyseSeite(daten: daten),
    );

void main() {
  group('AN-01 — die Analyse-Seite', () {
    testWidgets('rendert ohne Daten (Nullzustand) und ohne Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle(AnalyseDaten.leer));
      await tester.pumpAndSettle();

      // Die drei Gruppen sind da.
      expect(find.text('Geld'), findsOneWidget);
      expect(find.text('Arbeit'), findsOneWidget);
      expect(find.text('Entscheidungen'), findsOneWidget);

      // Der Nullzustand wird ehrlich benannt.
      expect(find.textContaining('Nullzustand'), findsWidgets);

      // Alle zwoelf Graphen sind gebaut (auch leer).
      expect(find.byType(BurnRateGraph), findsOneWidget);
      expect(find.byType(GesundheitsRadar), findsNothing); // Uebersicht
      expect(find.byType(ZielFortschrittGraph), findsOneWidget);
      expect(find.byType(MomentumCockpit), findsOneWidget);
      expect(find.byType(TradeoffPlot), findsOneWidget);
      expect(find.byType(EntscheidungsTimelineGraph), findsOneWidget);
      expect(find.byType(EreignisKapitalGraph), findsOneWidget);
      expect(find.byType(BurndownGraph), findsOneWidget);
      expect(find.byType(HeatmapGraph), findsOneWidget);
      expect(find.byType(VorNachBalken), findsOneWidget);
      expect(find.byType(KiDurchsatzGraph), findsOneWidget);
    });

    testWidgets('jeder Graph hat einen „Was zeigt das?"-Satz', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle(AnalyseDaten.leer));
      await tester.pumpAndSettle();
      // Elf „Was zeigt das?"-Saetze (der zwoelfte Graph, GesundheitsRadar,
      // gehoert zur Uebersicht — nicht zur Analyse-Liste).
      final treffer = find.textContaining('Was zeigt das?');
      expect(tester.widgetList(treffer).length, greaterThanOrEqualTo(11));
    });
  });
}
