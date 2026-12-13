// Widget-/Unit-Tests fuer #96 — SpielKonfiguration wirksam machen.
// Prueft: startKapital wirkt, tageProQuartal steuert das Quartalsende,
// turboModus spult vor.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

Widget _huelle(SpielKonfiguration k) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k),
    );

/// Beantwortet eine offene Entscheidung (modal, #121). Ohne Antwort wird der
/// Weiter-Knopf verdeckt und das Projektende nie erreicht. UI-03 (Review 3):
/// die Entscheidung/Huerde ist eine [EreignisKarte]; gesucht wird generisch
/// nach jedem Button in der Karte bzw. nach den Options-Keys.
Future<void> _entscheidungBeantworten(WidgetTester tester) async {
  final karte = find.byType(EreignisKarte);
  if (karte.evaluate().isEmpty) return;
  final option = find.descendant(
    of: karte,
    matching: find.byWidgetPredicate(
      (w) =>
          w is ElevatedButton ||
          w is OutlinedButton ||
          w is TextButton ||
          // Welle 9 (AAA-VIS-08): Die Rettungs-Optionen (Insolvenz-Karte)
          // sind jetzt Kit-[SpielKnopf]. Ohne diesen Zweig staut sich der
          // Tageslauf an der Insolvenz-Karte.
          w is SpielKnopf ||
          (w.key is ValueKey &&
              ((w.key as ValueKey).value is String) &&
              (((w.key as ValueKey).value as String)
                      .startsWith('huerde-option-') ||
                  ((w.key as ValueKey).value as String)
                      .startsWith('entscheidung-option-'))),
    ),
  );
  if (option.evaluate().isEmpty) return;
  await tester.tap(option.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}

/// Verlaesst das Sprint-Planning-Overlay (A), falls es offen ist. Seit A
/// oeffnet es sich am Starttag JEDES Sprints (Tag 1, 11, 21, ...) als eigenes
/// Overlay UEBER dem "Naechster Tag"-Knopf. Ohne dieses Wegklicken staut
/// sich der Tageslauf an Tag 11 und das Projektende wird nie erreicht.
/// Nutzt den Zurueck-Knopf der Overlay-Huelle.
Future<void> _planungVerlassen(WidgetTester tester) async {
  final zurueck = find.byKey(const Key('zurueck'));
  if (zurueck.evaluate().isNotEmpty) {
    await tester.tap(zurueck.first, warnIfMissed: false);
    await tester.pumpAndSettle();
    return;
  }
  final ueberspringen = find.byKey(const Key('planung-ueberspringen'));
  if (ueberspringen.evaluate().isNotEmpty) {
    await tester.tap(ueberspringen.first, warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

void main() {
  group('#96 startKapital', () {
    test('EconomyEngine nimmt ein Startkapital entgegen', () {
      final eng = EconomyEngine(const Balancing(), 20000);
      expect(eng.s.capital, 20000);
      // Firmenwert = 20000 + 50*400 + 60*250 = 55000.
      expect(eng.s.firmenwert, 55000);
    });

    test('Default-Startkapital bleibt 10000', () {
      expect(EconomyEngine().s.capital, 10000);
    });

    testWidgets('SpielShell zeigt das konfigurierte Startkapital',
        (tester) async {
      await tester.pumpWidget(
        _huelle(const SpielKonfiguration(startKapital: 20000)),
      );
      await tester.pumpAndSettle();
      // NAV-03: Der Firmenwert ist in den Finanzen-Bereich gewandert.
      await tester.tap(find.byKey(const Key('bereich-finanzen')));
      await tester.pumpAndSettle();
      // 20000 + 50*400 + 60*250 = 55.000 €
      final kopf =
          tester.widget<Text>(find.byKey(const Key('kopf-firmenwert')));
      expect(kopf.data, '55.000 €');
    });
  });

  group('#96 projektTage', () {
    testWidgets('Projektperiode steuert Kopfzeile und Knopf', (tester) async {
      await tester.pumpWidget(
        _huelle(const SpielKonfiguration(projektTage: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 50'), findsOneWidget);
      // NAV-04: Der Fußzeilen-Knopf zeigt keinen Tageszähler mehr.
      expect(find.text('Weiter'), findsOneWidget);
    });

    testWidgets('Knopf fuehrt nach der Projektperiode in den Abschluss',
        (tester) async {
      // Eine kurze geplante Periode, aber die Huerden verlaengern sie.
      // Deshalb wird NICHT auf einen festen Endtag geklickt, sondern so
      // lange, bis der Knopf den Abschluss anbietet — und dabei geprueft,
      // dass die Periode tatsaechlich ueber die Planung hinausgewachsen ist.
      // Grosse Flaeche: der Report ist lang und die Entscheidungs-Dialoge
      // brauchen Platz.
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _huelle(const SpielKonfiguration(projektTage: 40)),
      );
      await tester.pumpAndSettle();

      int klicks = 0;
      while (klicks < 400) {
        // #114: Am Projektende oeffnet sich der Abschluss-Report von selbst.
        if (find.text('Projektabschluss').evaluate().isNotEmpty) break;
        // Seit #121 erscheint am Sprint-Starttag ein modaler Entscheidungs-
        // Dialog, der den Weiter-Knopf verdeckt — erst beantworten. Seit A
        // kommt am Sprint-Starttag zusaetzlich das Planning-Overlay dazu;
        // es muss zuerst weg, sonst bleibt der Weiter-Knopf verdeckt.
        await _entscheidungBeantworten(tester);
        await _planungVerlassen(tester);
        // Am Projektende wechselt der Knopf den TEXT zu "Abschluss ansehen",
        // behaelt aber den Key `naechsterTag`. Deshalb ueber den KEY pruefen —
        // die alte Textsuche ("Naechster Tag") brach hier ab und der
        // Abschluss wurde nie geoeffnet.
        if (find.byKey(const Key('naechsterTag')).evaluate().isEmpty) break;
        await tester.tap(find.byKey(const Key('naechsterTag')),
            warnIfMissed: false);
        await tester.pumpAndSettle();
        klicks++;
      }

      // #114: Am Projektende steht der Abschluss-Report (Ergebnis, Verzug,
      // mindestens eine Lehre) — statt eines wirkungslosen Knopfs.
      expect(find.text('Projektabschluss'), findsOneWidget);
      expect(find.textContaining('Ergebnis'), findsWidgets);
      expect(find.textContaining('Verzug:'), findsWidgets);
      // Eine offene Entscheidung kann den Report ueberdecken und die
      // Scroll-Geste abfangen — erst beantworten.
      await _entscheidungBeantworten(tester);
      // Die Lehren stehen weiter unten in der Liste — dorthin scrollen.
      // NICHT auf das Zentrum der ListView ziehen: dort liegt der schwebende
      // Takt-Knopf (FAB) und faengt die Geste ab. Daher links oben ziehen.
      var lehrenGefunden = false;
      for (int i = 0; i < 8 && !lehrenGefunden; i++) {
        if (find.text('Lehren').evaluate().isNotEmpty) {
          lehrenGefunden = true;
          break;
        }
        await tester.dragFrom(
          const Offset(100, 120),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('Lehren'), findsOneWidget);
      // Der Verzug ist die Aussage des Spiels: es hat laenger gedauert
      // als die geplanten 40 Tage.
      expect(klicks, greaterThan(40),
          reason: 'Huerden muessen das Release verschieben.');
    });
  });

  group('#96 turboModus', () {
    testWidgets('Turbo und +5 Tage sind ein Eintrag im Zeit-Sheet',
        (tester) async {
      // NAV-04: „Turbo (+5 Tage)" und „+5 Tage" sind EIN Eintrag „+5 Tage"
      // im Zeit-Sheet. Ein separater „Turbo"-Knopf existiert nicht mehr.
      await tester
          .pumpWidget(_huelle(const SpielKonfiguration(turboModus: true)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Turbo'), findsNothing);

      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tagVorspulen')), findsOneWidget);
      expect(find.text('+5 Tage'), findsOneWidget);
    });

    testWidgets('+5 Tage spult vor, pausiert aber an der ersten Entscheidung',
        (tester) async {
      await tester.pumpWidget(_huelle(const SpielKonfiguration()));
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 90'), findsOneWidget);

      // NAV-04: „+5 Tage" liegt im Zeit-Sheet.
      await tester.tap(find.byKey(const Key('weiter-sheet')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tagVorspulen')));
      await tester.pumpAndSettle();

      // Der Tag ist vorangeschritten, aber nicht bis 5 — bei Tag 1 steht eine
      // Entscheidung und der Sprung endet dort. Genau das ist die neue
      // Mechanik: Tempo endet an der Wahl.
      expect(find.textContaining('Tag 0 von'), findsNothing,
          reason: '+5 Tage hat den Tag ueberhaupt vorangebracht.');
      expect(find.textContaining('Tag 5 von'), findsNothing,
          reason: 'Die erste Entscheidung hat den Sprung angehalten.');
      // REIHENFOLGE (2026-10-03, Fall A): Tag 1 ist Sprint-Starttag — hier hat
      // das Planning Vorrang, +5 Tage haelt bereits dort. Erst nach dem
      // Beiseitelegen kommt die erste Wahl.
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget,
          reason: '+5 Tage haelt am Sprint-Starttag fuer das Planning.');
      final zurueck = find.byKey(const Key('zurueck'));
      if (zurueck.evaluate().isNotEmpty) {
        await tester.tap(zurueck.first);
      } else {
        await tester.tap(find.byKey(const Key('planung-ueberspringen')));
      }
      await tester.pumpAndSettle();
      // SP-01/SP-02: Am Starttag wird eine GROSSE Situations-Entscheidung aus
      // dem Katalog vorgelegt (die taeglichen Review-/Merge-/Bug-Fragen sind
      // Team-Regeln geworden). Die Karte erscheint als eingeflogene
      // Ereigniskarte mit Situations-Optionsknoepfen
      // (`entscheidung-option-sit-…`) — daher findsWidgets.
      expect(find.byType(EreignisKarte), findsOneWidget,
          reason: 'Am Sprint-Starttag steht die Situations-Entscheidung als '
              'Karte.');
      final optionKey = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey &&
            k.value is String &&
            (k.value as String).startsWith('entscheidung-option-sit-');
      });
      expect(optionKey, findsWidgets);
    });
  });
}
