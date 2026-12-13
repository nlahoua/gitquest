// Tests fuer die Schaetzung — die Regression der Folie, im Spiel.
//
// Der Test prueft die FORMEL, nicht nur das Ergebnis: dass die Breite des
// Intervalls mit der Entfernung waechst (x_k - x)^2, dass mehr
// Vergleichswerte es verengen, und dass ohne Grundlage gar kein
// Intervall entsteht. Genau diese drei Aussagen sind der Inhalt der Folie.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/schaetzung.dart';

void main() {
  group('tWert — die feste Naherung ist monoton', () {
    test('mehr Freiheitsgrade ergeben einen kleineren t-Wert', () {
      var vorher = double.infinity;
      for (final n in [3, 4, 5, 6, 8, 10, 14, 22, 40]) {
        final t = Schaetzgenauigkeit.tWert(n);
        expect(t, lessThanOrEqualTo(vorher),
            reason: 't muss mit n sinken (n=$n)');
        vorher = t;
      }
    });

    test('bei n=3 ist der t-Wert gross, ab 30 naehert er sich 2', () {
      expect(Schaetzgenauigkeit.tWert(3), greaterThan(4));
      expect(Schaetzgenauigkeit.tWert(40), closeTo(2.02, 0.01));
    });

    test('der t-Wert ist deterministisch (SIM-01)', () {
      expect(Schaetzgenauigkeit.tWert(7), Schaetzgenauigkeit.tWert(7));
    });
  });

  group('ohne Grundlage — der Zustand, den das Review bestraft', () {
    test('ohne Vergleichswerte entsteht kein Intervall', () {
      final s = Schaetzgenauigkeit.fuer(xNeu: 500, fallbackPunkte: 8);
      expect(s.beleg, Beleg.ohneGrundlage);
      expect(s.range, 0);
      expect(s.hatGrundlage, isFalse);
      expect(s.stichproben, 0);
    });

    test('zwei Vergleichswerte reichen nicht fuer eine Regression', () {
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 500,
        fallbackPunkte: 8,
        xs: [100, 200],
        ys: [3, 5],
      );
      expect(s.beleg, Beleg.ohneGrundlage);
      expect(s.range, 0);
    });

    test('der Punktwert bleibt in jedem Fall der Aufrufwert', () {
      final s = Schaetzgenauigkeit.fuer(xNeu: 999, fallbackPunkte: 5);
      expect(s.punkte, 5);
      expect(s.text, contains('5 P'));
    });
  });

  group('die Formel der Folie', () {
    /// Eine Stichprobe mit klarer Gerade: y ~ 0.01 * x (100 Zeilen -> 1).
    /// Mit etwas Streuung, sonst waere die Restvarianz 0.
    final xs = [100.0, 200.0, 300.0, 400.0, 500.0, 600.0];
    final ys = [1.1, 2.0, 2.9, 4.1, 5.0, 6.1];

    test('mit genug Grundlage entsteht ein Intervall', () {
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: xs,
        ys: ys,
      );
      expect(s.hatGrundlage, isTrue);
      expect(s.range, greaterThan(0));
      expect(s.stichproben, 6);
      expect(s.unten, lessThan(s.punkte));
      expect(s.oben, greaterThan(s.punkte));
    });

    test('eine weiter entfernte Anfrage hat das BREITERE Intervall', () {
      final nah = Schaetzgenauigkeit.fuer(
        xNeu: 350, // nah am Mittel (350)
        fallbackPunkte: 5,
        xs: xs,
        ys: ys,
      );
      final weit = Schaetzgenauigkeit.fuer(
        xNeu: 5000, // weit weg von allem
        fallbackPunkte: 5,
        xs: xs,
        ys: ys,
      );
      expect(weit.range, greaterThan(nah.range),
          reason: '(x_k - x)^2 im Nenner: je weiter, desto breiter');
      expect(weit.abstand, greaterThan(nah.abstand));
    });

    test('mehr Vergleichswerte verengen das Intervall', () {
      final wenige = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: [100.0, 300.0, 500.0],
        ys: [1.1, 2.9, 5.0],
      );
      final viele = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: xs,
        ys: ys,
      );
      expect(viele.range, lessThan(wenige.range),
          reason: '1/n und der t-Wert sinken mit n');
    });

    test('die Breite stimmt mit der Formel ueberein', () {
      // Nachrechnen von Hand: t * s * WURZEL(1 + 1/n + abstand)
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: xs,
        ys: ys,
      );
      final n = xs.length;
      final mx = xs.reduce((a, b) => a + b) / n;
      final my = ys.reduce((a, b) => a + b) / n;
      var sxy = 0.0, sxx = 0.0;
      for (var i = 0; i < n; i++) {
        sxy += (xs[i] - mx) * (ys[i] - my);
        sxx += math.pow(xs[i] - mx, 2).toDouble();
      }
      final b1 = sxy / sxx;
      final b0 = my - b1 * mx;
      var ss = 0.0;
      for (var i = 0; i < n; i++) {
        final r = ys[i] - (b0 + b1 * xs[i]);
        ss += r * r;
      }
      final varianz = ss / (n - 2);
      final sigma = math.sqrt(varianz);
      final abstand = math.pow(350 - mx, 2).toDouble() / sxx;
      final erwartet =
          Schaetzgenauigkeit.tWert(n) * sigma * math.sqrt(1 + 1 / n + abstand);
      expect(s.range, closeTo(erwartet, 0.001));
    });

    test('die Restvarianz verschwindet bei perfekter Gerade', () {
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: [100.0, 200.0, 300.0, 400.0],
        ys: [1.0, 2.0, 3.0, 4.0], // exakt y = 0.01x
      );
      expect(s.range, 0);
      expect(s.beleg, Beleg.gemessen);
    });
  });

  group('Beleg — die Abstufung ist die Lehre', () {
    test('viele passende Werte ergeben "gemessen"', () {
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: [100.0, 200.0, 300.0, 400.0, 500.0, 600.0],
        ys: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0],
      );
      expect(s.beleg, Beleg.gemessen);
      expect(s.belastbar, isTrue);
    });

    test('wenige Werte ergeben "geschaetzt"', () {
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: [100.0, 300.0, 500.0],
        ys: [1.1, 2.9, 5.2],
      );
      expect(s.beleg, Beleg.geschaetzt);
    });

    test('der Text nennt Punkte und Breite', () {
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 350,
        fallbackPunkte: 5,
        xs: [100.0, 200.0, 300.0, 400.0, 500.0, 600.0],
        ys: [1.1, 2.0, 2.9, 4.1, 5.0, 6.1],
      );
      expect(s.text, contains('5 P'));
      expect(s.text, contains('\u00b1'));
      expect(s.toString(), contains(s.beleg.bezeichnung));
    });

    test('ohne Grundlage ist das Intervall nicht belastbar', () {
      final s = Schaetzgenauigkeit.fuer(xNeu: 500, fallbackPunkte: 8);
      expect(s.hatGrundlage, isFalse);
    });
  });

  group('Determinismus (SIM-01)', () {
    test('zweimal dieselbe Anfrage ergibt dieselbe Schaetzung', () {
      Schaetzung mach() => Schaetzgenauigkeit.fuer(
            xNeu: 420,
            fallbackPunkte: 5,
            xs: [100.0, 200.0, 300.0, 400.0, 500.0],
            ys: [1.2, 2.1, 2.8, 4.2, 5.1],
          );
      final a = mach(), b = mach();
      expect(a.range, b.range);
      expect(a.beleg, b.beleg);
      expect(a.abstand, b.abstand);
    });
  });
}
