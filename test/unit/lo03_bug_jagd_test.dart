import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/bug_jagd.dart';

void main() {
  group('LO-03: Bug-Jagd (Unit-Tests)', () {
    test(
        'Katalog enthält Fehlersuch-Aufgaben mit Zeilennummern und Erklärungen',
        () {
      expect(BugJagdKatalog.alle.length, greaterThanOrEqualTo(5));

      for (final a in BugJagdKatalog.alle) {
        expect(a.id, isNotEmpty);
        expect(a.titel, isNotEmpty);
        expect(a.code, isNotEmpty);
        expect(a.fehlerZeile, inInclusiveRange(1, a.code.length));
        expect(a.erklaerung, isNotEmpty);
        expect(a.bugTyp, isNotEmpty);
        expect(a.istRichtig(a.fehlerZeile), isTrue);
        expect(a.istRichtig(0), isFalse);
      }
    });

    test('waehleFuerSession liefert deterministisch 3 Aufgaben (SIM-01)', () {
      final s1 = BugJagdKatalog.waehleFuerSession(tag: 3, seed: 'test-seed');
      final s2 = BugJagdKatalog.waehleFuerSession(tag: 3, seed: 'test-seed');

      expect(s1.length, equals(3));
      expect(s1.map((x) => x.id), equals(s2.map((x) => x.id)));

      final s3 = BugJagdKatalog.waehleFuerSession(tag: 4, seed: 'test-seed');
      expect(s3.length, equals(3));
    });

    test('BugJagdErgebnis berechnet Projekt-Abbau und Boni korrekt', () {
      final e1 =
          BugJagdErgebnis.berechne(gefundeneBugs: 2, offeneProjektBugs: 5);
      expect(e1.gefundeneBugs, equals(2));
      expect(e1.projektBugsAbgebaut, equals(2));
      expect(e1.qualitaetsBonus, equals(8));
      expect(e1.moralBonus, equals(10));

      final e2 =
          BugJagdErgebnis.berechne(gefundeneBugs: 3, offeneProjektBugs: 1);
      expect(e2.projektBugsAbgebaut, equals(1));
    });
  });
}
