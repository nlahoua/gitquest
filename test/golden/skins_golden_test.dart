// Golden-Tests: visuelle Referenzbilder fuer die sechs Werkzeug-Skins,
// die Buero-Ansicht, die Startauswahl — und (AV-02) aussagekraeftige
// Goldens an einem VOLLEN Spieltag.
//
// Zweck: Wenn eine Aenderung am Layout oder an einer Stil-Definition versehentlich
// das Aussehen bricht, wird der Test rot — ohne dass jemand hinschauen muss.
//
// AV-02 — WARUM ES DIESE ZWEITE HAELFTE GIBT:
//   Die ersten acht Referenzbilder zeigten nur leere bzw. Tag-0-Zustaende:
//   ein frisches Hauptbuch, keine Huerden, kein Verzug, kein Dialog. Ein
//   Golden, das nichts zeigt, kann auch nichts brechen — es war als Waechter
//   fast wertlos. Deshalb baut die zweite Haelfte je Ansicht einen VOLLEN
//   Spieltag (Tag 45: Huerden, Verzug, Insolvenznaehe, gebuchte Kosten) und
//   zusaetzlich die drei Dialogarten (Ereigniskarte, Insolvenz, Sterne-Feier).
//
// DETERMINISMUS (SIM-01):
//   Alle Zustaende werden aus FESTEN Firmen/EngineStates gebaut — kein
//   Random, kein DateTime.now(). Derselbe Lauf liefert dieselben Pixel.
//
// Referenzbilder liegen unter test/golden/goldens/ und werden erzeugt mit:
//   flutter test test/golden --update-goldens
//
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/situationen.dart';
import 'package:gitquest/core/sterne.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/render/tool_skin_2.dart';
import 'package:gitquest/render/ziel_skin.dart';
import 'package:gitquest/spiel/abschluss_ansichten.dart';

/// Feste Firmenlage, damit die Bilder reproduzierbar sind (SIM-01).
Firma _firma() {
  final eng = EconomyEngine();
  // Eine kurze, deterministische Ereignisfolge, damit das Hauptbuch gefuellt ist.
  eng.apply(const SimEvent(1, EventType.bugFixed, 'Login-Bug', 2));
  eng.apply(const SimEvent(2, EventType.featureMerged, 'Auth-Flow', 3));
  eng.apply(const SimEvent(3, EventType.reviewDone, 'Dark Mode', 1));
  return Firma('Nordlicht GmbH', eng, dayOf90: 3);
}

/// AV-02: Eine Firma an einem VOLLEN Spieltag (Tag 45).
///
/// Sie traegt alles, was ein aussagekraeftiges Bild braucht:
///   * viele Merges/Einnahmen (gefuellte Graphen),
///   * wiederkehrende Fixkosten (Verlauf ueber Wochen),
///   * Huerden (Verzug, verlorene Tage),
///   * Tech-Debt-Zins (Schulden sichtbar),
///   * eine Insolvenznaehe (kleines Eigenkapital, hohe Schulden).
///
/// Alles fest gebucht — kein Zufall, kein DateTime.now().
Firma _firmaVollerTag() {
  final eng = EconomyEngine(const Balancing(), 9000, 90);
  var tag = 1;
  // 45 Tage: Regelmaessige Merges, Fixkosten, Bugs — wie ein echtes Projekt.
  for (var w = 0; w < 7; w++) {
    // Drei Merges je Woche (Einnahmen).
    for (var m = 0; m < 3; m++) {
      tag++;
      eng.buche(tag, 'Merge: Feature-$tag', 'size 2 * basis', 1200.0 + w * 40,
          LedgerArt.merge);
    }
    // Bug fixen (kleine Einnahme/Moral).
    tag++;
    eng.buche(
        tag, 'Bug behoben: Ticket-$tag', 'Bugfix', 260, LedgerArt.bugBehoben);
    // Fixkosten der Woche (Ausgaben).
    tag++;
    eng.buche(
        tag, 'Fixkosten Tag $tag', '220 EUR/Tag', -1540, LedgerArt.fixkosten);
    // Tech-Debt-Zins (Schulden kosten Geld).
    tag++;
    eng.buche(
        tag, 'Tech-Debt-Zins', 'Jahreszins 4.0% / 365', -180, LedgerArt.zins);
  }
  // Huerden mit Folgekosten (Verzug + verlorene Tage).
  eng.buche(20, 'Huerde: Vage Anforderung', 'Nacharbeit nötig', -2600,
      LedgerArt.huerde);
  eng.buche(
      33, 'Huerde: CI rot', 'verlorene Arbeitstage', -3400, LedgerArt.huerde);
  // SD-03: Eine folgenreiche Entscheidung (Geschichte im Abschluss).
  eng.buche(28, 'Situation: Der wachsende Kern', 'Wahl "Drumherum bauen"', 1800,
      LedgerArt.entscheidung);
  // Nicht gehaltene Zeremonien (Kosten, Lehre).
  eng.buche(38, 'Zeremonie übersprungen: Retrospektive', 'Zeit gespart', -0,
      LedgerArt.zeremonieAusgelassen);
  // Engine-Zustand an Tag 45: Insolvenznaehe, Schulden, offene Bugs.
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
  final f = Firma(
    'Nordlicht GmbH',
    eng,
    dayOf90: 45,
    startKapital: 9000,
  );
  f.synchronisiereVerzug();
  return f;
}

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

