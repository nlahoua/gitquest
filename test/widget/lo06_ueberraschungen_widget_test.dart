import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/ueberraschungen.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/ueberraschung_dialog.dart';

void main() {
  group('LO-06: Kleine Überraschungen (Widget-Tests)', () {
    testWidgets(
        'UeberraschungDialog zeigt Symbol, Titel, Nachricht und Belohnung',
        (tester) async {
      final u = UeberraschungsKatalog.alle.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UeberraschungDialog(ueberraschung: u),
          ),
        ),
      );

      expect(find.byKey(const Key('ueberraschung-dialog')), findsOneWidget);
      expect(find.text(u.symbol), findsOneWidget);
      expect(find.text(u.titel), findsOneWidget);
      expect(find.text(u.nachricht), findsOneWidget);
      expect(find.byKey(const Key('ueberraschung-belohnung')), findsOneWidget);
      expect(find.text(u.belohnungText), findsOneWidget);
      expect(
          find.byKey(const Key('ueberraschung-danke-knopf')), findsOneWidget);
    });

    testWidgets('BueroAnsicht zeigt Büropflanzen-Easter-Egg und öffnet Dialog',
        (tester) async {
      final eng = EconomyEngine();
      final firma = Firma('Testfirma', eng, dayOf90: 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BueroAnsicht(
              firma: firma,
              animiert: false,
              tag: 1,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('buero-easter-egg-pflanze')), findsOneWidget);

      await tester.tap(find.byKey(const Key('buero-easter-egg-pflanze')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ueberraschung-dialog')), findsOneWidget);
      expect(
          find.byKey(const Key('ueberraschung-danke-knopf')), findsOneWidget);
    });
  });
}
