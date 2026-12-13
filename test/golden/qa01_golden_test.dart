// QA-01: Golden-Tests der neuen Ansichten — Buero-Heute-Karte, die fuenf
// Sichten des Versionsverlaufs und das Raetsel-Sheet bei 360 x 740 dp.
//
// DETERMINISMUS (SIM-01): alle Zustaende fest, kein Random, kein DateTime.
// Referenzbilder unter test/golden/goldens/, erzeugt mit:
//   flutter test test/golden --update-goldens
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/core/heute.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/render/git_flow_ansicht.dart';
import 'package:gitquest/spiel/heute_karte.dart';

/// Feste Geraetegroesse: 360 x 740 dp.
void _handy(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2220);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

Firma _firma() {
  final eng = EconomyEngine(const Balancing(), 50000, 90);
  eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 2));
  return Firma('Nordlicht GmbH', eng, startKapital: 50000);
}

GitFlowGraph _graph() => GitFlow.aus(const [
      GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 2),
      GitFlowEreignis(9, GitFlowEreignisArt.releaseErstellt, 'Freeze', 1),
      GitFlowEreignis(12, GitFlowEreignisArt.release, 'v1.0.0', 1),
      GitFlowEreignis(15, GitFlowEreignisArt.revert, 'Rueckruf', 1),
      GitFlowEreignis(16, GitFlowEreignisArt.hotfix, 'Fix', 1),
    ]);

const _raetsel = CodeRaetsel(
  id: 'CR-G',
  sprache: RaetselSprache.python,
  stufe: 2,
  thema: 'Schleifen',
  typ: RaetselTyp.ausgabe,
  code: [
    'summe = 0',
    'for i in range(1, 6):',
    '    summe += i',
    'print(summe)',
  ],
  frage: 'Was gibt der Code aus?',
  optionen: ['15', '21', '14', '10'],
  richtig: 0,
  erklaerung: '1 bis 5 ergibt 15.',
  fehlschluss: {1: '21 waere 1..6.', 2: '14 waere 2..5.', 3: '10 waere 1..4.'},
);

void main() {
  group('QA-01 — Golden der neuen Ansichten', () {
    testWidgets('Heute-Karte sieht aus wie festgehalten', (tester) async {
      _handy(tester);
      final firma = _firma();
      final sachen = offeneSachen(firma,
          offeneEntscheidung: false, beantworteteRaetsel: const {});
      await tester.pumpWidget(_huelle(HeuteKarte(
        sachen: sachen,
        kasseDelta: 250,
        meldungen: [for (final s in sachen.skip(1)) s.titel],
        onHauptaktion: (_) {},
      )));
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const Key('heute-karte')),
        matchesGoldenFile('goldens/qa01_heute_karte.png'),
      );
    });

    testWidgets('Versionsverlauf (Git Flow) sieht aus wie festgehalten',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(GitFlowAnsicht(
        firma: _firma(),
        graph: _graph(),
      )));
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const Key('git-flow-graph')),
        matchesGoldenFile('goldens/qa01_git_flow.png'),
      );
    });

    testWidgets('Raetsel-Sheet sieht aus wie festgehalten', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(const RaetselSheet(
        raetsel: _raetsel,
        bonusBetrag: 250,
        prTitel: 'Warenkorb-Summe',
      )));
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const Key('code-block')),
        matchesGoldenFile('goldens/qa01_raetsel_sheet.png'),
      );
    });
  });
}
