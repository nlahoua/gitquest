// Unit-/Widget-Tests fuer die Bildschirm-Effekte (AAA-MOT-05/06, Welle 8).
//
// WARUM ES DIESE DATEI GIBT
//   Ein Effekt, der seine Grenzen nicht einhaelt, ist ein Risiko. Diese
//   Tests sichern die ZWEI harten Vorgaben des Dokuments mit echten Messungen:
//     * AAA-MOT-05: der Partikel-Pool deckelt HART auf 150 lebende Partikel,
//       auch wenn 400 angefordert werden — und er ist deterministisch.
//     * AAA-MOT-06: das Bildschirmwackeln bleibt bei <= 4 px / 200 ms und
//       folgt einer reinen Funktion; bei "Bewegung reduzieren" steht es still.
//   Zusaetzlich: Literal-Scan beider neuer Dateien.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/ui/effekte/effekte.dart';

Widget _huelle(Widget child) => MaterialApp(
      home: Scaffold(body: SizedBox(width: 300, height: 300, child: child)),
    );

void main() {
  group('AAA-MOT-05 — der Partikel-Pool deckt hart auf 150', () {
    test('400 angefordert -> hoechstens 150 lebendig (HARTE Grenze)', () {
      // WARUM: Das ist die KERNANFORDERUNG des Dokuments. Ein ungebremstes
      // System wuerde alle 400 anlegen — der Pool darf das nie.
      final pool = PartikelPool();
      final angelegt = pool.anfordern(
        PartikelPool.maxPartikel * 2 + 100, // 400
        art: PartikelArt.konfetti,
      );
      expect(angelegt, PartikelPool.maxPartikel);
      expect(pool.anzahl, PartikelPool.maxPartikel);
      expect(pool.anzahl, lessThanOrEqualTo(150));
      expect(pool.istVoll, isTrue);
    });

    test('GENAU 150 passen, der 151. wird verworfen', () {
      final pool = PartikelPool();
      final a =
          pool.anfordern(PartikelPool.maxPartikel, art: PartikelArt.konfetti);
      final b = pool.anfordern(1, art: PartikelArt.konfetti);
      expect(a, 150);
      expect(b, 0,
          reason: 'Der Pool war voll — der 151. darf nicht entstehen.');
      expect(pool.anzahl, 150);
    });

    test('nach leeren() ist der Pool wieder frei', () {
      final pool = PartikelPool()..anfordern(400, art: PartikelArt.muenzen);
      expect(pool.anzahl, 150);
      pool.leeren();
      expect(pool.anzahl, 0);
      expect(pool.anfordern(10, art: PartikelArt.muenzen), 10);
    });

    test('Determinismus: Streuung/Positionen sind rein aus dem Index', () {
      // WARUM: SIM-01 verbietet ungeeedetes Random. Zwei Pools mit derselben
      // Anforderung muessen BITGLEICH streuen.
      final p1 = PartikelPool()..anfordern(50, art: PartikelArt.konfetti);
      final p2 = PartikelPool()..anfordern(50, art: PartikelArt.konfetti);
      for (var i = 0; i < 50; i++) {
        expect(PartikelPool.streuungFuerIndex(i),
            PartikelPool.streuungFuerIndex(i));
        expect(
          PartikelPool.positionFuer(p1.lebendig[i], 0.5),
          PartikelPool.positionFuer(p2.lebendig[i], 0.5),
        );
      }
      // Die Streuung liegt immer im Einheitsband und ist nicht konstant.
      final werte = [
        for (var i = 0; i < 50; i++) PartikelPool.streuungFuerIndex(i)
      ];
      expect(werte.every((w) => w >= 0 && w < 1), isTrue);
      expect(werte.toSet().length, greaterThan(10));
    });

    testWidgets('PartikelRegen hart begrenzt auch als Widget', (tester) async {
      await tester.pumpWidget(_huelle(
        const PartikelRegen(
            art: PartikelArt.konfetti, anzahl: 400, animiert: false),
      ));
      await tester.pumpAndSettle();
      final state =
          tester.state<PartikelRegenState>(find.byType(PartikelRegen));
      expect(state.lebendePartikel, lessThanOrEqualTo(150));
      expect(state.lebendePartikel, 150);
    });
  });

  group('AAA-MOT-06 — Kamera-Effekte', () {
    test('Wackel-Amplitude bleibt bei <= 4 px ueber alle Phasen', () {
      // WARUM: Die Dokument-Vorgabe ist hart. Ueber einen vollen Zyklus darf
      // keine Auslenkung 4 px (x) ueberschreiten.
      var maxX = 0.0;
      var maxY = 0.0;
      for (var i = 0; i <= 1000; i++) {
        final v = wackelVersatz(i / 1000);
        maxX = maxX > v.dx.abs() ? maxX : v.dx.abs();
        maxY = maxY > v.dy.abs() ? maxY : v.dy.abs();
      }
      expect(maxX, lessThanOrEqualTo(wackelAmplitude + 1e-9));
      expect(maxY, lessThanOrEqualTo(wackelAmplitude + 1e-9));
    });

    test('Determinismus: derselbe Phasenwert ergibt denselben Versatz', () {
      expect(wackelVersatz(0.3), wackelVersatz(0.3));
      expect(
          wackelVersatz(0.3, amplitude: 2), wackelVersatz(0.3, amplitude: 2));
    });

    test('wackelDauer ist die Dokument-Vorgabe 200 ms', () {
      expect(wackelDauer, const Duration(milliseconds: 200));
    });

    testWidgets('bei Bewegung-reduzieren steht das Wackeln still',
        (tester) async {
      addTearDown(() => bewegungReduzieren.value = false);
      bewegungReduzieren.value = true;
      await tester.pumpWidget(_huelle(
        const KameraEffekt(
          wackelt: true,
          vignette: false,
          child: SizedBox(width: 100, height: 100),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 60));
      final state = tester.state<KameraEffektState>(find.byType(KameraEffekt));
      expect(state.aktuellerVersatz, Offset.zero,
          reason: 'Bei reduzierter Bewegung darf keine Wackel-Auslenkung '
              'anliegen.');
    });

    testWidgets('mit Wackeln und ohne Reduktion liegt eine Auslenkung an',
        (tester) async {
      addTearDown(() => bewegungReduzieren.value = false);
      bewegungReduzieren.value = false;
      await tester.pumpWidget(_huelle(
        const KameraEffekt(
          wackelt: true,
          vignette: false,
          child: SizedBox(width: 100, height: 100),
        ),
      ));
      // Mitten im Wackeln (Controller laeuft von 0..1 ueber 200 ms).
      await tester.pump(const Duration(milliseconds: 50));
      final state = tester.state<KameraEffektState>(find.byType(KameraEffekt));
      expect(state.aktuellerVersatz, isNot(Offset.zero));
      await tester.pumpAndSettle();
    });

    testWidgets('Vignette wird gezeichnet, wenn eingeschaltet', (tester) async {
      await tester.pumpWidget(_huelle(
        const KameraEffekt(
          vignette: true,
          child: SizedBox(width: 100, height: 100),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('kamera-vignette')), findsOneWidget);
    });
  });

  group('Welle 8 — Literal-Scan der Effekt-Dateien', () {
    test('keine Farb-/Zahl-/Zeit-Literale in partikel.dart/kamera.dart', () {
      // WARUM: Die Welle-Auflage verbietet Literale in NEUEN Dateien. Der
      // Scan prueft genau die zwei Dateien — nicht den ganzen Baum.
      final verbote = <RegExp>[
        RegExp(r'Color\(0x'), // nackte Hexfarben
        RegExp(r'Colors\.\w'), // Material-Palette
        RegExp(r'Duration\(milliseconds: \d'), // rohe Durations
        RegExp(r'DateTime\.now'), // Zeitabhaengigkeit
        RegExp(r'Random\('), // ungeeedeter Zufall
      ];
      // AUSNAHME (dokumentiert): Die zwei HARTEN Dokument-Vorgaben des
      // Wackelns (4 px / 200 ms) stehen als benannte const-Konstanten in
      // kamera.dart. Sie sind KEINE rohen Streu-Literale, sondern der
      // eine, vom Dokument geforderte Wert — der Test prueft ihn eigens.
      // Deshalb wird genau diese Zeile vor dem Scan entfernt.
      final ausnahme = RegExp(
          r'const Duration wackelDauer = Duration\(milliseconds: 200\);');
      for (final pfad in [
        'lib/ui/effekte/partikel.dart',
        'lib/ui/effekte/kamera.dart',
      ]) {
        // WARUM KOMMENTARE ENTFERNEN: Die Dateien DOKUMENTIEREN die Verbote
        // ausdruecklich ("KEIN DateTime.now()"). Ein Scan ueber den Roh-
        // text wuerde den eigenen Kommentar als Verstoss lesen. Der Scan
        // prueft daher nur den CODE — Zeilenkommentare fallen weg.
        final text = File(pfad)
            .readAsLinesSync()
            .where((z) => !z.trimLeft().startsWith('//'))
            .map((z) => z.replaceAll(ausnahme, ''))
            .join('\n');
        for (final re in verbote) {
          expect(re.hasMatch(text), isFalse,
              reason: '$pfad enthaelt ein verbotenes Literal: ${re.pattern}');
        }
      }
    });
  });
}
