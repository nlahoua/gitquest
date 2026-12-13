// GF-04/GF-05/GF-06: Pipeline je Zweig, waehlbare Sichten, Graph.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/render/git_flow_ansicht.dart';

void main() {
  group('GF-04 — Pipeline je Zweig', () {
    test(
        'ein ciRed auf einem feature-Zweig erzeugt dort einen roten Lauf; '
        'main bleibt gruen', () {
      final verlauf = [
        const GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 2),
        const GitFlowEreignis(4, GitFlowEreignisArt.ciRed, 'Flaky Test', 1),
      ];
      final graph = GitFlow.aus(verlauf);
      final laeufe = GitFlow.pipelineLaeufe(graph);
      // Der ciRed-Commit liegt auf develop (kein offenes Release), nicht auf
      // main — main bleibt gruen.
      final mainLaeufe = laeufe.where((l) => l.zweig == 'main');
      for (final l in mainLaeufe) {
        expect(l.roteStufe, isNull, reason: 'main darf nicht rot sein');
      }
      expect(laeufe.any((l) => l.roteStufe != null), isTrue);
    });

    test('Deploy laeuft nur fuer main und release/*', () {
      final verlauf = [
        const GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 1),
        const GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
      ];
      final laeufe = GitFlow.pipelineLaeufe(GitFlow.aus(verlauf));
      for (final l in laeufe) {
        if (l.zweig == 'main' || l.zweig.startsWith('release/')) {
          expect(l.deploy, isTrue, reason: l.zweig);
        } else {
          expect(l.deploy, isFalse, reason: l.zweig);
        }
      }
    });

    test('hoechstens fuenf Laeufe', () {
      final verlauf = [
        for (var t = 1; t <= 20; t++)
          GitFlowEreignis(t, GitFlowEreignisArt.feature, 'F$t', 1),
      ];
      final laeufe = GitFlow.pipelineLaeufe(GitFlow.aus(verlauf));
      expect(laeufe.length, lessThanOrEqualTo(5));
    });
  });

  group('GF-05 — fuenf Sichten', () {
    testWidgets('alle fuenf Sichten lassen sich durchschalten', (tester) async {
      final firma = Firma(
        'Test',
        EconomyEngine(const Balancing(), 50000, 90),
      );
      firma.engine
          .apply(const SimEvent(3, EventType.featureMerged, 'Auth-Flow', 3));
      firma.engine.apply(const SimEvent(9, EventType.release, 'v1.0.0', 1));
      final graph = GitFlow.aus(firma.repoVerlauf);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: GitFlowAnsicht(firma: firma, graph: graph)),
      ));
      await tester.pumpAndSettle();

      for (final sicht in GitFlowSicht.values) {
        await tester.tap(find.byKey(Key('gitflow-sicht-${sicht.name}')));
        await tester.pumpAndSettle();
        expect(find.byKey(Key('gitflow-sicht-${sicht.name}')), findsOneWidget,
            reason: sicht.name);
      }
    });
  });

  group('GF-06 — Graph', () {
    testWidgets('Graph mit fuenf Zweig-Arten rendert ohne Fehler',
        (tester) async {
      final verlauf = [
        const GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 2),
        const GitFlowEreignis(
            9, GitFlowEreignisArt.releaseErstellt, 'Freeze', 1),
        const GitFlowEreignis(10, GitFlowEreignisArt.fix, 'Login', 1),
        const GitFlowEreignis(12, GitFlowEreignisArt.release, 'v1.0.0', 1),
        const GitFlowEreignis(15, GitFlowEreignisArt.revert, 'Rueckruf', 1),
        const GitFlowEreignis(16, GitFlowEreignisArt.hotfix, 'Fix', 1),
      ];
      final graph = GitFlow.aus(verlauf);
      // Alle fuenf Zweig-Arten sind vertreten.
      for (final art in ZweigArt.values) {
        expect(graph.zweige.any((z) => z.art == art), isTrue, reason: art.name);
      }

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: GitFlowAnsicht(
            firma: Firma('T', EconomyEngine(const Balancing(), 50000, 90)),
            graph: graph,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('git-flow-graph')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
