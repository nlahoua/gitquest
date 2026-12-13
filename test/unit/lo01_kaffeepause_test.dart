import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/kaffeepause.dart';

void main() {
  group('LO-01: Kaffeepause (Unit-Tests)', () {
    test('Katalog enthält humorvolle Momente mit Sprechern und Optionen', () {
      expect(KaffeepauseKatalog.alle.length, greaterThanOrEqualTo(5));

      for (final m in KaffeepauseKatalog.alle) {
        expect(m.id, isNotEmpty);
        expect(m.titel, isNotEmpty);
        expect(m.sprecher, isNotEmpty);
        expect(m.sprecherRolle, isNotEmpty);
        expect(m.dialog, isNotEmpty);
        expect(m.frage, isNotEmpty);
        expect(m.optionen.length, equals(3));
        expect(m.besteOption, inInclusiveRange(0, 2));
        expect(m.pointe, isNotEmpty);
        expect(m.moralBonus, greaterThan(0));
      }
    });

    test('waehleFuerTag ist deterministisch (SIM-01)', () {
      final m1 = KaffeepauseKatalog.waehleFuerTag(tag: 3, seed: 'test-seed');
      final m2 = KaffeepauseKatalog.waehleFuerTag(tag: 3, seed: 'test-seed');
      expect(m1.id, equals(m2.id));
      expect(m1.titel, equals(m2.titel));

      final m3 = KaffeepauseKatalog.waehleFuerTag(tag: 4, seed: 'test-seed');
      expect(m3.id, isNotEmpty);
    });

    test('darfKaffeepauseMachen verhindert mehrfache Pausen am selben Tag', () {
      final gemachteTage = {1, 3, 5};
      expect(
        KaffeepauseKatalog.darfKaffeepauseMachen(
          aktuellerTag: 2,
          gemachteTage: gemachteTage,
        ),
        isTrue,
      );
      expect(
        KaffeepauseKatalog.darfKaffeepauseMachen(
          aktuellerTag: 3,
          gemachteTage: gemachteTage,
        ),
        isFalse,
      );
    });
  });
}
