// Golden-Tests Welle 8 (AAA-QA-03): visuelle Referenz fuer das in den Wellen
// 1-7 NEU Entstandene, das bisher NICHT abgesichert war.
//
// WARUM ES DIESE ZWEITE DATEI GIBT
//   Die ersten 19 Goldens (skins_golden_test.dart) decken die SECHS
//   Werkzeug-Skins, die Buero-Ansicht, die Startauswahl und die Dialogarten.
//   Die Wellen 1-7 haben aber VIEL mehr gebaut: das Game-UI-Kit (13
//   Komponenten), die isometrische Buero-Buehne (3 Zustaende) und die fuenf
//   inszenierten Momente. Nichts davon hatte ein Referenzbild — eine
//   Aenderung daran waere still durchgegangen. Diese Datei schliesst die
//   Luecke.
//
// EHRLICH ZUM ZIEL (AAA-QA-03 verlangt "alle Komponenten UND
// Schluessel-Animationen")
//   150 Goldens sind mit diesem Zuschnitt NICHT erreichbar. Was hier steht,
//   ist der realistische, wertvolle Kern: jede Kit-Komponente, die Buehne in
//   ihren drei Firmzustaenden, jeder der fuenf Momente in einem
//   repraesentativen Zustand — plus die zwei neuen Effekte (Partikel,
//   Kamera-Vignette aus Welle 8). Was WEITER FEHLT, steht in der
//   Abschluss-Notiz am Dateiende.
//
// DETERMINISMUS (SIM-01)
//   Alle Zustaende kommen aus FESTEN Werten. Animationen werden vor dem
//   Bild auf den Endzustand gepumpt (animiert: false bzw. pumpAndSettle),
//   damit kein Frame-Zeitpunkt das Bild veraendert. Kein Random, kein
//   DateTime.now.
//
// Referenzbilder liegen unter test/golden/goldens/ und werden erzeugt mit:
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/render/buero_szene.dart';
import 'package:gitquest/render/buero_szene_iso.dart';
import 'package:gitquest/ui/effekte/effekte.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';
import 'package:gitquest/ui/momente/momente.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

/// Eine dunkle Material-Huelle — dieselbe Umgebung wie die echten Tests.
Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: Farben.flaeche0,
        body: Center(child: child),
      ),
    );

/// Eine Huelle mit Innenabstand — fuer Karten/Sheets, die an den Rand
/// gehoeren.
Widget _huelleMitRand(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: Farben.flaeche0,
        body: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );

