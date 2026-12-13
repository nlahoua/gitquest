// OEK-04 (Review 5): Insolvenz nach REALEN Gruenden.
//
// WARUM GETRENNT:
//   § 17 InsO (Zahlungsunfaehigkeit) und § 19 InsO (Ueberschuldung) sind
//   eigenstaendige Tatbestaende. Ein Unternehmen kann zahlungsunfaehig sein,
//   obwohl rechnerisch noch Vermoegen da ist — und ueberschuldet, obwohl noch
//   Geld in der Kasse liegt. Der Test nagelt beide Faelle EINZELN fest und
//   sichert zugleich, dass der Gesamt-Tatbestand wirkungsgleich zum frueheren
//   Einzelwert bleibt (die Balancing-Gates duerfen sich nicht verschieben).
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('OEK-04 — Insolvenz nach Gruenden (§ 17 / § 19)', () {
    test('§ 17: leere Kasse macht zahlungsunfaehig', () {
      final s = EngineState(capital: -1);
      expect(s.zahlungsunfaehig, isTrue);
      expect(s.insolvent, isTrue);
      // GRENZE DES HEUTIGEN MODELLS: Es gibt noch keine offenen Forderungen
      // (Aktiva = Kasse + Forderungen folgt erst mit der Doppelbuchung,
      // Phase-1-Gate „Aktiva = Passiva"). Deshalb folgt aus der leeren Kasse
      // hier zugleich die Ueberschuldung — der reine § 17-Fall (kasse arm,
      // aber vermoegend) braucht die Forderungen.
      expect(s.ueberschuldet, isTrue,
          reason: 'Ohne Forderungen folgt § 17 hier auch § 19.');
      expect(s.insolvenzgrund, contains('und'));
    });

    test('§ 19: ueberschuldet trotz gefuellter Kasse (der eigenstaendige Fall)',
        () {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(capital: 1000, debt: 5000);
      expect(eng.s.zahlungsunfaehig, isFalse,
          reason: 'Die Kasse ist gefuellt.');
      expect(eng.s.ueberschuldet, isTrue, reason: 'Schulden > Vermoegen.');
      expect(eng.s.insolvent, isTrue);
      expect(eng.s.insolvenzgrund, contains('19'));
    });

    test('gesund: weder zahlungsunfaehig noch ueberschuldet', () {
      final s = EngineState(capital: 10000);
      expect(s.zahlungsunfaehig, isFalse);
      expect(s.ueberschuldet, isFalse);
      expect(s.insolvent, isFalse);
      expect(s.insolvenzgrund, isNull);
    });

    test('beide Gruende zugleich werden auch so benannt', () {
      final s = EngineState(capital: -100);
      s.setzeFuerEngine(debt: 5000);
      expect(s.zahlungsunfaehig, isTrue);
      expect(s.ueberschuldet, isTrue);
      expect(s.insolvenzgrund, contains('und'));
    });

    test('der Gesamt-Tatbestand bleibt wirkungsgleich (Gates unveraendert)',
        () {
      // insolvent == (kapital - schulden <= 0) fuer alle Vorzeichen — genau
      // die Semantik vor OEK-04. So bleiben b9/b10/b12 unberuehrt.
      for (final capital in [-100.0, 0.0, 100.0, 1000.0]) {
        for (final debt in [0.0, 500.0, 5000.0]) {
          final s = EngineState(capital: capital);
          s.setzeFuerEngine(debt: debt);
          expect(s.insolvent, (capital - debt) <= 0,
              reason: 'kapital=$capital schulden=$debt');
        }
      }
    });
  });
}
