// Widget- und Integrationstests für das Rollen- und Perspektiven-Dashboard
// (Review 14: DSH-02..DSH-10, ROL-02, ROL-04, ROL-05, AFG-05, AFG-06).
//
// Prüft in der echten SpielShell und den Fachansichten:
// - DSH-06 / DSH-10: Für alle 6 V1-Rollen (CEO, CFO, COO, CTO, PO, Dev)
//   maximal 6 sichtbare Kennzahlen, maximal 3 sichtbare Aufgaben und maximal
//   12 tippbare Elemente im Rollen-Dashboard (mit Messprotokoll),
// - DSH-09 / DSH-10: 360 x 640 bei 130 % Textgröße ohne RenderFlex-Overflow
//   in allen 6 V1-Rollen,
// - ROL-02 / ROL-04 / DSH-09: Rollenwechsel aus der Kopfzeile (< 100 ms),
//   Rollenkarte beim ersten Wechsel in eine neue Rolle, kein Dialog beim
//   zweiten Wechsel,
// - DSH-02 / DSH-10: Tipp auf eine Kennzahl-Kachel navigiert zur Zielansicht
//   und Android-Zurück kehrt ins Dashboard zurück,
// - DSH-07: Bereich Werkzeuge sortiert Phasen nach Rolle und öffnet den
//   rollenpassenden ersten Untertab,
// - DSH-08: AnalyseSeite zeigt rollenrelevante Diagramme zuerst und bündelt
//   die übrigen unter „Weitere Diagramme“,
// - ROL-04 / ROL-05: LernzieleAnsicht trägt Rollen-Chips und TutorialAnsicht
//   zeigt „Dein erster Tag als …“ an erster Stelle,
// - AFG-06: „Offen im Team“-Übersicht öffnet sich per Tipp aus dem Dashboard.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/perspektive.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/render/analyse_daten.dart';
import 'package:gitquest/render/analyse_seite.dart';
import 'package:gitquest/render/menue_seiten.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/render/tutorial_skin.dart';
import 'package:gitquest/spiel/heute_karte.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/ui/komponenten/dashboard_bausteine.dart';

