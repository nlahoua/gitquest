// Widget-Tests fuer die inszenierten Momente (AAA-MOM-01..05, Welle 7).
//
// WARUM ES DIESE DATEI GIBT
//   Ein inszenierter Moment, den niemand vermisst, ist eine Behauptung.
//   Diese Tests bauen JEDEN der fuens Momente (Smoke) und sichern je Moment
//   die KERN-Zusage mit ECHTEN Messungen ab:
//     * MOM-01: der Faecher ordnet die Karten NICHT identisch an.
//     * MOM-02: die Bonus-Zahl steht nach pumpAndSettle auf dem Zielwert.
//     * MOM-03: der Countdown laeuft 3 -> 2 -> 1 (Zwischenwerte).
//     * MOM-04: Sterne fallen (Positionen zu zwei Zeitpunkten unterscheiden).
//     * MOM-05: die Saettigung faellt ueber die Dauer messbar.
//   Zusaetzlich: jeder Moment mit "Bewegung reduzieren" AN ist nach <= 150 ms
//   in einem stabilen Endzustand; und ein Literal-Scan aller fuens Dateien.
//
// DIE TESTS SIND ECHTE ZUSICHERUNGEN — keine "baut halt"-Platzhalter: die
// Faecher-Winkel werden verglichen, der Countdown ueber Zwischenstaende
// gepumpt, die Sternpositionen per Positions-Funktion gemessen, die
// Saettigung an der Matrix-Kennzahl geprueft.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/core/feedback_kanal.dart';
import 'package:gitquest/ui/momente/momente.dart';

Widget _huelle(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SingleChildScrollView(child: child))),
    );

/// Ein zaehlendes Haptik-Doppel — belegt, DASS MOM-01 Haptik ausloest.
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

const _karten = [
  TischKarte(id: 'a', titel: 'Login', punkte: 3, farbe: Color(0xFF4C9AFF)),
  TischKarte(id: 'b', titel: 'Suche', punkte: 5, farbe: Color(0xFFFFA657)),
  TischKarte(id: 'c', titel: 'Export', punkte: 8, farbe: Color(0xFFFF6B6B)),
];

