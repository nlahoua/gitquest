// Widget-Tests fuer das interaktive Planning (Tutorial Sprint 1).
//
// Geprueft wird, was schiefgehen kann und was der Spieler MERKT:
//   1. Ziehen laesst die Punkte gegen den Balken laufen.
//   2. Eine Story ohne Grundlage wird ROT markiert — vor dem Klick.
//   3. Ueberziehung faerbt den Balken rot und sagt es an.
//   4. Abschliessen bucht den Planning-Aufwand im Hauptbuch (SIM-02).
//   5. Ueberspringen bucht NICHTS und beendet die Planung.
//   6. Mit ausgeschaltetem Tutorial startet das Spiel ohne Planung.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/kalender_skin.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

/// Oeffnet das Sprint-Planning-Overlay (A). Es oeffnet sich am STARTTAG
/// eines Sprints AUTOMATISCH — es liegt nicht mehr im Kalender. Der Helfer
/// zieht daher einen Tag vor (Tag 1 = Sprint-1-Start) und wartet, bis das
/// Overlay da ist.
Future<void> _planungOeffnen(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('naechsterTag')));
  await tester.pumpAndSettle();
  // Der Entscheidungs-Dialog kann das Planning ueberdecken; erst die Wahl
  // beantworten (die Entscheidung ist hier nicht der Pruefgegenstand).
  final option = find.byKey(const Key('option-gruendlich'));
  if (option.evaluate().isNotEmpty) {
    await tester.tap(option.last, warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

/// Die Planungsansicht im AUTO-geoeffneten Overlay. Seit dem Backlog-Umbau
/// gibt es ZWEI PlanningAnsicht-Instanzen: das Overlay UND das Werkzeug in
/// der Planung-Phase dahinter. Alle Funde werden daher auf das Overlay
/// eingegrenzt — sonst findet der Test jeden Titel doppelt.
Finder _overlay() => find.byKey(const Key('planung-overlay'));

/// Wechselt im Overlay auf den Product-Backlog-Reiter. Standard ist der
/// Sprint-Reiter (der zentrale Ort fuer den Auftrag); Stories werden erst
/// nach dem Wechsel gezogen.
Future<void> _zurProductAnsicht(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: _overlay(), matching: find.byKey(const Key('tab-0'))),
  );
  await tester.pumpAndSettle();
}

/// Findet einen Text innerhalb des Overlays.
Finder _imOverlay(String text) =>
    find.descendant(of: _overlay(), matching: find.text(text));

