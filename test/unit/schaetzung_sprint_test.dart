import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/schaetzung.dart';

void main() {
  group('Schaetzintervall verengt sich mit der Grundlage (GP-LOOP-01)', () {
    // Vergleichswerte: Umfang x -> gebrauchte Punkte y. Bewusst mit
    // realistischer Streuung (die Punkte sind Klassen, keine Kontinuen).
    List<double> xs(int n) => [for (var i = 0; i < n; i++) 2.0 + i % 6];
    List<double> ys(int n) => [for (var i = 0; i < n; i++) 3.0 + (i % 3) * 2.5];

    test('ohne Grundlage (n < 3) gibt es kein Intervall', () {
      final s0 = Schaetzgenauigkeit.fuer(xNeu: 5, fallbackPunkte: 5);
      expect(s0.beleg, Beleg.ohneGrundlage);
      expect(s0.range, 0);
      expect(s0.hatGrundlage, isFalse);

      final s2 = Schaetzgenauigkeit.fuer(
        xNeu: 5,
        fallbackPunkte: 5,
        xs: xs(2),
        ys: ys(2),
      );
      expect(s2.beleg, Beleg.ohneGrundlage);
      expect(s2.hatGrundlage, isFalse);
    });

    test('mit wachsender Stichprobe sinkt die Intervallbreite', () {
      final breiten = <double>[];
      for (final n in [4, 8, 16, 30]) {
        final s = Schaetzgenauigkeit.fuer(
          xNeu: 5,
          fallbackPunkte: 5,
          xs: xs(n),
          ys: ys(n),
        );
        breiten.add(s.range);
      }
      // Jede groessere Stichprobe darf nicht BREITER werden.
      for (var i = 1; i < breiten.length; i++) {
        expect(breiten[i] <= breiten[i - 1], isTrue,
            reason: 'n-Schritt $i wurde breiter statt enger: $breiten');
      }
    });

    test('der t-Wert faellt monoton mit der Freiheit', () {
      var vorher = double.infinity;
      for (final n in [3, 4, 5, 6, 8, 10, 14, 22, 32]) {
        final t = Schaetzgenauigkeit.tWert(n);
        expect(t <= vorher, isTrue,
            reason: 't($n) stieg gegenueber kleinerem n');
        vorher = t;
      }
      expect(Schaetzgenauigkeit.tWert(3),
          greaterThan(Schaetzgenauigkeit.tWert(30)));
    });

    test('weiter entfernte Anfrage => breiteres Intervall', () {
      final nah = Schaetzgenauigkeit.fuer(
        xNeu: 4,
        fallbackPunkte: 5,
        xs: xs(12),
        ys: ys(12),
      );
      final weit = Schaetzgenauigkeit.fuer(
        xNeu: 40,
        fallbackPunkte: 5,
        xs: xs(12),
        ys: ys(12),
      );
      expect(weit.range, greaterThan(nah.range));
      expect(weit.abstand, greaterThan(nah.abstand));
    });

    test('belastbar erst ab <= 20 % Streuung', () {
      final eng = Schaetzgenauigkeit.fuer(
        xNeu: 4,
        fallbackPunkte: 5,
        xs: xs(30),
        ys: ys(30),
      );
      // Bei sehr grosser Stichprobe und naher Anfrage ist die Streuung klein.
      expect(eng.belastbar, eng.streuung <= 0.20);
    });
  });
}