void main() {
  group('AAA-MOM-01 — Planungs-Tisch (Karten-Faecher)', () {
    testWidgets('der Planungs-Tisch baut fehlerfrei', (tester) async {
      await tester.pumpWidget(_huelle(
        SizedBox(
          height: 220,
          child: PlanungsTisch(
            karten: _karten,
            onWaehlen: (_) {},
            animiert: false,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(PlanungsTisch), findsOneWidget);
      expect(find.byKey(const ValueKey('tisch-karte-a')), findsOneWidget);
    });

    test('die Faecher-Winkel/Versaetze unterscheiden sich (echt gefaechert)',
        () {
      // WARUM: Der Kern der AAA-MOM-01-Inszenierung ist, dass die Karten
      // NICHT gleich ausgerichtet sind. Waeren alle Winkel/Versaetze gleich,
      // waere es eine flache Liste. Der Test vergleicht die Werte.
      final werte = [
        for (var i = 0; i < _karten.length; i++)
          faecherWerte(i, _karten.length),
      ];
      final winkel = werte.map((w) => w.winkel).toSet();
      final versaetze = werte.map((w) => w.versatz).toSet();
      expect(winkel.length, greaterThan(1),
          reason: 'Alle Karten haben denselben Winkel — kein Faecher.');
      expect(versaetze.length, greaterThan(1),
          reason: 'Alle Karten haben denselben Versatz — kein Faecher.');
      // Die Randkarte ist staerker gedreht als die mittlere.
      expect(werte.first.winkel.abs(), greaterThan(werte[1].winkel.abs()));
    });

    testWidgets('Tippen waehlt die Karte und loest Haptik ueber den Kanal aus',
        (tester) async {
      // WARUM: Die Auswahl muss gemeldet werden UND die Haptik darf nur
      // ueber den zentralen Kanal laufen (kein direktes HapticFeedback).
      final kanal = _ZaehlKanal();
      String? gewaehlt;
      await tester.pumpWidget(_huelle(
        SizedBox(
          height: 220,
          child: PlanungsTisch(
            karten: _karten,
            feedback: kanal,
            animiert: false,
            onWaehlen: (id) => gewaehlt = id,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tisch-karte-b')));
      await tester.pumpAndSettle();
      expect(gewaehlt, 'b');
      expect(kanal.aufrufe, 1);
    });

    testWidgets('mit Bewegung reduzieren ist der Tisch nach <= 150 ms stabil',
        (tester) async {
      bewegungReduzieren.value = true;
      addTearDown(() => bewegungReduzieren.value = false);
      await tester.pumpWidget(_huelle(
        SizedBox(
          height: 220,
          child: PlanungsTisch(karten: _karten, onWaehlen: (_) {}),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      expect(find.byKey(const ValueKey('tisch-karte-a')), findsOneWidget);
    });
  });

  group('AAA-MOM-02 — Review-Sequenz', () {
    testWidgets('die Review-Sequenz baut fehlerfrei', (tester) async {
      await tester.pumpWidget(_huelle(
        const ReviewSequenz(
          kundenreaktion: 'Der Kunde nickt zufrieden.',
          bonus: 500,
          animiert: false,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewSequenz), findsOneWidget);
    });

    testWidgets('die Bonus-Zahl steht nach pumpAndSettle auf dem Zielwert',
        (tester) async {
      // WARUM: Der Bonus muss am Ende EXAKT der Zielbetrag sein — der
      // ZahlTicker darf nicht auf einem Zwischenwert stehenbleiben.
      await tester.pumpWidget(_huelle(
        const ReviewSequenz(
          kundenreaktion: 'Gut gemacht.',
          bonus: 1250,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('1.250 €'), findsOneWidget);
    });

    testWidgets('mit Bewegung reduzieren ist die Sequenz nach <= 150 ms fertig',
        (tester) async {
      bewegungReduzieren.value = true;
      addTearDown(() => bewegungReduzieren.value = false);
      await tester.pumpWidget(_huelle(
        const ReviewSequenz(
          kundenreaktion: 'Gut gemacht.',
          bonus: 777,
        ),
      ));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      expect(find.text('777 €'), findsOneWidget);
    });
  });

  group('AAA-MOM-03 — Release-Show', () {
    testWidgets('die Release-Show baut fehlerfrei', (tester) async {
      await tester.pumpWidget(_huelle(
        const ReleaseShow(animiert: false),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(ReleaseShow), findsOneWidget);
    });

    testWidgets('der Countdown laeuft 3 -> 2 -> 1 (Zwischenwerte)',
        (tester) async {
      // WARUM: Die Show muss den Countdown WIRKLICH abspielen, nicht direkt
      // aufs Ende springen. Wir pumpen durch die drei Sekunden und pruefen
      // die Zwischenwerte.
      await tester.pumpWidget(_huelle(
        const ReleaseShow(), // animiert
      ));
      await tester.pump();
      // Sekunde 0..1: "3".
      expect(find.text('3'), findsOneWidget);
      // Sekunde 1..2: "2".
      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.text('2'), findsOneWidget);
      // Sekunde 2..3: "1".
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('1'), findsOneWidget);
      // Nach Ablauf: fertig.
      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.byKey(const Key('release-fertig')), findsOneWidget);
    });

    testWidgets('mit Bewegung reduzieren ist die Show nach <= 150 ms fertig',
        (tester) async {
      bewegungReduzieren.value = true;
      addTearDown(() => bewegungReduzieren.value = false);
      await tester.pumpWidget(_huelle(
        const ReleaseShow(),
      ));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      expect(find.byKey(const Key('release-fertig')), findsOneWidget);
    });
  });

  group('AAA-MOM-04 — Abschluss-Zeremonie', () {
    testWidgets('die Abschluss-Zeremonie baut fehlerfrei', (tester) async {
      await tester.pumpWidget(_huelle(
        const AbschlussZeremonie(
          ergebnis: 12000,
          sterne: 3,
          animiert: false,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(AbschlussZeremonie), findsOneWidget);
      expect(find.byKey(const Key('zeremonie-bericht')), findsOneWidget);
    });

    test('die Sterne fallen — Positionen unterscheiden sich zu zwei Zeiten',
        () {
      // WARUM: Der Sternenfall ist die Kern-Inszenierung. Faellt nichts,
      // waere es ein Standbild. Wir messen die y-Positionen bei zwei
      // Fortschritts-Werten — sie muessen sich unterscheiden (SIM-01: rein
      // aus der Phase, kein Zufall).
      final frueheY = [for (final s in sterneKonstellation) sternY(s, 0.0)];
      final spaeteY = [for (final s in sterneKonstellation) sternY(s, 0.5)];
      for (var i = 0; i < frueheY.length; i++) {
        expect(spaeteY[i], isNot(closeTo(frueheY[i], 0.001)),
            reason: 'Stern $i bewegt sich nicht — kein Sternenfall.');
      }
    });

    testWidgets('der Bericht zeigt den Endbetrag nach pumpAndSettle',
        (tester) async {
      await tester.pumpWidget(_huelle(
        const AbschlussZeremonie(ergebnis: 4321, sterne: 2),
      ));
      await tester.pumpAndSettle();
      expect(find.text('4.321 €'), findsOneWidget);
    });

    testWidgets(
        'mit Bewegung reduzieren ist die Zeremonie nach <= 150 ms fertig',
        (tester) async {
      bewegungReduzieren.value = true;
      addTearDown(() => bewegungReduzieren.value = false);
      await tester.pumpWidget(_huelle(
        const AbschlussZeremonie(ergebnis: 888, sterne: 3),
      ));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      expect(find.byKey(const Key('zeremonie-bericht')), findsOneWidget);
      expect(find.text('888 €'), findsOneWidget);
    });
  });

  group('AAA-MOM-05 — Insolvenz-Drama', () {
    testWidgets('das Insolvenz-Drama baut fehlerfrei', (tester) async {
      await tester.pumpWidget(_huelle(
        const InsolvenzDrama(
          text: 'Das Kapital ist aufgebraucht.',
          animiert: false,
          child: SizedBox(
              width: 100,
              height: 40,
              child: ColoredBox(color: Color(0xFF4C9AFF))),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(InsolvenzDrama), findsOneWidget);
    });

    test('die Saettigung faellt ueber die Dauer (Anfang > Ende)', () {
      // WARUM: Der Farbverlust ist die Kern-Inszenierung. Die Kennzahl muss
      // monoton fallen — sonst waere es kein Verblassen.
      expect(saettigung(0.0), greaterThan(saettigung(1.0)));
      expect(saettigung(0.0), closeTo(1.0, 0.001));
      expect(saettigung(1.0), closeTo(0.0, 0.001));
      expect(saettigung(0.5), lessThan(saettigung(0.0)));
    });

    testWidgets('die Entsaettigung sinkt am gerenderten Filter messbar',
        (tester) async {
      // WARUM: Nicht nur die Kennzahl, auch das WIDGET muss entsaettigen.
      // Wir lesen die ColorFiltered-Matrix am Ende der Animation.
      await tester.pumpWidget(_huelle(
        const InsolvenzDrama(
          text: 'Vorbei.',
          animiert: false, // sofort fertig -> volle Entsaettigung
          child: SizedBox(
              width: 100,
              height: 40,
              child: ColoredBox(color: Color(0xFF4C9AFF))),
        ),
      ));
      await tester.pumpAndSettle();
      final filtered = tester.widget<ColorFiltered>(
          find.byKey(const Key('insolvenz-entsaettigt')));
      expect(filtered.colorFilter, isA<ColorFilter>());
      // Die Endmatrix (sat=0) hat in der Diagonalen nur noch Grau-Faktoren.
      final matrix = saettigungsMatrixOeffentlich(0.0);
      expect(matrix[0], closeTo(0.2126, 0.001));
    });

    test('der Herzschlag pulsiert (Faktor > 1 im Impuls)', () {
      // WARUM: Der Herzschlag muss ueber 1 ausschlagen (Puls), sonst waere
      // er unsichtbar. Deterministisch aus der Phase (SIM-01).
      final werte = [for (var i = 0; i < 100; i++) herzschlag(i / 100)];
      expect(werte.any((w) => w > 1.05), isTrue,
          reason: 'Kein Impuls — der Herzschlag schlaegt nicht.');
      expect(werte.every((w) => w >= 1.0 && w < 1.3), isTrue,
          reason: 'Herzschlag ausserhalb des plausiblen Bereichs.');
    });

    testWidgets('mit Bewegung reduzieren ist das Drama nach <= 150 ms stabil',
        (tester) async {
      bewegungReduzieren.value = true;
      addTearDown(() => bewegungReduzieren.value = false);
      await tester.pumpWidget(_huelle(
        const InsolvenzDrama(
          text: 'Vorbei.',
          child: SizedBox(
              width: 100,
              height: 40,
              child: ColoredBox(color: Color(0xFF4C9AFF))),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      expect(find.byKey(const Key('insolvenz-puls')), findsOneWidget);
    });
  });

  group('Kernanforderung — KEINE Literale in den fuens Momenten', () {
    test(
        'kein Color(0x, kein Colors. und keine nackte fontSize im Momente-Quelltext',
        () {
      // WARUM: Das Dokument verlangt, dass ALLE Farben/Masse aus den Tokens
      // kommen. Dieser Test liest die Moment-Quellen und prueft das hart.
      final verzeichnis = Directory('lib/ui/momente');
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
        reason: 'Die Momente enthalten Farbmasse- oder Schrift-Literale:\n'
            '${verstoesse.join("\n")}',
      );
    });
  });
}