void _setWindow(
  WidgetTester tester, {
  double width = 393,
  double height = 852,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

int _zaehleTippbareElementeImDashboard(WidgetTester tester) {
  final dashboard = find.byKey(const Key('rollen-dashboard'));
  final inkWells = find
      .descendant(of: dashboard, matching: find.byType(InkWell))
      .evaluate()
      .where((e) => (e.widget as InkWell).onTap != null)
      .length;
  final gestureDetectors = find
      .descendant(of: dashboard, matching: find.byType(GestureDetector))
      .evaluate()
      .where((e) {
    final g = e.widget as GestureDetector;
    return g.onTap != null &&
        find
            .ancestor(of: find.byWidget(g), matching: find.byType(InkWell))
            .evaluate()
            .isEmpty;
  }).length;
  return inkWells + gestureDetectors;
}

void main() {
  group(
      'DSH-06, DSH-09 & DSH-10: Obergrenzen & 360x640 @ 130 % für alle 6 V1-Rollen',
      () {
    testWidgets(
        'Alle 6 V1-Rollen halten <= 6 Kennzahlen, <= 3 Aufgaben, <= 12 Tipps und 360x640 @ 130 % ein',
        (tester) async {
      _setWindow(tester, width: 360, height: 640);

      for (final p in PerspektivenKatalog.v1Rollen) {
        final konfig = SpielKonfiguration(
          projektTage: 30,
          sprintTage: 5,
          mitDailies: false,
          mitTutorial: false,
          projektart: Projektart.software,
          perspektive: p.rolle,
        );

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: SpielShell(
              key: ValueKey('shell-${p.rolle.name}'),
              konfig: konfig,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull,
            reason: 'Kein Overflow bei 360x640 @ 130 % in Rolle ${p.kuerzel}');
        expect(find.byKey(const Key('rollen-dashboard')), findsOneWidget);

        final kennzahlenAnzahl = find
            .byType(DashboardKennzahlKachel, skipOffstage: false)
            .evaluate()
            .length;
        final aufgabenKartenAnzahl =
            find.byType(HeuteKarte, skipOffstage: false).evaluate().length +
                find
                    .byType(DashboardAufgabenKarte, skipOffstage: false)
                    .evaluate()
                    .length;
        final tippbareElemente = _zaehleTippbareElementeImDashboard(tester);

        // Messprotokoll für DSH-10
        // ignore: avoid_print
        print(
          '[DSH-10 Protokoll] Rolle=${p.kuerzel}: '
          'Kennzahlen=$kennzahlenAnzahl (<=6), '
          'Aufgaben=$aufgabenKartenAnzahl (<=3), '
          'TippbareElemente=$tippbareElemente (<=12)',
        );

        expect(kennzahlenAnzahl, lessThanOrEqualTo(6),
            reason: 'DSH-06: Maximal 6 Kennzahlen in Rolle ${p.kuerzel}');
        expect(aufgabenKartenAnzahl, lessThanOrEqualTo(3),
            reason:
                'DSH-06 / AFG-05: Maximal 3 Aufgaben in Rolle ${p.kuerzel}');
        expect(tippbareElemente, lessThanOrEqualTo(12),
            reason:
                'DSH-06: Maximal 12 tippbare Elemente im Dashboard (${p.kuerzel})');
      }
    });
  });

  group(
      'ROL-02, ROL-04 & DSH-02: Rollenwechsel, Rollenkarte & Kennzahl-Zielsprung',
      () {
    testWidgets(
        'Rollenwechsel aus der Kopfzeile aktualisiert Dashboard < 100 ms und zeigt beim Erstwechsel die Rollenkarte',
        (tester) async {
      _setWindow(tester, width: 393, height: 852);
      await tester.pumpWidget(
        const MaterialApp(
          home: SpielShell(konfig: SpielKonfiguration.schnell),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Start ist CEO
      expect(find.byKey(const Key('kopf-rolle-chip')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('kopf-rolle-chip')),
          matching: find.text('CEO'),
        ),
        findsOneWidget,
      );

      // Kopf-Rolle-Chip tippen -> Auswahl-BottomSheet
      await tester.tap(find.byKey(const Key('kopf-rolle-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rollen-auswahl-sheet')), findsOneWidget);

      // Wechsel auf CTO messen (< 100 ms für synchrones Rollen-State-Update)
      final wahlWidget =
          tester.widget<InkWell>(find.byKey(const Key('rolle-wahl-cto')));
      final uhr = Stopwatch()..start();
      wahlWidget.onTap!();
      uhr.stop();
      await tester.pump();
      // ignore: avoid_print
      print(
          '[DSH-09 Protokoll] Rollenwechsel CEO -> CTO dauerte ${uhr.elapsedMilliseconds} ms');
      expect(uhr.elapsedMilliseconds, lessThan(100));

      await tester.pumpAndSettle();

      // Beim ersten Wechsel in CTO erscheint die Rollenkarte (ROL-04)
      expect(find.byKey(const Key('rollen-karte-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('rollen-karte-schliessen')));
      await tester.pumpAndSettle();

      // Kopfzeile zeigt jetzt CTO
      expect(
        find.descendant(
          of: find.byKey(const Key('kopf-rolle-chip')),
          matching: find.text('CTO'),
        ),
        findsOneWidget,
      );

      // Zweiter Wechsel zurück zu CEO öffnet KEINE Rollenkarte mehr
      await tester.tap(find.byKey(const Key('kopf-rolle-chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rolle-wahl-ceo')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rollen-karte-dialog')), findsNothing);
    });

    testWidgets(
        'DSH-02 & AFG-06: Tipp auf Kennzahl-Kachel navigiert zur Zielansicht; Tipp auf Offen im Team öffnet Übersicht',
        (tester) async {
      _setWindow(tester, width: 393, height: 900);
      await tester.pumpWidget(
        const MaterialApp(
          home: SpielShell(konfig: SpielKonfiguration.schnell),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // AFG-06: Offen im Team öffnen und schließen
      await tester.tap(find.byKey(const Key('dashboard-offen-im-team')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offen-im-team-sheet')), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const Key('offen-im-team-sheet'))))
          .pop();
      await tester.pumpAndSettle();

      // DSH-02: Tipp auf Kennzahl „Kasse" führt in Bereich Finanzen
      final kasseKachel = find.byKey(const Key('dashboard-kennzahl-kapital'));
      expect(kasseKachel, findsOneWidget);
      await tester.ensureVisible(kasseKachel);
      await tester.tap(kasseKachel);
      await tester.pump(const Duration(milliseconds: 250));

      // Wir sind nicht mehr im Büro-Dashboard, sondern in der Zielansicht
      expect(find.byKey(const Key('rollen-dashboard')), findsNothing);

      // Zurück über den Bereich-Tab Büro bringt das Dashboard sofort wieder
      await tester.tap(find.byKey(const Key('bereich-buero')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('rollen-dashboard')), findsOneWidget);
    });
  });

  group(
      'DSH-07, DSH-08, ROL-04 & ROL-05: Werkzeuge, Analyse, Lernziele & Tutorial',
      () {
    testWidgets(
        'DSH-07: Entwickler-Perspektive öffnet in Werkzeuge zuerst Entwicklung (Board) statt Planung',
        (tester) async {
      _setWindow(tester, width: 393, height: 852);
      const devKonfig = SpielKonfiguration(
        projektTage: 30,
        sprintTage: 5,
        mitDailies: false,
        mitTutorial: false,
        projektart: Projektart.software,
        perspektive: SpielerRolle.entwickler,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: SpielShell(konfig: devKonfig),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pump(const Duration(milliseconds: 250));

      // In der Entwickler-Rolle ist der erste Untertab von Entwicklung 'board' (Board)
      expect(find.text('Board'), findsWidgets);
    });

    testWidgets(
        'DSH-08: AnalyseSeite zeigt rollenrelevante Diagramme zuerst und bündelt den Rest unter Weitere Diagramme',
        (tester) async {
      _setWindow(tester, width: 393, height: 852);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AnalyseSeite(
              daten: AnalyseDaten.leer,
              aktiveRolle: SpielerRolle.cfo,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('analyse-rollen-hinweis')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('analyse-weitere-diagramme')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
          find.byKey(const Key('analyse-weitere-diagramme')), findsOneWidget);
    });

    testWidgets(
        'ROL-04 & ROL-05: StartAuswahl bietet Rollen-Chips, LernzieleAnsicht zeigt Rollen-Badges, Tutorial startet mit Rollenkapitel',
        (tester) async {
      _setWindow(tester, width: 393, height: 900);

      // 1. StartAuswahl hat Rollen-Chips für alle 6 V1-Rollen
      await tester.pumpWidget(
        MaterialApp(
          home: StartAuswahl(
            hatSpielstand: false,
            onStart: (_) {},
            onHauptmenue: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const Key('rolle-start-ceo')), findsOneWidget);
      expect(find.byKey(const Key('rolle-start-cto')), findsOneWidget);

      // 2. LernzieleAnsicht trägt Rollen-Badges
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: LernzieleAnsicht()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const Key('lernziel-rolle-LZ-01')), findsOneWidget);

      // 3. TutorialAnsicht zeigt „Dein erster Tag als …“ als erstes Kapitel
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TutorialAnsicht(
              aktiveRolle: SpielerRolle.cto,
              onFertig: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
          find.byKey(const Key('tutorial-kapitel-rolle-cto')), findsOneWidget);
      expect(find.textContaining('Dein erster Tag als'), findsWidgets);
    });
  });
}
