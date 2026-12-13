// CR-10: Statistik der Code-Raetsel — geloest/versucht, Quote je Thema,
// schwaichstes Thema, Bonus gesamt == Summe der reviewBonus-Buchungen.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_review.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/analyse_daten.dart';

void main() {
  group('CR-10 — RaetselStatistik', () {
    test('Bonus gesamt ist die Summe der reviewBonus-Buchungen', () {
      final eng = EconomyEngine(
        const Balancing(reviewBargeldBonus: true),
        50000,
        90,
      );
      // Zwei Raetsel richtig, eines falsch.
      eng.beantworteRaetsel(
          raetselId: 'CR-001',
          gewaehlt: 0,
          richtig: 0,
          bonus: 250,
          tag: 1,
          titel: 'A');
      eng.beantworteRaetsel(
          raetselId: 'CR-002',
          gewaehlt: 1,
          richtig: 0,
          bonus: 500,
          tag: 2,
          titel: 'B');
      eng.beantworteRaetsel(
          raetselId: 'CR-003',
          gewaehlt: 0,
          richtig: 0,
          bonus: 250,
          tag: 3,
          titel: 'C');

      final summe = eng.ledger
          .where((l) => l.art == LedgerArt.reviewBonus)
          .fold<double>(0, (a, l) => a + l.amount);
      expect(RaetselStatistik.bonusGesamtAus(eng.ledger), summe);
      expect(summe, 500); // 250 (CR-001) + 250 (CR-003); CR-002 war falsch.
    });

    test('geloest/versucht und Quote je Thema', () {
      final themaVon = <String, String>{};
      for (final r in CodeRaetselKatalog.alle) {
        themaVon[r.id] = r.thema;
      }
      final stat = RaetselStatistik.aus(
        beantwortet: {'CR-001', 'CR-002', 'CR-003'},
        geloest: {'CR-001', 'CR-003'},
        bonusGesamt: 500,
        themaVon: (id) => themaVon[id],
      );
      expect(stat.versucht, 3);
      expect(stat.geloest, 2);
      expect(stat.bonusGesamt, 500);
      // Es gibt mindestens ein Thema mit Quote — alle beantworteten Themen.
      expect(stat.quoteJeThema, isNotEmpty);
      // Das schwaichste Thema ist gesetzt (niedrigste Quote).
      expect(stat.schwaichstesThema, isNotNull);
    });

    test('AnalyseDaten liefert die Statistik aus der Firma', () {
      final eng = EconomyEngine(const Balancing(), 50000, 90);
      eng.beantworteRaetsel(
          raetselId: 'CR-001',
          gewaehlt: 0,
          richtig: 0,
          bonus: 250,
          tag: 1,
          titel: 'A');
      final firma = Firma('Test', eng, startKapital: 50000);
      final daten = AnalyseDaten(firma: firma, tag: 2);
      final stat = daten.raetselStatistik;
      expect(stat.geloest, 1);
      expect(stat.versucht, 1);
      expect(stat.bonusGesamt,
          RaetselStatistik.bonusGesamtAus(firma.buchungen.toList()));
    });
  });
}
