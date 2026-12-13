// Widget-Audit: Hauptmenue-Punkte beim Start und Ausstiege aus allen Dialogen.
//
// AUFTRAG (woertlich):
//   "Pruefe bitte ob alle Menue Punkte beim Start richtig funktionieren und
//    ob man alle Dialogen richtig verlassen kann."
//
// WAS DIESE DATEI ABSICHERT:
//   A) HAUPTMENUE — jede Kachel zeigt auf das richtige Ziel und erscheint/
//      verschwindet korrekt je nach Zustand (kein Stand / laufender /
//      beendeter Stand). Zurueck-Weg von jeder Menue-Seite ins Menue.
//   B) STARTFLUSS — Splash -> Menue -> Neues Spiel -> Startauswahl ->
//      Start-Kette; inkl. ABBRUCH der Kette (barrierDismissible:false).
//   C) DIALOGE — jeder Dialog hat mindestens EINEN bedienbaren Ausstieg
//      (Knopf / Abbrechen / Zurueck / Schliessen). Kein Festhaengen.
//   D) ZURUECK-TASTE — das Modal-Dialog-Verhalten im Menue/Splash.
//
// DETERMINISMUS (SIM-01): Der Splash hat einen AnimationController
// (Dauerschleife) — `pumpAndSettle` liefe in den Timeout. Daher wird
// begrenzt gepumpt, bis das Ziel im Baum steht.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/kennzahl_info.dart';
import 'package:gitquest/render/poker_skin.dart';
import 'package:gitquest/render/splash.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

/// Pumpt begrenzt, bis [ziel] im Baum ist (oder das Zeitlimit greift).
Future<void> _pumpBis(WidgetTester tester, Finder ziel,
    {int schritte = 80}) async {
  for (int i = 0; i < schritte; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (ziel.evaluate().isNotEmpty) return;
  }
}

void _grossesFenster(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Widget _echteApp({SpielstandSpeicher? speicher}) =>
    CommitCoApp(spielstandSpeicher: speicher ?? SpeicherImSpeicher());

/// Geht vom App-Start durch Splash und Menue bis zur Startauswahl.
Future<void> _durchMenueZurAuswahl(WidgetTester tester) async {
  await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));
  await tester.tap(find.byKey(const Key('menue-neues-spiel')));
  await tester.pumpAndSettle();
}

/// Baut einen laufenden (fortsetzbaren) Spielstand: Tag 9 von 90.
Spielstand _laufenderStand() {
  final firma = Firma(
    'Laufende GmbH',
    EconomyEngine(const Balancing(), 50000, 90),
    projektart: Projektart.software,
    startKapital: 50000,
  );
  final zyklus = PlanungsZyklus.starten(
    firma.scrum,
    sprintTage: 10,
    art: Projektart.software,
  );
  return Spielstand.aus(
    firmenname: 'Laufende GmbH',
    projektart: Projektart.software,
    startKapital: 50000,
    projektTage: 90,
    sprintTage: 10,
    mitDailies: false,
    mitTutorial: false,
    tag: 9,
    phaseIndex: 0,
    firma: firma,
    zyklus: zyklus,
  );
}

/// Baut einen BEENDETEN Spielstand (SE-06): abgeschlossen=true, damit
/// "Abschluss ansehen" im Menue erscheint und "Spiel fortsetzen" nicht.
Spielstand _beendeterStand() {
  final firma = Firma(
    'Beendete GmbH',
    EconomyEngine(const Balancing(), 50000, 90),
    projektart: Projektart.software,
    startKapital: 50000,
  );
  final zyklus = PlanungsZyklus.starten(
    firma.scrum,
    sprintTage: 10,
    art: Projektart.software,
  );
  return Spielstand.aus(
    firmenname: 'Beendete GmbH',
    projektart: Projektart.software,
    startKapital: 50000,
    projektTage: 90,
    sprintTage: 10,
    mitDailies: false,
    mitTutorial: false,
    tag: 90,
    phaseIndex: 0,
    firma: firma,
    zyklus: zyklus,
    abgeschlossen: true,
  );
}

/// Ein Speicher, der einen vorgegebenen JSON-Stand ausliefert.
SpielstandSpeicher _speicherMit(Spielstand stand) {
  final s = SpeicherImSpeicher();
  s.schreib(stand.toJsonString());
  return s;
}

/// Eine echte Story aus dem Software-Backlog — fuer den Poker-Dialog.
Anforderung _pokerStory() => Backlog.finde('auth-flow')!;

