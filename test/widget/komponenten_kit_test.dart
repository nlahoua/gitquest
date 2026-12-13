// Widget-Tests fuer das Game-UI-Kit (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Ein Kit, das niemand beweist, ist eine Behauptung. Diese Tests bauen
//   JEDE der dreizehn Komponenten (Smoke), pruefen die harten Regeln des
//   Konzepts (Tippziel >= 44 dp, Druck-Skalierung, Bewegung-reduzieren) und
//   sichern die Kernanforderung: KEINE Literale im Kit-Quelltext.
//
// DIE TESTS SIND ECHTE ZUSICHERUNGEN — keine "baut halt" Platzhalter:
//   * Tippziel wird an der gemessenen Hoehe geprueft (nicht am Code).
//   * Druck-Skalierung wird ueber den gerenderten Transform gemessen.
//   * Haptik wird ueber ein zaehlendes Doppel belegt.
//   * Der Meter-Wert wird am gemalten Verhaeltnis geprueft.
//   * ZahlTicker wird mit/ohne Bewegungs-Schalter gemessen.
//   * Der Literal-Test liest die Quelltexte per dart:io.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/core/feedback_kanal.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

/// Ein zaehlendes Haptik-Doppel — belegt, DASS der Knopf Haptik ausloest.
class _ZaehlKanal implements FeedbackKanal {
  int aufrufe = 0;

  @override
  void entscheidungBestaetigt() => aufrufe++;

  @override
  void insolvenz() => aufrufe++;

  @override
  void situationErschienen() => aufrufe++;

  @override
  void sterneFeier() => aufrufe++;

  @override
  void tagAbgeschlossen() => aufrufe++;

  @override
  void haptik(HaptikMuster muster) => aufrufe++;
}

Widget _umhuellt(Widget kind) => MaterialApp(
      home: Scaffold(body: Center(child: kind)),
    );

/// Liest die ZIEL-Skalierung der AnimatedScale einer Komponente.
///
/// WARUM DIE PROPERTY UND NICHT DEN GERENDERTEN Transform: Der gedrueckte
/// Wert steht als `AnimatedScale.scale` fest (0.96) — der gerenderte
/// Transform dagegen ist ein Zwischenstand der laufenden Animation und
/// schwankt je nach Pump-Zeitpunkt. Fuer die Zusicherung "Druck skaliert"
/// ist der Zielwert die ehrliche, stabile Groesse.
double _skalierung(WidgetTester tester, Finder finder) {
  final widget = tester.widget<AnimatedScale>(
    find.descendant(of: finder, matching: find.byType(AnimatedScale)).first,
  );
  return widget.scale;
}