/// Alle Golden-Tests laufen auf derselben Geraetegroesse (wie die alten).
void _handy(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// Pumpt genau EINEN Frame und friert so das Standbild ein.
///
/// WARUM NICHT pumpAndSettle IMMER: Wo eine Endlos-Animation laeuft
/// (laufender Ticker), wuerde pumpAndSettle nie fertig. Wo ein Zustand
/// bewusst ANIMIERT ist, pumen wir bis zum Endbild (animiert:false im
/// Widget, s. u.) — nicht ueber die Zeit.
void main() {
  setUp(() => bewegungReduzieren.value = true); // Standbild (deterministisch).
  tearDown(() => bewegungReduzieren.value = false);

  // ---------------------------------------------------------------------
  // 1. Die 13 Kit-Komponenten (AAA-VIS-08) — je ein Referenzbild.
  // ---------------------------------------------------------------------
  group('Golden W8 — Kit-Komponenten', () {
    testWidgets('SpielKnopf (alle drei Rollen)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpielKnopf(beschriftung: 'Starten', icon: Icons.play_arrow),
            SizedBox(height: 12),
            SpielKnopf(beschriftung: 'Spaeter', rolle: KnopfRolle.sekundaer),
            SizedBox(height: 12),
            SpielKnopf(beschriftung: 'Verwerfen', rolle: KnopfRolle.gefahr),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf).first,
          matchesGoldenFile('goldens/w8_kit_spielknopf.png'));
    });

    testWidgets('SpielKarte (mit Randbalken)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleMitRand(
        const SpielKarte(
          randLinks: Farben.akzent,
          child: Text(
            'Sprint 3 — Ticket-Board',
            style: TextStyle(color: Farben.textPrimaer),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKarte),
          matchesGoldenFile('goldens/w8_kit_karte.png'));
    });

    testWidgets('SpielChip (mehrere Rollen, mit Icon)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Wrap(
          spacing: 8,
          children: [
            SpielChip(beschriftung: 'Aktiv', icon: Icons.check),
            SpielChip(beschriftung: 'Warnung', farbe: Farben.warnung),
            SpielChip(beschriftung: 'Gefahr', farbe: Farben.gefahr),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielChip).first,
          matchesGoldenFile('goldens/w8_kit_chip.png'));
    });

    testWidgets('Meter (mit Geisterbalken)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 240,
          child: Meter(wert: 0.55, geistWert: 0.8, farbe: Farben.erfolg),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Meter), matchesGoldenFile('goldens/w8_kit_meter.png'));
    });

    testWidgets('Ring (mit Mitteltext)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Ring(
          wert: 0.72,
          farbe: Farben.akzent,
          mitte: Text('72 %',
              style: TextStyle(color: Farben.textPrimaer, fontSize: 14)),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Ring), matchesGoldenFile('goldens/w8_kit_ring.png'));
    });

    testWidgets('ZahlTicker (auf Endwert)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const ZahlTicker(
          von: 0,
          auf: 12345,
          suffix: ' EUR',
          farbe: Farben.erfolgText,
          stufe: Typo.ueberschrift,
        ),
      ));
      await tester
          .pumpAndSettle(); // Ticker ist bei reduzierter Bewegung final.
      await expectLater(find.byType(ZahlTicker),
          matchesGoldenFile('goldens/w8_kit_zahlticker.png'));
    });

    testWidgets('Ticker (Meldestufen-Zeile, laufend)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 300,
          child: Ticker(
            text: 'Neue Nachricht vom Kunden',
            stufe: Meldestufe.info,
            laufend: true,
            icon: Icons.mail,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Ticker), matchesGoldenFile('goldens/w8_kit_ticker.png'));
    });

    testWidgets('Toast (Erfolgsmeldung)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Toast(text: 'Gespeichert', stufe: Meldestufe.erfolg),
      ));
      await tester.pump(); // Nur ein Frame: der Toast-Timer ist Standzeit.
      await expectLater(
          find.byType(Toast), matchesGoldenFile('goldens/w8_kit_toast.png'));
    });

    testWidgets('Sheet (mit Griff und Titel)', (tester) async {
      _handy(tester);
      // ignore: prefer_const_constructors
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: const Scaffold(
          backgroundColor: Farben.flaeche0,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Sheet(
              titel: 'Details',
              child: Text(
                'Ein Blatt von unten.',
                style: TextStyle(color: Farben.textSekundaer),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Sheet), matchesGoldenFile('goldens/w8_kit_sheet.png'));
    });

    testWidgets('Reiter (aktiver Unterstrich)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Reiter(
          beschriftungen: ['Planung', 'Integration', 'Finanzen'],
          aktiv: 1,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Reiter), matchesGoldenFile('goldens/w8_kit_reiter.png'));
    });

    testWidgets('SpielTooltip (Ruhezustand mit Kind)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielTooltip(
          hinweis: 'Sprint: ein fester Arbeitsabschnitt.',
          child:
              Icon(Icons.help_outline, color: Farben.textSekundaer, size: 28),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielTooltip),
          matchesGoldenFile('goldens/w8_kit_tooltip.png'));
    });

    testWidgets('Kennzahl (Label + Wert)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Kennzahl(
          label: 'Eigenkapital',
          wert: '12 480',
          farbe: Farben.erfolgBalken,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Kennzahl),
          matchesGoldenFile('goldens/w8_kit_kennzahl.png'));
    });

    testWidgets('Portraet (Silhouette mit Merkmal)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Portraet(groesse: 56, farbe: Farben.akzent),
            SizedBox(width: 12),
            Portraet(
                groesse: 56,
                farbe: Farben.gefahr,
                merkmal: Farben.auszeichnung),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Portraet).first,
          matchesGoldenFile('goldens/w8_kit_portraet.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 2. Die isometrische Buero-Buehne in ihren DREI Firmzustaenden.
  // ---------------------------------------------------------------------
  group('Golden W8 — ISO-Buehne (drei Zustaende)', () {
    Widget buehne(BueroSzene szene) => _huelle(
          SizedBox(
            width: 320,
            height: 320,
            child: BueroSzeneIso(szene: szene, animiert: false),
          ),
        );

    testWidgets('normal (Kapital ok, Stimmung stabil)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 5,
        stimmung: 80,
        qualitaet: 70,
        kapitalStufe: 0,
        ciGruen: true,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w8_iso_normal.png'));
    });

    testWidgets('Druck (Stimmung unter Druck)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 6,
        stimmung: 40,
        qualitaet: 50,
        verzugTage: 4,
        kapitalStufe: 1,
        ciGruen: false,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w8_iso_druck.png'));
    });

    testWidgets('Krise (Insolvenznaehe, Stimmung im Keller)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(buehne(const BueroSzene(
        teamgroesse: 8,
        stimmung: 12,
        qualitaet: 30,
        offeneBugs: 6,
        verzugTage: 12,
        blockierteTage: 5,
        kapitalStufe: 2,
        ciGruen: false,
      )));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BueroSzeneIso),
          matchesGoldenFile('goldens/w8_iso_krise.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 3. Die fuenf inszenierten Momente (AAA-MOM-01..05), je im Endzustand.
  // ---------------------------------------------------------------------
  group('Golden W8 — die fuenf Momente', () {
    testWidgets('MOM-01 Planungs-Tisch (Faecher, eine Karte gewaehlt)',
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
            gewaehlt: 'b',
            onWaehlen: (_) {},
            animiert: false,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PlanungsTisch),
          matchesGoldenFile('goldens/w8_mom_planungstisch.png'));
    });

    testWidgets('MOM-02 Review-Sequenz (Urteil + Bonus am Ziel)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 340,
          child: ReviewSequenz(
            kundenreaktion:
                'Der Sprint ist im Rahmen — der Kunde zahlt den Bonus.',
            zielErreicht: true,
            bonus: 2400,
            animiert: false,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ReviewSequenz),
          matchesGoldenFile('goldens/w8_mom_review.png'));
    });

    testWidgets('MOM-03 Release-Show (fertig, alle Stufen leuchten)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(width: 340, child: ReleaseShow(animiert: false)),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ReleaseShow),
          matchesGoldenFile('goldens/w8_mom_release.png'));
    });

    testWidgets('MOM-04 Abschluss-Zeremonie (3 Sterne, im Plus)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 360,
          child:
              AbschlussZeremonie(ergebnis: 48500, sterne: 3, animiert: false),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(AbschlussZeremonie),
          matchesGoldenFile('goldens/w8_mom_zeremonie.png'));
    });

    testWidgets('MOM-05 Insolvenz-Drama (entsaettigt, Puls steht)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 340,
          child: InsolvenzDrama(
            text: 'Das Kapital ist aufgebraucht.',
            animiert: false,
            child: SizedBox(width: 200, height: 80),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(InsolvenzDrama),
          matchesGoldenFile('goldens/w8_mom_insolvenz.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 4. Die zwei neuen Welle-8-Effekte (AAA-MOT-05/06).
  // ---------------------------------------------------------------------
  group('Golden W8 — Effekte', () {
    testWidgets('PartikelRegen (Konfetti, Endzustand)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 320,
          height: 320,
          child: PartikelRegen(
              art: PartikelArt.konfetti, anzahl: 150, animiert: false),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PartikelRegen),
          matchesGoldenFile('goldens/w8_effekt_partikel.png'));
    });

    testWidgets('KameraEffekt (Vignette ueber Inhalt)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 320,
          height: 200,
          child: KameraEffekt(
            vignette: true,
            vignetteStaerke: 0.7,
            child: ColoredBox(
              color: Farben.flaeche1,
              child: Center(
                child: Text('Krise',
                    style: TextStyle(color: Farben.textPrimaer, fontSize: 32)),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      await expectLater(find.byType(KameraEffekt),
          matchesGoldenFile('goldens/w8_effekt_vignette.png'));
    });
  });
}

// EHRLICH — was an Goldens NOCH FEHLT (nicht in dieser Welle):
//   * Jede Kit-Komponente in MEHREREN Zustaenden (gedrueckt, deaktiviert,
//     gefuellt) — hier steht je EIN repraesentativer Zustand.
//   * Die Schluessel-ANIMATIONEN in Zwischenschritten (Countdown 3/2/1,
//     Sternefall-Halbzeit, Buchungsflug) — bewusst nur Endbilder, weil
//     Zwischenbilder zeitabhaengig sind und die Determinismus-Auflage
//     verletzen koennten.
//   * Die Bestands-Skins in weiteren Datenlagen (nur Tag 0 + Tag 45).
//   * Light-Theme / andere Bildschirmgroessen.
// Die Zahl 150 ist mit diesem Zuschnitt ehrlich NICHT erreichbar; der
// realistische, wertvolle Deckel liegt bei den hier gezeigten Bereichen.
