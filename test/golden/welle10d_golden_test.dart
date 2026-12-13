// Golden-Tests Welle 10d (AAA-QA-03): Gegenspieler-Ansichten + Restbilder.
//
// WARUM ES DIESE FUENFTE DATEI GIBT
//   Der Rivale und die Kundenlaune sind feste, deterministische Ableitungen
//   aus Spielwerten (kein Random, kein DateTime) — golden-faehig und bisher
//   ungesichert. Dazu kommen Restbilder der ISO-Buehne, damit die
//   Bandbreite der Firmzustaende breiter abgedeckt ist.
//
// DETERMINISMUS (SIM-01): feste Rivale/Kundenlaune-Werte, bewegungReduzieren AN.
//
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/core/gegenspieler.dart';
import 'package:gitquest/core/spiel_dynamik.dart';
import 'package:gitquest/render/buero_szene.dart';
import 'package:gitquest/render/buero_szene_iso.dart';
import 'package:gitquest/render/gegenspieler_skin.dart';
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

const _rivale =
    Rivale(name: 'Konkurrenz GmbH', startKapital: 10000, wachstumProTag: 200);

void main() {
  setUp(() => bewegungReduzieren.value = true);
  tearDown(() => bewegungReduzieren.value = false);

  // ---------------------------------------------------------------------
  // 1. Rivalen-Balken: Spieler vorn und hinten.
  // ---------------------------------------------------------------------
  group('Golden W10d — Rivalen-Balken', () {
    testWidgets('Spieler fuehrt (vorn)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 340,
          child: RivalenBalken(
            rennen: MarktRennen(rivale: _rivale, releaseTag: 80),
            spieler: 42000,
            tag: 60,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(RivalenBalken),
          matchesGoldenFile('goldens/w10d_rivale_vorn.png'));
    });

    testWidgets('Rivale fuehrt (hinten)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 340,
          child: RivalenBalken(
            rennen: MarktRennen(rivale: _rivale, releaseTag: 80),
            spieler: 6000,
            tag: 60,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(RivalenBalken),
          matchesGoldenFile('goldens/w10d_rivale_hinten.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 2. Kundenlaune in allen vier Stufen.
  // ---------------------------------------------------------------------
  group('Golden W10d — Kundenlaune-Stufen', () {
    Widget blase(Kundenlaune laune) => _huelle(
          SizedBox(width: 340, child: KundenlauneBlase(laune: laune)),
        );

    testWidgets('begeistert', (tester) async {
      _handy(tester);
      await tester.pumpWidget(blase(Kundenlaune.ausLage(
        erfuellteZusagen: 3,
        qualitaet: 85,
        guteEntscheidungen: 2,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KundenlauneBlase),
          matchesGoldenFile('goldens/w10d_laune_begeistert.png'));
    });

    testWidgets('zufrieden (Startwert)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(blase(Kundenlaune.start));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KundenlauneBlase),
          matchesGoldenFile('goldens/w10d_laune_zufrieden.png'));
    });

    testWidgets('ungeduldig', (tester) async {
      _handy(tester);
      await tester.pumpWidget(blase(Kundenlaune.ausLage(
        verzugTage: 8,
        qualitaet: 55,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KundenlauneBlase),
          matchesGoldenFile('goldens/w10d_laune_ungeduldig.png'));
    });

    testWidgets('veraergert', (tester) async {
      _handy(tester);
      await tester.pumpWidget(blase(Kundenlaune.ausLage(
        gerisseneZusagen: 3,
        verzugTage: 20,
        qualitaet: 25,
        schlechteEntscheidungen: 2,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KundenlauneBlase),
          matchesGoldenFile('goldens/w10d_laune_veraergert.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 3. ISO-Buehne: Restbilder der Firmzustaende.
  // ---------------------------------------------------------------------
  group('Golden W10d — ISO-Buehne Restzustaende', () {
    Widget buehne(BueroSzene szene) => _huelle(
          SizedBox(
            width: 320,
            height: 320,
            child: BueroSzeneIso(szene: szene, animiert: false),
          ),
        );

    testWidgets('Verzug (Sonne tief, Fenster gedaempft)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 5,
        stimmung: 55,
        qualitaet: 60,
        verzugTage: 7,
        kapitalStufe: 1,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10d_iso_verzug.png'));
    });

    testWidgets('Bugs (rote Marker, CI rot)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 4,
        stimmung: 45,
        qualitaet: 40,
        offeneBugs: 9,
        kapitalStufe: 1,
        ciGruen: false,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10d_iso_bugs.png'));
    });

    testWidgets('blockiert (Stau sichtbar)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 6,
        stimmung: 30,
        qualitaet: 45,
        blockierteTage: 6,
        verzugTage: 10,
        kapitalStufe: 2,
        ciGruen: false,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10d_iso_blockiert.png'));
    });

    testWidgets('KI-Reifegrad hoch (viele Bildschirme)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 7,
        stimmung: 78,
        qualitaet: 80,
        kiStufe: 5,
        sprintPhase: 0.5,
        kapitalStufe: 0,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10d_iso_ki_hoch.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 4. Restbilder der Kit-Komponenten.
  // ---------------------------------------------------------------------
  group('Golden W10d — Kit-Restbilder', () {
    testWidgets('Ring 25 % (Viertelbogen)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Ring(wert: 0.25, farbe: Farben.akzent, groesse: 88, dicke: 12),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Ring), matchesGoldenFile('goldens/w10d_ring_25.png'));
    });

    testWidgets('Meter 25 % (Akzent)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(width: 240, child: Meter(wert: 0.25)),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Meter), matchesGoldenFile('goldens/w10d_meter_25.png'));
    });

    testWidgets('Meter 75 % (Erfolg, Geist darueber)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 240,
          child: Meter(wert: 0.75, geistWert: 0.95, farbe: Farben.erfolg),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Meter),
          matchesGoldenFile('goldens/w10d_meter_75_geist.png'));
    });

    testWidgets('Portraet klein (32 dp)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Portraet(groesse: 32, farbe: Farben.warnung),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Portraet),
          matchesGoldenFile('goldens/w10d_portraet_klein.png'));
    });

    testWidgets('Kennzahl Wertstufe Text (klein)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Kennzahl(
          label: 'Sprint-Ziel',
          wert: '42 Punkte',
          farbe: Farben.akzentHell,
          wertStufe: Typo.text,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Kennzahl),
          matchesGoldenFile('goldens/w10d_kennzahl_text.png'));
    });

    testWidgets('Ticker ohne Icon (nur Punkt + Text)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 320,
          child:
              Ticker(text: 'Ein neuer Auftrag ist da', stufe: Meldestufe.info),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Ticker),
          matchesGoldenFile('goldens/w10d_ticker_ohne_icon.png'));
    });

    testWidgets('SpielKarte Erfolg-Randbalken', (tester) async {
      _handy(tester);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: const Scaffold(
          backgroundColor: Farben.flaeche0,
          body: Padding(
            padding: EdgeInsets.all(16),
            child: SizedBox(
              width: 320,
              child: SpielKarte(
                randLinks: Farben.erfolg,
                child: Text('Abgeschlossenes Ticket',
                    style: TextStyle(color: Farben.textPrimaer)),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKarte),
          matchesGoldenFile('goldens/w10d_karte_erfolg.png'));
    });

    testWidgets('Chip mit Icon (Erfolg)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielChip(
          beschriftung: 'Erledigt',
          farbe: Farben.erfolg,
          icon: Icons.check_circle,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielChip),
          matchesGoldenFile('goldens/w10d_chip_icon.png'));
    });

    testWidgets('SpielKnopf sekundaer mit Icon', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielKnopf(
          beschriftung: 'Zurueck',
          icon: Icons.arrow_back,
          rolle: KnopfRolle.sekundaer,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf),
          matchesGoldenFile('goldens/w10d_knopf_sekundaer_icon.png'));
    });
  });
}
