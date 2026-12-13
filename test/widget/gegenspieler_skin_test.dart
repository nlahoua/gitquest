// Widget-Tests fuer SD-05 — Rivalen-Balken und Kundenlaune-Sprechblase.
//
// Die Widgets muessen auf Handybreite ohne Overflow rendern und beide
// Gegenspieler sichtbar machen (Abnahme: „Rivalen-Balken und Kundenlaune
// auf dem Hauptbildschirm").

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/gegenspieler.dart';
import 'package:gitquest/render/gegenspieler_skin.dart';

void main() {
  group('SD-05 RivalenBalken', () {
    testWidgets('zeigt Rivale, Markt-Bonus und keinen Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: RivalenBalken(
            rennen: MarktRennen.standard(releaseTag: 80),
            spieler: 12000,
            tag: 10,
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      // Der Rivalenname steht sowohl im Kopf als auch im Markt-Hinweis.
      expect(find.textContaining('Konkurrenz GmbH'), findsWidgets);
      expect(find.textContaining('Markt-Bonus'), findsOneWidget);
      expect(find.textContaining('Spieler'), findsOneWidget);
    });

    testWidgets('der Balken kippt die Fuehrungs-Anzeige mit dem Kapital',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: RivalenBalken(
            rennen: MarktRennen.standard(releaseTag: 80),
            spieler: 40000,
            tag: 10,
          ),
        ),
      ));
      expect(find.textContaining('Ihr führt'), findsOneWidget);
    });
  });

  group('SD-05 KundenlauneBlase', () {
    testWidgets('zeigt Stufe, Wert und Sprechblase — ohne Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final laune = Kundenlaune.ausLage(guteEntscheidungen: 6);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: KundenlauneBlase(laune: laune)),
      ));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Kundenlaune'), findsOneWidget);
      expect(find.textContaining('/100'), findsOneWidget);
      // Die Blase traegt einen Satz in Anfuehrungszeichen.
      expect(find.textContaining('„'), findsOneWidget);
    });

    testWidgets('veraergerte Laune rendert ebenso sauber', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: KundenlauneBlase(
            laune: Kundenlaune.ausLage(schlechteEntscheidungen: 8),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Verärgert'), findsOneWidget);
    });
  });
}
