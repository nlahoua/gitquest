// OEK-08 + MEC-02 (Review 5): Der NACHTRAG als wirtschaftliche Entscheidung.
//
// Der Kunde will mehr Umfang. ANNEHMEN bringt Geld und kostet Zeit,
// ABLEHNEN kostet nichts ausser Ruf. Beides ist ein echter Handel — keine
// Option gewinnt einfach.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';

void main() {
  group('OEK-08 — die Nachtrags-Entscheidung', () {
    test('sie hat zwei ehrliche Optionen', () {
      final e = EntscheidungsKatalog.nachtrag(10, punkte: 8, preis: 2500);
      expect(e.art, EntscheidungsArt.nachtrag);
      expect(e.optionen.length, 2);
      expect(e.option('annehmen'), isNotNull);
      expect(e.option('ablehnen'), isNotNull);
      for (final o in e.optionen) {
        expect(o.handel.trim(), isNotEmpty);
        expect(o.formel.trim(), isNotEmpty);
      }
    });

    test('annehmen bringt Geld, kostet Zeit und bucht als Kundenabnahme', () {
      final eng = EconomyEngine();
      final tageVor = eng.s.projektTage;
      final e = EntscheidungsKatalog.nachtrag(10, preis: 2500, zusatzTage: 6);
      expect(eng.entscheide(e, 'annehmen'), isTrue);
      expect(eng.s.capital, 12500, reason: '10000 + Nachtrag.');
      expect(eng.s.ergebnisAus(eng.ledger), 2500,
          reason: 'Ein Nachtrag ist ein Kundenvertrag — Erfolg UND Kasse.');
      expect(eng.s.projektTage, tageVor + 6,
          reason: 'Mehr Umfang heisst mehr Zeit.');
      expect(eng.ledger.last.art, LedgerArt.abnahme);
    });

    test('ablehnen laesst die Kasse, kostet aber Ruf', () {
      final eng = EconomyEngine();
      final rufVor = eng.s.reputation;
      final e = EntscheidungsKatalog.nachtrag(10);
      expect(eng.entscheide(e, 'ablehnen'), isTrue);
      expect(eng.s.capital, 10000, reason: 'Kein Geld bewegt sich.');
      expect(eng.s.ergebnisAus(eng.ledger), 0);
      expect(eng.s.reputation, rufVor - 1);
    });

    test('die Wahl ist genau einmal moeglich (Guard)', () {
      final eng = EconomyEngine();
      final e = EntscheidungsKatalog.nachtrag(10);
      expect(eng.entscheide(e, 'annehmen'), isTrue);
      expect(eng.entscheide(e, 'annehmen'), isFalse);
      expect(eng.entscheide(e, 'ablehnen'), isFalse);
    });

    test('Determinismus (SIM-01): gleiche Entscheidung, gleiche Wirkung', () {
      List<double> lauf() {
        final eng = EconomyEngine();
        final e = EntscheidungsKatalog.nachtrag(10, preis: 3000, zusatzTage: 4);
        eng.entscheide(e, 'annehmen');
        return [
          eng.s.capital,
          eng.s.ergebnisAus(eng.ledger),
          eng.s.projektTage.toDouble(),
        ];
      }

      expect(lauf(), lauf());
    });
  });
}
