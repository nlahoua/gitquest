// OEK-13 (Review 5): Der nachvollziehbare Firmenwert.
//
// ZWEI Werte statt einer Formel: die SUBSTANZ (Eigenkapital) und der ERTRAG
// (Ergebnis der letzten Periode, auf ein Jahr hochgerechnet). Der Firmenwert
// ist die SPANNE — unten die Substanz, oben der Ertrag.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenakte.dart';

void main() {
  group('OEK-13 — der Firmenwert', () {
    test('ohne Buchungen ist er die Substanz, der Ertrag ist null', () {
      final f = Firmenwert.aus(buchungen: const [], eigenkapital: 12000);
      expect(f.substanzwert, 12000);
      expect(f.ertragswert, 0);
      expect(f.periodenErgebnis, 0);
      expect(f.unten, 0);
      expect(f.oben, 12000);
    });

    test('der Ertrag ist das Ergebnis der letzten Periode, hochgerechnet', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(40, EventType.featureMerged, 'F', 3));

      // 30 Tage Fenster (Tag 11..40): nur der Merge zaehlt.
      final weit = Firmenwert.aus(
        buchungen: eng.ledger,
        eigenkapital: eng.s.eigenkapital,
        periodenTage: 30,
        jahresTage: 360,
      );
      final ergebnis = eng.s.ergebnisAus(eng.ledger);
      expect(ergebnis, greaterThan(0));
      expect(weit.periodenErgebnis, closeTo(ergebnis, 0.001));
      expect(weit.ertragswert, closeTo(ergebnis * 12, 0.001),
          reason: '30 Tage auf 360 Tage hochgerechnet = x12.');

      // Enges Fenster (nur Tag 40): derselbe Ertrag, aber anders hochgerechnet.
      final eng2 = Firmenwert.aus(
        buchungen: eng.ledger,
        eigenkapital: eng.s.eigenkapital,
        periodenTage: 1,
        jahresTage: 360,
      );
      expect(eng2.ertragswert, closeTo(ergebnis * 360, 0.001));
    });

    test('alte Buchungen fallen aus dem Fenster', () {
      final eng = EconomyEngine();
      // Ertrag an Tag 1, eine Kostenbuchung an Tag 40 (setzt den letzten Tag).
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Alt', 3));
      eng.apply(const SimEvent(40, EventType.ciRed, 'Neu', 1));

      final f = Firmenwert.aus(
        buchungen: eng.ledger,
        eigenkapital: eng.s.eigenkapital,
        periodenTage: 5, // Tag 36..40
      );
      expect(f.periodenErgebnis, lessThan(0),
          reason: 'Im Fenster liegt nur der CI-Ausfall (Kosten).');
    });

    test('die Spanne nennt unten, oben und die Mitte', () {
      final f = Firmenwert.aus(buchungen: const [], eigenkapital: -500);
      expect(f.substanzwert, -500);
      expect(f.unten, lessThanOrEqualTo(f.mitte));
      expect(f.mitte, lessThanOrEqualTo(f.oben));
    });

    test('der Ertrag traegt die Substanz — oder nicht', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(30, EventType.featureMerged, 'F', 3));
      final traegt = Firmenwert.aus(
        buchungen: eng.ledger,
        eigenkapital: 0, // keine Substanz: alles kommt aus dem Ertrag
        periodenTage: 30,
      );
      expect(traegt.ertragstraegt, isTrue);
    });

    test('Determinismus (SIM-01): gleiche Buchungen, gleicher Wert', () {
      Firmenwert lauf() {
        final eng = EconomyEngine();
        eng.apply(const SimEvent(10, EventType.featureMerged, 'F', 3));
        eng.apply(const SimEvent(20, EventType.ciRed, 'C', 1));
        return Firmenwert.aus(
          buchungen: eng.ledger,
          eigenkapital: eng.s.eigenkapital,
        );
      }

      final a = lauf();
      final b = lauf();
      expect(a.substanzwert, b.substanzwert);
      expect(a.ertragswert, b.ertragswert);
    });
  });
}
