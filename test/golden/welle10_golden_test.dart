// Golden-Tests Welle 10 (AAA-QA-03): die Kit-Komponenten in VARIANTEN.
//
// WARUM ES DIESE DATEI GIBT
//   Die Welle-8-Datei sicherte jede Kit-Komponente in EINEM repraesentativen
//   Zustand. AAA-QA-03 verlangt Regressionstests fuer ALLE Komponenten UND
//   Schluessel-Animationen — eine Komponente hat aber mehr als einen
//   Zustand: ein Knopf kann gefuellt, gedaempft oder gefaehrlich sein, ein
//   Meter bei 0 %, 50 % oder 100 % stehen, ein Ticker eine von vier
//   Meldestufen tragen. Bricht eine dieser Varianten, blieb das bisher still.
//
// DIESE DATEI BRICHT NICHTS: die 42 Bestands-Goldens (skins/welle8) bleiben
//   unberuehrt; hier kommen NUR neue Bilder dazu.
//
// DETERMINISMUS (SIM-01)
//   Alle Zustaende kommen aus FESTEN Werten. Der globale Schalter
//   bewegungReduzieren steht AN, damit Animationen sofort am Endbild
//   stehen. Wo ein Ticker bewusst laeuft (Meldestufe), pumpen wir bis zum
//   Endzustand. Kein Random, kein DateTime.now.
//
// Referenzbilder liegen unter test/golden/goldens/ und werden erzeugt mit:
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';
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

