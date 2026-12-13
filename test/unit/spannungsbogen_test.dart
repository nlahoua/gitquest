// Tests fuer SP-03 (Spannungsbogen pro Sprint).
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/spannungsbogen.dart';
import 'package:gitquest/core/projektart.dart';

Spannungsbogen _bogen({
  int start = 1,
  int ende = 10,
  required int tag,
  int ziel = 100,
  int geschafft = 0,
  Projektart art = Projektart.software,
}) =>
    Spannungsbogen(
      sprintStart: start,
      sprintEnde: ende,
      tag: tag,
      zielPunkte: ziel,
      geschafftePunkte: geschafft,
      projektart: art,
    );

void main() {
  group('Spannungsbogen — Akt-Grenzen (deterministisch)', () {
    test('erstes Drittel = Aufbau', () {
      expect(_bogen(tag: 1).akt, SprintAkt.aufbau);
      expect(_bogen(tag: 2).akt, SprintAkt.aufbau);
      expect(_bogen(tag: 3).akt, SprintAkt.aufbau);
    });

    test('mittleres Drittel = Krise', () {
      expect(_bogen(tag: 4).akt, SprintAkt.krise);
      expect(_bogen(tag: 6).akt, SprintAkt.krise);
    });

    test('letztes Drittel = Endspurt', () {
      expect(_bogen(tag: 7).akt, SprintAkt.endspurt);
      expect(_bogen(tag: 10).akt, SprintAkt.endspurt);
    });

    test('sehr kurzer Sprint ist immer Endspurt', () {
      expect(_bogen(start: 5, ende: 6, tag: 5).akt, SprintAkt.endspurt);
      expect(_bogen(start: 5, ende: 6, tag: 6).akt, SprintAkt.endspurt);
    });

    test('gleicher Zustand => gleicher Akt (SIM-01)', () {
      expect(_bogen(tag: 5).akt, _bogen(tag: 5).akt);
    });
  });

  group('Spannungsbogen — Countdown', () {
    test('zaehlt die verbleibenden Tage herunter', () {
      expect(_bogen(tag: 1).countdown, 9);
      expect(_bogen(tag: 9).countdown, 1);
      expect(_bogen(tag: 10).countdown, 0);
    });

    test('nach dem Sprint bleibt der Countdown bei 0', () {
      expect(_bogen(tag: 12).countdown, 0);
    });

    test('Fortschritt waechst und bleibt in [0,1]', () {
      expect(_bogen(tag: 1).fortschritt, closeTo(0.1, 1e-9));
      expect(_bogen(tag: 20).fortschritt, 1.0);
    });
  });

  group('Spannungsbogen — Meilenstein/Krise', () {
    test('Meilenstein-Tag ist die Mitte des Sprints', () {
      expect(_bogen(start: 1, ende: 10, tag: 6).meilensteinTag, 6);
    });

    test('Meilenstein-Huerde nur im Krisen-Akt am Mitteltag', () {
      expect(_bogen(tag: 6).meilensteinHeute, isTrue);
      // Aufbau-Tag 3 und Endspurt-Tag 7 tragen sie nicht.
      expect(_bogen(tag: 3).meilensteinHeute, isFalse);
      expect(_bogen(tag: 7).meilensteinHeute, isFalse);
    });

    test('Krisen-Schwelle haengt an Akt und Projektart', () {
      final kriseSoftware = _bogen(tag: 5).krisenSchwelle;
      final kriseMedizin =
          _bogen(tag: 5, art: Projektart.medizinprodukt).krisenSchwelle;
      expect(kriseMedizin, greaterThan(kriseSoftware));
      // Im Endspurt ist die Schwelle strenger als im Aufbau.
      expect(_bogen(tag: 9).krisenSchwelle,
          greaterThan(_bogen(tag: 1).krisenSchwelle));
    });

    test('Krise ueberstanden nur oberhalb der Schwelle', () {
      final grenze = _bogen(tag: 5).krisenSchwelle; // 0.5
      expect(_bogen(tag: 5, geschafft: 50).kriseUeberstanden, isTrue);
      expect(_bogen(tag: 5, geschafft: 49).kriseUeberstanden, isFalse);
      expect(grenze, closeTo(0.5, 1e-9));
    });
  });

  group('Spannungsbogen — Review-Hoehepunkt (Bonus/Abzug)', () {
    test('volle Zielerreichung gibt Bonus und Ruf', () {
      final r = _bogen(tag: 10, geschafft: 100).reviewReaktion();
      expect(r.kapital, greaterThan(0));
      expect(r.reputation, greaterThan(0));
      expect(_bogen(tag: 10, geschafft: 100).zielErreicht, isTrue);
    });

    test('deutlich verfehltes Ziel gibt Abzug', () {
      final r = _bogen(tag: 10, geschafft: 20).reviewReaktion();
      expect(r.kapital, lessThan(0));
      expect(r.reputation, lessThan(0));
    });

    test('die Reaktion faellt monoton mit der Zielerreichung', () {
      final voll = _bogen(tag: 10, geschafft: 100).reviewReaktion().kapital;
      final knapp = _bogen(tag: 10, geschafft: 85).reviewReaktion().kapital;
      final halb = _bogen(tag: 10, geschafft: 60).reviewReaktion().kapital;
      final gerissen = _bogen(tag: 10, geschafft: 10).reviewReaktion().kapital;
      expect(voll, greaterThan(knapp));
      expect(knapp, greaterThan(halb));
      expect(halb, greaterThan(gerissen));
    });

    test('Ziel 0 gilt als erreicht (kein Projekt ohne Ziel-Abzug)', () {
      final b = _bogen(tag: 5, ziel: 0);
      expect(b.zielErreicht, isTrue);
      expect(b.zielerreichung, 1.0);
    });
  });

  group('Spannungsbogen — Indikator', () {
    test('nennt Akt, Countdown und Prozent', () {
      final s = _bogen(tag: 1).indikator;
      expect(s, contains('Aufbau'));
      expect(s, contains('9d'));
      expect(s, contains('%'));
    });
  });
}
