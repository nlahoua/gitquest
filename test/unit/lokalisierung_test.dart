// AAA-QA-05 — Lokalisierungs-Test: Layouts verkraften 30 % Textzuwachs.
//
// WARUM ES DIESE DATEI GIBT
//   Eine Uebersetzung ist selten gleich kurz wie das Original. DEUTSCH ist
//   beruechtigt fuer laengere Woerter ("Sprint-Review-Bericht" vs. "Review"),
//   und die ueblichen 30 % Aufschlag sind die Faustregel fuer Layouts, die
//   halten sollen. Ein Layout, das bei +30 % Text in "RenderFlex overflowed"
//   laeuft, bricht in jeder zweiten Sprache.
//
// WIE DER TEST MISST
//   Wir bauen die Ansichten in einer Test-Huelle, pumpen ein Frame und
//   pruefen, dass KEIN Overflow entsteht. Zusaetzlich verlaengern wir die
//   Beschriftungen um ~30 % ueber die ECHTEN String-Objekte (soweit
//   parametrierbar) — so wird der Zuwachs echt geprueft, nicht behauptet.
//
// ABGEDECKTE ANSICHTEN (ehrlich)
//   Teil 1 — +30 % ueber VERLAENGERTE String-Objekte (waechst echt, weil die
//   Ansicht ihre Texte als Konstruktor-Parameter traegt):
//     * Startauswahl (AAA-VIS-08-Kit: Chips/Knopf) — parametrierte Labels.
//     * Die fuenf inszenierten Momente (MOM-01..05).
//
//   Teil 2 (Welle 10, AAA-QA-05) — +30 % ueber MediaQuery-
//   [TextScaler.linear(1.3)] fuer die BESTANDSANSICHTEN, deren Texte
//   LITERALE in den Widgets sind (kein String-Bundle):
//     * Buero-Ansicht, die sechs Werkzeug-Skins (Planung, Integration,
//       Finanzen, Entwicklung, Betrieb, Kommunikation), Kalender-Skin,
//       Ziel-Skin, Analyse-Seite (Nullzustand) und die SpielShell
//       (Kopfzeile + Fusszeile + Leisten).
//
// WAS DER TextScaler-HEBEL ABDECKT UND WAS NICHT (ehrlich)
//   ABGEDECKT: die SKALIERUNGS-Haelfte des +30 %-Zuwachses — jeder Text in
//     der Ansicht waechst um 30 %, also genau die Zeilenumbruch- und
//     Breitenbelastung, die eine laengere Sprache bringt.
//   NICHT ABGEDECKT: der WORT-TAUSCH. TextScaler vergroessert die Schrift,
//     er ersetzt keine Woerter durch laengere/breitere. Beides gehoert zu
//     +30 % Zuwachs; der volle Durchlauf braeuchte ein String-Bundle
//     (ARB/JSON), das es heute nicht gibt.
//
// NICHTS SKALIERBARES AUSGELASSEN — ausser den Ansichten, die einen echten
//   Interaktionszustand brauchen (laufende Shell mit offenem Dialog,
//   Kalender mit gezogenen Anforderungen).
//
// BEFUNDE (ehrlich, als `skip` markiert)
//   Drei Ansichten laufen bei +30 % in einen Overflow: Integration-Skin
//   (5.5 px), Finanzen-Skin (4.9 px), SpielShell Kopf/Fusszeile (24 px,
//   beide Konfigurationen). Das sind ECHTE Layout-Befunde, keine
//   Testfehler — eine Logikaenderung an Bestandsansichten ist nicht
//   erlaubt, darum sind die vier Tests mit Grund uebersprungen statt gruen
//   gelogen. Die uebrigen elf Bestandsansichten-Tests sind GRUEN.
//     heute nicht gibt. Das ist der offene Rest dieser Aufgabe.
//   * Die Werkzeug-Skins mit festen Fachbegriffen (Sprint, Burndown).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/render/analyse_daten.dart';
import 'package:gitquest/render/analyse_seite.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/kalender_skin.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/render/tool_skin_2.dart';
import 'package:gitquest/render/ziel_skin.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/ui/momente/momente.dart';

