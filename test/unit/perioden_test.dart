// OEK-18 (Review 5): Perioden und Abschluesse.
//
// Ein Ergebnis ueber das GANZE Projekt sagt wenig darueber, WANN es entstand.
// Der Abschluss zerlegt den Verlauf in gleich lange Perioden und weist je
// Periode Ertrag, Aufwand, Ergebnis und den Kassenstand am Periodenende aus.
//
// Der Test nagelt fest:
//   * die Zerlegung in gleich lange Perioden,
//   * dass die Periodensummen das Ganze ergeben (dieselbe Wirkungstabelle),
//   * dass die letzte Periode genau auf dem Kontostand der Engine endet,
//   * Determinismus (SIM-01).
//
// Reine Logik — kein UI, kein Geraet.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenakte.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/spiel/demo_signale.dart';

/// Spielt [tage] Tage mit denselben Signalen wie das Spiel.
EconomyEngine _spiele(int tage) {
  final eng = EconomyEngine();
  for (var tag = 1; tag <= tage; tag++) {
    for (final sig in demoTag(tag)) {
      final ev = toEvent(sig);
      if (ev != null) eng.apply(ev);
    }
    eng.closeDay(tag);
  }
  return eng;
}

void main() {
  group('OEK-18 — Perioden und Abschluesse', () {
    test('ohne Buchungen gibt es keine Perioden', () {
      expect(periodenAus(const [], startKapital: 10000), isEmpty);
    });

    test('der Verlauf wird in gleich lange Perioden zerlegt', () {
      final eng = _spiele(65);
      final perioden = periodenAus(eng.ledger, startKapital: 10000);
      expect(perioden.length, 3,
          reason: '65 Tage bei 30er-Perioden sind 3 Perioden.');
      expect(perioden[0].nummer, 1);
      expect(perioden[0].vonTag, 1);
      expect(perioden[0].bisTag, 30);
      expect(perioden[1].vonTag, 31);
      expect(perioden[1].bisTag, 60);
      expect(perioden[2].vonTag, 61);
      expect(perioden[2].bisTag, 90);
    });

    test('die Periodensummen ergeben das Ganze', () {
      final eng = _spiele(65);
      final perioden = periodenAus(eng.ledger, startKapital: 10000);

      final ertrag = perioden.fold<double>(0, (s, p) => s + p.ertrag);
      final aufwand = perioden.fold<double>(0, (s, p) => s + p.aufwand);
      expect(ertrag - aufwand, closeTo(eng.s.ergebnisAus(eng.ledger), 0.001),
          reason: 'Die Perioden duerfen nichts erfinden und nichts verlieren.');

      // Die letzte Periode endet genau auf dem Kontostand der Engine.
      expect(perioden.last.kasseEnde, closeTo(eng.s.capital, 0.001));
    });

    test('der Kassenstand laeuft von Periode zu Periode fort', () {
      final eng = _spiele(65);
      final perioden = periodenAus(eng.ledger, startKapital: 10000);

      var kasse = 10000.0;
      for (final p in perioden) {
        for (final b in eng.ledger) {
          if (b.day < p.vonTag || b.day > p.bisTag) continue;
          if (wirkungVon(b.art).kasse) kasse += b.amount;
        }
        expect(p.kasseEnde, closeTo(kasse, 0.001),
            reason: 'Periode ${p.nummer}');
      }
    });

    test('eine Periode traegt sich, wenn ihr Ergebnis >= 0 ist', () {
      final eng = _spiele(65);
      for (final p in periodenAus(eng.ledger, startKapital: 10000)) {
        expect(p.traegt, p.ergebnis >= 0);
      }
    });

    test('Determinismus (SIM-01): gleicher Verlauf, gleiche Perioden', () {
      List<double> lauf() {
        final eng = _spiele(50);
        return [
          for (final p in periodenAus(eng.ledger, startKapital: 10000)) ...[
            p.ertrag,
            p.aufwand,
            p.kasseEnde,
          ],
        ];
      }

      expect(lauf(), lauf());
    });
  });
}
