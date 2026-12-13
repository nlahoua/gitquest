// Widget-Tests: SpielShell — Rahmen mit Kopfzeile, Phasenleiste, Fusszeile.
// Wirkt wie eine Werkzeug-Navigation, nicht wie ein Spielmenue.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/feedback_kanal.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/spiel/demo_signale.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

/// Beantwortet eine offene Entscheidung (modal, #121). Ohne Antwort verdeckt
/// die Karte jeden Tab-/Knopf-Tap. UI-03 (Review 3): die Entscheidung ist
/// eine [EreignisKarte] mit Options-Knoepfen — daher generisch die erste
/// Option waehlen (oder ein echter Button, z.B. bei der Insolvenz-Rettung).
Future<void> _entscheidungBeantworten(WidgetTester tester) async {
  final karte = find.byType(EreignisKarte);
  if (karte.evaluate().isEmpty) return;
  // Erst echte Knoepfe (Rettung/Accessibility), dann die Event-Optionen.
  final option = find.descendant(
    of: karte,
    matching: find.byWidgetPredicate(
      (w) =>
          w is ElevatedButton ||
          w is OutlinedButton ||
          w is TextButton ||
          w.runtimeType.toString() == 'SpielKnopf' ||
          (w.key is ValueKey &&
              (w.key as ValueKey).value is String &&
              ((w.key as ValueKey).value as String)
                  .startsWith('entscheidung-option-')),
    ),
  );
  if (option.evaluate().isEmpty) return;
  await tester.tap(option.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Verlaesst das Sprint-Planning-Overlay (A), falls es offen ist. Seit A
/// oeffnet es sich am Starttag JEDES Sprints (Tag 1, 11, 21, ...) als eigenes
/// Overlay UEBER dem "Naechster Tag"-Knopf. Ohne dieses Wegklicken staut
/// sich der Tageslauf und ein spaeterer Tag wird nie erreicht.
Future<void> _planungVerlassen(WidgetTester tester) async {
  final zurueck = find.byKey(const Key('zurueck'));
  final ueberspringen = find.byKey(const Key('planung-ueberspringen'));
  if (zurueck.evaluate().isNotEmpty) {
    await tester.tap(zurueck.first, warnIfMissed: false);
    await tester.pumpAndSettle();
  } else if (ueberspringen.evaluate().isNotEmpty) {
    await tester.tap(ueberspringen.first, warnIfMissed: false);
    await tester.pumpAndSettle();
  } else {
    return;
  }
  // REIHENFOLGE (2026-10-03, Fall A): Nach dem Beiseitelegen holt die Shell
  // die aufgeschobene Tagesentscheidung nach — sie erscheint als modaler
  // Dialog. Ohne dieses Wegklicken bliebe ihre Barriere ueber dem Screen und
  // ein spaeterer Tap (z.B. "Finanzen") traefe sie statt sein Ziel.
  await _entscheidungBeantworten(tester);
}

void main() {
  group('SpielShell — Rahmen', () {
    testWidgets('zeigt Tag, Kasse, Ziel-Fortschritt und Glocke',
        (tester) async {
      await tester.pumpWidget(_huelle());
      expect(find.text('Tag 0 von 90'), findsOneWidget);
      expect(find.byKey(const Key('kopf-kasse')), findsOneWidget);
      expect(find.byKey(const Key('ziel-fortschritt')), findsOneWidget);
      expect(find.byKey(const Key('kopf-glocke')), findsOneWidget);
    });

    testWidgets('zeigt nur aktive Phasen in der Leiste', (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
      await tester.pumpAndSettle();
      // NAV-02: Die Phasenleiste erscheint nur im Bereich Werkzeuge.
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      // Phasennamen erscheinen zweimal: in der Leiste UND als Skin-Kopfzeile
      // der aktiven Phase. Deshalb findsWidgets statt findsOneWidget.
      expect(find.text('Planung'), findsWidgets);
      expect(find.text('Entwicklung'), findsWidgets);
      expect(find.text('Integration'), findsWidgets);
      expect(find.text('Kommunikation'), findsWidgets);
      // Betrieb ist in der Schnellkonfiguration ausgeblendet — nirgends.
      expect(find.text('Betrieb'), findsNothing);
    });

    testWidgets('vollstaendige Konfiguration zeigt alle sechs Phasen', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.vollstaendig));
      await tester.pumpAndSettle();
      // NAV-02: erst in den Bereich Werkzeuge wechseln.
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      for (final t in prozessTools) {
        expect(
          find.text(t.titel),
          findsWidgets,
          reason: 'Phase ${t.titel} fehlt in Leiste oder Skin',
        );
      }
    });

    testWidgets('Fusszeile hat einen Weiter-Knopf', (tester) async {
      await tester.pumpWidget(_huelle());
      expect(find.text('Weiter'), findsOneWidget);
    });
  });

  group('SpielShell — Tageswechsel', () {
    testWidgets('Nächster Tag zaehlt hoch und bucht ins Hauptbuch', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle());
      expect(find.text('Tag 0 von 90'), findsOneWidget);

      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();
      expect(find.text('Tag 1 von 90'), findsOneWidget);

      // #84 BEHOBEN: Tag 1 liefert schon beim ERSTEN Klick ein pr_merged.
      // Die Buchung ist direkt im Hauptbuch sichtbar.
      // Seit #121 oeffnet am Tag 1 eine Entscheidung als modal — erst
      // beantworten, sonst verdeckt der Dialog den Finanzen-Tab.
      await _entscheidungBeantworten(tester);
      // Danach oeffnet sich (a) das Sprint-Planning-Overlay fuer den an Tag 1
      // startenden Sprint — es liegt ueber der Leiste. Erst verlassen, sonst
      // trifft der Finanzen-Tap das Overlay statt den Tab.
      await _planungVerlassen(tester);
      // NAV-02: Finanzen ist jetzt ein Bereich der unteren Leiste.
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();
      // Neu (Graphen): das Hauptbuch steht unter Kacheln und Budget-Graph.
      // Erst dorthin scrollen, dann pruefen.
      await tester.scrollUntilVisible(
        find.textContaining('Auth-Flow'),
        200,
        scrollable: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );
      expect(find.textContaining('Auth-Flow'), findsWidgets);
    });

    testWidgets('Kopfzeilenwert aendert sich mit dem Spielverlauf', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();

      // NAV-03: Die Kasse steht als EINE Zahl in der Kopfzeile.
      String kasse() => tester
          .widgetList<Text>(find.descendant(
              of: find.byKey(const Key('kopf-kasse')),
              matching: find.byType(Text)))
          .last
          .data!;

      final vorher = kasse();
      // Der erste Klick schliesst den Tag ab (Fixkosten) und bewegt die Kasse.
      await tester.tap(find.byKey(const Key('naechsterTag')));
      await tester.pumpAndSettle();
      expect(
        kasse(),
        isNot(vorher),
        reason: 'Schon der erste Klick muss die Kasse veraendern',
      );
    });
  });

  group('#118 Angezeigte Huerden sind die gebuchten', () {
    testWidgets('nach einem Tag stimmen Anzeige und Hauptbuch ueberein', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.vollstaendig));
      await tester.pumpAndSettle();

      // Bis zum Meilenstein Tag 8 spielen. NICHT "8 mal tippen": seit #121
      // erscheinen unterwegs modale Entscheidungs-Dialoge, die einen Tap
      // absorbieren — deshalb bis zum erreichten Tag 8 schleifen und jeden
      // Dialog beantworten.
      int sicherung = 0;
      while (sicherung < 60) {
        final shell0 = tester.state<State>(find.byType(SpielShell)) as dynamic;
        if ((shell0.tag as int) >= 8) break;
        await _entscheidungBeantworten(tester);
        await _planungVerlassen(tester);
        await tester.tap(find.byKey(const Key('naechsterTag')),
            warnIfMissed: false);
        await tester.pumpAndSettle();
        sicherung++;
      }
      await _entscheidungBeantworten(tester);

      final shell = tester.state<State>(find.byType(SpielShell));
      // ignore: avoid_dynamic_calls
      final angezeigt = (shell as dynamic).angezeigteHuerden as List;
      final gebucht =
          // ignore: avoid_dynamic_calls
          (shell as dynamic).gebuchteHuerdenAm(8) as List;

      expect(angezeigt, isNotEmpty, reason: 'Tag 8 ist ein Meilenstein.');
      // Jede angezeigte Huerde ist genau einmal im Hauptbuch gebucht.
      for (final h in angezeigt) {
        expect(
          gebucht.where((c) => (c as String).contains(h.titel as String)),
          hasLength(1),
          reason: 'Angezeigte Huerde "${h.titel}" muss gebucht sein.',
        );
      }
    });
  });

  group('SpielShell — Phasenwechsel', () {
    testWidgets('Wechsel auf Finanzen zeigt das Hauptbuch', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      // NAV-02: Finanzen ist ein Bereich der unteren Leiste.
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();
      // Das Finanz-Werkzeug (Hauptbuch) ist der Finanz-Bereich; TAB-02
      // koppelt die Tabs an die Funktion der Finanz-Phase, nicht an den Stil.
      expect(find.text('Übersicht'), findsOneWidget);
      expect(find.text('GuV'), findsOneWidget);
    });

    testWidgets('jede Phase rendert eine Werkzeugansicht ohne Fehler', (
      tester,
    ) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.vollstaendig));
      await tester.pumpAndSettle();
      // NAV-02: erst in den Bereich Werkzeuge wechseln.
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      for (final t in prozessTools) {
        if (t.phase == ProzessPhase.finanz) {
          continue; // Finanzen = eigener Bereich
        }
        // .first: der Name steht auch in der Skin-Kopfzeile der Vorphase.
        await tester.tap(find.text(t.titel).first);
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Phase ${t.titel} rendert nicht fehlerfrei',
        );
      }
    });
  });

  group('UI-09 — Feedback-Kanal an den Ereignissen', () {
    testWidgets('Tag abgeschlossen und Entscheidung bestaetigt loesen aus',
        (tester) async {
      final f = StillerFeedbackKanal();
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: SpielShell(konfig: SpielKonfiguration.schnell, feedback: f),
      ));
      await tester.pumpAndSettle();

      // Der erste Tageswechsel ist ein abgeschlossener Tag. Am Tag 1 legt
      // die Shell zugleich die Situations-Entscheidung vor — beide
      // Ausloeser muessen gefeuert haben.
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(f.aufrufe, contains(FeedbackEreignis.tagAbgeschlossen));
      expect(f.aufrufe, contains(FeedbackEreignis.situation),
          reason: 'Die vorgelegte Situation ist ein eigener Ausloeser.');

      // Am Starttag hat das Planning Vorrang — erst wegklicken, dann kann
      // die Entscheidung ueber eine ECHTE Option quittiert werden.
      await _planungVerlassen(tester);
      await _entscheidungBeantworten(tester);
      expect(f.aufrufe, contains(FeedbackEreignis.entscheidungBestaetigt),
          reason: 'Bestätigte Entscheidung muss quittieren.');
      // Die Quittung kommt NACH der Situation (Reihenfolge belegt die
      // Zuordnung, nicht nur die Menge).
      expect(
        f.aufrufe.indexOf(FeedbackEreignis.entscheidungBestaetigt),
        greaterThan(f.aufrufe.indexOf(FeedbackEreignis.situation)),
      );
    });

    testWidgets('ohne Kanal bleibt das Spiel still (kein Absturz)',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Repo-Signal-Simulation (demoTag)', () {
    test('Tag 0 liefert keine Signale, Tag 1 ein pr_merged', () {
      expect(demoTag(0), isEmpty);
      final t1 = demoTag(1);
      expect(t1, hasLength(1));
      expect(t1.first.art, RepoSignalArt.prMerged);
    });

    test('Tag 8 liefert ein Release', () {
      final t8 = demoTag(8);
      expect(t8, hasLength(1));
      expect(t8.first.art, RepoSignalArt.release);
    });

    test('unbekannter Tag liefert leere Liste', () {
      expect(demoTag(500), isEmpty);
    });

    test('alle simulierte Signale sind auf Ereignisse abbildbar', () {
      for (int tag = 0; tag <= 10; tag++) {
        for (final sig in demoTag(tag)) {
          expect(toEvent(sig), isNotNull, reason: 'Tag $tag: ${sig.art}');
        }
      }
    });
  });

  group('TAB-05 — Untertab je Werkzeug merken', () {
    testWidgets('Untertab bleibt nach Bereichswechsel erhalten',
        (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.schnell));
      await tester.pumpAndSettle();
      await _planungVerlassen(tester);
      await _entscheidungBeantworten(tester);

      // Werkzeuge -> Integration
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Integration').first);
      await tester.pumpAndSettle();
      await _entscheidungBeantworten(tester);

      // Untertab "Branches" waehlen
      await tester.tap(find.text('Branches'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('integration-branches')), findsOneWidget);

      // Bereich wechseln: Finanzen, dann zurueck zu Werkzeuge
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();

      // Der Untertab "Branches" ist noch gewaehlt.
      expect(find.byKey(const Key('integration-branches')), findsOneWidget);
    });
  });
}
