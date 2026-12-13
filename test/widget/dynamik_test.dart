// Tests fuer die Dynamik-Ableitungen.
//
// Die Rechenlogik liegt in `lib/core/dynamik.dart` (reines Dart) — hier
// werden dieselben Faelle geprueft, die auch der Headless-Guard
// (tool/dynamik_guard_check.dart) faehrt. So bleiben die Graphen-Grundlagen
// unabhaengig vom Flutter-Test-Host belegt.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/dynamik.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/ki.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/render/dynamik.dart' as render;

void main() {
  group('BurnRate', () {
    test('reihe summiert Einnahmen und Ausgaben je Tag', () {
      final ledger = [
        const LedgerEntry(1, 'Fixkosten', '220', -220, 9780,
            art: LedgerArt.fixkosten),
        const LedgerEntry(1, 'Merge', '1500', 1500, 11280,
            art: LedgerArt.merge),
        const LedgerEntry(2, 'Fixkosten', '220', -220, 11060,
            art: LedgerArt.fixkosten),
      ];
      final r = BurnRate.reihe(ledger, 2);
      expect(r.length, 2);
      expect(r[0].einnahmen, 1500);
      expect(r[0].ausgaben, 220);
      expect(r[0].netto, 1280);
      expect(r[1].netto, -220);
    });

    test('nettoBurn ist negativ, wenn die Ausgaben die Einnahmen uebersteigen',
        () {
      final ledger = [
        for (int d = 1; d <= 14; d++)
          LedgerEntry(d, 'Fixkosten', '300', -300, 10000 - d * 300,
              art: LedgerArt.fixkosten),
      ];
      expect(BurnRate.nettoBurn(ledger, 14, fenster: 14), closeTo(-300, 0.001));
    });

    test('countdownTage rechnet Resttage bis Kapital 0', () {
      expect(BurnRate.countdownTage(1000, 100), 10);
      expect(BurnRate.countdownTage(1000, -50), isNull);
      expect(BurnRate.countdownTage(0, 100), 0);
    });
  });

  group('EntscheidungsTimeline', () {
    test('zieht nur Entscheidungs-Buchungen', () {
      final ledger = [
        const LedgerEntry(3, 'jetzt-mergen', '1800', 1800, 11800,
            art: LedgerArt.entscheidung),
        const LedgerEntry(4, 'Fixkosten', '220', -220, 11580,
            art: LedgerArt.fixkosten),
        const LedgerEntry(5, 'refactoring', '-500', -500, 11080,
            art: LedgerArt.entscheidung),
      ];
      final m = EntscheidungsTimeline.marken(ledger);
      expect(m.length, 2);
      expect(m[0].tag, 3);
      expect(m[0].optionsId, 'jetzt-mergen');
      expect(m[1].kapitalEffekt, -500);
    });
  });

  group('GesundheitsProfil', () {
    test('normalisiert Achsen auf 0..1', () {
      final s = EngineState(
          capital: 25000,
          quality: 50,
          reputation: 25,
          debt: 30000,
          openBugs: 6);
      final p = GesundheitsProfil.ausEngine(s);
      expect(p.kapital, closeTo(0.5, 0.001));
      expect(p.qualitaet, closeTo(0.5, 0.001));
      expect(p.reputation, closeTo(0.25, 0.001));
      expect(p.schuldenfrei, closeTo(0.5, 0.001));
      expect(p.bugHygiene, closeTo(0.5, 0.001));
    });

    test('klemmt Extreme auf 0..1', () {
      final s = EngineState(
          capital: -5000,
          quality: 0,
          reputation: 0,
          debt: 200000,
          openBugs: 99);
      expect(
          GesundheitsProfil.ausEngine(s).werte.every((w) => w >= 0 && w <= 1),
          isTrue);
    });
  });

  group('ZielFortschrittRechner', () {
    test('meldet in Gefahr, wenn der Fortschritt hinter der Zeit liegt', () {
      final p = Progression.fuerQuartal(90);
      final s = EngineState(capital: 1000, quality: 62, openBugs: 0);
      final f = ZielFortschrittRechner.fuer(s, p, 45);
      expect(f.firstWhere((x) => x.titel.contains('Kapital')).inGefahr, isTrue);
      // KALIBRIERUNG 2026-10-15 (Welle 39): Der Ziel-Titel der Progression
      // traegt seit UI-08 den ECHTEN Umlaut („Qualität", spielersichtlicher
      // Text). Der Test suchte noch die Ersatzschreibung und lief deshalb in
      // ein „Bad state: No element" — nachgezogen, die Absicht bleibt.
      expect(
          f.firstWhere((x) => x.titel.contains('Qualität')).erfuellt, isTrue);
    });

    test('erfuellte Ziele sind nie in Gefahr', () {
      final p = Progression.fuerQuartal(90);
      final s = EngineState(capital: 40000, quality: 70, openBugs: 0);
      final f = ZielFortschrittRechner.fuer(s, p, 90);
      expect(f.where((x) => x.erfuellt).every((x) => !x.inGefahr), isTrue);
    });
  });

  group('Momentum', () {
    test('Trendpfeil folgt dem Delta', () {
      expect(Momentum.zeile('X', 100, 50).pfeil, '↑');
      expect(Momentum.zeile('X', 50, 100).pfeil, '↓');
      expect(Momentum.zeile('X', 100, 100).pfeil, '→');
    });

    test('kapital-Prognose verlaengert den Trend linear', () {
      final m = Momentum.kapital(11000, 10000, 10000, 10, stichtag: 20);
      expect(m.prognoseStichtag, isNotNull);
      expect(m.prognoseStichtag! > 11000, isTrue);
    });
  });

  group('Tradeoff', () {
    test('pfad hat einen Punkt je Tag bis bisTag', () {
      final pfad = Tradeoff.pfad(60, 5, {1: 10100}, 10000);
      expect(pfad.length, 5);
      expect(pfad.last.tag, 5);
      expect(pfad.first.kapital, 10100);
    });
  });

  group('Render-Widgets', () {
    testWidgets('BurnRateGraph zeigt den Countdown', (tester) async {
      // MaterialApp liefert die Directionality, die Text/RichText braucht —
      // sonst wirft der Test "No Directionality widget found" und prueft
      // gar keinen Inhalt.
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: render.BurnRateGraph(
            reihe: BurnRate.reihe(const [
              LedgerEntry(1, 'Fixkosten', '300', -300, 9700,
                  art: LedgerArt.fixkosten),
            ], 1),
            kapital: 9700,
            nettoBurn: 300,
            countdownTage: 32,
          ),
        ),
      ));
      expect(find.textContaining('noch 32 Tage'), findsOneWidget);
    });

    testWidgets('BurnRateGraph laeuft auf schmaler Karte nicht ueber',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: render.BurnRateGraph(
            reihe: BurnRate.reihe(const [
              LedgerEntry(1, 'Fixkosten', '3000000', -3000000, 9700,
                  art: LedgerArt.fixkosten),
            ], 1),
            kapital: 9700,
            nettoBurn: 3000000,
            countdownTage: 320,
          ),
        ),
      ));
      // Ein RenderFlex-Overflow wuerde hier als Ausnahme auftauchen.
      expect(tester.takeException(), isNull);
      expect(find.textContaining('noch 320 Tage'), findsOneWidget);
    });
  });

  // -------------------------------------------------------------------------
  // KI-02: die KI-Wirkung in der Analyse — rendert mit UND ohne Abo sauber.
  // -------------------------------------------------------------------------
  group('KI in der Analyse (KI-02)', () {
    render.KiWirkungKarte karte(KiAbo? abo) => render.KiWirkungKarte(
          wirkung: KiWirkung.ausTeam(Team(
            mitglieder: [
              for (final r in RollenKatalog.startteam(Projektart.software))
                Mitglied(rolle: r, eintrittTag: 0),
            ],
            projektTage: 90,
            ki: abo,
          )),
        );

    testWidgets('KiWirkungKarte ohne Abo zeigt den Nullzustand, kein Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: karte(null))),
      ));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Kein KI-Abo'), findsOneWidget);
    });

    testWidgets('KiWirkungKarte mit Abo zeigt Reifegrad, Tempo, Kosten',
        (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: karte(const KiAbo(KiAusrichtung.ersatz, 2)),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('Reifegrad'), findsOneWidget);
      expect(find.text('Tempo'), findsOneWidget);
      expect(find.text('Kosten'), findsOneWidget);
      expect(find.textContaining('Ersatz'), findsWidgets);
    });

    testWidgets('KiDurchsatzGraph rendert ohne Daten und ohne Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: render.KiDurchsatzGraph(reihe: [])),
      ));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Noch keine Daten'), findsOneWidget);
    });

    testWidgets('KiDurchsatzGraph rendert einen Verlauf, kein Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final t = Team(
        mitglieder: [
          for (final r in RollenKatalog.startteam(Projektart.software))
            Mitglied(rolle: r, eintrittTag: 0),
        ],
        projektTage: 12,
        ki: const KiAbo(KiAusrichtung.ersatz, 2),
      );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: render.KiDurchsatzGraph(reihe: KiDurchsatz.reihe(t)),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('Menschen'), findsOneWidget);
      expect(find.text('KI'), findsOneWidget);
    });
  });
}
