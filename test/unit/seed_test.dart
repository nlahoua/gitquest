import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/huerden.dart';

void main() {
  group('Seed-System (GP-LOOP-06)', () {
    test('gleicher Seed ergibt identische Huerden', () {
      for (final t in [5, 10, 15, 20, 25, 30]) {
        final a = HuerdenGenerator.fuer(t, projektTage: 90, seed: 'alpha');
        final b = HuerdenGenerator.fuer(t, projektTage: 90, seed: 'alpha');
        expect(a.length, b.length, reason: 'Tag $t');
        for (var i = 0; i < a.length; i++) {
          expect(a[i].art, b[i].art, reason: 'Tag $t Art');
          expect(a[i].schwere, b[i].schwere, reason: 'Tag $t Schwere');
        }
      }
    });

    test('leerer Seed verhaelt sich wie der Standard (Offset 0)', () {
      for (final t in [5, 10, 15, 20, 27]) {
        final ohne = HuerdenGenerator.fuer(t, projektTage: 90);
        final leer = HuerdenGenerator.fuer(t, projektTage: 90, seed: '');
        expect(ohne.length, leer.length);
        for (var i = 0; i < ohne.length; i++) {
          expect(ohne[i].art, leer[i].art);
          expect(ohne[i].schwere, leer[i].schwere);
        }
      }
    });

    test('Seed aendert die Auswahl, nicht die STRUKTUR (Dichte/Meilensteine)',
        () {
      // Die Tage MIT Huerde sind seed-unabhaengig.
      final tageA = <int>[];
      final tageB = <int>[];
      for (var t = 1; t <= 90; t++) {
        if (HuerdenGenerator.fuer(t, projektTage: 90, seed: 'alpha')
            .isNotEmpty) {
          tageA.add(t);
        }
        if (HuerdenGenerator.fuer(t, projektTage: 90, seed: 'beta')
            .isNotEmpty) {
          tageB.add(t);
        }
      }
      expect(tageA, tageB, reason: 'Huerdenkalender muss seed-stabil sein');
      // Meilensteine bleiben unveraendert (schwere, harte Stoerungen).
      for (final m in HuerdenGenerator.meilensteine) {
        expect(tageA, contains(m), reason: 'Meilenstein $m fehlt');
      }
    });

    test('verschiedene Seeds erzeugen mindestens eine andere Auswahl', () {
      var unterschied = false;
      outer:
      for (var t = 1; t <= 90; t++) {
        final a = HuerdenGenerator.fuer(t, projektTage: 90, seed: 'alpha');
        final b = HuerdenGenerator.fuer(t, projektTage: 90, seed: 'beta');
        for (var i = 0; i < a.length && i < b.length; i++) {
          if (a[i].art != b[i].art || a[i].schwere != b[i].schwere) {
            unterschied = true;
            break outer;
          }
        }
      }
      expect(unterschied, isTrue,
          reason: 'zwei Seeds sollten sich in der Auswahl unterscheiden');
    });

    test('Seed beeinflusst nur den zugelassenen Bereich', () {
      // Ausserhalb der Periode bleibt es leer, egal welcher Seed.
      expect(HuerdenGenerator.fuer(0, projektTage: 90, seed: 'x'), isEmpty);
      expect(HuerdenGenerator.fuer(91, projektTage: 90, seed: 'x'), isEmpty);
    });
  });
}
