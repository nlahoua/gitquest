// VER-01 bis VER-14 (Review 12): Querschnitts- und Verknüpfungs-CI-Gate.
// Prüft Konsistenz, Zurück-Pfade, Wirkung, Stabilität und Barrierefreiheit.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/berater.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/heute.dart';
import 'package:gitquest/core/kaffeepause.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/spannungsbogen.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/core/werkzeug_untertabs.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/buero_ansicht.dart';
import 'package:gitquest/render/hauptmenue.dart';
import 'package:gitquest/render/kaffeepause_dialog.dart';
import 'package:gitquest/render/menue_seiten.dart';
import 'package:gitquest/render/start_auswahl.dart';
import 'package:gitquest/render/team_skin.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/render/tool_skin_2.dart';
import 'package:gitquest/spiel/abschluss_ansichten.dart';
import 'package:gitquest/spiel/navigation.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/spiel/spiel_shell_kopf.dart';
import 'package:gitquest/spiel/spiel_shell_navigation.dart';
import 'package:gitquest/spiel/spiel_shell_report.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

void _setWindow(WidgetTester tester,
    {double width = 393, double height = 852}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

Firma _testFirma({int tag = 0}) {
  return Firma(
    'TestCorp',
    EconomyEngine(const Balancing(), 50000, 90),
    projektart: Projektart.software,
    startKapital: 50000,
    dayOf90: tag,
  );
}

void main() {
  group('VK-01: Heute-Karte und Badges fuehren zur richtigen Phase', () {
    test('Jede OffeneArt traegt ihre erwartete Phase und ihren Untertab', () {
      // Mapping Pruefung gemaess VK-01:
      // Raetsel -> Entwicklung / codeReview
      const raetsel = OffeneSache(
        OffeneArt.raetsel,
        'Code-Review',
        'Lösen',
        HeuteBereich.werkzeuge,
        phase: ProzessPhase.entwicklung,
        untertab: 'codeReview',
      );
      expect(raetsel.phase, ProzessPhase.entwicklung);
      expect(raetsel.untertab, 'codeReview');

      // Release -> Integration / branches
      const release = OffeneSache(
        OffeneArt.release,
        'Release',
        'Freigeben',
        HeuteBereich.werkzeuge,
        phase: ProzessPhase.integration,
        untertab: 'branches',
      );
      expect(release.phase, ProzessPhase.integration);
      expect(release.untertab, 'branches');

      // Pipeline -> Integration / pipeline
      const pipe = OffeneSache(
        OffeneArt.pipeline,
        'Pipeline rot',
        'Beheben',
        HeuteBereich.werkzeuge,
        phase: ProzessPhase.integration,
        untertab: 'pipeline',
      );
      expect(pipe.phase, ProzessPhase.integration);
      expect(pipe.untertab, 'pipeline');
    });
  });

  group('VK-02: Der Untertab gehoert zu seinem Bereich', () {
    test('SpielNavigation: Bereichswechsel ohne Untertab setzt diesen zurueck',
        () {
      var nav = const SpielNavigation(
        bereich: Bereich.werkzeuge,
        werkzeug: ProzessPhase.entwicklung,
        untertab: 'codeReview',
      );
      expect(nav.untertab, 'codeReview');

      // Wechsel zu Team ohne Untertab
      nav = nav.imBereich(Bereich.team);
      expect(nav.untertab, isNull, reason: 'Untertab darf nicht mitwandern');

      // Wechsel zu Werkzeuge mit Untertab
      nav = nav.imBereich(Bereich.werkzeuge,
          werkzeug: ProzessPhase.planung, untertab: 'sprint');
      expect(nav.untertab, 'sprint');

      // Wechsel zu Firma ohne Untertab
      nav = nav.imBereich(Bereich.firma);
      expect(nav.untertab, isNull);
    });

    test('Alle 20 Untertabs existieren in den Werkzeugen', () {
      final werkzeugePhasen = [
        ProzessPhase.planung,
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.kommunikation,
      ];
      final alleTabs =
          werkzeugePhasen.expand((p) => werkzeugUntertabs[p]!).toList();
      expect(alleTabs.length, 20);
      final keys = alleTabs.map((t) => t.schluessel).toSet();
      expect(keys.length, 20,
          reason: 'Alle 20 Untertab-Keys muessen eindeutig sein');
    });

    testWidgets(
        'QS-11 / VK-16: Planung-Reiter in der echten SpielShell an Tag 0 zeigen paarweise unterschiedliche Inhalte',
        (tester) async {
      _setWindow(tester, height: 1000);
      await tester.pumpWidget(
        const MaterialApp(
          home: SpielShell(konfig: SpielKonfiguration.schnell),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Zu Bereich Werkzeuge wechseln (Standard-Phase ist Planung)
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pump(const Duration(milliseconds: 300));

      String sichtbarerText() {
        final texts = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data ?? '')
            .where((s) => s.isNotEmpty)
            .join(' | ');
        return texts;
      }

      // Reiter Sprint
      await tester.tap(find.text('Sprint').first);
      await tester.pump(const Duration(milliseconds: 200));
      final sprintInhalt = sichtbarerText();

      // Reiter Schätzung
      await tester.tap(find.text('Schätzung').first);
      await tester.pump(const Duration(milliseconds: 200));
      final schaetzungInhalt = sichtbarerText();

      // Reiter Roadmap
      await tester.tap(find.text('Roadmap').first);
      await tester.pump(const Duration(milliseconds: 200));
      final roadmapInhalt = sichtbarerText();

      expect(sprintInhalt, isNot(equals(schaetzungInhalt)),
          reason:
              'Sprint und Schätzung müssen sich in der Shell unterscheiden');
      expect(schaetzungInhalt, isNot(equals(roadmapInhalt)),
          reason:
              'Schätzung und Roadmap müssen sich in der Shell unterscheiden');
      expect(sprintInhalt, isNot(equals(roadmapInhalt)),
          reason: 'Sprint und Roadmap müssen sich in der Shell unterscheiden');
    });
  });

  group('VK-03 & VK-04: Zurueck-Regel und Weiterfuehrung am Spielende', () {
    testWidgets(
        'StartAuswahl: Zurueck-Knopf und PopScope fuehren zum Hauptmenue',
        (tester) async {
      _setWindow(tester);
      bool menueGerufen = false;

      await tester.pumpWidget(MaterialApp(
        home: StartAuswahl(
          hatSpielstand: false,
          onStart: (_) {},
          onHauptmenue: () => menueGerufen = true,
        ),
      ));

      final zurueckKnopf = find.byKey(const Key('startauswahl-zurueck'));
      expect(zurueckKnopf, findsOneWidget);
      await tester.tap(zurueckKnopf);
      expect(menueGerufen, isTrue);
    });

    testWidgets('AbschlussAnsicht: bietet Naechstes Projekt und Hauptmenue',
        (tester) async {
      _setWindow(tester);
      final f = _testFirma();
      final report = AbschlussReport.aus(f);
      bool naechstesProjektGerufen = false;
      bool hauptmenueGerufen = false;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AbschlussAnsicht(
            report: report,
            berater: const LokalerBerater(),
            insolvent: false,
            reportBildKey: GlobalKey(),
            onZurueck: () {},
            onReportAlsBild: () {},
            onReportAlsText: () {},
            onNeuesProjekt: () => naechstesProjektGerufen = true,
            onHauptmenue: () => hauptmenueGerufen = true,
          ),
        ),
      ));

      final naechstes = find.byKey(const Key('abschluss-neues-projekt'));
      expect(naechstes, findsOneWidget);
      await tester.tap(naechstes);
      expect(naechstesProjektGerufen, isTrue);

      final menue = find.byKey(const Key('abschluss-hauptmenue'));
      expect(menue, findsOneWidget);
      await tester.tap(menue);
      expect(hauptmenueGerufen, isTrue);
    });
  });

  group('VK-05 & VK-06: Knoepfe, Wirkung und Beschraenkung', () {
    testWidgets(
        'QS-11 / UX-15: Glocke über echte SpielShell mit offener Sache öffnet Meldungsliste ohne Ausnahme und navigiert zum Ziel',
        (tester) async {
      _setWindow(tester, height: 1000);
      await tester.pumpWidget(
        const MaterialApp(
          home: SpielShell(konfig: SpielKonfiguration.schnell),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final glocke = find.byKey(const Key('kopf-glocke'));
      expect(glocke, findsOneWidget);
      await tester.tap(glocke);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull,
          reason: 'Meldungsliste darf keine Assertion oder Ausnahme werfen');
      expect(find.byKey(const Key('meldungen-dialog')), findsOneWidget);
      expect(find.text('Offene Meldungen'), findsOneWidget);
      expect(find.text('Keine neuen Meldungen'), findsNothing,
          reason: 'An Tag 0 muss mindestens eine offene Meldung sichtbar sein');

      // Ersten Meldungs-Eintrag antippen -> navigiert zum Ziel der Sache
      final ersterEintrag = find.byKey(const Key('meldung-eintrag-0'));
      expect(ersterEintrag, findsOneWidget);
      await tester.tap(ersterEintrag);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('meldungen-dialog')), findsNothing,
          reason: 'Meldungsliste muss sich nach Auswahl schließen');
      final leiste = tester.widget<SpielShellBereichsLeiste>(
          find.byType(SpielShellBereichsLeiste));
      expect(leiste.aktiv, Bereich.werkzeuge,
          reason: 'Tipp auf die Sprint-Meldung muss zu Werkzeuge navigieren');
    });

    testWidgets(
        'Buero-Pflanze giessen: +5 Wohlbefinden und max einmal taeglich',
        (tester) async {
      _setWindow(tester);
      final f = _testFirma(tag: 1);
      final startRep = f.engine.s.reputation;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BueroAnsicht(firma: f, tag: 1),
        ),
      ));

      final pflanze = find.byKey(const Key('buero-easter-egg-pflanze'));
      expect(pflanze, findsOneWidget);
      await tester.tap(pflanze);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Büropflanze gegossen'), findsOneWidget);
      expect(f.engine.s.reputation, startRep + 5);
      expect(f.letzterUeberraschungTag, 1);

      // Dialog schliessen
      final danke = find.byKey(const Key('ueberraschung-danke-knopf'));
      expect(danke, findsOneWidget);
      await tester.tap(danke);
      await tester.pump(const Duration(milliseconds: 300));

      // Zweites Mal am selben Tag: keine weitere Erhoehung
      await tester.tap(pflanze);
      await tester.pump(const Duration(milliseconds: 300));
      expect(f.engine.s.reputation, startRep + 5);
    });

    testWidgets(
        'QS-11 / VK-06: Kaffeepause über BueroAnsicht mit echter Firma erhöht Ruf genau um den angezeigten Wert, Kasse/Merges unverändert, zweiter Versuch gesperrt',
        (tester) async {
      _setWindow(tester, height: 1000);
      final f = _testFirma(tag: 1);
      final startKasse = f.kapital;
      final startMerges = f.gemergtePrs.length;
      final startRuf = f.reputation;
      final erwarteterMoment = KaffeepauseKatalog.waehleFuerTag(
        tag: 1,
        seed: f.name,
      );

      await tester.pumpWidget(MaterialApp(
        home: BueroAnsicht(
          firma: f,
          animiert: false,
          tag: 1,
        ),
      ));
      await tester.pump();

      final aktionKnopf = find.byKey(const Key('kaffeepause-aktion-knopf'));
      expect(aktionKnopf, findsOneWidget);
      await tester.ensureVisible(aktionKnopf);
      await tester.pump();
      await tester.tap(aktionKnopf);
      await tester.pumpAndSettle();

      // Eine Option im geöffneten KaffeepauseSheet wählen
      final option = find.byKey(const Key('kaffeepause-option-0'));
      expect(option, findsOneWidget);
      await tester.tap(option);
      await tester.pumpAndSettle();

      // Angezeigte Wirkung prüfen: Kaffeepause zeigt exakt den Punktwert als Ruf an
      expect(
        find.text('Ruf +${erwarteterMoment.moralBonus}!'),
        findsOneWidget,
        reason:
            'Kaffeepause muss die gebuchte Größe (Ruf) und den exakten Punktwert anzeigen',
      );

      // Schließen-Knopf im Sheet tippen
      final pauseKnopf = find.byKey(const Key('kaffeepause-schliessen-knopf'));
      expect(pauseKnopf, findsOneWidget);
      await tester.ensureVisible(pauseKnopf);
      await tester.pumpAndSettle();
      await tester.tap(pauseKnopf);
      await tester.pumpAndSettle();

      expect(f.letzterKaffeepauseTag, 1);
      expect(
        f.reputation,
        startRuf + erwarteterMoment.moralBonus,
        reason:
            'Kaffeepause über BueroAnsicht muss den Ruf exakt um den angezeigten Wert erhöhen',
      );
      expect(f.kapital, startKasse,
          reason: 'Kaffeepause darf kein Geld bringen');
      expect(f.gemergtePrs.length, startMerges,
          reason: 'Kaffeepause darf keinen Merge buchen');

      // Zweiter Versuch am selben Tag ist gesperrt
      expect(find.text('Heute Pause gemacht'), findsOneWidget);
      final gesperrterKnopf = find.byKey(const Key('kaffeepause-aktion-knopf'));
      await tester.ensureVisible(gesperrterKnopf);
      await tester.pump();
      await tester.tap(gesperrterKnopf);
      await tester.pump();
      expect(find.byKey(const Key('kaffeepause-sheet')), findsNothing,
          reason:
              'Zweiter Kaffeepausen-Versuch am selben Tag muss gesperrt sein');
      expect(f.reputation, startRuf + erwarteterMoment.moralBonus);
    });

    test('Sprint-Chip zeigt aktuellen Sprint', () {
      final a1 = anmutungFuer(ToolStil.klassisch, ProzessPhase.planung,
          sprintNummer: 1);
      expect(a1.headerExtra, 'Sprint 1');

      final a4 = anmutungFuer(ToolStil.klassisch, ProzessPhase.planung,
          sprintNummer: 4);
      expect(a4.headerExtra, 'Sprint 4');
    });
  });

  group('VK-09: Team-Aenderungen ohne Absturz und mit Rueckfrage', () {
    testWidgets(
        'Zwei Junior-Entwickler aufstocken verursacht keine doppelten Keys',
        (tester) async {
      _setWindow(tester);
      final junior = RollenKatalog.nachId('junior');
      final rollen = [junior, junior];

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TeamAenderungsKarte(
              art: Projektart.software,
              sprint: 0,
              sprintTage: 14,
              tag: 1,
              rollen: rollen,
              aenderungen: const TeamAenderungen(),
              onAufstocken: (_) {},
              onEntlassen: (_) {},
            ),
          ),
        ),
      ));

      // Beide Zeilen muessen gerendert sein mit eindeutigen Keys
      expect(find.byKey(const Key('entlassen-junior')), findsOneWidget);
      expect(find.byKey(const Key('entlassen-junior-1')), findsOneWidget);
    });
  });

  group('VK-10: Robustheit und keine RenderFlex-Ueberlaeufe', () {
    testWidgets('Kopfzeile laeuft bei 360 dp und 25 Tagen Verzug nicht ueber',
        (tester) async {
      _setWindow(tester, width: 360, height: 700);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SpielShellKopfzeile(
            tag: 30,
            projektTage: 90,
            verzugTage: 25,
            kapital: 12500,
            reichweiteTage: 11,
            zielFortschritt: 0.45,
            zielSiegKurz: 'Fundament fertiggestellt',
            spannungsbogen: const Spannungsbogen(
              sprintStart: 0,
              sprintEnde: 14,
              tag: 30,
              zielPunkte: 20,
              geschafftePunkte: 5,
            ),
            warnStufe: 0,
            offeneDinge: 3,
            onKasse: () {},
            onGlocke: () {},
            onMenue: () {},
          ),
        ),
      ));

      expect(tester.takeException(), isNull);
      expect(find.text('11 T'), findsOneWidget,
          reason:
              'UX-16: Reichweite bei 360 dp muss kurz als "11 T" formuliert werden statt mit Auslassungszeichen');
    });

    testWidgets(
        'UX-16: Code-Review mit offener Review-Anfrage laeuft in 4 Kombinationen (393/360 dp x 100/130 %) nicht ueber',
        (tester) async {
      final f = _testFirma(tag: 1);
      f.engine.apply(
        const SimEvent(1, EventType.featureMerged, 'Auth-Flow-Refactoring', 5),
      );

      for (final width in [393.0, 360.0]) {
        for (final scale in [1.0, 1.3]) {
          _setWindow(tester, width: width, height: 852);
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                ),
                child: child!,
              ),
              home: Scaffold(
                body: EntwicklungSkin(
                  firma: f,
                  untertab: 'codeReview',
                  tag: 1,
                  seed: 'ux16-seed',
                  onInvestieren: (_) {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason:
                'Kein RenderFlex-Ueberlauf bei ${width}dp und ${(scale * 100).round()}% Schrift',
          );
          expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);
          expect(find.byKey(const Key('weiterbildung-entscheidung-karte')),
              findsOneWidget);
        }
      }
    });

    testWidgets('Kaffeepause-Sheet laeuft nicht vertikal ueber',
        (tester) async {
      _setWindow(tester, width: 360, height: 600);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: KaffeepauseSheet(
            moment: KaffeepauseKatalog.alle.first,
            onFertig: () {},
          ),
        ),
      ));

      expect(tester.takeException(), isNull);
    });
  });

  group('VK-08: „Weiter“ wechselt nicht ungefragt den Bereich', () {
    testWidgets(
        '„Weiter“ aus Finanzen an einem Sprint-Starttag zeigt Planning-Karte ohne Bereichswechsel',
        (tester) async {
      _setWindow(tester);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const SpielShell(konfig: SpielKonfiguration.schnell),
      ));
      await tester.pumpAndSettle();

      // Wechsel in Finanzen
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();

      // Weiter tippen -> Tag 1 (Sprint 1 Start)
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      // Planning-Overlay ist sichtbar
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget);

      // Bereich in der Leiste ist weiterhin Finanzen
      final leiste1 = tester.widget<SpielShellBereichsLeiste>(
          find.byType(SpielShellBereichsLeiste));
      expect(leiste1.aktiv, Bereich.finanzen);

      // Planning ueberspringen
      await tester.tap(find.byKey(const Key('planung-ueberspringen')));
      await tester.pumpAndSettle();

      // Bereich in der Leiste ist immer noch Finanzen
      final leiste2 = tester.widget<SpielShellBereichsLeiste>(
          find.byType(SpielShellBereichsLeiste));
      expect(leiste2.aktiv, Bereich.finanzen);
    });
  });

  group(
      'VK-14 / VK-19: Trainermodus nur ueber die Einstellungen mit Rueckfrage',
      () {
    testWidgets(
        'VK-19: Kein akademie-trainermodus-schalter in der Akademie-Kopfzeile; Schalter in den Einstellungen oeffnet Bestaetigungsdialog',
        (tester) async {
      _setWindow(tester, width: 800, height: 1200);

      await tester.pumpWidget(const MaterialApp(
        home: AkademieAnsicht(),
      ));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('akademie-trainermodus-schalter')),
        findsNothing,
      );

      await tester.pumpWidget(const MaterialApp(
        home: EinstellungenSeite(),
      ));
      await tester.pumpAndSettle();

      final schalter =
          find.byKey(const Key('einstellungen-trainermodus-schalter'));
      expect(schalter, findsOneWidget);
      await tester.tap(schalter);
      await tester.pumpAndSettle();

      // Es muss ein Bestaetigungsdialog erscheinen, bevor umgeschaltet wird
      expect(find.byKey(const Key('trainermodus-bestaetigen-dialog')),
          findsOneWidget);
      expect(find.text('Trainermodus aktivieren?'), findsOneWidget);
    });

    testWidgets(
        'UX-17: Einstufungstest per handlePopRoute schliessen fragt nach und bucht bei Abbrechen keinen Fehlversuch',
        (tester) async {
      _setWindow(tester, width: 800, height: 1200);
      LernpfadFortschritt fortschritt = const LernpfadFortschritt();

      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: fortschritt,
            onFortschrittGeaendert: (neu) => fortschritt = neu,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Einstufungstest starten
      final startKnopf = find.byKey(const Key('akademie-einstufung-knopf'));
      expect(startKnopf, findsOneWidget);
      await tester.tap(startKnopf);
      await tester.pumpAndSettle();

      // Frage 1 ist offen
      expect(find.textContaining('Einstufungstest (1/3)'), findsOneWidget);

      // Frage 1 ohne Antwort per Zurueck-Geste (handlePopRoute) schliessen
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Rueckfrage „Einstufung abbrechen?“ muss erscheinen
      expect(find.text('Einstufung abbrechen?'), findsOneWidget);

      // Bei „Weiter“ kommt dieselbe Frage 1 zurueck
      await tester.tap(find.byKey(const Key('einstufung-weiter-knopf')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Einstufungstest (1/3)'), findsOneWidget);

      // Erneut per handlePopRoute schliessen und diesmal „Abbrechen“ waehlen
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Einstufung abbrechen?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('einstufung-abbrechen-knopf')));
      await tester.pumpAndSettle();

      // Keine Frage 2 geoeffnet, kein Ergebnis-Dialog, keine Stufe gesetzt, keine Fehlversuche
      expect(find.textContaining('Einstufungstest (2/3)'), findsNothing);
      expect(find.byKey(const Key('einstufung-ergebnis')), findsNothing);
      expect(fortschritt.einstufungAbsolviert, isFalse);
      expect(fortschritt.fehlerStapel, isEmpty);
    });

    test(
        'QS-05: test-matrix.yml bietet workflow_dispatch mit update_goldens und Artefakt-Upload fuer Linux-Goldens',
        () {
      final wf = File('.github/workflows/test-matrix.yml').readAsStringSync();
      expect(wf, contains('workflow_dispatch:'));
      expect(wf, contains('update_goldens:'));
      expect(wf, contains('--update-goldens'));
      expect(wf, contains('name: golden-referenzen-linux'));
    });

    test(
        'QS-12: Statuszaehler in Review 9, 10, 11 und 12 entsprechen den geprueften Staenden',
        () {
      final r9 =
          File('docs/CommitCo-Review9-UIUX-Grafik.md').readAsStringSync();
      final r10 =
          File('docs/CommitCo-Review10-DeepReview.md').readAsStringSync();
      final r11 =
          File('docs/CommitCo-Review11-DeepReview.md').readAsStringSync();
      final r12 =
          File('docs/CommitCo-Review12-Verknuepfungen.md').readAsStringSync();

      expect(r9, contains('15 von 37 erledigt'));
      expect(r10, contains('14 von 30 erledigt'));
      expect(r11, contains('15 von 22 erledigt'));
      expect(r12, contains('6 von 14 erledigt'));
    });

    testWidgets(
        'UX-18: Tipp auf ein gesperrtes Abzeichen zeigt Bedingung und Fortschritt, keinen Text freigeschaltet',
        (tester) async {
      _setWindow(tester, width: 800, height: 1200);
      await tester.pumpWidget(
        const MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: LernpfadFortschritt(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chip = find.byKey(const Key('akademie-abzeichen-modul-1-meister'));
      expect(chip, findsOneWidget);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();

      // Bedingung und Fortschritt müssen sichtbar sein, kein Text „freigeschaltet“ im Dialog
      expect(find.byKey(const Key('abzeichen-info-dialog')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('abzeichen-info-dialog')),
          matching: find.textContaining('freigeschaltet', findRichText: true),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('abzeichen-info-dialog')),
          matching: find.textContaining('FREIGESCHALTET', findRichText: true),
        ),
        findsNothing,
      );
      expect(
        find.textContaining('Alle Aufgaben aus Modul 1'),
        findsOneWidget,
      );
      expect(
        find
                .textContaining('Noch 4 Aufgaben bis Variables-Meister')
                .evaluate()
                .isNotEmpty ||
            find
                .textContaining('Noch 4 Aufgaben bis Variablen-Meister')
                .evaluate()
                .isNotEmpty,
        isTrue,
        reason: 'Fortschritt für gesperrtes Modul-Abzeichen muss sichtbar sein',
      );
    });

    testWidgets(
        'UX-19: Spielende nennt Grund (Sieg, Insolvenz, Verzug > 50 %, Ziele verfehlt), hat genau einen Sterne-Block und stimmige Zahlen ohne EUR',
        (tester) async {
      _setWindow(tester, width: 800, height: 1200);

      // 1. Insolvenz an Tag 69 bei Prognose 136 Tage (90 geplant + 46 Verzug)
      const insolvenzReport = AbschlussReport(
        firmenname: 'Test GmbH',
        projektart: 'App',
        startKapital: 10000,
        endKapital: -7294,
        umsatz: 5000,
        aufwand: 22294,
        ergebnis: -17294,
        firmenwert: 0,
        geplanteTage: 90,
        tatsaechlicheTage: 136,
        gespielteTage: 69,
        huerden: 4,
        verloreneTage: 12,
        endQualitaet: 45,
        endReputation: 30,
        offeneBugs: 5,
        merges: 2,
        zeremonienGehalten: 1,
        zeremonienUebersprungen: 2,
        kosten: [],
        einnahmen: [],
        lehren: [],
        insolvent: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EndAnsicht(
              report: insolvenzReport,
              berater: LokalerBerater(),
              insolvent: true,
              feier: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ende-ausgang-grund')), findsOneWidget);
      expect(find.textContaining('Insolvenz an Tag 69'), findsOneWidget);
      expect(
        find.textContaining('Ende an Tag 69 · Prognose 136 Tage'),
        findsOneWidget,
      );
      expect(find.textContaining('136 gebraucht'), findsNothing);
      expect(
        find.textContaining('Ein Sternenhimmel über dem Ergebnis'),
        findsNothing,
      );
      expect(find.textContaining('EUR'), findsNothing);
      expect(find.textContaining('17.294 €'), findsWidgets);

      // Genau ein Sterne-Block (3 Stern-Icons insgesamt)
      final sterneInsolvenz = find.byWidgetPredicate(
        (w) =>
            w is Icon &&
            (w.icon == Icons.star_rounded ||
                w.icon == Icons.star_border_rounded),
      );
      expect(sterneInsolvenz, findsNWidgets(3));

      // 2. Verzug-Niederlage (Verzug > 50 %, z. B. 46 Tage bei 90 geplanten)
      const verzugReport = AbschlussReport(
        firmenname: 'Test GmbH',
        projektart: 'App',
        startKapital: 10000,
        endKapital: 12000,
        umsatz: 18000,
        aufwand: 16000,
        ergebnis: 2000,
        firmenwert: 25000,
        geplanteTage: 90,
        tatsaechlicheTage: 136,
        gespielteTage: 85,
        huerden: 5,
        verloreneTage: 15,
        endQualitaet: 65,
        endReputation: 50,
        offeneBugs: 1,
        merges: 6,
        zeremonienGehalten: 3,
        zeremonienUebersprungen: 1,
        kosten: [],
        einnahmen: [],
        lehren: [],
        insolvent: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EndAnsicht(
              report: verzugReport,
              berater: LokalerBerater(),
              feier: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Verzug über 50 %'), findsOneWidget);
      expect(
        find.textContaining('Ende an Tag 85 · Prognose 136 Tage'),
        findsOneWidget,
      );
      expect(find.textContaining('EUR'), findsNothing);

      // 3. Sieg (im Plus, Qualität >= 70, 2 Sterne, damit gefüllte und leere Sterne unterscheidbar sind)
      const siegReport = AbschlussReport(
        firmenname: 'Test GmbH',
        projektart: 'App',
        startKapital: 10000,
        endKapital: 26000,
        umsatz: 32000,
        aufwand: 16000,
        ergebnis: 16000,
        firmenwert: 65000,
        geplanteTage: 90,
        tatsaechlicheTage: 95,
        gespielteTage: 95,
        huerden: 1,
        verloreneTage: 2,
        endQualitaet: 82,
        endReputation: 65,
        offeneBugs: 0,
        merges: 12,
        zeremonienGehalten: 6,
        zeremonienUebersprungen: 0,
        kosten: [],
        einnahmen: [],
        lehren: [],
        insolvent: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EndAnsicht(
              report: siegReport,
              berater: LokalerBerater(),
              feier: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Sieg'), findsWidgets);
      expect(find.textContaining('EUR'), findsNothing);
      final gefuellteSterne =
          tester.widgetList<Icon>(find.byIcon(Icons.star_rounded)).toList();
      final leereSterne = tester
          .widgetList<Icon>(find.byIcon(Icons.star_border_rounded))
          .toList();
      expect(gefuellteSterne.length, 2);
      expect(leereSterne.length, 1);
      expect(
          gefuellteSterne.first.color, isNot(equals(leereSterne.first.color)));

      // 4. Ziele verfehlt (nicht insolvent, Verzug <= 50 %, aber im Minus / Qualitätsziel verfehlt)
      const zieleVerfehltReport = AbschlussReport(
        firmenname: 'Test GmbH',
        projektart: 'App',
        startKapital: 10000,
        endKapital: 6000,
        umsatz: 8000,
        aufwand: 12000,
        ergebnis: -4000,
        firmenwert: 15000,
        geplanteTage: 90,
        tatsaechlicheTage: 95,
        gespielteTage: 95,
        huerden: 2,
        verloreneTage: 4,
        endQualitaet: 45,
        endReputation: 40,
        offeneBugs: 5,
        merges: 4,
        zeremonienGehalten: 2,
        zeremonienUebersprungen: 2,
        kosten: [],
        einnahmen: [],
        lehren: [],
        insolvent: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EndAnsicht(
              report: zieleVerfehltReport,
              berater: LokalerBerater(),
              feier: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Ziele verfehlt'), findsOneWidget);
      expect(find.textContaining('EUR'), findsNothing);
    });

    test(
        'TXT-05: Alle Geldbetraege im UI laufen ueber formatGeld; EUR nur in Berater-Payloads, Buchungsformeln und Protokollen',
        () {
      final p = Progression.fuerQuartal(90);
      expect(p.ziele.first.titel, '20.000 € Kapital');
      expect(p.siegBedingung.contains('EUR'), isFalse);

      const erlaubteProtokollDateien = {
        'lib/core/berater.dart',
        'lib/core/code_raetsel_katalog_teil_formate_a.dart',
        'lib/core/economy_teil_engine.dart',
        'lib/core/entscheidung.dart',
        'lib/core/geldfolgen.dart',
        'lib/core/investitionen.dart',
        'lib/core/kampagne.dart',
        'lib/core/planung.dart',
        'lib/core/report_export.dart',
        'lib/core/scrum.dart',
        'lib/core/sprint_report.dart',
        'lib/spiel/spiel_shell_teil_overlay.dart',
        'lib/spiel/spiel_shell_teil_rettung.dart',
      };

      final verstoesse = <String>[];
      final libDir = Directory('lib');
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final relPath = entity.path.replaceAll('\\', '/');
        if (erlaubteProtokollDateien.contains(relPath)) continue;
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final trimmed = lines[i].trimLeft();
          if (trimmed.startsWith('//')) continue;
          final codePart = trimmed.split('//').first;
          if (codePart.contains('EUR')) {
            verstoesse.add('$relPath:${i + 1}: $trimmed');
          }
        }
      }
      expect(
        verstoesse,
        isEmpty,
        reason:
            'Unerlaubte EUR-Vorkommen im UI statt formatGeld:\n${verstoesse.join('\n')}',
      );
    });

    testWidgets(
        'TAR-01: In Firma > Einstellungen erscheint ohne Tarif kein Gruendungs-Badge und kein Angebot; kein Team-Funktion-Hinweis in lib/',
        (tester) async {
      _setWindow(tester, width: 700, height: 1200);

      await tester.pumpWidget(
        const MaterialApp(
          home: SpielShell(konfig: SpielKonfiguration.schnell),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Einstellungen'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Gründungs-Mitglied'), findsNothing);
      expect(find.textContaining('Beta-Gründungspreis'), findsNothing);

      final verstoesse = <String>[];
      final libDir = Directory('lib');
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final relPath = entity.path.replaceAll('\\', '/');
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final trimmed = lines[i].trimLeft();
          if (trimmed.startsWith('//')) continue;
          final codePart = trimmed.split('//').first;
          if (codePart.contains('Team-Funktion') ||
              codePart.contains('Gründungs-Mitglied') ||
              codePart.contains('Beta-Gründungspreis')) {
            verstoesse.add('$relPath:${i + 1}: $trimmed');
          }
        }
      }
      expect(
        verstoesse,
        isEmpty,
        reason: 'Unerlaubte Tarif-Attrappe in lib/:\n${verstoesse.join('\n')}',
      );
    });

    testWidgets(
        'UX-20: Schwierigkeit einer Aufgabe und Lernstufe des Spielers heissen verschieden (Schwierigkeit X vs. Stufe Y)',
        (tester) async {
      _setWindow(tester, height: 1000);
      final datum = DateTime(2026, 10, 21);
      final raetsel = AkademieTagesAufgabe.fuerDatum(datum);

      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            datum: datum,
            initialerFortschritt: const LernpfadFortschritt(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tagesKarte =
          find.byKey(const Key('akademie-aufgabe-des-tages-karte'));
      expect(
        find.descendant(
          of: tagesKarte,
          matching: find.text('Schwierigkeit ${raetsel.stufe}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tagesKarte,
          matching: find.text('Stufe ${raetsel.stufe}'),
        ),
        findsNothing,
      );
      expect(find.text('Stufe 1 · Einsteiger'), findsOneWidget);
    });

    testWidgets(
        'VK-15: Einrichtungsassistent geht bei handlePopRoute aus jedem Unterschritt (Firma einrichten, Projektperiode, Projektart, Szenario) mit erhaltener Auswahl einen Schritt zurueck',
        (tester) async {
      _setWindow(tester, height: 2400);
      var hauptmenueAufrufe = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: StartAuswahl(
            hatSpielstand: false,
            onStart: (_) {},
            onHauptmenue: () => hauptmenueAufrufe++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Unterschritt Projektart (Maschinenbau)
      await tester
          .ensureVisible(find.byKey(const ValueKey('projektart-maschine')));
      await tester.tap(find.byKey(const ValueKey('projektart-maschine')));
      await tester.pumpAndSettle();
      expect(find.textContaining('12 Sprints × 10 Tage'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(hauptmenueAufrufe, 0,
          reason: 'Zurueck nach Projektart darf nicht ins Hauptmenue springen');
      expect(find.textContaining('12 Sprints × 10 Tage'), findsOneWidget,
          reason: 'Projektart-Auswahl muss erhalten bleiben');

      // 2. Unterschritt Szenario
      final erstesSzenario = find.byKey(const Key('szenario-kmu_pilot'));
      if (erstesSzenario.evaluate().isNotEmpty) {
        await tester.ensureVisible(erstesSzenario);
        await tester.tap(erstesSzenario);
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(hauptmenueAufrufe, 0,
            reason: 'Zurueck nach Szenario darf nicht ins Hauptmenue springen');
      }

      // Wieder Maschinenbau waehlen + Firma einrichten + Projektperiode
      await tester
          .ensureVisible(find.byKey(const ValueKey('projektart-maschine')));
      await tester.tap(find.byKey(const ValueKey('projektart-maschine')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      expect(find.text('Projektperiode'), findsOneWidget);

      // 3. Unterschritt Projektperiode (60 Tage)
      await tester.ensureVisible(find.byKey(const ValueKey('projektTage-60')));
      await tester.tap(find.byKey(const ValueKey('projektTage-60')));
      await tester.pumpAndSettle();
      expect(find.textContaining('6 Sprints × 10 Tage'), findsOneWidget);

      // Zurueck aus Projektperiode -> bleibt in Firma einrichten mit 60 Tagen
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(hauptmenueAufrufe, 0);
      expect(find.text('Projektperiode'), findsOneWidget);
      expect(find.textContaining('6 Sprints × 10 Tage'), findsOneWidget);

      // Zurueck aus Firma einrichten -> schliesst Firma einrichten, behaelt 60 Tage & Maschinenbau
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(hauptmenueAufrufe, 0);
      expect(find.text('Projektperiode'), findsNothing);
      expect(find.textContaining('6 Sprints × 10 Tage'), findsOneWidget);
    });

    testWidgets(
        'VK-17: In Finanzen am Sprint-Starttag erst eine aufgeschobene Entscheidung schliessen -> Bereich bleibt Finanzen, Planning-Karte sichtbar',
        (tester) async {
      _setWindow(tester, height: 1000);
      final stand = Spielstand.fromJson(const {
        'tag': 1,
        'phaseIndex': 4,
        'offeneEntscheidungen': ['merge-1-Auth'],
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: SpielShell(
            konfig: SpielKonfiguration.schnell,
            startStand: stand,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bereich ist Finanzen, und der Entscheidungsdialog ist offen
      final leisteVorher = tester.widget<SpielShellBereichsLeiste>(
          find.byType(SpielShellBereichsLeiste));
      expect(leisteVorher.aktiv, Bereich.finanzen);
      expect(find.text('Auth steht bereit'), findsOneWidget);

      // Jetzt die Entscheidung schliessen -> _planungNachDialogNachessen laeuft
      await tester
          .tap(find.byKey(const Key('entscheidung-option-jetzt-mergen')));
      await tester.pumpAndSettle();

      // Bereich muss Finanzen bleiben, und Planning-Karte muss sichtbar sein
      final leisteNachher = tester.widget<SpielShellBereichsLeiste>(
          find.byType(SpielShellBereichsLeiste));
      expect(leisteNachher.aktiv, Bereich.finanzen);
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget);
    });

    testWidgets(
        'VK-18: Keine tote Datei unter lib/ui (ueber_seite entfernt) und jedes InkWell/GestureDetector/Switch in den Einstellungen hat ein Semantik-Label',
        (tester) async {
      _setWindow(tester, width: 800, height: 1400);
      final handle = tester.ensureSemantics();
      try {
        // 1. Keine Datei ohne Aufrufer unter lib/ui (insbesondere ueber_seite.dart entfernt)
        expect(File('lib/ui/ueber_seite.dart').existsSync(), isFalse,
            reason: 'Toter Dialog lib/ui/ueber_seite.dart muss entfernt sein');

        // 2. semanticLabel kommt in lib/ vor (ZUG-05 / VK-18)
        var semanticLabelCount = 0;
        for (final entity in Directory('lib').listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          if (entity.readAsStringSync().contains('semanticLabel:')) {
            semanticLabelCount++;
          }
        }
        expect(semanticLabelCount, greaterThan(0),
            reason: 'semanticLabel muss in lib/ verwendet werden');

        // Hilfsfunktion: prueft alle Switch, InkWell, GestureDetector im aktuellen Baum
        void pruefeEinstellungenSemantik(String ansichtName) {
          for (final typ in [Switch, InkWell, GestureDetector]) {
            final finder = find.byType(typ);
            for (final element in finder.evaluate()) {
              final itemFinder =
                  find.byElementPredicate((e) => identical(e, element));
              // TextField-interne GestureDetector gehoeren zu TextField
              if (typ == GestureDetector &&
                  find
                      .ancestor(
                        of: itemFinder,
                        matching: find.byType(TextField),
                      )
                      .evaluate()
                      .isNotEmpty &&
                  find
                      .ancestor(
                        of: itemFinder,
                        matching: find.byType(SpielKnopf),
                      )
                      .evaluate()
                      .isEmpty) {
                continue;
              }
              final sem = tester.getSemantics(itemFinder);
              final textKinder = find.descendant(
                of: itemFinder,
                matching: find.byType(Text),
              );
              final semVorfahren = [
                ...find
                    .ancestor(of: itemFinder, matching: find.byType(Semantics))
                    .evaluate(),
                ...find
                    .descendant(
                        of: itemFinder, matching: find.byType(Semantics))
                    .evaluate(),
              ];
              final hatExplizitesSemantikLabel = semVorfahren.any((e) {
                final w = e.widget as Semantics;
                return (w.properties.label ?? '').trim().isNotEmpty ||
                    (w.properties.tooltip ?? '').trim().isNotEmpty;
              });
              final hatLabel = sem.label.trim().isNotEmpty &&
                  (textKinder.evaluate().isNotEmpty ||
                      hatExplizitesSemantikLabel);
              expect(
                hatLabel,
                isTrue,
                reason:
                    '$ansichtName: $typ (${element.widget.key ?? element.widget.runtimeType}) hat weder Text noch explizites Semantics(label: ...)',
              );
            }
          }
        }

        // 3. Einstellungen (Menue): EinstellungenSeite
        await tester.pumpWidget(
          const MaterialApp(
            home: EinstellungenSeite(),
          ),
        );
        await tester.pumpAndSettle();
        pruefeEinstellungenSemantik('EinstellungenSeite');

        // 4. Firma > Einstellungen in der echten SpielShell
        await tester.pumpWidget(
          const MaterialApp(
            home: SpielShell(konfig: SpielKonfiguration.schnell),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('bereich-firma')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Einstellungen'));
        await tester.pumpAndSettle();
        pruefeEinstellungenSemantik('SpielShellEinstellungenAnsicht');
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'UX-21: Bei sichtbarem Toast in klein (360x640) ist das Badge von Werkzeuge hitTestable und wird vom Toast nicht ueberdeckt',
        (tester) async {
      _setWindow(tester, width: 360, height: 640);
      final stand = Spielstand.fromJson(const {
        'tag': 29,
        'openBugs': 3,
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: SpielShell(
            konfig: SpielKonfiguration.schnell,
            startStand: stand,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tag vorruecken (erzeugt SprungZusammenfassung in der Fusszeile + Auszeichnung an Tag 30)
      await tester.tap(find.byKey(const Key('naechsterTag')));
      await tester.pump(const Duration(milliseconds: 300));

      final shellFinder = find.byType(SpielShell);
      final shellState = tester.state(shellFinder) as dynamic;
      if (find.byType(Toast).evaluate().isEmpty) {
        shellState.toastZeigenFuerTest(
          'Auszeichnung freigeschaltet: Serien-Shipper',
          Meldestufe.erfolg,
        );
        await tester.pump(const Duration(milliseconds: 150));
      }

      expect(find.byType(Toast), findsOneWidget);
      final badgeFinder = find.byKey(const Key('bereich-werkzeuge-badge'));
      expect(badgeFinder, findsOneWidget);
      expect(badgeFinder.hitTestable(), findsOneWidget);
      expect(
          find.byKey(const Key('naechsterTag')).hitTestable(), findsOneWidget);

      final toastRect = tester.getRect(find.byType(Toast));
      final leisteRect = tester.getRect(find.byType(SpielShellBereichsLeiste));
      final fussRect = tester.getRect(find.byKey(const Key('naechsterTag')));

      expect(
        toastRect.overlaps(leisteRect),
        isFalse,
        reason:
            'Toast ($toastRect) darf die BereichsLeiste ($leisteRect) samt Badges nicht ueberdecken',
      );
      expect(
        toastRect.overlaps(fussRect),
        isFalse,
        reason: 'Toast ($toastRect) darf Weiter ($fussRect) nicht ueberdecken',
      );
      expect(
        toastRect.bottom <= leisteRect.top,
        isTrue,
        reason:
            'Toast-Unterkante (${toastRect.bottom}) muss oberhalb der Navigationsleiste (${leisteRect.top}) liegen',
      );
    });
  });

  group('VK-20: Verknuepfungs-Crawler als CI-Gate', () {
    String baumSignatur(WidgetTester tester) {
      final buf = StringBuffer();
      for (final e in tester.allElements) {
        final w = e.widget;
        if (w is Text) {
          buf.write('T:${w.data}|');
        } else if (w is Switch) {
          buf.write('S:${w.key}:${w.value}|');
        } else if (w is EditableText) {
          buf.write('E:${w.controller.text}|');
        } else if (w is Icon) {
          buf.write('I:${w.icon?.codePoint}:${w.color?.toARGB32()}|');
        } else if (w is Container && w.decoration is BoxDecoration) {
          final d = w.decoration as BoxDecoration;
          buf.write('C:${w.key}:${d.color?.toARGB32()}:${d.border}|');
        } else if (w is SpielShellBereichsLeiste) {
          buf.write('BL:${w.aktiv}|');
        }
      }
      for (final s in tester.widgetList<Scrollable>(find.byType(Scrollable))) {
        buf.write('SCR:${s.controller?.positions.length}|');
      }
      buf.write('N:${tester.allElements.length}');
      return buf.toString();
    }

    List<
        ({
          Key? key,
          Type typ,
          String label,
          int index,
          bool bereitsAusgewaehlt,
        })> sammleTippbareZiele(WidgetTester tester) {
      final ziele = <({
        Key? key,
        Type typ,
        String label,
        int index,
        bool bereitsAusgewaehlt,
      })>[];
      final geseheneElemente = <Element>{};

      bool hatTippbarenVorfahr(Element el) {
        var hat = false;
        el.visitAncestorElements((ancestor) {
          final aw = ancestor.widget;
          if (aw is SpielKnopf ||
              aw is SpielChip ||
              aw is IconButton ||
              aw is TextButton ||
              aw is ElevatedButton ||
              aw is OutlinedButton ||
              aw is Switch ||
              aw is ListTile ||
              aw is InkWell ||
              aw is TextField) {
            hat = true;
            return false;
          }
          return true;
        });
        return hat;
      }

      bool istBereitsAusgewaehlt(Element el) {
        final w = el.widget;
        if (w is SpielChip && w.ausgewaehlt) return true;
        var selected = false;
        el.visitAncestorElements((ancestor) {
          final aw = ancestor.widget;
          if (aw is Semantics && aw.properties.selected == true) {
            selected = true;
            return false;
          }
          return true;
        });
        return selected;
      }

      final typen = <Type>[
        SpielKnopf,
        SpielChip,
        Switch,
        IconButton,
        TextButton,
        ElevatedButton,
        OutlinedButton,
        ListTile,
        InkWell,
      ];

      for (final typ in typen) {
        final elemente = find.byType(typ).evaluate().toList();
        for (var idx = 0; idx < elemente.length; idx++) {
          final el = elemente[idx];
          if (geseheneElemente.contains(el)) continue;
          if (hatTippbarenVorfahr(el)) continue;
          final w = el.widget;
          // Pruefe technische Deaktivierung
          var aktiv = true;
          if (w is SpielKnopf) aktiv = w.onDruck != null;
          if (w is SpielChip) aktiv = w.onTap != null;
          if (w is Switch) aktiv = w.onChanged != null;
          if (w is IconButton) aktiv = w.onPressed != null;
          if (w is ButtonStyleButton) aktiv = w.onPressed != null;
          if (w is ListTile) aktiv = w.onTap != null;
          if (w is InkWell) aktiv = w.onTap != null;
          if (!aktiv) continue;

          final itemFinder = find.byElementPredicate((e) => identical(e, el));
          final texte = tester
              .widgetList<Text>(
                  find.descendant(of: itemFinder, matching: find.byType(Text)))
              .map((t) => t.data ?? '')
              .where((s) => s.isNotEmpty)
              .join(' ');
          ziele.add((
            key: w.key,
            typ: typ,
            label: texte.isEmpty ? '${w.key ?? typ}' : texte,
            index: idx,
            bereitsAusgewaehlt: istBereitsAusgewaehlt(el),
          ));
          geseheneElemente.add(el);
        }
      }
      return ziele;
    }

    Future<void> crawleHauptbildschirm(
      WidgetTester tester, {
      required String name,
      required Future<int Function()> Function() baueFrisch,
      bool pruefeZurueck = true,
    }) async {
      await baueFrisch();
      final initEx = tester.takeException();
      expect(initEx, isNull,
          reason: '$name: Ausnahme/Ueberlauf schon beim Aufbau: $initEx');

      final ziele = sammleTippbareZiele(tester);
      expect(ziele, isNotEmpty,
          reason: '$name muss mindestens ein tippbares Element besitzen');

      for (final ziel in ziele) {
        final leseCallbacks = await baueFrisch();
        final vorherSig = baumSignatur(tester);
        final vorherCallbacks = leseCallbacks();

        Finder finder;
        if (ziel.key != null) {
          finder = find.byKey(ziel.key!);
        } else {
          final alleVomTyp = find.byType(ziel.typ).evaluate().toList();
          if (ziel.index >= alleVomTyp.length) continue;
          final targetEl = alleVomTyp[ziel.index];
          finder = find.byElementPredicate((e) => identical(e, targetEl));
        }
        if (finder.evaluate().isEmpty) continue;

        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 100));
        final exScroll = tester.takeException();
        expect(exScroll, isNull,
            reason:
                '$name: Ausnahme/Ueberlauf beim Scrollen zu ${ziel.label}: $exScroll');

        await tester.tap(finder.first, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 300));

        // 2. Keine Ausnahme / Assertion & 3. Kein Ueberlauf
        final exTap = tester.takeException();
        expect(exTap, isNull,
            reason:
                '$name: Ausnahme/Assertion/Ueberlauf nach Tipp auf ${ziel.label}: $exTap');

        // 1. Wirkung pruefen (ausser das Element ist bereits die aktiv gewaehlte Option)
        if (!ziel.bereitsAusgewaehlt) {
          final nachherSig = baumSignatur(tester);
          final nachherCallbacks = leseCallbacks();
          final hatWirkung =
              nachherSig != vorherSig || nachherCallbacks > vorherCallbacks;
          expect(
            hatWirkung,
            isTrue,
            reason:
                '$name: Toter Knopf entdeckt — ${ziel.typ} (${ziel.label}) hatte beim Antippen keinerlei Wirkung',
          );
        }

        // Falls ein Dialog/Sheet geoeffnet wurde, sauber vor dem naechsten Frischaufbau schliessen
        final nav = tester.stateList<NavigatorState>(find.byType(Navigator));
        for (final n in nav) {
          while (n.canPop()) {
            n.pop();
          }
        }
        await tester.pump(const Duration(milliseconds: 100));
        tester.takeException();
      }

      // 4. Zurueck-Regel aus VK-03 pruefen
      if (pruefeZurueck) {
        final leseCallbacks = await baueFrisch();
        final vorherSig = baumSignatur(tester);
        final vorherCallbacks = leseCallbacks();
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 300));
        final exPop = tester.takeException();
        expect(exPop, isNull,
            reason: '$name: Ausnahme bei handlePopRoute: $exPop');
        final nachherSig = baumSignatur(tester);
        final nachherCallbacks = leseCallbacks();
        expect(
          nachherSig != vorherSig || nachherCallbacks > vorherCallbacks,
          isTrue,
          reason: '$name: handlePopRoute (VK-03) hatte keine Wirkung',
        );
      }
    }

    testWidgets(
        'VK-20 Negativbeweis: Ein absichtlich eingebauter toter Knopf und ein absichtlich eingebauter Ueberlauf lassen den Crawler scheitern',
        (tester) async {
      _setWindow(tester, width: 393, height: 852);

      // 1. Absichtlich eingebauter toter Knopf -> Crawler erkennt fehlende Wirkung
      Object? toterKnopfFehler;
      try {
        await crawleHauptbildschirm(
          tester,
          name: 'Negativprobe-ToterKnopf',
          pruefeZurueck: false,
          baueFrisch: () async {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: InkWell(
                    key: const Key('absichtlicher-toter-knopf'),
                    onTap: () {}, // Toter Callback ohne Zustandsaenderung
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Toter Knopf'),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();
            return () => 0;
          },
        );
      } catch (e) {
        toterKnopfFehler = e;
      }
      expect(toterKnopfFehler, isA<TestFailure>(),
          reason: 'Crawler muss bei einem toten Knopf scheitern');
      expect(toterKnopfFehler.toString(), contains('Toter Knopf entdeckt'));

      // 2. Absichtlich eingebauter RenderFlex-Ueberlauf -> Crawler erkennt Ueberlauf
      Object? ueberlaufFehler;
      try {
        await crawleHauptbildschirm(
          tester,
          name: 'Negativprobe-Ueberlauf',
          pruefeZurueck: false,
          baueFrisch: () async {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Row(
                    children: [
                      Container(width: 9999, height: 40, color: Colors.red),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();
            return () => 0;
          },
        );
      } catch (e) {
        ueberlaufFehler = e;
      }
      expect(ueberlaufFehler, isA<TestFailure>(),
          reason: 'Crawler muss bei einem RenderFlex-Ueberlauf scheitern');
    });

    testWidgets(
        'VK-20: Hauptbildschirme (Hauptmenue, StartAuswahl, Einstellungen, Akademie, SpielShell-Bereiche, Code-Review, Meldungsliste, Einstufungstest) einzeln crawlen',
        (tester) async {
      _setWindow(tester, width: 800, height: 1400);

      // 1. Hauptmenue
      await crawleHauptbildschirm(
        tester,
        name: 'Hauptmenue',
        pruefeZurueck: false,
        baueFrisch: () async {
          var aufrufe = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            MaterialApp(
              home: Hauptmenue(
                onNeuesSpiel: () => aufrufe++,
                onFortsetzen: () => aufrufe++,
                onAbschluss: () => aufrufe++,
                onFreischaltungen: () => aufrufe++,
                onAkademie: () => aufrufe++,
                onLernziele: () => aufrufe++,
                onAnalyse: () => aufrufe++,
                onEinstellungen: () => aufrufe++,
                onUeber: () => aufrufe++,
              ),
            ),
          );
          await tester.pumpAndSettle();
          return () => aufrufe;
        },
      );

      // 2. StartAuswahl (Einrichtungsassistent)
      await crawleHauptbildschirm(
        tester,
        name: 'StartAuswahl',
        baueFrisch: () async {
          var aufrufe = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            MaterialApp(
              home: StartAuswahl(
                hatSpielstand: true,
                onStart: (_) => aufrufe++,
                onFortsetzen: () => aufrufe++,
                onHauptmenue: () => aufrufe++,
              ),
            ),
          );
          await tester.pumpAndSettle();
          return () => aufrufe;
        },
      );

      // 3. EinstellungenSeite
      await crawleHauptbildschirm(
        tester,
        name: 'EinstellungenSeite',
        pruefeZurueck: false,
        baueFrisch: () async {
          var aufrufe = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            const MaterialApp(
              home: EinstellungenSeite(),
            ),
          );
          await tester.pumpAndSettle();
          return () => aufrufe;
        },
      );

      // 4. AkademieAnsicht (inkl. Einstufungstest)
      await crawleHauptbildschirm(
        tester,
        name: 'AkademieAnsicht',
        pruefeZurueck: true,
        baueFrisch: () async {
          var aufrufe = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: TextButton(
                    key: const Key('oeffne-akademie'),
                    onPressed: () => Navigator.of(ctx).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AkademieAnsicht(
                          initialerFortschritt: const LernpfadFortschritt(),
                          onFortschrittGeaendert: (_) => aufrufe++,
                        ),
                      ),
                    ),
                    child: const Text('Start'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.byKey(const Key('oeffne-akademie')));
          await tester.pumpAndSettle();
          return () => aufrufe;
        },
      );

      // 5. SpielShell: Buero, Werkzeuge, Finanzen, Team, Firma
      for (final bereich in [
        Bereich.buero,
        Bereich.werkzeuge,
        Bereich.finanzen,
        Bereich.team,
        Bereich.firma,
      ]) {
        await crawleHauptbildschirm(
          tester,
          name: 'SpielShell-${bereich.name}',
          baueFrisch: () async {
            var aufrufe = 0;
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData.dark(useMaterial3: true),
                home: SpielShell(
                  konfig: SpielKonfiguration.schnell,
                  onHauptmenue: () async {
                    aufrufe++;
                  },
                  onNeuesSpiel: () async {
                    aufrufe++;
                  },
                ),
              ),
            );
            await tester.pumpAndSettle();
            if (bereich != Bereich.buero) {
              await tester.tap(find.byKey(Key('bereich-${bereich.name}')));
              await tester.pumpAndSettle();
            }
            return () => aufrufe;
          },
        );
      }

      // 6. Code-Review mit offener Anfrage in der echten SpielShell
      await crawleHauptbildschirm(
        tester,
        name: 'SpielShell-CodeReview-OffeneAnfrage',
        baueFrisch: () async {
          var aufrufe = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          final stand = Spielstand.fromJson(const {
            'version': 4,
            'tag': 2,
            'fertig': [1],
            'merged': 1,
          });
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              home: SpielShell(
                konfig: SpielKonfiguration.schnell,
                startStand: stand,
                onHauptmenue: () async {
                  aufrufe++;
                },
                onNeuesSpiel: () async {
                  aufrufe++;
                },
              ),
            ),
          );
          await tester.pumpAndSettle();
          final shellState = tester.state(find.byType(SpielShell)) as dynamic;
          shellState.firma.engine.apply(
            const SimEvent(2, EventType.featureMerged, 'Auth', 2),
          );
          tester.element(find.byType(SpielShell)).markNeedsBuild();
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Entwicklung').first);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Code-Review').first);
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);
          return () => aufrufe;
        },
      );

      // 7. Meldungsliste mit Eintraegen ueber die Glocke in der echten SpielShell
      await tester.pumpWidget(const SizedBox.shrink());
      final glockenStand = Spielstand.fromJson(const {
        'version': 4,
        'tag': 2,
        'fertig': [1],
        'openBugs': 4,
        'reverted': 1,
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: SpielShell(
            konfig: SpielKonfiguration.schnell,
            startStand: glockenStand,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('kopf-glocke')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('meldungen-dialog')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('meldung-eintrag-0')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'VK-20: Jede OffeneArt fuehrt ueber die echte Heute-Karte in der SpielShell zu Bereich, Phase und Untertab',
        (tester) async {
      _setWindow(tester, width: 800, height: 1400);

      Future<dynamic> starteShellMitSache({
        required Map<String, Object?> standJson,
        void Function(dynamic shellState)? vorbereiten,
      }) async {
        await tester.pumpWidget(const SizedBox.shrink());
        final stand = Spielstand.fromJson(standJson);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: SpielShell(
              konfig: const SpielKonfiguration(
                firmenname: 'Test GmbH',
                stil: ToolStil.klassisch,
                aktivePhasen: {
                  ProzessPhase.planung,
                  ProzessPhase.entwicklung,
                  ProzessPhase.integration,
                  ProzessPhase.kommunikation,
                  ProzessPhase.finanz,
                },
                gefuehrterSprint: true,
              ),
              startStand: stand,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final shellState = tester.state(find.byType(SpielShell)) as dynamic;
        if (vorbereiten != null) {
          vorbereiten(shellState);
          await tester.pumpAndSettle();
        }
        return shellState;
      }

      // 1. OffeneArt.sprint (ungeplanter Sprint 1 an Tag 0)
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const SpielShell(konfig: SpielKonfiguration.schnell),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Sprint 1 nicht geplant'), findsOneWidget);
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SpielShellBereichsLeiste>(
                find.byType(SpielShellBereichsLeiste))
            .aktiv,
        Bereich.werkzeuge,
      );

      // 2. OffeneArt.reichweite (Reichweite < 5 Tage)
      await starteShellMitSache(
        standJson: const {'tag': 2, 'kapital': 400.0},
        vorbereiten: (s) {
          s.firma.engine.apply(const SimEvent(1, EventType.ciRed, 'CI rot', 3));
          s.firma.engine.apply(const SimEvent(2, EventType.ciRed, 'CI rot', 3));
          s.firma.engine.s.setzeFuerEngine(capital: 400.0);
          tester.element(find.byType(SpielShell)).markNeedsBuild();
        },
      );
      expect(find.text('Reichweite unter 5 Tagen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SpielShellBereichsLeiste>(
                find.byType(SpielShellBereichsLeiste))
            .aktiv,
        Bereich.finanzen,
      );

      // 2b. OffeneArt.entscheidung (offene Entscheidung, Dialog weggelegt, Sprint 1 fertig)
      await starteShellMitSache(
        standJson: const {
          'version': 4,
          'tag': 2,
          'fertig': [1],
          'offeneEntscheidungen': ['merge-2-Auth'],
        },
        vorbereiten: (s) {
          final nav = tester.state<NavigatorState>(find.byType(Navigator));
          if (nav.canPop()) nav.pop();
        },
      );
      expect(find.textContaining('Auth steht bereit'), findsWidgets);
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SpielShellBereichsLeiste>(
                find.byType(SpielShellBereichsLeiste))
            .aktiv,
        Bereich.werkzeuge,
      );

      // 3. OffeneArt.release (Offener Release-Zweig, Sprint 1 fertig)
      await starteShellMitSache(
        standJson: const {
          'version': 4,
          'tag': 2,
          'fertig': [1],
          'repoVerlauf': [
            {
              'tag': 1,
              'art': 'releaseErstellt',
              'titel': 'Release 1.0',
              'size': 1,
            },
          ],
        },
      );
      expect(find.text('Release abschließen'), findsWidgets);
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SpielShellBereichsLeiste>(
                find.byType(SpielShellBereichsLeiste))
            .aktiv,
        Bereich.werkzeuge,
      );

      // 4. OffeneArt.hotfix (reverted > 0 ohne offenen Hotfix, Sprint 1 fertig)
      await starteShellMitSache(
        standJson: const {
          'version': 4,
          'tag': 2,
          'fertig': [1],
          'reverted': 1,
        },
      );
      expect(find.text('Hotfix nötig'), findsOneWidget);
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SpielShellBereichsLeiste>(
                find.byType(SpielShellBereichsLeiste))
            .aktiv,
        Bereich.werkzeuge,
      );

      // 5. OffeneArt.raetsel (Offene Code-Review-Anfrage, Sprint 1 fertig)
      await starteShellMitSache(
        standJson: const {
          'version': 4,
          'tag': 2,
          'fertig': [1],
        },
        vorbereiten: (s) {
          s.firma.engine.apply(
            const SimEvent(2, EventType.featureMerged, 'Auth', 2),
          );
          tester.element(find.byType(SpielShell)).markNeedsBuild();
        },
      );
      expect(find.text('Review offen'), findsOneWidget);
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);

      // 6. OffeneArt.pipeline (openBugs >= 3 -> CI rot, Sprint 1 fertig)
      await starteShellMitSache(
        standJson: const {
          'version': 4,
          'tag': 2,
          'fertig': [1],
          'openBugs': 4,
          'ciGreen': false,
        },
      );
      expect(find.text('Pipeline rot'), findsOneWidget);
      await tester.tap(find.byKey(const Key('heute-hauptaktion')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SpielShellBereichsLeiste>(
                find.byType(SpielShellBereichsLeiste))
            .aktiv,
        Bereich.werkzeuge,
      );
    });

    test(
        'BAU-09: Alle CI-Workflows setzen genau einen Flutter-Versionsparameter (flutter-version: 3.47.7 ohne flutter-version-file) und pruefen aktiv auf Flutter 3.47.7',
        () {
      for (final pfad in [
        '.github/workflows/ci.yml',
        '.github/workflows/test-matrix.yml',
        '.github/workflows/release.yml',
      ]) {
        final inhalt = File(pfad).readAsStringSync();
        expect(
          inhalt,
          isNot(contains('flutter-version-file')),
          reason:
              '$pfad darf nicht gleichzeitig flutter-version und flutter-version-file setzen',
        );
        final setups =
            'uses: subosito/flutter-action@v2'.allMatches(inhalt).length;
        final pins = "flutter-version: '3.47.7'".allMatches(inhalt).length;
        final checks = 'Flutter 3.47.7'.allMatches(inhalt).length;
        expect(setups, greaterThan(0),
            reason: '$pfad muss flutter-action nutzen');
        expect(pins, equals(setups),
            reason: '$pfad: jeder Job muss flutter-version: 3.47.7 setzen');
        expect(checks, equals(setups),
            reason:
                '$pfad: jeder Job muss einen aktiven Versionsvergleich auf Flutter 3.47.7 enthalten');
      }
    });

    test(
        'QS-14: Pre-Commit-Hook (.githooks/pre-commit), Editor-Einstellungen (.vscode/settings.json) und README-Hinweis halten die Formatierung gruen',
        () {
      final hook = File('.githooks/pre-commit');
      expect(hook.existsSync(), isTrue,
          reason: 'QS-14: .githooks/pre-commit muss im Repo liegen');
      expect(
        hook.readAsStringSync(),
        contains('dart format --output=none --set-exit-if-changed .'),
      );

      final vscode = File('.vscode/settings.json');
      expect(vscode.existsSync(), isTrue,
          reason: 'QS-14: .vscode/settings.json muss im Repo liegen');
      final vscodeInhalt = vscode.readAsStringSync();
      expect(vscodeInhalt, contains('editor.formatOnSave'));
      expect(vscodeInhalt, contains('dart.lineLength'));
      expect(vscodeInhalt, contains('80'));

      final readme = File('README.md').readAsStringSync();
      expect(readme, contains('git config core.hooksPath .githooks'));
    });
  });
}
