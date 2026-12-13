import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/planung_zyklus.dart';

void main() {
  group('Sprint-Review-Teaser (GP-RET-02)', () {
    PlanungsZyklus bau() {
      final plan = ScrumPlan.fuer(90, sprintTage: 10);
      return PlanungsZyklus.starten(plan,
          sprintTage: 10, art: Projektart.software);
    }

    test('teaser nennt den naechsten Sprint, seine Storys und sein Ziel', () {
      final z = bau();
      final t = z.teaser(1);
      expect(t, contains('Nächster Sprint 2'));
      expect(t, contains('Tag 11'));
      expect(t, contains('ziehbar'));
    });

    test('am letzten Sprint kündigt der Teaser das Release an', () {
      final plan = ScrumPlan.fuer(30, sprintTage: 10);
      final z = PlanungsZyklus.starten(plan,
          sprintTage: 10, art: Projektart.software);
      final t = z.teaser(3);
      expect(t, contains('letzte Sprint'));
      expect(t, contains('Release'));
    });

    test('naechsterSprint findet den richtigen Sprint', () {
      final z = bau();
      expect(z.naechsterSprint(1)?.nummer, 2);
      expect(z.naechsterSprint(9), isNull);
    });
  });
}
