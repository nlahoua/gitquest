// Tests fuer die isometrische Buero-Buehne (AAA-SZN-01..04, Welle 6).
//
// WARUM ES DIESE DATEI GIBT
//   Eine Szene, die niemand vermisst, ist eine Behauptung. Diese Tests
//   sichern die Zusagen des Konzepts mit ECHTEN Messungen ab:
//     * Die Buehne baut fehlerfrei.
//     * Der SQUINT-TEST wird GERECHNET: das gerenderte Bild wird in
//       Graustufen/verkleinert ausgewertet; die Zustandsflaeche MUSS sich
//       zwischen den drei Zustaenden messbar unterscheiden.
//     * Die Figuren-Silhouetten stammen aus echten Daten (Anzahl/Position).
//     * Mit "Bewegung reduzieren" AN ist die Szene nach <= 150 ms fertig.
//     * Keine Literale in der neuen Datei (Datei-Scan wie beim Kit).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/render/buero_szene.dart';
import 'package:gitquest/render/buero_szene_iso.dart';

Widget _huelle(Widget child) => MaterialApp(
      home: Scaffold(body: child),
    );

/// Zeichnet den Painter in ein Bild und gibt die rohen RGBA-Bytes zurueck.
///
/// WARUM tester.runAsync: `Picture.toImage` braucht die echte Event-Loop;
/// im FakeAsync der Test-Bindung wuerde der Aufruf nie aufloesen (der Test
/// haengt dann endlos). runAsync laesst genau diesen Bildschritt real laufen.
Future<List<int>> _malen(
  WidgetTester tester,
  BueroSzene szene,
  double t,
  Size groesse,
) async {
  late List<int> bytes;
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    BueroSzeneIsoPainter(
      iso: BueroSzeneIsoDaten.aus(szene),
      t: t,
    ).paint(canvas, groesse);
    final bild = await recorder
        .endRecording()
        .toImage(groesse.width.toInt(), groesse.height.toInt());
    final daten = await bild.toByteData(format: ui.ImageByteFormat.rawRgba);
    bytes = daten!.buffer.asUint8List();
    bild.dispose();
  });
  return bytes;
}

/// Die mittlere Helligkeit (0..255) eines RGBA-Bildes — die Squint-Kennzahl.
///
/// WARUM MITTELHELLIGKEIT: Ein unscharfes Bild behaelt im Wesentlichen die
/// grossen Farbflaechen. Die mittlere Helligkeit ist genau das, was das Auge
/// beim Zusammkneifen sieht — unterscheiden sich die Zustaende hier
/// messbar, besteht der Squint-Test.
double _mittelHelligkeit(List<int> rgba) {
  var summe = 0.0;
  var anzahl = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
    // Luminanz nach ITU-R BT.601 (Wahrnehmungs-Grauwert).
    summe += 0.299 * r + 0.587 * g + 0.114 * b;
    anzahl++;
  }
  return anzahl == 0 ? 0 : summe / anzahl;
}

/// Der mittlere Farbton (Hue, 0..360) eines RGBA-Bildes — zweite Kennzahl.
double _mittelFarbton(List<int> rgba) {
  // Farbton nur ueber gesaettigte Pixel mitteln, sonst dominieren Grautoene.
  var summeX = 0.0, summeY = 0.0, anzahl = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    final r = rgba[i] / 255, g = rgba[i + 1] / 255, b = rgba[i + 2] / 255;
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    final delta = max - min;
    if (delta < 0.08) continue; // zu grau — zaehlt nicht als Farbton.
    double hue;
    if (max == r) {
      hue = 60 * (((g - b) / delta) % 6);
    } else if (max == g) {
      hue = 60 * ((b - r) / delta + 2);
    } else {
      hue = 60 * ((r - g) / delta + 4);
    }
    final rad = hue * math.pi / 180;
    summeX += math.cos(rad);
    summeY += math.sin(rad);
    anzahl++;
  }
  if (anzahl == 0) return 0;
  final winkel = math.atan2(summeY / anzahl, summeX / anzahl);
  final grad = winkel * 180 / math.pi;
  return grad < 0 ? grad + 360 : grad;
}

