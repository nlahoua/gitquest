// Positive Belegtests fuer die Spaß-Strategien 1-5.
//
// Diese Suite belegt die NEUEN Faehigkeiten (nicht nur das Streichen alter
// Erwartungen): Entscheidungen mit Trade-off, Ziele/Sieg/Rang, Juice/Feed,
// Tempo & Steuerung sowie Thema/Fantasie. Zusätzlich zu den Kern-Tests wird
// die Verdrahtung in der SpielShell geprueft (Widget-Ebene).
//
// Strategie-Umbenennung (dokumentiert):
//  - #96 `turboModus` heisst in der Fusszeile jetzt sichtbar „Turbo (+5 Tage)";
//    daneben stehen die feinen Knoepfe „+5 Tage" (Key tagVorspulen) und
//    „Bis Ereignis" (Key bisEreignis). Der alte Test suchte nur „Turbo".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/juice.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.vollstaendig),
    );

void main() {
  // ---- Strategie 1: Entscheidungen mit Trade-off --------------------------
  group('Strategie 1 — Entscheidung mit Trade-off', () {
    test('der Katalog bietet >=3 Entscheidungstypen', () {
      final merge = EntscheidungsKatalog.featureOderRefactoring(2, 'F');
      final bug = EntscheidungsKatalog.bugOderAussitzen(3, 'B');
      final review = EntscheidungsKatalog.reviewQualitaet(4, 'R');
      expect(
        {merge.art, bug.art, review.art},
        {
          EntscheidungsArt.merge,
          EntscheidungsArt.bugfix,
          EntscheidungsArt.review
        },
      );
    });

    test('jede Option ist ein Handel — es gibt keine Gratis-Wahl', () {
      for (final e in [
        EntscheidungsKatalog.featureOderRefactoring(2, 'F'),
        EntscheidungsKatalog.bugOderAussitzen(3, 'B'),
        EntscheidungsKatalog.reviewQualitaet(4, 'R'),
      ]) {
        for (final o in e.optionen) {
          final w = o.wirkung;
          final veraendertEtwas = w.kapital != 0 ||
              w.qualitaet != 0 ||
              w.reputation != 0 ||
              w.bugs != 0 ||
              w.techDebt != 0 ||
              w.tage != 0;
          expect(veraendertEtwas, isTrue,
              reason: 'Option ${o.id} muss etwas bewegen.');
          // Ein echter Trade-off: es gibt mindestens eine negative Wirkung.
          final hatNegatives = w.kapital < 0 ||
              w.qualitaet < 0 ||
              w.reputation < 0 ||
              w.bugs > 0 ||
              w.techDebt > 0 ||
              w.tage > 0;
          expect(hatNegatives, isTrue,
              reason: 'Option ${o.id} muss einen Preis haben (Trade-off).');
        }
      }
    });

    test('Engine bucht die Wahl deterministisch (SIM-01/SIM-02)', () {
      final e = EconomyEngine();
      final d = EntscheidungsKatalog.featureOderRefactoring(2, 'Auth');
      final vorher = e.s.capital;
      final ok = e.entscheide(d, 'jetzt-mergen');
      expect(ok, isTrue);
      expect(e.s.capital, vorher + 1800);
      // OEK-05: „jetzt mergen" baut TECHNISCHE Schuld auf, keine Finanzschuld.
      expect(e.s.techDebt, 1500);
      expect(e.s.debt, 0, reason: 'Tech-Debt ist keine Finanzschuld.');
      expect(e.s.quality, 52); // 60 - 8
      // Die Buchung steht im Hauptbuch mit eigener Kategorie (#121).
      expect(e.ledger.last.art, LedgerArt.entscheidung);
      expect(e.getroffeneEntscheidungen, ['jetzt-mergen']);
    });

    test('Guard: dieselbe Entscheidung kann nur einmal beantwortet werden', () {
      final e = EconomyEngine();
      final d = EntscheidungsKatalog.bugOderAussitzen(3, 'Login');
      expect(e.entscheide(d, 'fixen'), isTrue);
      expect(e.entscheide(d, 'aussitzen'), isFalse,
          reason: 'Mehrfachwahl verboten.');
      expect(e.entscheide(d, 'unbekannt'), isFalse,
          reason: 'Unbekannte Option wird abgewiesen.');
      expect(e.istBeantwortet(d.id), isTrue);
    });

    testWidgets('SpielShell zeigt echte Wahl-Elemente mit Engine-Konsequenz',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();

      // Einen Tag vorziehen, bis die deterministische Wahl erscheint (Tag 1).
      // NAV-04: „+5 Tage" (Key tagVorspulen) liegt im Zeit-Sheet — erst das
      // Sheet ueber den Pfeil-Knopf (weiter-sheet) oeffnen, dann vorspulen.
      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tagVorspulen')));
      await tester.pumpAndSettle();

      // REIHENFOLGE (2026-10-03, Fall A): Am Sprint-Starttag (Tag 1) hat das
      // Planning Vorrang. Erst nachdem es weg ist, erscheint die erste Wahl.
      // Der Zurueck-Knopf des Overlays legt es beiseite (GEMESSEN: rect
      // (10,8) 48x48, gut treffbar; "Tutorial ueberspringen" liegt als Text
      // und traf per tap daneben).
      final zurueck1 = find.byKey(const Key('zurueck'));
      if (zurueck1.evaluate().isNotEmpty) {
        await tester.tap(zurueck1.first);
      } else {
        final skip1 = find.byKey(const Key('planung-ueberspringen'));
        if (skip1.evaluate().isNotEmpty) {
          await tester.tap(skip1.first);
        }
      }
      await tester.pumpAndSettle();

      // SP-01/SP-02 (nachgezogen 2026-10-11): Die kleinen TAGESFRAGEN
      // (Merge/Bug/Review) sind zu dauerhaften TEAM-REGELN geworden und
      // loesen KEINE Entscheidung mehr aus. Statt "Review: PR #1" zeigt der
      // Starttag jetzt eine Situationskatalog-Karte. Beim Standard-Seed
      // (leer, Default der SpielKonfiguration) ist das deterministisch
      // "Zwei Systeme, ein Vertrag".
      expect(find.textContaining('Der Großauftrag'), findsWidgets,
          reason: 'Am Starttag erscheint die Situationskarte aus dem Katalog '
              '(nicht mehr die gestrichene Tagesfrage "Review: PR #1").');
      final untere = find
          .byKey(const Key('entscheidung-option-sit-wachstum-16-1-gruendlich'));
      expect(untere, findsWidgets,
          reason: 'Die Option ist ein echter Knopf mit Konsequenz.');
      // Der Knopf existiert zweimal (Feed-Karte + Dialog). Der Dialog liegt
      // zuletzt im Baum und ist der bedienbare Knopf (die Feed-Karte wird
      // vom Dialog verdeckt).
      final dialogOption = untere.last;
      await tester.ensureVisible(dialogOption);
      await tester.pumpAndSettle();
      // Und der Klick bucht in die Engine.
      await tester.tap(dialogOption, warnIfMissed: false);
      await tester.pumpAndSettle();
      // Nach der Wahl ist die Entscheidungs-Karte weg — es gibt keine offene
      // Wahl mehr, also auch keinen Options-Knopf.
      expect(
          find.byKey(
              const Key('entscheidung-option-sit-wachstum-16-1-gruendlich')),
          findsNothing,
          reason: 'Die beantwortete Wahl ist aus dem Baum verschwunden.');
    });
  });

  // ---- Strategie 2: Ziele / Sieg / Rang -----------------------------------
  group('Strategie 2 — Ziele, Ausgang und Rang', () {
    test('Progression kennt Zielstaende und einen Ausgang', () {
      final p = Progression.fuerQuartal(90);
      expect(p.ziele, isNotEmpty);
      final s = EngineState();
      final staende = p.staende(s);
      expect(staende.length, p.ziele.length);
      // Bei Startwerten laeuft das Spiel (kein Ausgang).
      expect(p.ausgang(s, 0), SpielAusgang.laeuft);
    });

    test('Insolvenz ist eine Niederlage', () {
      final p = Progression.fuerQuartal(90);
      final s = EngineState();
      s.setzeFuerEngine(capital: -1);
      expect(p.ausgang(s, 10), SpielAusgang.niederlage);
    });

    test('der Rang ist einer von S/A/B/C/D', () {
      final p = Progression.fuerQuartal(90);
      final s = EngineState();
      expect(p.rang(s), isIn(['S', 'A', 'B', 'C', 'D']));
    });

    testWidgets('SpielShell hat einen Ziele-Einstieg mit Ziel-Ansicht',
        (tester) async {
      // Die Ziele sind seit Strategie 2 KEIN Reiter mehr, sondern ein
      // Vollbild-Overlay hinter dem Flaggen-Knopf (Key 'ziele') in der
      // Kopfzeile (siehe lib/main.dart: _phasenLeiste/_zieleOverlay).
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-03: Ziele sind in den Firma-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-firma')));
      await tester.pumpAndSettle();
      // VER-05: Ziele ist der Standard-Untertab des Firma-Bereichs.
      expect(find.text('Quartalsziele'), findsOneWidget,
          reason: 'Der Ziele-Einstieg ist da.');
      // Die Ziel-Skin listet mindestens ein Ziel.
      expect(find.textContaining('Ziel'), findsWidgets);
      // Und die Reiterleiste traegt den Untertab 'Ziele'.
      expect(find.text('Ziele'), findsWidgets);
    });
  });

  // ---- Strategie 3: Juice / Drama -----------------------------------------
  group('Strategie 3 — Juice, Feed und Warnstufen', () {
    test('der Ereignis-Feed macht Buchungen lesbar', () {
      final e = EconomyEngine();
      e.apply(const SimEvent(1, EventType.featureMerged, 'Auth', 3));
      final feed = EreignisFeed.ausBuchung(e.ledger.last);
      expect(feed.titel, isNotEmpty);
      expect(feed.betrag, isNot(0));
    });

    test('die Warnstufe steigt bei knappem Kapital', () {
      final s = EngineState();
      s.setzeFuerEngine(capital: 100000);
      expect(JuiceTexte.warnStufe(s), 0);
      s.setzeFuerEngine(capital: 500);
      expect(JuiceTexte.warnStufe(s), greaterThan(0));
      s.setzeFuerEngine(capital: -200);
      expect(JuiceTexte.warnStufe(s), 2);
    });

    test('der Betrag faerbt sich nach Vorzeichen', () {
      expect(JuiceTexte.farbeFuerBetrag(100),
          isNot(JuiceTexte.farbeFuerBetrag(-100)));
    });
  });

  // ---- Strategie 4: Tempo & Steuerung -------------------------------------
  group('Strategie 4 — Tempo und Steuerung', () {
    testWidgets('Tempo-Knoepfe sind sichtbar und ziehen vor', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 90'), findsOneWidget);

      // NAV-04: Die Tempo-Knoepfe liegen im Zeit-Sheet.
      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tagVorspulen')), findsOneWidget);
      expect(find.byKey(const Key('bisEreignis')), findsOneWidget);

      await tester.tap(find.byKey(const Key('tagVorspulen')));
      await tester.pumpAndSettle();
      // Der Tag ist weiter; die erste Wahl haelt den Sprung an.
      expect(find.textContaining('Tag 0 von'), findsNothing);
    });

    testWidgets('„Bis Ereignis" springt bis zur naechsten Wahl',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-04: „Bis Ereignis" liegt im Zeit-Sheet.
      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bisEreignis')));
      await tester.pumpAndSettle();
      // REIHENFOLGE (2026-10-03, Fall A): Der Sprung endet zuerst am
      // Sprint-Starttag — das Planning hat dort Vorrang. Erst danach erscheint
      // die erste Entscheidung ("Review: PR #1"). Das Planning beiseitelegen.
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget,
          reason:
              'Der Sprung muss am Sprint-Starttag auf dem Planning halten.');
      final zurueck2 = find.byKey(const Key('zurueck'));
      if (zurueck2.evaluate().isNotEmpty) {
        await tester.tap(zurueck2.first);
      } else {
        final skip2 = find.byKey(const Key('planung-ueberspringen'));
        if (skip2.evaluate().isNotEmpty) {
          await tester.tap(skip2.first);
        }
      }
      await tester.pumpAndSettle();
      // Jetzt endet der Sprung an der ersten Entscheidung: als modaler Dialog.
      // SP-01/SP-02 (nachgezogen 2026-10-11): Nicht mehr die gestrichene
      // Tagesfrage "Review: PR #1", sondern die Situationskarte aus dem
      // Katalog (Standard-Seed, leer).
      expect(find.textContaining('Der Großauftrag'), findsWidgets,
          reason: 'Der Sprung endet an der Situationskarte aus dem Katalog.');
    });
  });

  // ---- Strategie 5: Thema & Fantasie --------------------------------------
  group('Strategie 5 — Thema und Fantasie', () {
    test('die Konfiguration traegt einen Firmennamen', () {
      expect(SpielKonfiguration.vollstaendig.firmenname, isNotEmpty);
    });

    test('das FirmenThema verbindet Name und Rolle', () {
      const thema = FirmenThema(firmenname: 'Commit & Co.', rolle: 'CTO');
      expect(thema.firmenname, 'Commit & Co.');
      expect(thema.rolle, 'CTO');
      expect(thema.begruessung(), contains('Commit & Co.'));
    });

    testWidgets('die SpielShell zeigt den Firmennamen', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      expect(find.textContaining('Firma'), findsWidgets);
    });
  });
}
