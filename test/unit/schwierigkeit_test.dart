import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('Schwierigkeits-Stufen (GP-LOOP-11)', () {
    test('es gibt genau drei Stufen mit Beschreibung', () {
      expect(Schwierigkeit.values.length, 3);
      for (final s in Schwierigkeit.values) {
        expect(s.bezeichnung.isNotEmpty, isTrue);
        expect(s.beschreibung.length, greaterThan(15));
      }
    });

    test('das Startkapital sinkt von leicht zu hart', () {
      final leicht = Balancing.startKapitalFuer(Schwierigkeit.leicht);
      final standard = Balancing.startKapitalFuer(Schwierigkeit.standard);
      final hart = Balancing.startKapitalFuer(Schwierigkeit.hart);
      expect(leicht, greaterThan(standard));
      expect(standard, greaterThan(hart));
    });

    test('die Huerrendichte steigt von leicht zu hart', () {
      final leicht = Balancing.huerdenDichteFuer(Schwierigkeit.leicht);
      final standard = Balancing.huerdenDichteFuer(Schwierigkeit.standard);
      final hart = Balancing.huerdenDichteFuer(Schwierigkeit.hart);
      expect(leicht, lessThan(standard));
      expect(standard, lessThan(hart));
      expect(standard, 1.0, reason: 'Standard ist der Bezugspunkt');
    });

    test('die Fixkosten steigen von leicht zu hart', () {
      expect(Balancing.fuer(Schwierigkeit.leicht).tagesFixkosten,
          lessThan(Balancing.fuer(Schwierigkeit.standard).tagesFixkosten));
      expect(Balancing.fuer(Schwierigkeit.standard).tagesFixkosten,
          lessThan(Balancing.fuer(Schwierigkeit.hart).tagesFixkosten));
    });

    test('der Zins steigt von leicht zu hart', () {
      expect(Balancing.fuer(Schwierigkeit.leicht).techDebtZins,
          lessThan(Balancing.fuer(Schwierigkeit.standard).techDebtZins));
      expect(Balancing.fuer(Schwierigkeit.standard).techDebtZins,
          lessThan(Balancing.fuer(Schwierigkeit.hart).techDebtZins));
    });

    test('Standard entspricht dem abgestimmten Default-Balancing', () {
      expect(Balancing.fuer(Schwierigkeit.standard).tagesFixkosten,
          const Balancing().tagesFixkosten);
    });
  });
}