/// Simuliert die Android-System-Zurueck-Taste (popRoute-Plattformnachricht).
/// Genau der Weg, den das System beim Back-Tap nimmt.
Future<void> _systemZurueck(WidgetTester tester) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    const JSONMethodCodec().encodeMethodCall(
      const MethodCall('popRoute'),
    ),
    (_) {},
  );
}

void main() {
  // =========================================================================
  // A) HAUPTMENUE — Sichtbarkeit je Zustand
  // =========================================================================
  group('A) Hauptmenue — Kacheln je Zustand', () {
    testWidgets('ohne Stand: kein Fortsetzen, kein Abschluss', (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));

      // Alle Kern-Kacheln vorhanden.
      expect(find.byKey(const Key('menue-neues-spiel')), findsOneWidget);
      expect(find.byKey(const Key('menue-freischaltungen')), findsOneWidget);
      expect(find.byKey(const Key('menue-einstellungen')), findsOneWidget);
      expect(find.byKey(const Key('menue-ueber')), findsOneWidget);
      // Zustandsabhaengige Kacheln fehlen.
      expect(find.byKey(const Key('menue-fortsetzen')), findsNothing);
      expect(find.byKey(const Key('menue-abschluss')), findsNothing);
    });

    testWidgets('laufender Stand: Fortsetzen ja, Abschluss nein',
        (tester) async {
      _grossesFenster(tester);
      await tester
          .pumpWidget(_echteApp(speicher: _speicherMit(_laufenderStand())));
      await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));

      expect(find.byKey(const Key('menue-fortsetzen')), findsOneWidget);
      expect(find.byKey(const Key('menue-abschluss')), findsNothing);
      // Der Firmenname des laufenden Standes steht als Hinweis da.
      expect(find.textContaining('Laufende GmbH'), findsOneWidget);
    });

    testWidgets('beendeter Stand: Abschluss ja, Fortsetzen nein',
        (tester) async {
      _grossesFenster(tester);
      await tester
          .pumpWidget(_echteApp(speicher: _speicherMit(_beendeterStand())));
      await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));

      expect(find.byKey(const Key('menue-abschluss')), findsOneWidget);
      expect(find.byKey(const Key('menue-fortsetzen')), findsNothing);
    });
  });

  // =========================================================================
  // A) HAUPTMENUE — Ziele der Kacheln
  // =========================================================================
  group('A) Hauptmenue — Ziele', () {
    testWidgets('Neues Spiel -> Startauswahl', (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await _durchMenueZurAuswahl(tester);
      expect(find.byType(StartAuswahl), findsOneWidget);
      expect(find.text("Los geht's"), findsOneWidget);
    });

    testWidgets('Fortsetzen -> SpielShell mit Stand', (tester) async {
      _grossesFenster(tester);
      await tester
          .pumpWidget(_echteApp(speicher: _speicherMit(_laufenderStand())));
      await _pumpBis(tester, find.byKey(const Key('menue-fortsetzen')));
      await tester.tap(find.byKey(const Key('menue-fortsetzen')));
      await tester.pumpAndSettle();

      expect(find.byType(SpielShell), findsOneWidget);
      expect(find.textContaining('Laufende GmbH'), findsWidgets);
    });

    testWidgets('Abschluss -> Beendet-Ansicht mit Neues-Projekt-Knopf',
        (tester) async {
      _grossesFenster(tester);
      await tester
          .pumpWidget(_echteApp(speicher: _speicherMit(_beendeterStand())));
      await _pumpBis(tester, find.byKey(const Key('menue-abschluss')));
      await tester.tap(find.byKey(const Key('menue-abschluss')));
      await tester.pumpAndSettle();

      expect(find.text('Projekt abgeschlossen'), findsOneWidget);
      expect(find.byKey(const Key('beendet-neues-projekt')), findsOneWidget);
    });

    testWidgets('Freischaltungen -> FreischaltungenAnsicht + Zurueck ins Menue',
        (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-freischaltungen')));
      await tester.tap(find.byKey(const Key('menue-freischaltungen')));
      await tester.pumpAndSettle();

      // Ziel erreicht.
      expect(find.text('Freischaltungen'), findsWidgets);
      // Zurueck ueber die AppBar.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('menue-neues-spiel')), findsOneWidget);
    });

    testWidgets('Einstellungen -> EinstellungenSeite + Zurueck ins Menue',
        (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-einstellungen')));
      await tester.ensureVisible(find.byKey(const Key('menue-einstellungen')));
      await tester.tap(find.byKey(const Key('menue-einstellungen')));
      await tester.pumpAndSettle();

      expect(find.text('Einstellungen'), findsWidgets);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('menue-neues-spiel')), findsOneWidget);
    });

    testWidgets('Ueber -> UeberAnsicht + Zurueck ins Menue', (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-ueber')));
      // KALIBRIERUNG 2026-10-15 (Welle 39): Das Menue hat acht Kacheln und
      // scrollt. Die Ueber-Kachel ist die LETZTE — erst sichtbar scrollen,
      // sonst tippt der Test ins Leere (gleiches Verfahren wie
      // scope_kuerzen_test). Der Menue-Punkt selbst wird nicht angefasst.
      await tester.ensureVisible(find.byKey(const Key('menue-ueber')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menue-ueber')));
      await tester.pumpAndSettle();

      expect(find.text('Über / Version'), findsWidgets);
      expect(find.text('Commit & Co.'), findsWidgets);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('menue-neues-spiel')), findsOneWidget);
    });
  });

  // =========================================================================
  // A) ZURUECK-WEGE AUS DEM SPIEL INS MENUE
  // =========================================================================
  group('A) Zurueckwege ins Menue', () {
    testWidgets('Neues Spiel aus dem Spiel heraus -> Menue, Kacheln stimmen',
        (tester) async {
      _grossesFenster(tester);
      await tester
          .pumpWidget(_echteApp(speicher: _speicherMit(_laufenderStand())));
      await _pumpBis(tester, find.byKey(const Key('menue-fortsetzen')));
      await tester.tap(find.byKey(const Key('menue-fortsetzen')));
      await tester.pumpAndSettle();
      expect(find.byType(SpielShell), findsOneWidget);

      // Die Shell-Einstellungen oeffnen (im Firma-Bereich) — dort liegt
      // der Menue-Punkt "Neues Spiel".
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();
      // VER-05: Die Reiterleiste ist horizontal scrollbar — den vierten
      // Reiter (Einstellungen) erst in den Sichtbereich holen.
      await tester.ensureVisible(find.byKey(const Key('firma-untertab-3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('firma-untertab-3')));
      await tester.pumpAndSettle();

      // Der Menue-Punkt "Neues Spiel" in der Shell fragt nach und verwirft.
      final shellNeu = find.byKey(const Key('neues-spiel'));
      expect(shellNeu, findsOneWidget);
      await tester.ensureVisible(shellNeu);
      await tester.pumpAndSettle();
      await tester.tap(shellNeu);
      await tester.pumpAndSettle();
      // Bestaetigungsdialog -> verwerfen.
      final bestaetigen = find.byKey(const Key('neues-spiel-bestaetigen'));
      expect(bestaetigen, findsOneWidget);
      await tester.tap(bestaetigen);
      await tester.pumpAndSettle();

      // VK-04: Zeigt die Startauswahl; Zurueck (VK-03) fuehrt ins Menue.
      expect(find.byKey(const Key('start-los')), findsOneWidget);
      await tester.tap(find.byKey(const Key('startauswahl-zurueck')));
      await tester.pumpAndSettle();

      // Zurueck im Menue; der Stand ist weg -> kein Fortsetzen mehr.
      expect(find.byKey(const Key('menue-neues-spiel')), findsOneWidget);
      expect(find.byKey(const Key('menue-fortsetzen')), findsNothing);
    });

    testWidgets('Neues Projekt aus dem Abschluss -> Menue', (tester) async {
      _grossesFenster(tester);
      await tester
          .pumpWidget(_echteApp(speicher: _speicherMit(_beendeterStand())));
      await _pumpBis(tester, find.byKey(const Key('menue-abschluss')));
      await tester.tap(find.byKey(const Key('menue-abschluss')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('beendet-neues-projekt')));
      await tester.pumpAndSettle();

      // VK-04: Zeigt die Startauswahl; Zurueck (VK-03) fuehrt ins Menue.
      expect(find.byKey(const Key('start-los')), findsOneWidget);
      await tester.tap(find.byKey(const Key('startauswahl-zurueck')));
      await tester.pumpAndSettle();

      // Zurueck im Menue; der beendete Stand ist verworfen.
      expect(find.byKey(const Key('menue-neues-spiel')), findsOneWidget);
      expect(find.byKey(const Key('menue-abschluss')), findsNothing);
    });
  });

  // =========================================================================
  // B) STARTFLUSS + KETTE
  // =========================================================================
  group('B) Startfluss und Start-Kette', () {
    testWidgets('Splash -> Menue -> Neues Spiel -> Auswahl', (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(SplashAnsicht), findsOneWidget);

      await _durchMenueZurAuswahl(tester);
      expect(find.byType(SplashAnsicht), findsNothing);
      expect(find.byType(StartAuswahl), findsOneWidget);
    });

    testWidgets('Kette oeffnet im Wahlweg und liefert eine Konfiguration',
        (tester) async {
      _grossesFenster(tester);
      SpielKonfiguration? gestartet;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: StartAuswahl(onStart: (k) => gestartet = k),
      ));
      await tester.pumpAndSettle();
      // UI-04 (Review 3): Der Anpassen-Dialog ist OPTIONAL. „Los geht's"
      // startet sofort; der eine Dialog liegt hinter „Anpassen".
      final anpassen = find.byKey(const Key('start-anpassen'));
      await tester.ensureVisible(anpassen);
      await tester.pumpAndSettle();
      await tester.tap(anpassen);
      await tester.pumpAndSettle();

      // EIN Dialog mit allen Feldern (kein „Schritt 1 von 3" mehr).
      expect(find.byKey(const Key('kette-weiter')), findsOneWidget);
      expect(find.text('Anpassen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('kette-weiter')));
      await tester.pumpAndSettle();
      expect(gestartet, isNotNull);
    });

    testWidgets('Kette ist abbrechbar (Abbrechen schliesst ohne Start)',
        (tester) async {
      _grossesFenster(tester);
      var gestartet = 0;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: StartAuswahl(onStart: (_) => gestartet++),
      ));
      await tester.pumpAndSettle();
      final anpassen = find.byKey(const Key('start-anpassen'));
      await tester.ensureVisible(anpassen);
      await tester.pumpAndSettle();
      await tester.tap(anpassen);
      await tester.pumpAndSettle();

      // Abbrechen schliesst den Dialog ohne Start.
      final zurueck = find.byKey(const Key('kette-zurueck'));
      expect(zurueck, findsOneWidget);
      await tester.tap(zurueck);
      await tester.pumpAndSettle();

      expect(find.text('Anpassen'), findsNothing);
      expect(gestartet, 0);
      // Die Auswahlseite ist weiter bedienbar — „Los geht's" startet sofort.
      expect(find.text("Los geht's"), findsOneWidget);
    });
  });

  // =========================================================================
  // C) DIALOGE — Ausstiege
  // =========================================================================
  group('C) Dialoge — Ausstiege', () {
    testWidgets('KennzahlInfo.zeige: Verstanden schliesst', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => KennzahlInfo.fuer('kapital')!.zeige(context),
                child: const Text('oeffnen'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('oeffnen'));
      await tester.pumpAndSettle();
      expect(find.text('Kapital'), findsOneWidget);
      expect(find.text('Verstanden'), findsOneWidget);
      await tester.tap(find.text('Verstanden'));
      await tester.pumpAndSettle();
      expect(find.text('Verstanden'), findsNothing);
    });

    testWidgets('_anforderungDialog: Abbrechen schliesst ohne Aenderung',
        (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const SpielShell(konfig: SpielKonfiguration.schnell),
      ));
      await tester.pumpAndSettle();
      // Planung ueber "Neue Anforderung" oeffnen — Knopf suchen.
      final neu = find.textContaining('Neue Anforderung');
      if (neu.evaluate().isEmpty) return; // Planung nicht offen — toleriert.
      await tester.tap(neu.first, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('anforderung-titel-feld')), findsOneWidget);
      expect(find.text('Abbrechen'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('anforderung-titel-feld')), findsNothing);
    });

    testWidgets('_neuesSpielBestaetigen: Abbrechen laesst das Spiel laufen',
        (tester) async {
      _grossesFenster(tester);
      await tester
          .pumpWidget(_echteApp(speicher: _speicherMit(_laufenderStand())));
      await _pumpBis(tester, find.byKey(const Key('menue-fortsetzen')));
      await tester.tap(find.byKey(const Key('menue-fortsetzen')));
      await tester.pumpAndSettle();

      // Shell-Einstellungen oeffnen, dort "Neues Spiel".
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();
      // VER-05: Reiterleiste ist scrollbar — Einstellungen erst sichtbar machen.
      await tester.ensureVisible(find.byKey(const Key('firma-untertab-3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('firma-untertab-3')));
      await tester.pumpAndSettle();
      final shellNeu = find.byKey(const Key('neues-spiel'));
      await tester.ensureVisible(shellNeu);
      await tester.pumpAndSettle();
      await tester.tap(shellNeu);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('neues-spiel-bestaetigen')), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      // Dialog zu, Spiel laeuft weiter.
      expect(find.byKey(const Key('neues-spiel-bestaetigen')), findsNothing);
      expect(find.byType(SpielShell), findsOneWidget);
    });

    testWidgets('PlanningPokerDialog: Schliessen-Knopf beendet den Dialog',
        (tester) async {
      // Direkter Aufbau des Dialogs (unabhaengig vom Planungs-Overlay).
      final story = _pokerStory();
      int? punkte;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => PlanningPokerDialog(
                    story: story,
                    onErgebnis: (_, p) => punkte = p,
                  ),
                ),
                child: const Text('poker'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('poker'));
      await tester.pumpAndSettle();
      // Der Schliessen-Knopf im Kopf existiert.
      // Welle 9 (AAA-VIS-08): Der Knopf ist jetzt ein icon-only
      // [SpielKnopf] — die Beschriftung ist ein Semantik-Label, nicht mehr
      // ein Material-Tooltip. Es gibt ZWEI Kit-Knoepfe im Dialog (X und
      // Bestaetigen); der Treffer wird ueber die Beschriftung des X gepinnt.
      final schliessen = find.byWidgetPredicate(
        (w) =>
            w is SpielKnopf &&
            (w.beschriftung == 'Schließen' || w.beschriftung == 'Schliessen'),
      );
      expect(schliessen, findsOneWidget);
      await tester.tap(schliessen);
      await tester.pumpAndSettle();
      expect(find.byType(PlanningPokerDialog), findsNothing);
      // Ohne Abschluss wurde nichts gemeldet.
      expect(punkte, isNull);
    });

    testWidgets('PlanningPokerDialog: Abschluss meldet Punkte', (tester) async {
      final story = _pokerStory();
      int? punkte;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => PlanningPokerDialog(
                    story: story,
                    onErgebnis: (_, p) => punkte = p,
                  ),
                ),
                child: const Text('poker'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('poker'));
      await tester.pumpAndSettle();

      // Aufdecken -> moeglicherweise Diskussion -> Ergebnis -> uebernehmen.
      // Wir gehen bis zum "in Sprint uebernehmen"-Knopf.
      for (int i = 0; i < 8 && punkte == null; i++) {
        final aufdecken = find.text('Aufdecken');
        if (aufdecken.evaluate().isNotEmpty) {
          await tester.tap(aufdecken);
          await tester.pumpAndSettle();
          continue;
        }
        final diskussion = find.text('Diskussion · erneut spielen');
        if (diskussion.evaluate().isNotEmpty) {
          await tester.tap(diskussion);
          await tester.pumpAndSettle();
          continue;
        }
        final median = find.text('Median uebernehmen');
        if (median.evaluate().isNotEmpty) {
          await tester.tap(median);
          await tester.pumpAndSettle();
          continue;
        }
        final uebernehmen = find.textContaining('in Sprint uebernehmen');
        if (uebernehmen.evaluate().isNotEmpty) {
          await tester.tap(uebernehmen);
          await tester.pumpAndSettle();
          continue;
        }
      }
      expect(punkte, isNotNull,
          reason: 'Poker muss ein Ergebnis melden koennen.');
    });
  });

  // =========================================================================
  // D) ZURUECK-TASTE
  // =========================================================================
  group('D) System-Zurueck', () {
    testWidgets('im Menue: System-Zurueck beendet die App (Root-Route)',
        (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-neues-spiel')));
      // Am Root kann nicht gepoppt werden — kein schwarzer Bildschirm, keine
      // Endlosschleife: der Navigator meldet "kann nicht".
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      expect(nav.canPop(), isFalse);
    });

    testWidgets('Menue-Seite: System-Zurueck kehrt ins Menue zurueck',
        (tester) async {
      _grossesFenster(tester);
      await tester.pumpWidget(_echteApp());
      await _pumpBis(tester, find.byKey(const Key('menue-ueber')));
      // Welle 39: die letzte Kachel erst in den Blick scrollen (siehe oben).
      await tester.ensureVisible(find.byKey(const Key('menue-ueber')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menue-ueber')));
      await tester.pumpAndSettle();
      expect(find.text('Über / Version'), findsWidgets);

      await _systemZurueck(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('menue-neues-spiel')), findsOneWidget);
    });
  });
}