void main() {
  setUp(() => bewegungReduzieren.value = true); // Standbild (deterministisch).
  tearDown(() => bewegungReduzieren.value = false);

  // ---------------------------------------------------------------------
  // 1. SpielKnopf — die drei Rollen PLUS die Zustands-Achsen.
  // ---------------------------------------------------------------------
  group('Golden W10 — SpielKnopf-Varianten', () {
    testWidgets('primaer gefuellt (Ruhezustand)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielKnopf(
            beschriftung: 'Sprint starten', icon: Icons.play_arrow),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf),
          matchesGoldenFile('goldens/w10_knopf_primaer.png'));
    });

    testWidgets('sekundaer (nur Rahmen)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielKnopf(beschriftung: 'Spaeter', rolle: KnopfRolle.sekundaer),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf),
          matchesGoldenFile('goldens/w10_knopf_sekundaer.png'));
    });

    testWidgets('gefahr (Rot)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielKnopf(beschriftung: 'Verwerfen', rolle: KnopfRolle.gefahr),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf),
          matchesGoldenFile('goldens/w10_knopf_gefahr.png'));
    });

    testWidgets('deaktiviert (onDruck null)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielKnopf(beschriftung: 'Nicht verfuegbar', icon: Icons.lock),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf),
          matchesGoldenFile('goldens/w10_knopf_deaktiviert.png'));
    });

    testWidgets('kompakt (enge Reihe, ellipsiert)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 360,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              SpielKnopf.kompakt(beschriftung: 'Abbrechen'),
              SpielKnopf.kompakt(
                beschriftung: 'Bestaetigen',
                rolle: KnopfRolle.primaer,
              ),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf).first,
          matchesGoldenFile('goldens/w10_knopf_kompakt.png'));
    });

    testWidgets('icon-only (Zurueck/Zahnrad/Schliessen)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpielKnopf.icon(
                beschriftung: 'Zurueck', iconData: Icons.arrow_back),
            SizedBox(width: 8),
            SpielKnopf.icon(
                beschriftung: 'Einstellungen', iconData: Icons.settings),
            SizedBox(width: 8),
            SpielKnopf.icon(beschriftung: 'Schliessen', iconData: Icons.close),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf).first,
          matchesGoldenFile('goldens/w10_knopf_icon.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 2. SpielChip — Anzeige-Form UND Auswahl-Form in beiden Zustaenden.
  // ---------------------------------------------------------------------
  group('Golden W10 — SpielChip-Varianten', () {
    testWidgets('Anzeige-Form: Rollen in einer Reihe', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SpielChip(beschriftung: 'Akzent'),
            SpielChip(beschriftung: 'Erfolg', farbe: Farben.erfolg),
            SpielChip(beschriftung: 'Warnung', farbe: Farben.warnung),
            SpielChip(beschriftung: 'Gefahr', farbe: Farben.gefahr),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielChip).first,
          matchesGoldenFile('goldens/w10_chip_anzeige.png'));
    });

    testWidgets('Auswahl-Form: ausgewaehlt (Haekchen + kraeftiger Rahmen)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        SpielChip.auswahl(
          beschriftung: 'Senior',
          ausgewaehlt: true,
          onTap: () {},
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielChip),
          matchesGoldenFile('goldens/w10_chip_ausgewaehlt.png'));
    });

    testWidgets('Auswahl-Form: nicht ausgewaehlt', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        SpielChip.auswahl(
          beschriftung: 'Junior',
          ausgewaehlt: false,
          onTap: () {},
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielChip),
          matchesGoldenFile('goldens/w10_chip_nicht_ausgewaehlt.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 3. Meter — die drei Schluesselwerte plus Geisterbalken.
  // ---------------------------------------------------------------------
  group('Golden W10 — Meter-Varianten', () {
    testWidgets('0 % (leer)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(width: 240, child: Meter(wert: 0.0)),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Meter), matchesGoldenFile('goldens/w10_meter_0.png'));
    });

    testWidgets('50 % (halb)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
            width: 240, child: Meter(wert: 0.5, farbe: Farben.erfolg)),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Meter), matchesGoldenFile('goldens/w10_meter_50.png'));
    });

    testWidgets('100 % (voll)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
            width: 240, child: Meter(wert: 1.0, farbe: Farben.erfolg)),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Meter), matchesGoldenFile('goldens/w10_meter_100.png'));
    });

    testWidgets('Geisterbalken (Vorschau hinter dem Wert)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 240,
          child: Meter(wert: 0.35, geistWert: 0.85, farbe: Farben.warnung),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Meter), matchesGoldenFile('goldens/w10_meter_geist.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 4. Ring — Nullzustand, voll und Zwischenwert.
  // ---------------------------------------------------------------------
  group('Golden W10 — Ring-Varianten', () {
    testWidgets('0 % (nur Spur)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(const Ring(wert: 0.0)));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Ring), matchesGoldenFile('goldens/w10_ring_0.png'));
    });

    testWidgets('100 % (voller Kreis)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Ring(
          wert: 1.0,
          farbe: Farben.erfolg,
          mitte: Text('100 %',
              style: TextStyle(color: Farben.textPrimaer, fontSize: 14)),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Ring), matchesGoldenFile('goldens/w10_ring_100.png'));
    });

    testWidgets('gewarnt (40 %, Warnfarbe)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Ring(wert: 0.4, farbe: Farben.warnung, groesse: 96, dicke: 10),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Ring), matchesGoldenFile('goldens/w10_ring_40.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 5. Kennzahl — mit/ohne Einheit, verschiedene Wertstufen.
  // ---------------------------------------------------------------------
  group('Golden W10 — Kennzahl-Varianten', () {
    testWidgets('ohne Einheit (reine Zahl)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Kennzahl(label: 'Offene Bugs', wert: '7'),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Kennzahl),
          matchesGoldenFile('goldens/w10_kennzahl_ohne_einheit.png'));
    });

    testWidgets('mit Einheit (EUR)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Kennzahl(
          label: 'Umsatz',
          wert: '48 500 EUR',
          farbe: Farben.erfolgBalken,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Kennzahl),
          matchesGoldenFile('goldens/w10_kennzahl_mit_einheit.png'));
    });

    testWidgets('negative Zahl (Gefahrfarbe) in kleiner Stufe', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Kennzahl(
          label: 'Debt-Zins',
          wert: '-1 240 EUR',
          farbe: Farben.gefahr,
          wertStufe: Typo.label,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Kennzahl),
          matchesGoldenFile('goldens/w10_kennzahl_negativ.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 6. Ticker — alle VIER Meldestufen (AAA-HUD-02).
  // ---------------------------------------------------------------------
  group('Golden W10 — Ticker-Stufen', () {
    Widget zeile(Meldestufe stufe, String text, {bool laufend = false}) =>
        _huelle(SizedBox(
          width: 320,
          child: Ticker(
              text: text,
              stufe: stufe,
              laufend: laufend,
              icon: Icons.notifications),
        ));

    testWidgets('Stufe info', (tester) async {
      _handy(tester);
      await tester.pumpWidget(zeile(Meldestufe.info, 'Neue Nachricht'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Ticker),
          matchesGoldenFile('goldens/w10_ticker_info.png'));
    });

    testWidgets('Stufe erfolg', (tester) async {
      _handy(tester);
      await tester.pumpWidget(zeile(Meldestufe.erfolg, 'Build gruen'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Ticker),
          matchesGoldenFile('goldens/w10_ticker_erfolg.png'));
    });

    testWidgets('Stufe warnung', (tester) async {
      _handy(tester);
      await tester.pumpWidget(zeile(Meldestufe.warnung, 'Verzug droht'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Ticker),
          matchesGoldenFile('goldens/w10_ticker_warnung.png'));
    });

    testWidgets('Stufe gefahr (laufend)', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(zeile(Meldestufe.gefahr, 'CI rot', laufend: true));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Ticker),
          matchesGoldenFile('goldens/w10_ticker_gefahr.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 7. Toast — alle vier Stufen.
  // ---------------------------------------------------------------------
  group('Golden W10 — Toast-Stufen', () {
    Widget toast(Meldestufe stufe, String text) => _huelle(
          Toast(text: text, stufe: stufe),
        );

    testWidgets('Stufe info', (tester) async {
      _handy(tester);
      await tester.pumpWidget(toast(Meldestufe.info, 'Hinweis gespeichert'));
      await tester.pump();
      await expectLater(
          find.byType(Toast), matchesGoldenFile('goldens/w10_toast_info.png'));
    });

    testWidgets('Stufe erfolg', (tester) async {
      _handy(tester);
      await tester.pumpWidget(toast(Meldestufe.erfolg, 'Gespeichert'));
      await tester.pump();
      await expectLater(find.byType(Toast),
          matchesGoldenFile('goldens/w10_toast_erfolg.png'));
    });

    testWidgets('Stufe warnung', (tester) async {
      _handy(tester);
      await tester.pumpWidget(toast(Meldestufe.warnung, 'Kein Geld'));
      await tester.pump();
      await expectLater(find.byType(Toast),
          matchesGoldenFile('goldens/w10_toast_warnung.png'));
    });

    testWidgets('Stufe gefahr', (tester) async {
      _handy(tester);
      await tester.pumpWidget(toast(Meldestufe.gefahr, 'Insolvenz'));
      await tester.pump();
      await expectLater(find.byType(Toast),
          matchesGoldenFile('goldens/w10_toast_gefahr.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 8. Portraet — Varianten (ohne Merkmal, mit Merkmal, klein vs. gross).
  // ---------------------------------------------------------------------
  group('Golden W10 — Portraet-Varianten', () {
    testWidgets('ohne Merkmal (einzelne Silhouette)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Portraet(groesse: 72, farbe: Farben.akzent),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Portraet),
          matchesGoldenFile('goldens/w10_portraet_schlicht.png'));
    });

    testWidgets('mit Merkmal-Punkt (gross)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Portraet(
            groesse: 72, farbe: Farben.erfolg, merkmal: Farben.auszeichnung),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Portraet),
          matchesGoldenFile('goldens/w10_portraet_merkmal.png'));
    });

    testWidgets('Gruppe: drei Rollen nebeneinander', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Portraet(groesse: 48, farbe: Farben.akzent),
            SizedBox(width: 12),
            Portraet(
                groesse: 48, farbe: Farben.warnung, merkmal: Farben.gefahr),
            SizedBox(width: 12),
            Portraet(groesse: 48, farbe: Farben.gefahr),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Portraet).first,
          matchesGoldenFile('goldens/w10_portraet_gruppe.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 9. SpielKarte — Randbalken-Farben und Tiefe.
  // ---------------------------------------------------------------------
  group('Golden W10 — SpielKarte-Varianten', () {
    Widget karte(Color? rand, String text) => _huelleMitRand(
          SizedBox(
            width: 320,
            child: SpielKarte(
              randLinks: rand,
              child:
                  Text(text, style: const TextStyle(color: Farben.textPrimaer)),
            ),
          ),
        );

    testWidgets('ohne Randbalken', (tester) async {
      _handy(tester);
      await tester.pumpWidget(karte(null, 'Schlichte Karte'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKarte),
          matchesGoldenFile('goldens/w10_karte_ohne_rand.png'));
    });

    testWidgets('Akzent-Randbalken', (tester) async {
      _handy(tester);
      await tester.pumpWidget(karte(Farben.akzent, 'Sprint-Ticket'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKarte),
          matchesGoldenFile('goldens/w10_karte_akzent.png'));
    });

    testWidgets('Gefahr-Randbalken', (tester) async {
      _handy(tester);
      await tester.pumpWidget(karte(Farben.gefahr, 'Kritischer Bug'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKarte),
          matchesGoldenFile('goldens/w10_karte_gefahr.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 10. Reiter / Sheet / Tooltip — je eine weitere Variante.
  // ---------------------------------------------------------------------
  group('Golden W10 — Reiter/Sheet/Tooltip-Varianten', () {
    testWidgets('Reiter: viele Beschriftungen (scrollbar)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Reiter(
          beschriftungen: [
            'Kalender',
            'Zeremonien',
            'Bilanz',
            'Planung',
            'Review',
          ],
          aktiv: 0,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Reiter),
          matchesGoldenFile('goldens/w10_reiter_viele.png'));
    });

    testWidgets('Sheet ohne Titel (nur Griff + Inhalt)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: const Scaffold(
          backgroundColor: Farben.flaeche0,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Sheet(
              child: Text('Nur ein Inhalt, kein Titel.',
                  style: TextStyle(color: Farben.textSekundaer)),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Sheet),
          matchesGoldenFile('goldens/w10_sheet_ohne_titel.png'));
    });

    testWidgets('Tooltip mit anderem Kind (Info-Icon)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielTooltip(
          hinweis: 'Moral: steigt mit gelungenen Sprints.',
          child: Icon(Icons.info_outline, color: Farben.warnung, size: 32),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielTooltip),
          matchesGoldenFile('goldens/w10_tooltip_info.png'));
    });
  });
}
