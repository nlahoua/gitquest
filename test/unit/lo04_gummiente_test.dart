import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/gummiente.dart';

void main() {
  group('LO-04: Gummiente fragen (Unit-Tests)', () {
    test('Gummiente enthält humorvolle Denkanstöße zur Selbsthilfe', () {
      expect(Gummiente.sprueche.length, greaterThanOrEqualTo(5));

      for (final spruch in Gummiente.sprueche) {
        expect(spruch, startsWith('Quak!'));
        expect(spruch.length, greaterThan(20));
      }
    });

    test('tippFuerAufgabe ist deterministisch (SIM-01)', () {
      final t1 =
          Gummiente.tippFuerAufgabe(raetselId: 'CR-001', thema: 'Listen');
      final t2 =
          Gummiente.tippFuerAufgabe(raetselId: 'CR-001', thema: 'Listen');
      expect(t1, equals(t2));
      expect(t1, startsWith('Quak!'));
    });

    test('tippFuerAufgabe reagiert auf spezifische Themen', () {
      final listTipp =
          Gummiente.tippFuerAufgabe(raetselId: 'CR-010', thema: 'Listen');
      expect(listTipp.toLowerCase(), contains('liste'));

      final gitTipp =
          Gummiente.tippFuerAufgabe(raetselId: 'CR-020', thema: 'Git Flow');
      expect(gitTipp.toLowerCase(), contains('git'));
    });
  });
}
