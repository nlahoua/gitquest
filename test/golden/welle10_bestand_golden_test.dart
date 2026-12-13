// Golden-Tests Welle 10 (AAA-QA-03): die BESTANDS-Skins in weiteren
// Datenlagen + die Schluessel-ANIMATIONEN im stabilen Endzustand.
//
// WARUM ES DIESE DATEI GIBT
//   Die Bestands-Goldens zeigen die sechs Werkzeug-Skins an Tag 0 und an
//   einem VOLLEN Tag 45. Damit sind zwei Extrempunkte abgesichert — aber
//   nicht die Zwischen- und Sonderlagen: ein leeres Hauptbuch, ein
//   ueberfuelltes Ticket-Board, die ausgesprochene Krisenlage. Diese Datei
//   legt genau diese zusaetzlichen Datenlagen als Bilder fest.
//
// SCHLUESSEL-ANIMATIONEN IM ENDZUSTAND (Determinismus, SIM-01)
//   AAA-QA-03 verlangt auch die Schluessel-Animationen. Animationen sind
//   zeitabhaengig — ein Zwischenbild waere nicht reproduzierbar. Deshalb
//   steht hier IMMER der Endzustand: `bewegungReduzieren` AN (oder
//   animiert:false), dann pumpAndSettle. Das ist derselbe Trick, den die
//   Welle-8-Datei nutzt; hier wird er ueber die Animationen breiter belegt.
//
//   NICHT golden-faehig (ehrlich, siehe Bericht): der Countdown 3/2/1 der
//   Release-Show, der Sternefall zur Halbzeit, der Buchungsflug — das sind
//   Zeitpunkte INNERHALB einer Animation, die ein Standbild nur ueber echte
//   Uhren reproduzieren koennte. Wir sichern je die Endbilder.
//
// Referenzbilder liegen unter test/golden/goldens/ und werden erzeugt mit:
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/analyse_daten.dart';
import 'package:gitquest/render/analyse_seite.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/buero_szene.dart';
import 'package:gitquest/render/buero_szene_iso.dart';
import 'package:gitquest/render/kalender_skin.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/render/tool_skin_2.dart';
import 'package:gitquest/render/ziel_skin.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/ui/effekte/effekte.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';
import 'package:gitquest/ui/momente/momente.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void _handy(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// Eine LEERE Firma (Tag 0): frisches Hauptbuch, keine Huerden, kein Verzug.
Firma _firmaLeer() => Firma('Nordlicht GmbH', EconomyEngine(), dayOf90: 0);

/// Eine volle Firma (Tag 45) — dieselbe feste Buchung wie im Bestands-Test,
/// hier neu aufgebaut, damit diese Datei eigenstaendig ist.
Firma _firmaVoll() {
  final eng = EconomyEngine(const Balancing(), 9000, 90);
  var tag = 1;
  for (var w = 0; w < 7; w++) {
    for (var m = 0; m < 3; m++) {
      tag++;
      eng.buche(tag, 'Merge: Feature-$tag', 'size 2 * basis', 1200.0 + w * 40,
          LedgerArt.merge);
    }
    tag++;
    eng.buche(
        tag, 'Bug behoben: Ticket-$tag', 'Bugfix', 260, LedgerArt.bugBehoben);
    tag++;
    eng.buche(
        tag, 'Fixkosten Tag $tag', '220 EUR/Tag', -1540, LedgerArt.fixkosten);
    tag++;
    eng.buche(
        tag, 'Tech-Debt-Zins', 'Jahreszins 4.0% / 365', -180, LedgerArt.zins);
  }
  eng.buche(20, 'Huerde: Vage Anforderung', 'Nacharbeit noetig', -2600,
      LedgerArt.huerde);
  eng.buche(
      33, 'Huerde: CI rot', 'verlorene Arbeitstage', -3400, LedgerArt.huerde);
  eng.s.setzeFuerEngine(
    capital: 2400,
    reputation: 41,
    quality: 52,
    debt: 21000,
    openBugs: 5,
    merged: 21,
    huerden: 2,
    verloreneTage: 6,
    releaseVerzug: 9,
    projektTage: 99,
    huerdenTitel: const ['Vage Anforderung', 'CI rot'],
  );
  final f = Firma('Nordlicht GmbH', eng, dayOf90: 45, startKapital: 9000);
  f.synchronisiereVerzug();
  return f;
}