/// AV-02: Umhuellung fuer einen DIALOG — der Ereignis-/Sterne-Inhalt wird
/// als Overlay ueber einer dunklen Flaeche gezeigt, so wie im echten Ablauf.
Widget _dialogHuelle(Widget dialog) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: MarkeHintergrund.hintergrund,
        body: Center(child: dialog),
      ),
    );

/// Kleine Farb-Konstante, damit der Golden-Test keinen render-Import fuer
/// eine einzige Farbe braucht (SIM-01: fest).
class MarkeHintergrund {
  static const Color hintergrund = Color(0xFF1B1F2A);
}

/// Alle Golden-Tests laufen auf derselben Geraetegroesse.
void _handy(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  // Testschrift statt Systemschrift (siehe setUpAll in _handy).
  group('Golden — Buero-Ansicht', () {
    testWidgets('BueroAnsicht sieht aus wie festgehalten', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(_huelle(BueroAnsicht(firma: _firma(), animiert: false)));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(BueroAnsicht),
        matchesGoldenFile('goldens/buero_ansicht.png'),
      );
    });
  });

  group('Golden — die sechs Werkzeug-Skins', () {
    testWidgets('Planung (Ticket-Board)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(PlanungSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(PlanungSkin),
        matchesGoldenFile('goldens/skin_planung.png'),
      );
    });

    testWidgets('Integration (Pipelines)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(IntegrationSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(IntegrationSkin),
        matchesGoldenFile('goldens/skin_integration.png'),
      );
    });

    testWidgets('Finanzen (Hauptbuch)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(FinanzSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(FinanzSkin),
        matchesGoldenFile('goldens/skin_finanzen.png'),
      );
    });

    testWidgets('Entwicklung (Pull Requests)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(EntwicklungSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(EntwicklungSkin),
        matchesGoldenFile('goldens/skin_entwicklung.png'),
      );
    });

    testWidgets('Betrieb (Monitoring)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(BetriebSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(BetriebSkin),
        matchesGoldenFile('goldens/skin_betrieb.png'),
      );
    });

    testWidgets('Kommunikation (Chat)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(KommunikationSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(KommunikationSkin),
        matchesGoldenFile('goldens/skin_kommunikation.png'),
      );
    });
  });

  group('Golden — Startauswahl', () {
    testWidgets('Startauswahl im Schnellmodus', (tester) async {
      _handy(tester);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(useMaterial3: true),
          home: StartAuswahl(onStart: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(StartAuswahl),
        matchesGoldenFile('goldens/start_auswahl.png'),
      );
    });
  });

  // ------------------------------------------------------------------------
  // AV-02: Goldens an einem VOLLEN Spieltag (Tag 45).
  //
  // Jede Ansicht bekommt EIN Bild aus dem vollen Zustand — zusaetzlich zu
  // den Tag-0-Bildern oben. So bricht der Test, wenn eine Aenderung nur die
  // belasteten Zustande kaputt macht (das taten die leeren Bilder nicht).
  // ------------------------------------------------------------------------
  group('Golden (AV-02) — Werkzeuge an Tag 45', () {
    testWidgets('Planung am vollen Tag', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(PlanungSkin(firma: _firmaVollerTag())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(PlanungSkin),
        matchesGoldenFile('goldens/voll_planung.png'),
      );
    });

    testWidgets('Integration am vollen Tag', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(_huelle(IntegrationSkin(firma: _firmaVollerTag())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(IntegrationSkin),
        matchesGoldenFile('goldens/voll_integration.png'),
      );
    });

    testWidgets('Finanzen am vollen Tag (Hauptbuch gefuellt)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(FinanzSkin(firma: _firmaVollerTag())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(FinanzSkin),
        matchesGoldenFile('goldens/voll_finanzen.png'),
      );
    });

    testWidgets('Entwicklung am vollen Tag', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(_huelle(EntwicklungSkin(firma: _firmaVollerTag())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(EntwicklungSkin),
        matchesGoldenFile('goldens/voll_entwicklung.png'),
      );
    });

    testWidgets('Betrieb am vollen Tag (Insolvenznaehe)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(BetriebSkin(firma: _firmaVollerTag())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(BetriebSkin),
        matchesGoldenFile('goldens/voll_betrieb.png'),
      );
    });

    testWidgets('Kommunikation am vollen Tag', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(_huelle(KommunikationSkin(firma: _firmaVollerTag())));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(KommunikationSkin),
        matchesGoldenFile('goldens/voll_kommunikation.png'),
      );
    });

    testWidgets('Bueroszene am vollen Tag', (tester) async {
      _handy(tester);
      await tester.pumpWidget(
        _huelle(BueroAnsicht(firma: _firmaVollerTag(), animiert: false)),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(BueroAnsicht),
        matchesGoldenFile('goldens/voll_buero.png'),
      );
    });
  });

  // ------------------------------------------------------------------------
  // AV-02: Die drei Dialogarten — je eines ist Pflicht.
  // ------------------------------------------------------------------------

  group('Golden (AV-02) — Dialogarten', () {
    testWidgets('Ereigniskarte (UI-03) mit Wirkungs-Chips', (tester) async {
      _handy(tester);
      // Feste Huerde + feste Reaktionen: kein Random, kein Datum.
      final huerde = HuerdenGenerator.fuer(20, projektTage: 90).first;
      final reaktionen = HuerdenReaktionen.fuer(huerde);
      await tester.pumpWidget(_dialogHuelle(
        EreignisKarte(
          thema: huerde.art.name,
          titel: huerde.titel,
          text: huerde.beschreibung,
          optionen: [
            for (final r in reaktionen)
              EreignisOption(
                titel: r.titel,
                handel: r.beschreibung,
                chips: reaktionsChips(r),
                onTap: () {},
              ),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(EreignisKarte),
        matchesGoldenFile('goldens/dialog_ereigniskarte.png'),
      );
    });

    testWidgets('Situation-Karte (SP-02) mit drei Optionen', (tester) async {
      _handy(tester);
      // Feste Situation aus dem Katalog (deterministisch aus Sprint+Seed).
      final situation = SituationsKatalog.fuerSprint(sprint: 2, seed: 7).first;
      await tester.pumpWidget(_dialogHuelle(
        EreignisKarte(
          thema: situation.thema,
          titel: situation.titel,
          text: situation.szene,
          optionen: [
            for (final o in situation.optionen)
              EreignisOption(
                titel: o.titel,
                handel: o.handel,
                chips: situationChips(o),
                onTap: () {},
              ),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(EreignisKarte),
        matchesGoldenFile('goldens/dialog_situation.png'),
      );
    });

    testWidgets('Insolvenz-Dialog', (tester) async {
      _handy(tester);
      // Ein fester, insolvenznaher Zustand (Eigenkapital < 0).
      final stand = EngineState(capital: 800, debt: 21000);
      // ZielSkin zeigt den Ausgang als Banner — hier mit Stand, der
      // eindeutig insolvent ist (capital - debt <= 0).
      await tester.pumpWidget(_huelle(
        ZielSkin(
          progression: Progression.fuerQuartal(90),
          stand: stand,
          tag: 45,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(ZielSkin),
        matchesGoldenFile('goldens/dialog_insolvenz.png'),
      );
    });

    testWidgets('Sterne-Feier (ZE-03) beim Sieg', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_dialogHuelle(
        const SterneFeier(
          sterne: Sterne(
            released: true,
            imPlus: true,
            ohneVerzug: true,
            qualitaet: 82,
          ),
          istSieg: true,
        ),
      ));
      // Die Sternanimation laeuft 1400 ms — bis zum Ende pumpen, damit die
      // Endposition der Sterne (voll eingeflogen) festgehalten wird.
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      await expectLater(
        find.byType(SterneFeier),
        matchesGoldenFile('goldens/dialog_sternefeier.png'),
      );
    });
  });
}
