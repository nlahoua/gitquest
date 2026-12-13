// QA-04: Der Git-Flow-Graph mit 300 Commits baut ohne Fehler; der Painter
// zeichnet nur den sichtbaren Ausschnitt (horizontal scrollbar).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/render/git_flow_ansicht.dart';

void main() {
  test('GitFlow.aus baut 300 Commits ohne Fehler', () {
    final verlauf = <GitFlowEreignis>[
      for (var t = 1; t <= 100; t++)
        GitFlowEreignis(t, GitFlowEreignisArt.feature, 'Feature $t', 3),
    ];
    final graph = GitFlow.aus(verlauf);
    expect(graph.commits.length, greaterThan(300),
        reason: '100 Features x 3 Commits + Merges > 300');
    expect(graph.versionen.length, greaterThanOrEqualTo(1));
  });

  testWidgets('GitFlowAnsicht rendert einen grossen Graphen ohne Fehler',
      (tester) async {
    final verlauf = <GitFlowEreignis>[
      for (var t = 1; t <= 100; t++)
        GitFlowEreignis(t, GitFlowEreignisArt.feature, 'Feature $t', 3),
    ];
    final graph = GitFlow.aus(verlauf);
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
}
