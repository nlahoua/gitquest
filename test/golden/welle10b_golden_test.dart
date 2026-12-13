// Golden-Tests Welle 10b (AAA-QA-03): Stil-Varianten der Werkzeuge + weitere
// Kit-Zustandsachsen.
//
// WARUM ES DIESE DRITTE DATEI GIBT
//   Die sechs Werkzeug-Skins tragen einen [ToolStil] (klassisch / boardOps /
//   repoNative). Der Stil aendert Kopfzeile, Badge UND die Reiterleiste —
//   sichtbar, aber bisher in keinem Bild festgehalten. Diese Datei friert je
//   Werkzeug die zwei NICHT-Default-Stile als Bild ein, damit ein
//   Stilwechsel nicht unbemerkt die Kopfzeile verbiegt.
//
//   Dazu kommen weitere Kit-Achsen, die Welle 10a noch offen liess: Meter mit
//   anderer Hoehe, Chip in Auswahl-Reihe, Kennzahl-Stufen.
//
// DETERMINISMUS (SIM-01): feste Firmenlagen, bewegungReduzieren AN.
//
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/render/tool_skin_2.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';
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

/// Eine feste, gefuellte Firma fuer die Stil-Bilder.
Firma _firma() {
  final eng = EconomyEngine(const Balancing(), 9000, 90);
  var tag = 1;
  for (var w = 0; w < 5; w++) {
    for (var m = 0; m < 3; m++) {
      tag++;
      eng.buche(tag, 'Merge: Feature-$tag', 'size 2 * basis', 1100.0 + w * 30,
          LedgerArt.merge);
    }
    tag++;
    eng.buche(
        tag, 'Fixkosten Tag $tag', '220 EUR/Tag', -1540, LedgerArt.fixkosten);
    tag++;
    eng.buche(
        tag, 'Bug behoben: Ticket-$tag', 'Bugfix', 250, LedgerArt.bugBehoben);
  }
  eng.s.setzeFuerEngine(
    capital: 7200,
    reputation: 55,
    quality: 64,
    debt: 6000,
    openBugs: 3,
    merged: 15,
    huerden: 1,
    projektTage: 99,
  );
  return Firma('Nordlicht GmbH', eng, dayOf90: 35, startKapital: 9000);
}

