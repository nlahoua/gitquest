// CR-04/CR-05/CR-06/CR-07: Takt, Bonus, Buchung, Schwierigkeit.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_review.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('CR-06 — Bonushöhe', () {
    test('Bonus = Stufenfaktor x Basis, Basis = 1/4 Personalkosten auf 50', () {
      // Personalkosten 1000/Tag -> Basis 250 -> Stufe 1 = 250.
      expect(reviewBonusBetrag(stufe: 1, tagesPersonalkosten: 1000), 250);
      expect(reviewBonusBetrag(stufe: 2, tagesPersonalkosten: 1000), 500);
      expect(reviewBonusBetrag(stufe: 3, tagesPersonalkosten: 1000), 750);
    });

    test('Rundung auf 50', () {
      // 1100/4 = 275 -> gerundet auf 300.
      expect(reviewBonusBetrag(stufe: 1, tagesPersonalkosten: 1100), 300);
      // 1200/4 = 300 -> gerundet auf 300.
      expect(reviewBonusBetrag(stufe: 1, tagesPersonalkosten: 1200), 300);
    });
  });

  group('CR-04 — Takt', () {
    test('nie mehr als eine Anfrage pro Tag und drei pro Sprint', () {
      final merged = [for (var t = 1; t <= 30; t++) t]; // jeden Tag ein Merge
      final tage = reviewAnfrageTage(mergedTage: merged, sprintTage: 10);
      // Pro Tag hoechstens eine: die Liste ist eindeutig.
      expect(tage.toSet().length, tage.length);
      // Pro Sprint (10 Tage) hoechstens drei.
      for (final tag in tage) {
        final sprint = tag ~/ 10;
        final imSprint = tage.where((t) => t ~/ 10 == sprint).length;
        expect(imSprint, lessThanOrEqualTo(3), reason: 'Sprint $sprint');
      }
    });
  });

  group('CR-05 — Antwort und Bonus-Buchung', () {
    test(
        'richtig bucht genau einmal den Betrag; falsch bucht nichts; '
        'zweiter Versuch unmöglich', () {
      final eng = EconomyEngine(
        const Balancing(reviewBargeldBonus: true),
        50000,
        90,
      );
      final vorher = eng.s.capital;

      // Falsch: kein Geld.
      eng.beantworteRaetsel(
        raetselId: 'CR-001',
        gewaehlt: 1,
        richtig: 0,
        bonus: 250,
        tag: 1,
        titel: 'Variablen',
      );
      expect(eng.s.capital, vorher);

      // Zweiter Versuch auf dasselbe Raetsel: nicht möglich.
      final nochmal = eng.beantworteRaetsel(
        raetselId: 'CR-001',
        gewaehlt: 0,
        richtig: 0,
        bonus: 250,
        tag: 1,
        titel: 'Variablen',
      );
      expect(nochmal, isFalse);
      expect(eng.s.capital, vorher);

      // Ein NEUES Raetsel, richtig: genau einmal der Bonus.
      final ok = eng.beantworteRaetsel(
        raetselId: 'CR-002',
        gewaehlt: 0,
        richtig: 0,
        bonus: 250,
        tag: 2,
        titel: 'Listen',
      );
      expect(ok, isTrue);
      expect(eng.s.capital, vorher + 250);
      expect(
        eng.ledger.where((l) => l.art == LedgerArt.reviewBonus).length,
        1,
      );
    });
  });

  group('CR-07 — Schwierigkeit', () {
    test('drei richtige heben, zwei falsche senken', () {
      final s = RaetselStufe(1);
      s.meldeAntwort(richtig: true);
      s.meldeAntwort(richtig: true);
      expect(s.stufe, 1); // noch nicht drei
      s.meldeAntwort(richtig: true);
      expect(s.stufe, 2); // drei in Folge -> Stufe 2

      s.meldeAntwort(richtig: false);
      expect(s.stufe, 2);
      s.meldeAntwort(richtig: false);
      expect(s.stufe, 1); // zwei falsch in Folge -> Stufe 1
    });

    test('Stufe bleibt in [1, 3]', () {
      final s = RaetselStufe(3);
      for (var i = 0; i < 10; i++) {
        s.meldeAntwort(richtig: true);
      }
      expect(s.stufe, 3);
      for (var i = 0; i < 10; i++) {
        s.meldeAntwort(richtig: false);
      }
      expect(s.stufe, 1);
    });
  });
}