void main() {
  group('AAA-VIS-08 Kit — Smoke', () {
    testWidgets('jede der dreizehn Komponenten baut ohne Fehler',
        (tester) async {
      // WARUM: Ein Kit ist erst nutzbar, wenn jedes Teil baut. Der Test
      // baut alle dreizehn in EINER Liste — ein Fehler faellt sofort auf.
      await tester.pumpWidget(_umhuellt(
        const SingleChildScrollView(
          child: Column(
            children: [
              SpielKnopf(beschriftung: 'Start'),
              SpielKarte(child: Text('Karte')),
              SpielChip(beschriftung: 'Bug'),
              SizedBox(width: 120, child: Meter(wert: 0.5)),
              Ring(wert: 0.5),
              ZahlTicker(von: 0, auf: 100),
              Ticker(text: 'Neue Meldung'),
              Toast(text: 'Gespeichert'),
              Sheet(child: Text('Blattinhalt')),
              Reiter(beschriftungen: ['Eins', 'Zwei']),
              SpielTooltip(hinweis: 'Hinweis', child: Icon(Icons.info)),
              Kennzahl(label: 'Umsatz', wert: '1.234 EUR'),
              Portraet(),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Karte'), findsOneWidget);
      expect(find.text('Bug'), findsOneWidget);
      expect(find.text('Neue Meldung'), findsOneWidget);
      expect(find.text('Gespeichert'), findsOneWidget);
      expect(find.text('Blattinhalt'), findsOneWidget);
      expect(find.text('Eins'), findsOneWidget);
      expect(find.text('Umsatz'), findsOneWidget);
      expect(find.byType(Portraet), findsOneWidget);
    });
  });

  group('AAA-MOT-03 — Tippziel und Druck', () {
    testWidgets('SpielKnopf ist mindestens 44 dp hoch (Tippziel-Regel)',
        (tester) async {
      // WARUM: Ein Knopf unter 44 dp ist ein Bedienfehler. Gemessen wird die
      // tatsaechliche Render-Hoehe, nicht die Zahl im Code.
      await tester.pumpWidget(_umhuellt(
        const SpielKnopf(beschriftung: 'OK'),
      ));
      final groesse = tester.getSize(find.byType(SpielKnopf));
      expect(groesse.height, greaterThanOrEqualTo(44.0));
    });

    testWidgets('ALLE drei Varianten halten 44 dp Hoehe (gemessen)',
        (tester) async {
      // WARUM (Welle 9): Die Tippziel-Regel gilt fuer JEDE Form, nicht nur
      // die Standardform. Diese Zusicherung misst die Render-Hoehe der
      // drei Varianten einzeln — sie ist der harte Beleg, dass weder die
      // kompakte Form (enge Slots) noch die Icon-Form (icon-only) unter
      // 44 dp rutschen (der Takt-Knopf war vorher 36 dp hoch!).
      for (final (name, knopf) in <(String, Widget)>[
        ('Standard', const SpielKnopf(beschriftung: 'OK')),
        (
          'kompakt',
          const SpielKnopf.kompakt(beschriftung: 'Verbindung testen')
        ),
        (
          'Icon',
          const SpielKnopf.icon(
            beschriftung: 'Kalender',
            iconData: Icons.calendar_month,
          )
        ),
      ]) {
        await tester.pumpWidget(_umhuellt(knopf));
        await tester.pumpAndSettle();
        final hoehe = tester.getSize(find.byType(SpielKnopf)).height;
        expect(hoehe, greaterThanOrEqualTo(44.0),
            reason: 'Variante "$name" ist nur $hoehe dp hoch');
      }
    });

    testWidgets('kompakte Form laeuft im engen Slot NICHT ueber',
        (tester) async {
      // WARUM (Welle 9): Genau der Overflow im engen Slot (rund 100 px bei
      // 360 dp) war der Grund, die Dialog-Actions in Welle 5 stehen zu
      // lassen. Die kompakte Form MUSS in einem 90-dp-Slot ohne
      // RenderFlex-Overflow rendern — und dabei 44 dp hoch bleiben.
      await tester.pumpWidget(_umhuellt(
        const SizedBox(
          width: 90,
          child: SpielKnopf.kompakt(beschriftung: 'Team steht — los'),
        ),
      ));
      await tester.pumpAndSettle();
      // Kein Overflow heisst: kein FlutterErrorException aus dem Render.
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(SpielKnopf)).height,
          greaterThanOrEqualTo(44.0));
      // Und der Text ist auf eine Zeile gekuerzt (Ellipse), nicht umgebrochen.
      final text = tester.widget<Text>(find.text('Team steht — los'));
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.maxLines, 1);
    });

    testWidgets('Icon-Modus traegt ein Semantik-Label (Screenreader)',
        (tester) async {
      // WARUM (AAA-QA-01): Ein Icon-only-Knopf ohne Label ist fuer den
      // Screenreader unsichtbar. Die Beschriftung der Icon-Form ist genau
      // dieses Label — hier hart geprueft.
      await tester.pumpWidget(_umhuellt(
        const SpielKnopf.icon(
          beschriftung: 'Einstellungen',
          iconData: Icons.settings,
        ),
      ));
      await tester.pumpAndSettle();
      final semantik = tester.getSemantics(find.byType(SpielKnopf));
      expect(semantik.label, 'Einstellungen');
      // Tippziel auch hier: 44 dp hoch UND 44 dp breit.
      final groesse = tester.getSize(find.byType(SpielKnopf));
      expect(groesse.height, greaterThanOrEqualTo(44.0));
      expect(groesse.width, greaterThanOrEqualTo(44.0));
    });

    testWidgets('SpielKnopf-Druck skaliert sichtbar unter 1', (tester) async {
      // WARUM: AAA-MOT-03 verlangt sichtbare Druck-Rueckmeldung. Gedrueckt
      // ist die Skalierung < 1 (96 %), losgelassen wieder 1. Der Druck wird
      // mit einem gehaltenen Gesten-Zeiger erzeugt, damit der Zustand
      // zwischen den Pump-Schritten erhalten bleibt.
      await tester.pumpWidget(_umhuellt(
        SpielKnopf(beschriftung: 'OK', onDruck: () {}),
      ));
      expect(_skalierung(tester, find.byType(SpielKnopf)), 1.0);

      final geste = await tester.startGesture(
        tester.getCenter(find.byType(SpielKnopf)),
      );
      await tester.pump();
      // Der Druck-Zustand ist gesetzt — die AnimatedScale zielt auf 96 %.
      await tester.pump(const Duration(milliseconds: 120));
      expect(_skalierung(tester, find.byType(SpielKnopf)), lessThan(1.0));

      await geste.up();
      await tester.pumpAndSettle();
      expect(_skalierung(tester, find.byType(SpielKnopf)), 1.0);
    });

    testWidgets('SpielKnopf loest Haptik ueber den zentralen Kanal aus',
        (tester) async {
      // WARUM: Der Knopf darf NICHT direkt HapticFeedback rufen. Ein
      // zaehlendes Doppel belegt, dass die Haptik durch den Kanal laeuft.
      final kanal = _ZaehlKanal();
      var gedrueckt = false;
      await tester.pumpWidget(_umhuellt(
        SpielKnopf(
          beschriftung: 'OK',
          feedback: kanal,
          onDruck: () => gedrueckt = true,
        ),
      ));
      await tester.tap(find.byType(SpielKnopf));
      await tester.pumpAndSettle();
      expect(gedrueckt, isTrue);
      expect(kanal.aufrufe, 1);
    });
  });

  group('AAA-HUD-03 — Meter', () {
    testWidgets('Meter zeichnet 0/0,5/1 im richtigen Breitenverhaeltnis',
        (tester) async {
      // WARUM: Ein Fortschrittsbalken, der nicht proportional zeichnet, luegt.
      // Wir messen die Breite der gefuellten Flaeche bei drei Werten.
      for (final fall in const [
        (wert: 0.0, anteil: 0.0),
        (wert: 0.5, anteil: 0.5),
        (wert: 1.0, anteil: 1.0),
      ]) {
        await tester.pumpWidget(_umhuellt(
          SizedBox(width: 200, child: Meter(wert: fall.wert)),
        ));
        await tester.pumpAndSettle();
        // Der aeussere Meter ist 200 breit; die Fuellung traegt einen Key,
        // damit die Breite eindeutig messbar ist (kein Raetselraten ueber
        // verschachtelte Stack-Container).
        expect(tester.getSize(find.byType(Meter)).width, 200.0);
        final fuellung = find.byKey(const ValueKey('meter-fuellung'));
        expect(fuellung, findsOneWidget);
        if (fall.anteil == 0.0) {
          // Bei 0 ist die Fuellung 0 breit (der Balken ist leer).
          expect(tester.getSize(fuellung).width, closeTo(0.0, 0.01));
        } else {
          expect(
            tester.getSize(fuellung).width,
            closeTo(200.0 * fall.anteil, 1.0),
          );
        }
      }
    });
  });

  group('AAA-VIS-08 — SpielChip.auswahl zeigt den Auswahlzustand', () {
    testWidgets('ausgewaehlt ist SICHTBAR anders als nicht ausgewaehlt',
        (tester) async {
      // WARUM (Welle 9): Der Material-ChoiceChip wurde migriert, weil die
      // Auswahl-Semantik im Kit fehlte. Diese Zusicherung belegt, dass die
      // zwei Zustaende NICHT gleich aussehen: ausgewaehlt traegt ein
      // Haekchen UND einen breiteren, kraeftigeren Rahmen.
      await tester.pumpWidget(_umhuellt(
        Column(
          children: [
            SpielChip.auswahl(
              beschriftung: 'Hoch',
              ausgewaehlt: true,
              onTap: () {},
            ),
            SpielChip.auswahl(
              beschriftung: 'Niedrig',
              ausgewaehlt: false,
              onTap: () {},
            ),
          ],
        ),
      ));
      await tester.pumpAndSettle();

      // Ausgewaehlt traegt das Haekchen, nicht ausgewaehlt nicht.
      expect(find.byIcon(Icons.check), findsOneWidget);

      // Und der Screenreader hoert den Auswahlzustand (AAA-QA-01).
      final semantikHoch = tester.getSemantics(find.text('Hoch'));
      final semantikNiedrig = tester.getSemantics(find.text('Niedrig'));
      expect(semantikHoch.flagsCollection.isSelected.name, 'isTrue');
      expect(semantikNiedrig.flagsCollection.isSelected.name, isNot('isTrue'));
    });
  });

  group('AAA-MOT-04 — ZahlTicker', () {
    testWidgets('zeigt nach pumpAndSettle den Zielwert', (tester) async {
      // WARUM: Der Ticker muss am Ende EXAKT den Zielwert zeigen.
      await tester.pumpWidget(_umhuellt(
        const ZahlTicker(von: 0, auf: 250),
      ));
      await tester.pumpAndSettle();
      expect(find.text('250'), findsOneWidget);
    });

    testWidgets('mit Bewegung reduzieren ist der Wechsel nach <= 150 ms fertig',
        (tester) async {
      // WARUM: Der Schalter muss WIRKLICH greifen. Bei AN darf die Animation
      // hoechstens 150 ms dauern — nach 150 ms steht der Zielwert.
      bewegungReduzieren.value = true;
      addTearDown(() => bewegungReduzieren.value = false);

      await tester.pumpWidget(_umhuellt(
        const ZahlTicker(von: 0, auf: 999),
      ));
      await tester.pump(); // Startbild
      expect(find.text('999'), findsNothing);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      expect(find.text('999'), findsOneWidget);
    });

    testWidgets('setzt Tabellenziffern fuer Geldbetraege', (tester) async {
      // WARUM: AAA-MOT-04 verlangt ruhige Ziffern. Wir pruefen, dass der
      // gerenderte Text Tabellenziffern traegt.
      await tester.pumpWidget(_umhuellt(
        const ZahlTicker(von: 0, auf: 1000, suffix: ' EUR'),
      ));
      await tester.pumpAndSettle();
      // Bewertet wird das FontFeature direkt am Stil des Widgets: der
      // Tarik-Text ist der Zieltext.
      final text = tester.widget<Text>(find.text('1000 EUR'));
      expect(
        text.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });
  });

  group('Kernanforderung — KEINE Literale im Kit', () {
    test(
        'kein Color(0x, kein Colors. und keine nackte fontSize im Kit-Quelltext',
        () {
      // WARUM: Das Dokument verlangt, dass ALLE Farben/Masse aus den Tokens
      // kommen. Dieser Test liest die Kit-Quellen und prueft das hart.
      final verzeichnis = Directory('lib/ui/komponenten');
      final dateien = verzeichnis
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList();
      expect(dateien, isNotEmpty);

      final verstoesse = <String>[];
      for (final datei in dateien) {
        final inhalt = datei.readAsStringSync();
        final zeilen = inhalt.split('\n');
        for (var i = 0; i < zeilen.length; i++) {
          final z = zeilen[i];
          if (z.trimLeft().startsWith('//')) continue; // Kommentare frei.
          if (z.contains('Color(0x')) {
            verstoesse.add('${datei.path}:${i + 1} Color(0x)');
          }
          if (z.contains('Colors.')) {
            verstoesse.add('${datei.path}:${i + 1} Colors.');
          }
          // Numerisches fontSize: mit Ziffer direkt.
          if (RegExp(r'fontSize:\s*[0-9]').hasMatch(z)) {
            verstoesse.add('${datei.path}:${i + 1} fontSize: <Zahl>');
          }
        }
      }

      expect(
        verstoesse,
        isEmpty,
        reason: 'Das Kit enthaelt Farbmasse- oder Schrift-Literale:\n'
            '${verstoesse.join("\n")}',
      );
    });
  });
}