void main() {
  setUp(() => bewegungReduzieren.value = true);
  tearDown(() => bewegungReduzieren.value = false);

  // ---------------------------------------------------------------------
  // 1. Werkzeug-Skins in den beiden Nicht-Default-Stilen.
  // ---------------------------------------------------------------------
  group('Golden W10b — Planung Stile', () {
    testWidgets('Planung klassisch (Jira-Anmutung)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        PlanungSkin(firma: _firma(), stil: ToolStil.klassisch, tag: 35),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PlanungSkin),
          matchesGoldenFile('goldens/w10b_planung_klassisch.png'));
    });

    testWidgets('Planung repo-nativ (GitHub-Anmutung)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        PlanungSkin(firma: _firma(), stil: ToolStil.repoNative, tag: 35),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PlanungSkin),
          matchesGoldenFile('goldens/w10b_planung_repovativ.png'));
    });
  });

  group('Golden W10b — Integration Stile', () {
    testWidgets('Integration klassisch', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        IntegrationSkin(firma: _firma(), stil: ToolStil.klassisch, tag: 35),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(IntegrationSkin),
          matchesGoldenFile('goldens/w10b_integration_klassisch.png'));
    });

    testWidgets('Integration repo-nativ', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        IntegrationSkin(firma: _firma(), stil: ToolStil.repoNative, tag: 35),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(IntegrationSkin),
          matchesGoldenFile('goldens/w10b_integration_repovativ.png'));
    });
  });

  group('Golden W10b — Finanzen Stile', () {
    testWidgets('Finanzen klassisch', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        FinanzSkin(firma: _firma(), stil: ToolStil.klassisch, tag: 35),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(FinanzSkin),
          matchesGoldenFile('goldens/w10b_finanzen_klassisch.png'));
    });

    testWidgets('Finanzen repo-nativ', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        FinanzSkin(firma: _firma(), stil: ToolStil.repoNative, tag: 35),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(FinanzSkin),
          matchesGoldenFile('goldens/w10b_finanzen_repovativ.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 2. Ende-zu-Ende: Werkzeuge an Tag 0 (leere Firma) — der Kaltstart.
  // ---------------------------------------------------------------------
  group('Golden W10b — Werkzeuge am Tag 0 (Kaltstart)', () {
    Firma leer() => Firma('Nordlicht GmbH', EconomyEngine(), dayOf90: 0);

    testWidgets('Planung Tag 0', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(PlanungSkin(firma: leer())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PlanungSkin),
          matchesGoldenFile('goldens/w10b_planung_tag0.png'));
    });

    testWidgets('Integration Tag 0', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(IntegrationSkin(firma: leer())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(IntegrationSkin),
          matchesGoldenFile('goldens/w10b_integration_tag0.png'));
    });

    testWidgets('Finanzen Tag 0', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(FinanzSkin(firma: leer())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(FinanzSkin),
          matchesGoldenFile('goldens/w10b_finanzen_tag0.png'));
    });

    testWidgets('Entwicklung Tag 0', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(EntwicklungSkin(firma: leer())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EntwicklungSkin),
          matchesGoldenFile('goldens/w10b_entwicklung_tag0.png'));
    });

    testWidgets('Betrieb Tag 0', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(BetriebSkin(firma: leer())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(BetriebSkin),
          matchesGoldenFile('goldens/w10b_betrieb_tag0.png'));
    });

    testWidgets('Kommunikation Tag 0', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(KommunikationSkin(firma: leer())));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KommunikationSkin),
          matchesGoldenFile('goldens/w10b_kommunikation_tag0.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 3. Weitere Kit-Achsen.
  // ---------------------------------------------------------------------
  group('Golden W10b — weitere Kit-Achsen', () {
    testWidgets('Meter dick (hoehe 16, Warnfarbe)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 240,
          child: Meter(wert: 0.66, hoehe: 16, farbe: Farben.warnung),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Meter), matchesGoldenFile('goldens/w10b_meter_dick.png'));
    });

    testWidgets('Chip-Auswahl: Reihe gewaehlt/nicht', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        Wrap(
          spacing: 8,
          children: [
            SpielChip.auswahl(
                beschriftung: 'Junior', ausgewaehlt: false, onTap: () {}),
            SpielChip.auswahl(
                beschriftung: 'Senior', ausgewaehlt: true, onTap: () {}),
            SpielChip.auswahl(
                beschriftung: 'Lead', ausgewaehlt: false, onTap: () {}),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielChip).first,
          matchesGoldenFile('goldens/w10b_chip_auswahlreihe.png'));
    });

    testWidgets('Kennzahl grosse Stufe (Titelgroesse)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Kennzahl(
          label: 'Firmenwert',
          wert: '128 400 EUR',
          farbe: Farben.erfolgBalken,
          wertStufe: Typo.titel,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Kennzahl),
          matchesGoldenFile('goldens/w10b_kennzahl_gross.png'));
    });

    testWidgets('Ring mit kleiner Spur (dicke 4)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Ring(wert: 0.9, farbe: Farben.gefahr, groesse: 64, dicke: 4),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Ring), matchesGoldenFile('goldens/w10b_ring_duenn.png'));
    });

    testWidgets('SpielKarte erhoehte Tiefe', (tester) async {
      _handy(tester);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: const Scaffold(
          backgroundColor: Farben.flaeche0,
          body: Padding(
            padding: EdgeInsets.all(16),
            child: SizedBox(
              width: 300,
              child: SpielKarte(
                tiefe: Tiefe.schwebend,
                randLinks: Farben.erfolg,
                child: Text('Erhoehte Tiefe',
                    style: TextStyle(color: Farben.textPrimaer)),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKarte),
          matchesGoldenFile('goldens/w10b_karte_schwebend.png'));
    });

    testWidgets('SpielKnopf mit Badge-Icon-Widget', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SpielKnopf.icon(
          beschriftung: 'Kalender',
          iconData: Icons.calendar_today,
          iconWidget: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.calendar_today),
              Positioned(
                right: -2,
                top: -2,
                child: SizedBox(
                  width: 8,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Farben.gefahr,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielKnopf),
          matchesGoldenFile('goldens/w10b_knopf_mit_badge.png'));
    });
  });
}
