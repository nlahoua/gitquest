// PERF-03: Leerlauf-Animationen und Dauerlaeufer drosseln.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/buero_szene.dart';
import 'package:gitquest/render/buero_szene_iso.dart';

Firma _testFirma() {
  final eng = EconomyEngine();
  return Firma('Testfirma', eng, dayOf90: 10);
}

void main() {
  group('PERF-03 — Dauerlaeufer im Buero drosseln', () {
    tearDown(() => bewegungReduzieren.value = false);

    testWidgets('BueroAnsicht haelt Animation an, wenn animiert: false',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BueroAnsicht(
            firma: _testFirma(),
            animiert: false,
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.binding.hasScheduledFrame, isFalse,
          reason: 'Mit animiert: false darf im Leerlauf kein Frame anstehen.');
    });

    testWidgets(
        'BueroAnsicht haelt Animation an, wenn bewegungReduzieren AN ist',
        (tester) async {
      bewegungReduzieren.value = true;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BueroAnsicht(
            firma: _testFirma(),
            animiert: true,
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.binding.hasScheduledFrame, isFalse,
          reason:
              'Mit bewegungReduzieren AN darf kein Leerlauf-Frame anstehen.');
    });

    testWidgets('BueroSzeneIso stoppt Animation bei bewegungReduzieren',
        (tester) async {
      bewegungReduzieren.value = true;

      const szene = BueroSzene(teamgroesse: 4, stimmung: 80, kapitalStufe: 0);
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: BueroSzeneIso(
            szene: szene,
            animiert: true,
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.binding.hasScheduledFrame, isFalse,
          reason: 'Iso-Szene muss bei bewegungReduzieren pausieren.');
    });
  });
}
