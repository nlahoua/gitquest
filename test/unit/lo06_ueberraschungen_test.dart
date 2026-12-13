import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/ueberraschungen.dart';

void main() {
  group('LO-06: Kleine Überraschungen (Unit-Tests)', () {
    test('Katalog enthält humorvolle Easter Eggs und Überraschungen', () {
      expect(UeberraschungsKatalog.alle.length, greaterThanOrEqualTo(3));

      for (final u in UeberraschungsKatalog.alle) {
        expect(u.id, isNotEmpty);
        expect(u.titel, isNotEmpty);
        expect(u.symbol, isNotEmpty);
        expect(u.nachricht, isNotEmpty);
        expect(u.belohnungText, isNotEmpty);
        expect(u.stimmungsBonus, greaterThan(0));
      }
    });

    test('fuerTag liefert deterministisch eine Überraschung (SIM-01)', () {
      final u1 = UeberraschungsKatalog.fuerTag(3, 'test-seed');
      final u2 = UeberraschungsKatalog.fuerTag(3, 'test-seed');
      expect(u1.id, equals(u2.id));
      expect(u1.titel, equals(u2.titel));

      final u3 = UeberraschungsKatalog.fuerTag(4, 'test-seed');
      expect(u3.id, isNotEmpty);
    });

    test('nachId findet spezifische Überraschung', () {
      final u = UeberraschungsKatalog.nachId('ueb-pflanze');
      expect(u.titel, contains('Büropflanze'));
      expect(u.symbol, '🌱');
    });
  });
}