/// Eine KRISEN-Firma (Tag 60): Kapital im Keller, Schulden hoch, viele Bugs,
/// Verzug — die Insolvenznaehe als eigene Datenlage.
Firma _firmaKrise() {
  final eng = EconomyEngine(const Balancing(), 9000, 90);
  var tag = 1;
  for (var w = 0; w < 10; w++) {
    for (var m = 0; m < 2; m++) {
      tag++;
      eng.buche(
          tag, 'Merge: Feature-$tag', 'size 2 * basis', 700.0, LedgerArt.merge);
    }
    tag++;
    eng.buche(
        tag, 'Fixkosten Tag $tag', '220 EUR/Tag', -1980, LedgerArt.fixkosten);
    tag++;
    eng.buche(
        tag, 'Tech-Debt-Zins', 'Jahreszins 4.0% / 365', -320, LedgerArt.zins);
    tag++;
    eng.buche(tag, 'Huerde: Ausfall', 'Nacharbeit', -1400, LedgerArt.huerde);
  }
  eng.s.setzeFuerEngine(
    capital: 400,
    reputation: 22,
    quality: 30,
    debt: 32000,
    openBugs: 11,
    merged: 14,
    huerden: 5,
    verloreneTage: 18,
    releaseVerzug: 24,
    projektTage: 99,
    huerdenTitel: const ['Ausfall', 'Vage Anforderung', 'CI rot'],
  );
  final f = Firma('Nordlicht GmbH', eng, dayOf90: 60, startKapital: 9000);
  f.synchronisiereVerzug();
  return f;
}

