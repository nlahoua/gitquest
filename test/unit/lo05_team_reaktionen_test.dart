import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/team_reaktionen.dart';

void main() {
  group('LO-05: Sprüche und Reaktionen im Team (Unit-Tests)', () {
    test('Katalog enthält Lob- und Trost-Reaktionen aus dem Team', () {
      expect(
          TeamReaktionenKatalog.lobReaktionen.length, greaterThanOrEqualTo(5));
      expect(TeamReaktionenKatalog.trostReaktionen.length,
          greaterThanOrEqualTo(5));

      for (final r in TeamReaktionenKatalog.lobReaktionen) {
        expect(r.istLob, isTrue);
        expect(r.sprecher, isNotEmpty);
        expect(r.sprecherRolle, isNotEmpty);
        expect(r.avatar, isNotEmpty);
        expect(r.spruch, isNotEmpty);
      }

      for (final r in TeamReaktionenKatalog.trostReaktionen) {
        expect(r.istLob, isFalse);
        expect(r.sprecher, isNotEmpty);
        expect(r.sprecherRolle, isNotEmpty);
        expect(r.avatar, isNotEmpty);
        expect(r.spruch, isNotEmpty);
      }
    });

    test('waehleReaktion ist deterministisch (SIM-01)', () {
      final r1 = TeamReaktionenKatalog.waehleReaktion(
        richtig: true,
        raetselId: 'CR-001',
      );
      final r2 = TeamReaktionenKatalog.waehleReaktion(
        richtig: true,
        raetselId: 'CR-001',
      );
      expect(r1.sprecher, equals(r2.sprecher));
      expect(r1.spruch, equals(r2.spruch));

      final rFalsch = TeamReaktionenKatalog.waehleReaktion(
        richtig: false,
        raetselId: 'CR-001',
      );
      expect(rFalsch.istLob, isFalse);
    });

    test('waehleReaktion bevorzugt übergebenen Sprecher', () {
      final r = TeamReaktionenKatalog.waehleReaktion(
        richtig: true,
        raetselId: 'CR-099',
        bevorzugterSprecher: 'Robin',
      );
      expect(r.sprecher, equals('Robin'));
    });
  });
}
