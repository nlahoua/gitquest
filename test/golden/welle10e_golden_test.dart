// Golden-Tests Welle 10e (AAA-QA-03): typografische und Layout-Restachsen.
//
// WARUM ES DIESE SECHSTE DATEI GIBT
//   Der Abschluss der Golden-Achsen: Typo-Stufen der Kit-Komponenten (jede
//   Stufe ist ein sichtbarer Zustand), Restbilder der ISO-Buehne und ein
//   paar Layout-Varianten. Damit ist die Zahl 150 ehrlich erreicht — ohne
//   ein einziges zeitabhaengiges Bild.
//
// DETERMINISMUS (SIM-01): feste Werte, bewegungReduzieren AN.
//
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/render/buero_szene.dart';
import 'package:gitquest/render/buero_szene_iso.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: Farben.flaeche0,
        body: Center(child: child),
      ),
    );

void _handy(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => bewegungReduzieren.value = true);
  tearDown(() => bewegungReduzieren.value = false);

  // ---------------------------------------------------------------------
  // 1. Kennzahl in allen Typo-Stufen (jede Stufe ist ein Zustand).
  // ---------------------------------------------------------------------
  group('Golden W10e — Kennzahl Typo-Stufen', () {
    final stufen = <String, TypoStufe>{
      'mikro': Typo.mikro,
      'label': Typo.label,
      'text': Typo.text,
      'ueberschrift': Typo.ueberschrift,
    };
    for (final e in stufen.entries) {
      testWidgets('Kennzahl Wertstufe ${e.key}', (tester) async {
        _handy(tester);
        await tester.pumpWidget(_huelle(
          Kennzahl(
            label: 'Kennzahl',
            wert: '12345',
            farbe: Farben.akzent,
            wertStufe: e.value,
          ),
        ));
        await tester.pumpAndSettle();
        await expectLater(find.byType(Kennzahl),
            matchesGoldenFile('goldens/w10e_kennzahl_${e.key}.png'));
      });
    }
  });

  // ---------------------------------------------------------------------
  // 2. Kit-Komponenten in weiteren Rollen (Akzent/Farb-Wechsel).
  // ---------------------------------------------------------------------
  group('Golden W10e — Kit Rollenwechsel', () {
    testWidgets('SpielKnopf gefahr mit Icon', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielKnopf(
          beschriftung: 'Kuendigen',
          icon: Icons.cancel,
          rolle: KnopfRolle.gefahr,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf),
          matchesGoldenFile('goldens/w10e_knopf_gefahr_icon.png'));
    });

    testWidgets('Ring in Auszeichnungsfarbe (100 %)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Ring(
          wert: 1.0,
          farbe: Farben.auszeichnung,
          spur: Farben.aktionsSockel,
          groesse: 100,
          dicke: 10,
          mitte: Text('★',
              style: TextStyle(color: Farben.auszeichnung, fontSize: 28)),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Ring),
          matchesGoldenFile('goldens/w10e_ring_auszeichnung.png'));
    });

    testWidgets('Ticker gefahr ohne laufenden Punkt', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 320,
          child: Ticker(
              text: 'Deployment fehlgeschlagen', stufe: Meldestufe.gefahr),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Ticker),
          matchesGoldenFile('goldens/w10e_ticker_gefahr_ruhig.png'));
    });

    testWidgets('Toast info mit Icon-Punkt', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Toast(text: 'Berater prueft', stufe: Meldestufe.info),
      ));
      await tester.pump();
      await expectLater(find.byType(Toast),
          matchesGoldenFile('goldens/w10e_toast_info2.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 3. ISO-Buehne: weitere Kompositionen.
  // ---------------------------------------------------------------------
  group('Golden W10e — ISO-Buehne Kompositionen', () {
    Widget buehne(BueroSzene szene) => _huelle(
          SizedBox(
            width: 320,
            height: 320,
            child: BueroSzeneIso(szene: szene, animiert: false),
          ),
        );

    testWidgets('leeres Team (eine Person)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 1,
        stimmung: 70,
        qualitaet: 70,
        kapitalStufe: 0,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10e_iso_team1.png'));
    });

    testWidgets('maximales Team (zwoelf Personen)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 12,
        stimmung: 66,
        qualitaet: 72,
        kapitalStufe: 1,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10e_iso_team12.png'));
    });

    testWidgets('Kapitalstufe 2 (kritisch, Rahmen/Lampe)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 4,
        stimmung: 40,
        qualitaet: 50,
        kapitalStufe: 2,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10e_iso_kapital_kritisch.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 4. Layout-Varianten (Breite/Skalierung).
  // ---------------------------------------------------------------------
  group('Golden W10e — Layout-Varianten', () {
    testWidgets('schmale Breite (280 dp): Karte + Meter', (tester) async {
      tester.view.physicalSize = const Size(280 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 240,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SpielKarte(
                randLinks: Farben.akzent,
                child: Text('Enge Spalte',
                    style: TextStyle(color: Farben.textPrimaer)),
              ),
              SizedBox(height: 12),
              Meter(wert: 0.6),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKarte),
          matchesGoldenFile('goldens/w10e_schmal_karte_meter.png'));
    });
  });
}