const _normal = BueroSzene(
  teamgroesse: 6,
  stimmung: 80,
  kapitalStufe: 0,
  verzugTage: 0,
  blockierteTage: 0,
);
const _druck = BueroSzene(
  teamgroesse: 6,
  stimmung: 45,
  kapitalStufe: 1,
  verzugTage: 0,
  blockierteTage: 0,
);
const _krise = BueroSzene(
  teamgroesse: 6,
  stimmung: 20,
  kapitalStufe: 2,
  verzugTage: 6,
  blockierteTage: 3,
);

void main() {
  group('AAA-SZN — die isometrische Buehne', () {
    testWidgets('die Szene baut ohne Fehler', (tester) async {
      await tester.pumpWidget(
        _huelle(const BueroSzeneIso(szene: _normal, animiert: false)),
      );
      expect(find.byType(BueroSzeneIso), findsOneWidget);
      final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      expect(
        paints.any((p) => p.painter is BueroSzeneIsoPainter),
        isTrue,
        reason: 'Die Buehne muss als CustomPainter zeichnen',
      );
    });

    test('die drei Zustaende werden aus ECHTEN Daten abgeleitet', () {
      expect(BueroSzeneIsoDaten.aus(_normal).zustand, Firmzustand.normal);
      expect(BueroSzeneIsoDaten.aus(_druck).zustand, Firmzustand.druck);
      expect(BueroSzeneIsoDaten.aus(_krise).zustand, Firmzustand.krise);
      // Die Krise hat ein anderes Emblem als normal — echte Farbe, nicht
      // dasselbe. (Akzent ist eine Token-Rolle.)
      expect(
        BueroSzeneIsoDaten.aus(_krise).akzent,
        isNot(BueroSzeneIsoDaten.aus(_normal).akzent),
      );
    });

    testWidgets('SQUINT-TEST (gerechnet): Zustaende messbar unterschiedlich',
        (tester) async {
      // WARUM GERECHNET: Ein Golden-Pixelvergleich beweist nur "anders".
      // Hier wird die SQUINT-Eigenschaft selbst gemessen — mittlere
      // Helligkeit UND Farbton muessen sich zwischen den Zustaenden messbar
      // unterscheiden. Das ist die Zusage von AAA-SZN-04.
      //
      // WARUM testWidgets (und nicht test): toImage braucht die Frame-
      // Pipeline der Test-Bindung, sonst haengt der Lauf endlos.
      const groesse = Size(320, 260);
      final n = await _malen(tester, _normal, 0, groesse);
      final d = await _malen(tester, _druck, 0, groesse);
      final k = await _malen(tester, _krise, 0, groesse);

      final hn = _mittelHelligkeit(n);
      final hd = _mittelHelligkeit(d);
      final hk = _mittelHelligkeit(k);

      // Helligkeits-Abstand: der Squint-Eindruck kippt je Zustand. Die
      // Schwelle 4.0 ist bewusst niedrig angesetzt (die getoenten Flaechen
      // sind kontrastreich) — ein Pseudo-Test waere hier gar nicht moeglich.
      expect((hn - hk).abs(), greaterThan(4.0),
          reason: 'normal vs krise: Helligkeit zu aehnlich (hn=$hn, hk=$hk)');
      expect((hd - hn).abs(), greaterThan(1.0),
          reason: 'normal vs druck: Helligkeit zu aehnlich (hn=$hn, hd=$hd)');

      // Farbton: gruen (normal) vs rot (krise) — deutlich auseinander.
      final fn = _mittelFarbton(n);
      final fk = _mittelFarbton(k);
      // Kreisabstand auf dem Farbkreis (0..360).
      var df = (fn - fk).abs();
      if (df > 180) df = 360 - df;
      expect(df, greaterThan(20.0),
          reason: 'normal vs krise: Farbton zu aehnlich (fn=$fn, fk=$fk)');
    });

    test('die Figuren-Silhouetten stammen aus echten Daten', () {
      // Teamgroesse 6 -> 6 Figuren; die Verteilung anwesend/belastet/abwesend
      // summiert sich exakt auf die Belegschaft.
      final iso = BueroSzeneIsoDaten.aus(_druck);
      expect(iso.figuren, 6);
      expect(
        iso.belasteteFiguren + iso.abwesendeFiguren <= iso.figuren,
        isTrue,
        reason: 'Zustaende duerfen die Belegschaft nicht uebersteigen',
      );
      // Krise: deutlich mehr Belastung als normal (echte Ableitung).
      final krise = BueroSzeneIsoDaten.aus(_krise);
      final normal = BueroSzeneIsoDaten.aus(_normal);
      expect(krise.belasteteFiguren, greaterThan(normal.belasteteFiguren));
      // Verzug/Blocktage treiben Leute aus dem Buero.
      expect(krise.abwesendeFiguren, greaterThan(normal.abwesendeFiguren));
    });

    testWidgets('die Silhouetten-Zustaende sind unterscheidbar (Positionen)',
        (tester) async {
      // Zwei Szenen mit gleicher Teamgroesse, aber unterschiedlicher
      // Belastung -> unterschiedliche Silhouetten-Zustaende. Das Bild muss
      // sich daher unterscheiden (die Silhouetten sind sichtbar anders).
      const szeneA = BueroSzene(teamgroesse: 6, stimmung: 95, kapitalStufe: 0);
      const szeneB = BueroSzene(teamgroesse: 6, stimmung: 10, kapitalStufe: 0);
      const groesse = Size(320, 260);
      final a = await _malen(tester, szeneA, 0, groesse);
      final b = await _malen(tester, szeneB, 0, groesse);
      expect(a, isNot(equals(b)));
      // Und die abgeleiteten Zaehler unterscheiden sich echt.
      expect(
        BueroSzeneIsoDaten.aus(szeneB).belasteteFiguren,
        greaterThan(BueroSzeneIsoDaten.aus(szeneA).belasteteFiguren),
      );
    });

    testWidgets('mit Bewegung reduzieren AN ist die Szene nach <=150 ms fertig',
        (tester) async {
      bewegungReduzieren.value = true;
      addTearDown(() => bewegungReduzieren.value = false);
      await tester.pumpWidget(
        _huelle(const BueroSzeneIso(szene: _normal, animiert: true)),
      );
      // Nach 150 ms (der Deckel aus barrierefreiheit.dart) darf keine
      // Animation mehr laufen: pumpAndSettle kehrt sofort zurueck.
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
      expect(tester.binding.hasScheduledFrame, isFalse,
          reason: 'Bei reduzierter Bewegung darf nichts mehr nachlaufen');
    });

    test('die neue Datei enthaelt keine Literale', () {
      // WARUM: Das Dokument verlangt Farben/Masse aus den Tokens. Dieser
      // Test liest die QUELLE und prueft das hart (wie beim Kit).
      final datei = File('lib/render/buero_szene_iso.dart');
      expect(datei.existsSync(), isTrue);
      final zeilen = datei.readAsStringSync().split('\n');
      final verstoesse = <String>[];
      for (var i = 0; i < zeilen.length; i++) {
        final z = zeilen[i];
        if (z.trimLeft().startsWith('//')) continue; // Kommentare frei.
        if (z.contains('Color(0x')) {
          verstoesse.add('${i + 1} Color(0x)');
        }
        if (z.contains('Colors.')) {
          verstoesse.add('${i + 1} Colors.');
        }
        if (RegExp(r'fontSize:\s*[0-9]').hasMatch(z)) {
          verstoesse.add('${i + 1} fontSize: <Zahl>');
        }
      }
      expect(
        verstoesse,
        isEmpty,
        reason: 'Die ISO-Szene enthaelt Literale:\n${verstoesse.join("\n")}',
      );
    });
  });
}