void main() {
  setUp(() => bewegungReduzieren.value = true);
  tearDown(() => bewegungReduzieren.value = false);

  // ---------------------------------------------------------------------
  // 1. Die sechs Werkzeug-Skins in einer KRISEN-Lage (dritte Datenlage
  //    neben Tag 0 und vollem Tag).
  // ---------------------------------------------------------------------
  group('Golden W10 — Werkzeuge in der Krise', () {
    testWidgets('Planung in der Krise', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(PlanungSkin(firma: _firmaKrise())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PlanungSkin),
          matchesGoldenFile('goldens/w10_skin_krise_planung.png'));
    });

    testWidgets('Integration in der Krise', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(IntegrationSkin(firma: _firmaKrise())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(IntegrationSkin),
          matchesGoldenFile('goldens/w10_skin_krise_integration.png'));
    });

    testWidgets('Finanzen in der Krise', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(FinanzSkin(firma: _firmaKrise())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(FinanzSkin),
          matchesGoldenFile('goldens/w10_skin_krise_finanzen.png'));
    });

    testWidgets('Entwicklung in der Krise', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(EntwicklungSkin(firma: _firmaKrise())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EntwicklungSkin),
          matchesGoldenFile('goldens/w10_skin_krise_entwicklung.png'));
    });

    testWidgets('Betrieb in der Krise', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(BetriebSkin(firma: _firmaKrise())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BetriebSkin),
          matchesGoldenFile('goldens/w10_skin_krise_betrieb.png'));
    });

    testWidgets('Kommunikation in der Krise', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(KommunikationSkin(firma: _firmaKrise())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KommunikationSkin),
          matchesGoldenFile('goldens/w10_skin_krise_kommunikation.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 2. Kalender, Buero und Analyse in zusaetzlichen Datenlagen.
  // ---------------------------------------------------------------------
  group('Golden W10 — Kalender/Buero/Analyse weitere Lagen', () {
    testWidgets('Kalender (leere Firma, Tag 0)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(KalenderSkin(
        firma: _firmaLeer(),
        onHalten: (_) {},
        onAuslassen: (_) {},
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KalenderSkin),
          matchesGoldenFile('goldens/w10_kalender_leer.png'));
    });

    testWidgets('Kalender (volle Firma, Tag 45)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(KalenderSkin(
        firma: _firmaVoll(),
        tag: 45,
        onHalten: (_) {},
        onAuslassen: (_) {},
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KalenderSkin),
          matchesGoldenFile('goldens/w10_kalender_voll.png'));
    });

    testWidgets('Buero-Ansicht (leere Firma, Tag 0)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        BueroAnsicht(firma: _firmaLeer(), animiert: false),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroAnsicht),
          matchesGoldenFile('goldens/w10_buero_leer.png'));
    });

    testWidgets('Buero-Ansicht (Krise)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        BueroAnsicht(firma: _firmaKrise(), animiert: false),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroAnsicht),
          matchesGoldenFile('goldens/w10_buero_krise.png'));
    });

    testWidgets('Analyse-Seite (Nullzustand, keine Partie)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const AnalyseSeite(daten: AnalyseDaten.leer),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(AnalyseSeite),
          matchesGoldenFile('goldens/w10_analyse_leer.png'));
    });

    // NICHT GOLDEN-FAEHIG (ehrlich, siehe Bericht): Die Analyse-Seite mit
    // VOLLER Partie (Tag 45) laeuft in der Produktionsansicht in einen
    // horizontalen RenderFlex-Ueberlauf (gemessen: 262 px auf 1080/3dp).
    // Das ist ein BESTEHENDER Layout-Befund der Ansicht — kein Golden-Fall.
    // Ein Bild davon einzufrieren hiesse, einen Fehler als Soll zu setzen;
    // und die Ansicht umzubauen verbietet die Aufgabe (keine Logikaenderung
    // in Bestandsansichten). Der Nullzustand oben ist die sichere Lage.
  });

  // ---------------------------------------------------------------------
  // 3. Ziel-Skin — Erfolg vs. Scheitern (zwei Ausgaenge).
  // ---------------------------------------------------------------------
  group('Golden W10 — Ziel-Skin Ausgaenge', () {
    testWidgets('Ziel erreicht (im Plus)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(ZielSkin(
        progression: Progression.fuerQuartal(90),
        stand: EngineState(capital: 26000, debt: 0, quality: 78),
        tag: 90,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ZielSkin),
          matchesGoldenFile('goldens/w10_ziel_erreicht.png'));
    });

    testWidgets('Ziel verfehlt (Insolvenznaehe)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(ZielSkin(
        progression: Progression.fuerQuartal(90),
        stand: EngineState(capital: 900, debt: 24000, quality: 34),
        tag: 90,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ZielSkin),
          matchesGoldenFile('goldens/w10_ziel_verfehlt.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 4. ISO-Buehne — zwei weitere Firmzustaende (leer / bluhend).
  // ---------------------------------------------------------------------
  group('Golden W10 — ISO-Buehne weitere Zustaende', () {
    Widget buehne(BueroSzene szene) => _huelle(
          SizedBox(
            width: 320,
            height: 320,
            child: BueroSzeneIso(szene: szene, animiert: false),
          ),
        );

    testWidgets('leeres Buero (kleines Team, alles ok)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 2,
        stimmung: 90,
        qualitaet: 85,
        kapitalStufe: 0,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10_iso_leer.png'));
    });

    testWidgets('bluhend (grosses Team, hohe Qualitaet, KI)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 9,
        stimmung: 95,
        qualitaet: 92,
        kiStufe: 4,
        sprintPhase: 0.8,
        kapitalStufe: 0,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w10_iso_bluhend.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 5. Schluessel-Animationen im ENDZUSTAND (bewegungReduzieren AN).
  // ---------------------------------------------------------------------
  group('Golden W10 — Animationen im Endzustand', () {
    testWidgets('ZahlTicker steht auf dem Endwert', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const ZahlTicker(
          von: 0,
          auf: 99999,
          suffix: ' EUR',
          farbe: Farben.erfolgText,
          stufe: Typo.ueberschrift,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ZahlTicker),
          matchesGoldenFile('goldens/w10_anim_zahlticker_ende.png'));
    });

    testWidgets('Planungs-Tisch am Endbild (Karten eingerastet)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        SizedBox(
          height: 240,
          child: PlanungsTisch(
            karten: const [
              TischKarte(
                  id: 'a', titel: 'Login', punkte: 3, farbe: Farben.akzent),
              TischKarte(
                  id: 'b', titel: 'Suche', punkte: 5, farbe: Farben.warnung),
              TischKarte(
                  id: 'c', titel: 'Export', punkte: 8, farbe: Farben.gefahr),
            ],
            gewaehlt: 'c',
            onWaehlen: (_) {},
            animiert: false,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PlanungsTisch),
          matchesGoldenFile('goldens/w10_anim_planungstisch_ende.png'));
    });

    testWidgets('Review-Sequenz: Ziel verfehlt (Bonus entfaellt)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 340,
          child: ReviewSequenz(
            kundenreaktion: 'Der Sprint ist nicht im Rahmen — kein Bonus.',
            zielErreicht: false,
            bonus: 0,
            animiert: false,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ReviewSequenz),
          matchesGoldenFile('goldens/w10_anim_review_verfehlt.png'));
    });

    testWidgets('Release-Show am Endbild (Pipeline voll)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(width: 340, child: ReleaseShow(animiert: false)),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ReleaseShow),
          matchesGoldenFile('goldens/w10_anim_release_ende.png'));
    });

    testWidgets('Abschluss-Zeremonie 1 Stern (im Minus)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 360,
          child: AbschlussZeremonie(
              ergebnis: -3200, sterne: 1, imPlus: false, animiert: false),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(AbschlussZeremonie),
          matchesGoldenFile('goldens/w10_anim_zeremonie_1stern.png'));
    });

    testWidgets('Abschluss-Zeremonie 2 Sterne (im Plus)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 360,
          child:
              AbschlussZeremonie(ergebnis: 15200, sterne: 2, animiert: false),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(AbschlussZeremonie),
          matchesGoldenFile('goldens/w10_anim_zeremonie_2sterne.png'));
    });

    testWidgets('PartikelRegen: Muenzregen (Endzustand)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 320,
          height: 320,
          child: PartikelRegen(
              art: PartikelArt.muenzen, anzahl: 120, animiert: false),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PartikelRegen),
          matchesGoldenFile('goldens/w10_anim_partikel_muenzen.png'));
    });

    testWidgets('KameraEffekt: Vignette schwach ueber Inhalt', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 320,
          height: 200,
          child: KameraEffekt(
            vignette: true,
            vignetteStaerke: 0.35,
            child: ColoredBox(
              color: Farben.flaeche1,
              child: Center(
                child: Text('Ruhig',
                    style: TextStyle(color: Farben.textPrimaer, fontSize: 32)),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      await expectLater(find.byType(KameraEffekt),
          matchesGoldenFile('goldens/w10_anim_vignette_schwach.png'));
    });
  });
}