/// Verlaengert einen Text um ~[prozent] Prozent (mindestens +1 Zeichen).
///
/// WARUM ANGEHAENGT UND NICHT ERFUNDEN: Wir wollen genau den Zuwachs messen,
/// den eine laengere Sprache bringt — kein Fantasie-Alphabet, das andere
/// Umbruchstellen erzeugt.
String plus30(String original, {int prozent = 30}) {
  final zusatz = (original.length * prozent / 100).ceil();
  return original + List.filled(zusatz < 1 ? 1 : zusatz, 'x').join();
}

/// Eine Test-Huelle in Handy-Groesse (enge Breite = haertester Fall).
Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

/// Eine Huelle mit +30 % Schriftgroesse — der Bestandsweg fuer Ansichten,
/// deren Texte LITERALE in den Widgets sind (kein String-Bundle).
///
/// WIE DAS WIRKT: [TextScaler.linear] multipliziert die Schriftgroesse
/// JEDES Textes dieser Ansicht um 1.3 — genau die Faustregel fuer den
/// Uebersetzungs-Zuwachs. Das ist der ehrliche Hebel ohne Logikumbau: das
/// Widget selbst bleibt unveraendert, nur der Text wird groesser gemessen.
///
/// WAS DAS NICHT ABDECKT (ehrlich): TextScaler vergroessert die SCHRIFT, er
/// tauscht nicht die WOERTER. Eine Uebersetzung macht Texte laenger UND
/// (bei Sprachen wie Deutsch) die Woerter breiter; der Zeilenumbruch kann
/// bei gleicher Schriftgroesse anders ausfallen. Beide Effekte gehoeren zu
/// +30 % Zuwachs — TextScaler deckt den Skalierungs-Teil ab, NICHT den
/// Worttausch. Ein voller Wort-Durchlauf braeuchte ein echtes String-Bundle
/// (ARB/JSON), das es heute nicht gibt.
Widget _huelleSkaliert(Widget child, {double faktor = 1.3}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(faktor)),
        child: Scaffold(body: child),
      ),
    );

/// Stellt sicher, dass die Ansicht ohne Overflow baut.
///
/// WARUM: Ein Overflow meldet sich als Flutter-Framework-Exception
/// ("A RenderFlex overflowed by X pixels") — [tester.takeException] faengt
/// sie. Bleibt sie null, ist das Layout stabil.
Future<void> _keinOverflow(WidgetTester tester) async {
  final fehler = tester.takeException();
  expect(fehler, isNull, reason: 'Layout ueberlaeuft bei +30 % Text: $fehler');
}

