import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/achievements.dart';

void main() {
  group('Achievement-Katalog (GP-RET-05)', () {
    test('leerer Zustand erfuellt keine Auszeichnung', () {
      final stand = AchievementStand();
      expect(stand.pruefe(const AchievementZustand()), isEmpty);
      expect(stand.hatEtwas, isFalse);
    });

    test('erste Lieferung wird genau EINMAL verliehen', () {
      final stand = AchievementStand();
      const z = AchievementZustand(verkaufteLieferungen: 1);
      final erste = stand.pruefe(z);
      expect(erste.map((a) => a.id), contains('erste-lieferung'));
      // Zweite Pruefung mit gleichem Zustand: nichts Neues.
      expect(stand.pruefe(z), isEmpty);
    });

    test('mehrere Bedingungen koennen gleichzeitig greifen', () {
      final stand = AchievementStand();
      final neu = stand.pruefe(const AchievementZustand(
        verkaufteLieferungen: 3,
        gemergtePrs: 12,
        abgeschlosseneSprints: 1,
        kapital: 6000,
      ));
      final ids = neu.map((a) => a.id).toSet();
      expect(
          ids,
          containsAll(
              ['erste-lieferung', 'serien-shipper', 'sprint-eins', 'polster']));
    });

    test('Disziplin verlangt drei Sprints OHNE uebersprungene Zeremonie', () {
      final stand = AchievementStand();
      final mitSprung = stand.pruefe(const AchievementZustand(
        abgeschlosseneSprints: 3,
        uebersprungeneZeremonien: 1,
      ));
      expect(mitSprung.map((a) => a.id), isNot(contains('disziplin')));

      final ohneSprung = stand.pruefe(const AchievementZustand(
        abgeschlosseneSprints: 3,
        uebersprungeneZeremonien: 0,
      ));
      expect(ohneSprung.map((a) => a.id), contains('disziplin'));
    });

    test('Serialisierung erhaelt die verliehenen IDs', () {
      final stand = AchievementStand();
      stand.pruefe(const AchievementZustand(kapital: 5001, reputation: 71));
      final wieder = AchievementStand.aus(stand.serialisiere());
      expect(
          wieder
              .pruefe(const AchievementZustand(kapital: 5001, reputation: 71)),
          isEmpty);
      expect(wieder.verliehen, containsAll(['polster', 'ruf']));
    });

    test('alle() liefert Katalog-Reihenfolge', () {
      final stand = AchievementStand();
      const z = AchievementZustand(
        verkaufteLieferungen: 1,
        projektErreicht: true,
      );
      final alle = stand.alle(z).map((a) => a.id).toList();
      expect(
          alle.indexOf('erste-lieferung'), lessThan(alle.indexOf('release')));
    });
  });
}
