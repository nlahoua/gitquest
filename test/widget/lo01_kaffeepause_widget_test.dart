import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/kaffeepause.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/kaffeepause_dialog.dart';

void main() {
  group('LO-01: Kaffeepause (Widget-Tests)', () {
    testWidgets(
        'KaffeepauseSheet zeigt Dialog, Optionen und Auflösung mit Bonus',
        (tester) async {
      final moment = KaffeepauseKatalog.alle.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: KaffeepauseSheet(moment: moment),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('kaffeepause-sheet')), findsOneWidget);
      expect(find.text('Kaffeepause: ${moment.titel}'), findsOneWidget);
      expect(find.text(moment.dialog), findsOneWidget);
      expect(find.byKey(const Key('kaffeepause-option-0')), findsOneWidget);
      expect(find.byKey(const Key('kaffeepause-option-1')), findsOneWidget);
      expect(find.byKey(const Key('kaffeepause-option-2')), findsOneWidget);

      // Option 0 antippen
      await tester.tap(find.byKey(const Key('kaffeepause-option-0')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('kaffeepause-aufloesung')), findsOneWidget);
      expect(find.textContaining('Ruf +${moment.moralBonus}!'), findsOneWidget);
      expect(find.text(moment.pointe), findsOneWidget);
      expect(find.byKey(const Key('kaffeepause-schliessen-knopf')),
          findsOneWidget);
    });

    testWidgets('BueroAnsicht zeigt Kaffeepause-Bereich und Button',
        (tester) async {
      final eng = EconomyEngine();
      final firma = Firma('Testfirma', eng, dayOf90: 2);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BueroAnsicht(
              firma: firma,
              animiert: false,
              tag: 2,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('kaffeepause-bereich')), findsOneWidget);
      expect(find.byKey(const Key('kaffeepause-aktion-knopf')), findsOneWidget);
    });
  });
}
