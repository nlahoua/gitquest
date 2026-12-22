// Widget-Tests fuer die PM-Workbench-Integration (Step 2):
// - PmSprintOptimiererLeiste in PlanningAnsicht (inkl. WSJF+Knapsack-Button)
// - PmRoadmapCpmKarte in PlanungSkin (Untertab 'roadmap')
// - 4 PM-Algorithmen-Diagramme in AnalyseSeite (Nullzustand + Tag 45)
// - Ueberlauffreiheit bei 360 x 640 dp und 130 % Schriftgroesse.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/render/analyse_daten.dart';
import 'package:gitquest/render/analyse_seite.dart';
import 'package:gitquest/render/planung_skin.dart';
import 'package:gitquest/render/pm_workbench_karte.dart';
import 'package:gitquest/render/tool_skin.dart';

void _konfiguriereSchmal(WidgetTester tester, {double scale = 1.3}) {
  tester.view.physicalSize = const Size(360 * 2, 720 * 2);
  tester.view.devicePixelRatio = 2.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

void main() {
  group('PM-Workbench UI Integration', () {
    testWidgets(
        'PlanningAnsicht: WSJF+Knapsack-Knopf optimiert Sprint ohne Overflow',
        (tester) async {
      _konfiguriereSchmal(tester, scale: 1.3);
      var plan = const SprintPlan(
        nummer: 1,
        sprintTage: 10,
        art: Projektart.software,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => PlanningAnsicht(
                plan: plan,
                sprintNummer: 1,
                onZiehen: (a) => setState(() => plan = plan.mitZug(a)),
                onZuruecklegen: (id) => setState(() => plan = plan.ohneZug(id)),
                onUebernehmen: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('pm-sprint-optimierer-leiste')),
        findsOneWidget,
      );
      final knopf = find.byKey(const Key('wsjf-knapsack-optimieren'));
      expect(knopf, findsOneWidget);

      await tester.ensureVisible(knopf);
      await tester.tap(knopf);
      await tester.pumpAndSettle();

      expect(plan.gezogen, isNotEmpty);
      expect(plan.hatFehlendeGrundlage, isFalse);
      expect(plan.ballastPunkte, 0);
      expect(plan.gezogenePunkte, lessThanOrEqualTo(plan.kapazitaet));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'PlanungSkin Roadmap zeigt PmRoadmapCpmKarte mit P50/P85/P95 ohne Overflow',
        (tester) async {
      _konfiguriereSchmal(tester, scale: 1.3);
      final firma = Firma(
        'RoadmapTest GmbH',
        EconomyEngine(const Balancing(), 25000, 90),
        dayOf90: 15,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: PlanungSkin(
              firma: firma,
              stil: ToolStil.boardOps,
              untertab: 'roadmap',
              tag: 15,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pm-roadmap-cpm-karte')), findsOneWidget);
      expect(find.byType(PmRoadmapCpmKarte), findsOneWidget);
      expect(find.textContaining('CPM & PERT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'AnalyseSeite rendert alle 4 PM-Algorithmen-Karten (Nullzustand & Tag 45)',
        (tester) async {
      _konfiguriereSchmal(tester, scale: 1.0);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const AnalyseSeite(daten: AnalyseDaten.leer),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('PM-Algorithmen'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('PM-Algorithmen'), findsOneWidget);
      expect(find.byType(PmEvmGraph, skipOffstage: false), findsOneWidget);
      expect(find.byType(PmCpmSlackGraph, skipOffstage: false), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(PmBrooksKingmanGraph),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
          find.byType(PmWsjfParetoGraph, skipOffstage: false), findsOneWidget);
      expect(find.byType(PmBrooksKingmanGraph), findsOneWidget);
      expect(tester.takeException(), isNull);

      final eng = EconomyEngine(const Balancing(), 25000, 90);
      for (var t = 1; t <= 45; t++) {
        if (t % 5 == 0) {
          eng.apply(SimEvent(t, EventType.featureMerged, 'Feature-$t', 2));
        }
        eng.closeDay(t);
      }
      final firma = Firma('AnalyseTest GmbH', eng, dayOf90: 45);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: AnalyseSeite(daten: AnalyseDaten(firma: firma, tag: 45)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(PmBrooksKingmanGraph),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(PmEvmGraph, skipOffstage: false), findsOneWidget);
      expect(find.byType(PmCpmSlackGraph, skipOffstage: false), findsOneWidget);
      expect(
          find.byType(PmWsjfParetoGraph, skipOffstage: false), findsOneWidget);
      expect(find.byType(PmBrooksKingmanGraph), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
