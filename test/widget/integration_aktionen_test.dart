// VER-03: Die Git-Flow-Aktionen im Branches-Untertab — Knöpfe, Freigabe
// nach Git Flow und Vorschau vor dem Ausführen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/render/tool_skin.dart';

Firma _firmaMitFeature() {
  final eng = EconomyEngine();
  eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
  return Firma('Testfirma', eng, dayOf90: 3);
}

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('nach einem Feature-Merge ist "Release-Branch erstellen" aktiv',
      (tester) async {
    final firma = _firmaMitFeature();
    await tester.pumpWidget(_huelle(IntegrationSkin(
      firma: firma,
      untertab: 'branches',
      tag: 3,
    )));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('gitflow-aktion-releaseErstellen')),
        findsOneWidget);
    expect(find.textContaining('Release-Branch erstellen'), findsOneWidget);
    // Aktiv: der Text nennt KEINEN Grund (kein "—" Suffix).
    expect(find.textContaining('erst ein Feature'), findsNothing);
  });

  testWidgets(
      'Hotfix starten ist ohne Produktionsvorfall deaktiviert und nennt den Grund',
      (tester) async {
    final firma = _firmaMitFeature();
    await tester.pumpWidget(_huelle(IntegrationSkin(
      firma: firma,
      untertab: 'branches',
      tag: 3,
    )));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hotfix starten — kein Produktionsvorfall'),
        findsOneWidget);
  });

  testWidgets(
      'Tipp auf "Release-Branch erstellen" meldet die Aktion an die Shell',
      (tester) async {
    final firma = _firmaMitFeature();
    GitFlowAktion? gemeldet;
    await tester.pumpWidget(_huelle(IntegrationSkin(
      firma: firma,
      untertab: 'branches',
      tag: 3,
      onGitFlowAktion: (a) => gemeldet = a,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('gitflow-aktion-releaseErstellen')));
    await tester.pumpAndSettle();
    // Vorschau erscheint.
    expect(find.byKey(const Key('gitflow-aktion-bestaetigen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('gitflow-aktion-bestaetigen')));
    await tester.pumpAndSettle();

    expect(gemeldet, GitFlowAktion.releaseErstellen);
  });

  testWidgets('die Ausführung erzeugt einen release/-Zweig im Graphen',
      (tester) async {
    final firma = _firmaMitFeature();
    await tester.pumpWidget(_huelle(IntegrationSkin(
      firma: firma,
      untertab: 'branches',
      tag: 3,
      onGitFlowAktion: (a) => firma.engine.fuehreGitFlowAktion(
        aktion: a,
        tag: 3,
        titel: a.name,
      ),
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('gitflow-aktion-releaseErstellen')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gitflow-aktion-bestaetigen')));
    await tester.pumpAndSettle();

    final graph = GitFlow.aus(firma.repoVerlauf);
    expect(graph.zweige.any((z) => z.art == ZweigArt.release), isTrue);
  });
}
