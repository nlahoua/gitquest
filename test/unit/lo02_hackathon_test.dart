import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/hackathon.dart';

void main() {
  group('LO-02: Hackathon-Wochenende (Unit-Tests)', () {
    test('Katalog enthält vielfältige Prototypen-Projekte', () {
      expect(HackathonKatalog.alle.length, greaterThanOrEqualTo(4));

      for (final p in HackathonKatalog.alle) {
        expect(p.id, isNotEmpty);
        expect(p.titel, isNotEmpty);
        expect(p.beschreibung, isNotEmpty);
        expect(p.teamTandem, isNotEmpty);
        expect(p.punkteErtrag, greaterThan(0));
        expect(p.qualitaetBonus, greaterThan(0));
        expect(p.techDebtAbbau, greaterThan(0));
        expect(p.lernerfolg, isNotEmpty);
      }
    });

    test('vorschlaegeFuerSprint ist deterministisch (SIM-01)', () {
      final v1 =
          HackathonKatalog.vorschlaegeFuerSprint(sprint: 2, seed: 'test-seed');
      final v2 =
          HackathonKatalog.vorschlaegeFuerSprint(sprint: 2, seed: 'test-seed');

      expect(v1.length, equals(2));
      expect(v1[0].id, equals(v2[0].id));
      expect(v1[1].id, equals(v2[1].id));
      expect(v1[0].id, isNot(equals(v1[1].id)));
    });
  });
}