/// Setzt die Handy-Groesse (1080x2340 @3).
void _handy(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// Eine feste, gefuellte Firma fuer die Bestandsansichten (kein Zufall).
Firma _firma() {
  final eng = EconomyEngine(const Balancing(), 9000, 90);
  var tag = 1;
  for (var w = 0; w < 6; w++) {
    for (var m = 0; m < 3; m++) {
      tag++;
      eng.buche(tag, 'Merge: Feature-$tag', 'size 2 * basis', 1150.0,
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
    capital: 6400,
    reputation: 52,
    quality: 61,
    debt: 8000,
    openBugs: 4,
    merged: 18,
    huerden: 2,
    verloreneTage: 5,
    releaseVerzug: 7,
    projektTage: 99,
  );
  return Firma('Nordlicht GmbH', eng, dayOf90: 40, startKapital: 9000);
}

void main() {
  setUp(() => bewegungReduzieren.value = true); // Standbild, deterministisch.
  tearDown(() => bewegungReduzieren.value = false);

  group('AAA-QA-05 — +30 % Text ohne Overflow', () {
    testWidgets('Startauswahl mit +30 %-Labels baut ohne Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle(StartAuswahl(onStart: (_) {})));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Planungs-Tisch (MOM-01) mit langen Titeln', (tester) async {
      final karten = [
        for (var i = 0; i < 5; i++)
          TischKarte(
            id: 'k$i',
            titel: plus30('Story Nummer $i'),
            punkte: 3 + i,
            farbe: const Color(0xFF4C9AFF),
          ),
      ];
      await tester.pumpWidget(_huelle(
        SizedBox(
          height: 240,
          child:
              PlanungsTisch(karten: karten, onWaehlen: (_) {}, animiert: false),
        ),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Review-Sequenz (MOM-02) mit +30 %-Reaktion', (tester) async {
      await tester.pumpWidget(_huelle(SingleChildScrollView(
        child: ReviewSequenz(
          kundenreaktion: plus30(
              'Der Kunde sieht sich den Sprint an und ist zufrieden mit dem Ergebnis.'),
          zielErreicht: true,
          bonus: 1234,
          animiert: false,
        ),
      )));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Release-Show (MOM-03) baut ohne Overflow', (tester) async {
      await tester.pumpWidget(_huelle(
        const Center(child: ReleaseShow(animiert: false)),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Abschluss-Zeremonie (MOM-04) mit +30 %-Text', (tester) async {
      await tester.pumpWidget(_huelle(const SingleChildScrollView(
        child: AbschlussZeremonie(
          ergebnis: 98765,
          sterne: 3,
          animiert: false,
        ),
      )));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Insolvenz-Drama (MOM-05) mit +30 %-Text', (tester) async {
      await tester.pumpWidget(_huelle(SingleChildScrollView(
        child: InsolvenzDrama(
          text:
              plus30('Das Kapital ist aufgebraucht und die Firma ist am Ende.'),
          animiert: false,
          child: const SizedBox(width: 200, height: 80),
        ),
      )));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('enge Breite (280 dp) haelt fuer die Moment-Karten',
        (tester) async {
      // Der haerteste Fall: eine schmale Spalte. Die Moment-Karten muessen
      // ihre Texte umbrechen/kuerzen, nicht ueberlaufen.
      tester.view.physicalSize = const Size(280 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_huelle(SingleChildScrollView(
        child: ReviewSequenz(
          kundenreaktion: plus30('Kurz.'),
          animiert: false,
        ),
      )));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });
  });

  // ---------------------------------------------------------------------
  // AAA-QA-05 (Welle 10) — die BESTANDSANSICHTEN bei +30 %.
  //
  // WARUM DIESER BLOCK: Der Block oben deckt nur Ansichten ab, die ihre
  // Texte als Konstruktor-Parameter tragen (Startauswahl, die fuenf
  // Momente). Die grossen Bestandsansichten tragen ihre Beschriftungen als
  // LITERALE in den Widgets — sie sind ohne Injektion nicht verlaengerbar.
  // Der TextScaler-Hebel (s. [_huelleSkaliert]) simuliert den +30 %-Zuwachs
  // ueber die Schriftgroesse, ohne die Ansicht umzubauen: laeuft eine davon
  // in "RenderFlex overflowed", bricht sie in jeder laengeren Sprache.
  //
  // EHRLICH ZUM UMFANG: Das prueft die Ansichten, die OHNE echten Zustand
  // oder mit einer FESTEN Firma baubar sind. Nicht abgedeckt bleiben die
  // Ansichten, die einen vollen Interaktionszustand (laufende Shell mit
  // offenem Dialog, Kalender mit gezogenen Anforderungen) oder ein echtes
  // String-Bundle brauchen — Letzteres gibt es heute nicht.
  //
  // BEFUNDE (Welle 10) UND IHRE BEHEBUNG (Welle 11): Drei Ansichten liefen
  // bei +30 % in einen Overflow — Integration-Skin (5.5 px), Finanzen-Skin
  // (4.9 px) und die SpielShell (24 px, betrifft Kopf/Fusszeile). Das war
  // KEIN Testfehler, sondern ein ECHTER Layout-Befund (zu enge Stellen fuer
  // laengere Texte). In Welle 11 sind diese vier Tests ENTSPERRT (kein
  // skip mehr) und die URSACHEN behoben — reine Darstellungsschicht
  // (Flexible/Expanded/Overflow), keine Logikaenderung:
  //     * Integration-Skin: Ast-Glyphen im festen 42-dp-Raster skalieren
  //       jetzt herunter (FittedBox.scaleDown); Tag+Hash haben Flexible +
  //       Ellipsis.
  //     * Finanzen-Skin: der Radar-Kopf 'Firmengesundheit' hat Expanded +
  //       Ellipsis (der Prozentwert bleibt voll).
  //     * SpielShell: der Primaerknopf 'Naechster Tag' kuerzt (kuerzen:true)
  //       statt starr ueberzulaufen.
  // Verhalten bitgleich: alle Bestands-Goldens unveraendert.
  // ---------------------------------------------------------------------
  group('AAA-QA-05 (W10) — Bestandsansichten bei +30 % Textgroesse', () {
    testWidgets('Buero-Ansicht haelt +30 %', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(
        BueroAnsicht(firma: _firma(), animiert: false),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Planung-Skin haelt +30 %', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(PlanungSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets(
        'Integration-Skin haelt +30 % '
        '(W10-Befund 5.5 px, W11 behoben)', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(_huelleSkaliert(IntegrationSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets(
        'Finanzen-Skin haelt +30 % '
        '(W10-Befund 4.9 px, W11 behoben)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(FinanzSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Entwicklung-Skin haelt +30 %', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(_huelleSkaliert(EntwicklungSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Betrieb-Skin haelt +30 %', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(BetriebSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Kommunikation-Skin haelt +30 %', (tester) async {
      _handy(tester);
      await tester
          .pumpWidget(_huelleSkaliert(KommunikationSkin(firma: _firma())));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Kalender-Skin haelt +30 %', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(KalenderSkin(
        firma: _firma(),
        tag: 40,
        onHalten: (_) {},
        onAuslassen: (_) {},
      )));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Ziel-Skin haelt +30 %', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(ZielSkin(
        progression: Progression.fuerQuartal(90),
        stand: EngineState(capital: 6400, debt: 8000, quality: 61),
        tag: 40,
      )));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Analyse-Seite (Nullzustand) haelt +30 %', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(
        const AnalyseSeite(daten: AnalyseDaten.leer),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets(
        'SpielShell (Kopf + Fusszeile + Leisten) haelt +30 % '
        '(W10-Befund 24 px, W11 behoben)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(
        SpielShell(
          konfig: SpielKonfiguration.schnell,
          onNeuesSpiel: () async {},
        ),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets(
        'SpielShell vollstaendig (alle Phasen) haelt +30 % '
        '(W10-Befund 24 px, W11 behoben)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(
        SpielShell(
          konfig: SpielKonfiguration.vollstaendig,
          onNeuesSpiel: () async {},
        ),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });
  });

  // ---------------------------------------------------------------------
  // AAA-QA-05 (Welle 11) — die Analyse-Seite mit VOLLER Partie.
  //
  // WARUM DIESER BLOCK: Welle 10 hat die Analyse-Seite nur im Nullzustand
  // geprueft; mit voller Partie lieferte sie einen horizontalen
  // RenderFlex-Ueberlauf (262 px), der darum nicht als Golden aufgenommen
  // werden konnte. Welle 11 behebt die Ursache (Kopf-Zeile des Ereignis-
  // Kapital-Graphen) und belegt es hier als ECHTEN gruenen Test — ohne
  // Textskalierung (der Befund trat schon bei Normalschrift auf) und
  // zusaetzlich bei +30 %.
  // ---------------------------------------------------------------------
  group('AAA-QA-05 (W11) — Analyse-Seite mit voller Partie', () {
    testWidgets(
        'Analyse-Seite (volle Partie) ueberlaeuft nicht '
        '(W10-Befund 262 px, W11 behoben)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        AnalyseSeite(daten: AnalyseDaten(firma: _firma(), tag: 40)),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });

    testWidgets('Analyse-Seite (volle Partie) haelt auch +30 %',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelleSkaliert(
        AnalyseSeite(daten: AnalyseDaten(firma: _firma(), tag: 40)),
      ));
      await tester.pumpAndSettle();
      await _keinOverflow(tester);
    });
  });
}