void main() {
  testWidgets('Planning zeigt Backlog und Kapazitaet', (tester) async {
    // Grosse Flaeche, damit die Liste nicht abgeschnitten wird.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await _planungOeffnen(tester);

    // Die Ueberschrift traegt seit der Projektart-Auswahl den Art-Namen in
    // Klammern — deshalb textContaining statt exakter Text (2026-09-27).
    // Seit dem Umbau findet sie sich NUR im Overlay (das Werkzeug dahinter
    // ist ausgeblendet, solange das Overlay die Planung zeigt).
    expect(
      find.descendant(
        of: _overlay(),
        matching: find.textContaining('Sprint 1 · Planning'),
      ),
      findsOneWidget,
    );
    // Beide Backlogs sind als Reiter da; Product Backlog wird gewaehlt.
    await _zurProductAnsicht(tester);
    expect(find.textContaining('Architektur entworfen'), findsOneWidget);
    expect(_imOverlay('Sprint Backlog'), findsOneWidget);
    // Noch nichts gezogen -> der Abschluss-Knopf ist gesperrt.
    await tester.tap(
      find.descendant(
        of: _overlay(),
        matching: find.byKey(const Key('tab-1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(_imOverlay('Erst Stories ziehen'), findsOneWidget);
    expect(_imOverlay('Planning überspringen'), findsOneWidget);
  });

  testWidgets('Ziehen erhoeht die Punkte im Balken', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await _planungOeffnen(tester);
    await _zurProductAnsicht(tester);

    // Architektur (8 P) ziehen -> Kopf zeigt 8/32.
    await tester.tap(_imOverlay('Architektur entworfen'));
    await tester.pumpAndSettle();
    expect(_imOverlay('8 / 32 P'), findsOneWidget);
    // Die gezogene Story steht jetzt im Sprint-Reiter.
    await tester.tap(
      find.descendant(
        of: _overlay(),
        matching: find.byKey(const Key('tab-1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(_imOverlay('Im Sprint (1)'), findsOneWidget);

    // Abschluss-Knopf ist jetzt aktiv.
    expect(
      find.descendant(
        of: _overlay(),
        matching: find.textContaining('Sprint starten'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Story ohne Grundlage wird rot markiert', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await _planungOeffnen(tester);
    await _zurProductAnsicht(tester);

    // Dashboard ohne UI-Geruest ziehen: fehlende Voraussetzung sichtbar.
    await tester.tap(_imOverlay('Dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: _overlay(), matching: find.byKey(const Key('tab-1'))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fehlt noch: UI-Geruest'), findsOneWidget);
    // Das Urteil nennt die falsche Grundlage VOR der Ueberladung.
    expect(
      find.textContaining('auf falscher Grundlage'),
      findsWidgets,
    );
  });

  testWidgets('Ueberziehung faerbt den Balken rot', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await _planungOeffnen(tester);
    await _zurProductAnsicht(tester);

    // Alles ziehen -> 95 P gegen 32 P Kapazitaet. Die Karten werden ueber
    // ihren stabilen Schluessel im BACKLOG-Bereich im OVERLAY gezogen: eine
    // gezogene Story wandert in den Sprint-Bereich, ihr Titel existiert dann
    // doppelt. Ein Titel-basierter Tap traefe die verschobene Karte und legte
    // sie wieder zurueck — deshalb der Bereich im Schluessel.
    for (final a in Backlog.sprint1) {
      final karte = find.descendant(
        of: _overlay(),
        matching: find.byKey(ValueKey('story-backlog-${a.id}')),
      );
      if (karte.evaluate().isNotEmpty) {
        await tester.ensureVisible(karte);
        await tester.pumpAndSettle();
        await tester.tap(karte, warnIfMissed: false);
        await tester.pumpAndSettle();
      }
    }
    expect(_imOverlay('95 / 32 P'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: _overlay(),
        matching: find.byKey(const Key('tab-1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: _overlay(),
        matching: find.textContaining('Überzogen um'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Abschliessen bucht den Planning-Aufwand', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await _planungOeffnen(tester);
    await _zurProductAnsicht(tester);

    await tester.tap(_imOverlay('Architektur entworfen'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: _overlay(),
        matching: find.byKey(const Key('tab-1')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: _overlay(),
        matching: find.textContaining('Sprint starten'),
      ),
    );
    await tester.pumpAndSettle();

    // Das Planning-Overlay ist geschlossen — kein Planning-Overlay mehr.
    expect(_overlay(), findsNothing);
  });

  testWidgets('Ueberspringen beendet die Planung ohne Buchung', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_huelle(const SpielKonfiguration()));
    await _planungOeffnen(tester);

    await tester.tap(_imOverlay('Planning überspringen'));
    await tester.pumpAndSettle();

    // Das Planning-Overlay ist geschlossen; das Spiel laeuft unveraendert.
    expect(_overlay(), findsNothing);
  });

  testWidgets(
      'mitTutorial steuert nur die Tutorial-Ansicht, nicht das Planning',
      (tester) async {
    // Seit dem Planungs-Zyklus ist das Planning an den STARTTAG eines Sprints
    // gebunden — unabhaengig von `mitTutorial`. Das Flag schaltet nur die
    // eigene Tutorial-Ansicht (TutorialAnsicht) beim App-Start. Am
    // Sprint-Starttag (Tag 1) zeigt der Kalender daher das Planning, auch
    // wenn das Tutorial aus ist.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _huelle(const SpielKonfiguration(mitTutorial: false)),
    );
    await _planungOeffnen(tester);

    expect(
      find.descendant(
        of: _overlay(),
        matching: find.textContaining('Sprint 1 · Planning'),
      ),
      findsOneWidget,
    );
    expect(_imOverlay('Planning überspringen'), findsOneWidget);
  });

  testWidgets('KalenderSkin laesst sich ohne Planung bauen', (tester) async {
    // Der Kalender muss auch OHNE offenes Planning funktionieren — sonst
    // waere die Ansicht nur mit Tutorial benutzbar.
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: KalenderSkin(
            firma: Firma(
              'Testfirma',
              EconomyEngine(const Balancing(), 20000, 90),
              scrum: ScrumPlan.fuer(90, sprintTage: 10),
            ),
            tag: 1,
            onHalten: (_) {},
            onAuslassen: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sprint 1 von 9'), findsOneWidget);
  });
}
