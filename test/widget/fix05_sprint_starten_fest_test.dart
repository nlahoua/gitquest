// FIX-05: „Sprint starten“ fest am unteren Rand.
//
// Abnahmekriterien:
// - Solange das Planning offen ist, stehen „Vorschlag übernehmen“ und
//   „Sprint starten (XP)“ in einer festen Leiste über der unteren Navigation.
// - Das Schätz-Diagramm erscheint erst, wenn es Daten hat.
// - Widget-Test: nach vorschlag-uebernehmen ist planung-abschliessen
//   ohne Scrollen antippbar.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/planung_skin.dart';
import 'package:gitquest/render/schaetz_graph.dart';

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  group('FIX-05 — Feste Aktionsleiste und Schätzdiagramm-Bedingung', () {
    testWidgets('Schätz-Diagramm erscheint erst, wenn es Daten hat',
        (tester) async {
      const plan = SprintPlan(art: Projektart.software);

      // (A) Ohne Daten (belegPunkte leer): SchaetzGraph wird NICHT angezeigt
      await tester.pumpWidget(_huelle(PlanningAnsicht(
        plan: plan,
        sprintNummer: 1,
        onZiehen: (_) {},
        onZuruecklegen: (_) {},
        onUebernehmen: () {},
        onUeberspringen: () {},
        onBearbeiten: (_) {},
        onNeu: () {},
        onRang: (_, __) {},
        belegPunkte: const [],
      )));
      await tester.pumpAndSettle();

      expect(find.byType(SchaetzGraph), findsNothing);

      // (B) Mit Daten (belegPunkte vorhanden): SchaetzGraph wird angezeigt
      await tester.pumpWidget(_huelle(PlanningAnsicht(
        plan: plan,
        sprintNummer: 1,
        onZiehen: (_) {},
        onZuruecklegen: (_) {},
        onUebernehmen: () {},
        onUeberspringen: () {},
        onBearbeiten: (_) {},
        onNeu: () {},
        onRang: (_, __) {},
        belegPunkte: const [SchaetzPunkt(10, 20)],
      )));
      await tester.pumpAndSettle();

      expect(find.byType(SchaetzGraph), findsOneWidget);
    });

    testWidgets(
        'nach vorschlag-uebernehmen ist planung-abschliessen ohne Scrollen antippbar',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var uebernommen = false;
      var plan = const SprintPlan(art: Projektart.software);

      await tester.pumpWidget(_huelle(StatefulBuilder(
        builder: (context, setState) {
          return PlanningAnsicht(
            plan: plan,
            sprintNummer: 1,
            onZiehen: (a) => setState(() => plan = plan.mitZug(a)),
            onZuruecklegen: (id) => setState(() => plan = plan.ohneZug(id)),
            onUebernehmen: () => uebernommen = true,
            onUeberspringen: () {},
            onBearbeiten: (_) {},
            onNeu: () {},
            onRang: (_, __) {},
            onVorschlag: () => setState(() => plan = plan.vorschlag()),
            belegPunkte: const [],
          );
        },
      )));
      await tester.pumpAndSettle();

      // Vorschlag übernehmen antippen
      final vorschlagBtn = find.byKey(const Key('vorschlag-uebernehmen'));
      expect(vorschlagBtn, findsOneWidget);
      await tester.tap(vorschlagBtn);
      await tester.pumpAndSettle();

      // Nach dem Vorschlag liegen mindestens 4 Stories im Sprint
      expect(plan.gezogen.length, greaterThanOrEqualTo(4));

      // planung-abschliessen ist direkt und ohne Scrollen antippbar
      final startBtn = find.byKey(const Key('planung-abschliessen'));
      expect(startBtn, findsOneWidget);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      expect(uebernommen, isTrue);
    });

    testWidgets(
        'Im Spielkontext: Tag 0 Planung öffnen, Vorschlag übernehmen, Sprint starten ohne Scrollen',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const SpielShell(konfig: SpielKonfiguration.schnell),
      ));
      await tester.pumpAndSettle();

      // Tipp auf Heute-Aktion "Sprint 1 planen"
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();

      // Vorschlag übernehmen
      final vorschlagFinder = find.byKey(const Key('vorschlag-uebernehmen'));
      expect(vorschlagFinder, findsAtLeastNWidgets(1));
      await tester.tap(vorschlagFinder.last);
      await tester.pumpAndSettle();

      // Sprint starten ist sofort antippbar ohne Scrollen
      final startFinder = find.byKey(const Key('planung-abschliessen'));
      expect(startFinder, findsAtLeastNWidgets(1));
      await tester.tap(startFinder.last);
      await tester.pumpAndSettle();

      // Zurück im Büro mit gestartetem Sprint
      expect(find.byKey(const Key('heute-karte')), findsOneWidget);
    });
  });
}
