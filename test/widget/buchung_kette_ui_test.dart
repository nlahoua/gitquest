// Widget-Tests: Die Ursachenkette im Hauptbuch (Review 5, DAR-04).
//
// DIE ANFORDERUNG, die hier belegt wird:
//   ANTIPPEN einer Buchung zeigt ihre Herkunft als Kette. Vor dem Tippen ist
//   das Hauptbuch schlank (#87-Zeile); danach steht die Kette da.
//
// WARUM ALS WIDGET-TEST UND NICHT NUR ALS LOGIK-TEST:
//   Die Anforderung ist eine BEDIEN-Anforderung („Antippen zeigt ..."). Der
//   Logik-Test allein koennte gruen sein, waehrend das Antippen nichts tut.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/buchung_zeile.dart';
import 'package:gitquest/render/tool_skin.dart';

/// Feste Firma mit einem gefuellten Hauptbuch (SIM-01 — kein Zufall).
Firma _firma() {
  final eng = EconomyEngine();
  eng.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
  eng.apply(const SimEvent(2, EventType.bugFixed, 'Login-Bug', 2));
  return Firma('Nordlicht GmbH', eng, dayOf90: 2);
}

void main() {
  testWidgets('DAR-04: ein Tippen auf die Zeile klappt die Kette auf',
      (tester) async {
    final buchung = _firma().buchungen.last;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: BuchungsZeile(buchung: buchung)),
    ));

    // Vor dem Tippen: die Zeile (#87) steht, die Kette ist NICHT da.
    expect(find.text(buchung.cause), findsOneWidget);
    expect(find.textContaining(' → '), findsNothing);

    await tester
        .tap(find.byKey(Key('buchung-${buchung.day}-${buchung.cause}')));
    await tester.pumpAndSettle();

    // Danach: die Kette mit den Gliedern (mindestens zwei).
    expect(find.textContaining(' → '), findsOneWidget);
    final liegt = find.byKey(Key('kette-${buchung.day}-${buchung.cause}'));
    expect(liegt, findsOneWidget);
    final text = tester.widget<Text>(
      find.descendant(of: liegt, matching: find.byType(Text)),
    );
    expect(text.data, contains(buchung.cause));
    expect(text.data, contains('€'));

    // Ein zweites Tippen klappt wieder zu.
    await tester
        .tap(find.byKey(Key('buchung-${buchung.day}-${buchung.cause}')));
    await tester.pumpAndSettle();
    expect(find.textContaining(' → '), findsNothing);
  });

  testWidgets('DAR-04: das Hauptbuch baut jede Zeile als antippbare Buchung',
      (tester) async {
    // Eine hohe Flaeche, damit das Hauptbuch (unten in der Liste) ohne
    // Scrollen gebaut wird — so prueft der Test die VERDRAHTUNG, nicht die
    // Scroll-Mechanik.
    tester.view.physicalSize = const Size(1080, 23400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: FinanzSkin(firma: _firma())),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(BuchungsZeile), findsWidgets,
        reason: 'jede Hauptbuch-Zeile traegt ihre Ursachenkette bei sich');
  });
}
