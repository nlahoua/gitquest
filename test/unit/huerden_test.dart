// Tests: Huerden — unerwartete Ereignisse erschweren den Projektverlauf.
//
// Quellenbezug: Dawson, "Twenty Dirty Tricks to Train Software Engineers".
// Die Tests pruefen nicht die Texte, sondern die MECHANIK:
//  - Huerden treten deterministisch auf (SIM-01)
//  - sie kosten Geld und druecken die Kennzahlen
//  - gute Qualitaet daempft die Kosten (Fairness, Gegenmassnahme)
//  - schwere Huerden kosten Arbeitstage
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';

void main() {
  group('Huerden-Generator — deterministisch und dicht genug', () {
    test('gleicher Tag liefert immer dieselben Huerden (SIM-01)', () {
      final a = HuerdenGenerator.fuer(45);
      final b = HuerdenGenerator.fuer(45);
      expect(a.length, b.length);
      for (int i = 0; i < a.length; i++) {
        expect(a[i].art, b[i].art);
        expect(a[i].schwere, b[i].schwere);
      }
    });

    test('ausserhalb des Quartals gibt es keine Huerden', () {
      expect(HuerdenGenerator.fuer(0), isEmpty);
      expect(HuerdenGenerator.fuer(91), isEmpty);
      expect(HuerdenGenerator.fuer(-3), isEmpty);
    });

    test('Meilensteine treffen immer', () {
      for (final t in HuerdenGenerator.meilensteine) {
        expect(
          HuerdenGenerator.fuer(t),
          isNotEmpty,
          reason: 'Meilenstein T$t muss eine Huerde tragen',
        );
      }
    });

    test('Huerden sind selten genug, um nicht zu ermueden', () {
      var tageMitHuerde = 0;
      for (int t = 1; t <= 90; t++) {
        if (HuerdenGenerator.fuer(t).isNotEmpty) tageMitHuerde++;
      }
      // Spuerbar, aber nicht Dauerzustand: zwischen 15 % und 60 % der Tage.
      expect(tageMitHuerde, greaterThan(13));
      expect(tageMitHuerde, lessThan(54));
    });

    test('jede Huerde traegt Warum und Lektion (Lerneffekt)', () {
      for (int t = 1; t <= 90; t++) {
        for (final h in HuerdenGenerator.fuer(t)) {
          expect(h.warum, isNotEmpty);
          expect(h.lektion, isNotEmpty);
          expect(h.titel, isNotEmpty);
        }
      }
    });

    test('alle Huerden-Arten werden im Quartal verwendet', () {
      final arten = <HuerdenArt>{};
      for (int t = 1; t <= 90; t++) {
        for (final h in HuerdenGenerator.fuer(t)) {
          arten.add(h.art);
        }
      }
      // Jede Art aus dem Katalog soll vorkommen, sonst ist sie totes Gewicht.
      for (final a in HuerdenArt.values) {
        expect(arten, contains(a), reason: 'Huerdenart $a fehlt im Verlauf');
      }
    });
  });

  group('Huerden — Wirkung auf die Engine', () {
    test('eine Huerde kostet Geld', () {
      final e = EconomyEngine();
      final vorher = e.s.capital;
      final h = HuerdenKatalog.baue(
        10,
        HuerdenArt.unklareSpezifikation,
        HuerdenSchwere.leicht,
      );
      e.wendeHuerdeAn(h);
      expect(e.s.capital, lessThan(vorher));
      expect(e.s.huerden, 1);
    });

    test('die Kosten stehen mit Formel im Hauptbuch', () {
      final e = EconomyEngine();
      final h = HuerdenKatalog.baue(
        10,
        HuerdenArt.systemLangsam,
        HuerdenSchwere.leicht,
      );
      e.wendeHuerdeAn(h);
      final buchung = e.ledger.last;
      expect(buchung.cause, contains('Hürde'));
      expect(buchung.cause, contains('Builds werden langsam'));
      expect(buchung.formula, isNotEmpty);
      expect(buchung.amount, lessThan(0));
    });

    test('hoehere Schwere kostet mehr', () {
      final leicht = EconomyEngine();
      final schwer = EconomyEngine();
      leicht.wendeHuerdeAn(
        HuerdenKatalog.baue(5, HuerdenArt.umbau, HuerdenSchwere.leicht),
      );
      schwer.wendeHuerdeAn(
        HuerdenKatalog.baue(5, HuerdenArt.umbau, HuerdenSchwere.schwer),
      );
      final lKosten = leicht.ledger.last.amount.abs();
      final sKosten = schwer.ledger.last.amount.abs();
      expect(sKosten, greaterThan(lKosten));
    });

    test('gute Qualitaet daempft die Kosten (Gegenmassnahme)', () {
      // Zwei Firmen, gleiche Huerde — nur die Qualitaet unterscheidet sich.
      final gut = EconomyEngine();
      final schlecht = EconomyEngine();
      gut.s.setzeFuerEngine(quality: 95);
      schlecht.s.setzeFuerEngine(quality: 20);
      Huerde h() => HuerdenKatalog.baue(
            10,
            HuerdenArt.wechselndeAnforderung,
            HuerdenSchwere.mittel,
          );
      gut.wendeHuerdeAn(h());
      schlecht.wendeHuerdeAn(h());
      expect(
        gut.ledger.last.amount.abs(),
        lessThan(schlecht.ledger.last.amount.abs()),
      );
    });

    test('Umbau erzeugt einen offenen Bug (Wissensverlust)', () {
      final e = EconomyEngine();
      final vorher = e.s.openBugs;
      e.wendeHuerdeAn(
        HuerdenKatalog.baue(45, HuerdenArt.umbau, HuerdenSchwere.schwer),
      );
      expect(e.s.openBugs, greaterThan(vorher));
    });

    test('Plattformwechsel erzeugt Tech-Debt', () {
      final e = EconomyEngine();
      // OEK-05: Portierung baut TECHNISCHE Schuld auf (Kennzahl), keine
      // Finanzschuld.
      final vorher = e.s.techDebt;
      e.wendeHuerdeAn(
        HuerdenKatalog.baue(
            74, HuerdenArt.plattformwechsel, HuerdenSchwere.schwer),
      );
      expect(e.s.techDebt, greaterThan(vorher));
      expect(e.s.debt, 0, reason: 'Keine Finanzschuld durch eine Portierung.');
    });

    test('Hardware-Ausfall drueckt die Reputation', () {
      final e = EconomyEngine();
      final vorher = e.s.reputation;
      e.wendeHuerdeAn(
        HuerdenKatalog.baue(
            20, HuerdenArt.hardwareAusfall, HuerdenSchwere.mittel),
      );
      expect(e.s.reputation, lessThan(vorher));
    });

    test('schwere Huerde blockiert den Tag und kostet einen Arbeitstag', () {
      final e = EconomyEngine();
      expect(e.s.blockiert, isFalse);
      e.wendeHuerdeAn(
        HuerdenKatalog.baue(88, HuerdenArt.datenverlust, HuerdenSchwere.schwer),
      );
      expect(e.s.blockiert, isTrue);
      expect(e.s.verloreneTage, 0);
      // Tagesabschluss loest die Blockade und zaehlt den verlorenen Tag.
      e.huerdenTagAbschluss();
      expect(e.s.blockiert, isFalse);
      expect(e.s.verloreneTage, 1);
    });

    test('leichte Huerde blockiert nicht', () {
      final e = EconomyEngine();
      e.wendeHuerdeAn(
        HuerdenKatalog.baue(5, HuerdenArt.systemLangsam, HuerdenSchwere.leicht),
      );
      expect(e.s.blockiert, isFalse);
      e.huerdenTagAbschluss();
      expect(e.s.verloreneTage, 0);
    });
  });

  group('#118 Verzugsdeckel greift bei 50 % der GEPLANTEN Periode', () {
    /// Wendet ueber die geplante Periode deterministisch Huerden an — genau
    /// so wie die Spielschleife es tut (gleiche Quelle, gleiche Reihenfolge).
    int endVerzug(int geplant) {
      final e = EconomyEngine(const Balancing(), 20000, geplant);
      for (int t = 1; t <= e.s.projektTage; t++) {
        for (final h in HuerdenGenerator.fuer(
          t,
          projektTage: e.s.projektTage,
          geplanteTage: geplant,
        )) {
          e.wendeHuerdeAn(h);
          e.verlaengereRelease(h);
        }
      }
      return e.s.releaseVerzug;
    }

    test('90 geplante Tage -> Verzug hoechstens 45 Tage', () {
      expect(endVerzug(90), lessThanOrEqualTo(45),
          reason: 'maxVerzugAnteil = 0,5 gilt fuer die geplante Periode.');
    });

    test('40 geplante Tage -> Verzug hoechstens 20 Tage', () {
      expect(endVerzug(40), lessThanOrEqualTo(20));
    });

    test('der Deckel ist die GEPLANTE Periode, nicht die gewachsene', () {
      // Regression: projektTage waechst mit dem Verzug. Wird der Deckel an
      // der gewachsenen Periode gemessen, greift er erst bei ~100 %.
      final e = EconomyEngine(const Balancing(), 20000, 40);
      for (int t = 1; t <= e.s.projektTage; t++) {
        for (final h in HuerdenGenerator.fuer(
          t,
          projektTage: e.s.projektTage,
          geplanteTage: 40,
        )) {
          e.wendeHuerdeAn(h);
          e.verlaengereRelease(h);
        }
      }
      // Geplant 40, also Deckel 20 -> tatsaechlich hoechstens 60 Tage.
      expect(e.s.projektTage, lessThanOrEqualTo(60));
    });
  });

  group('Huerden — Einfluss auf den Verlauf (Insolvenz erreichbar)', () {
    test('Huerden koennen eine Firma in die Insolvenz treiben', () {
      // Knappes Startkapital, keine Einnahmen, nur Huerden und Fixkosten.
      final e = EconomyEngine(const Balancing(), 4000);
      for (int t = 1; t <= 90 && !e.s.insolvent; t++) {
        for (final h in HuerdenGenerator.fuer(t)) {
          e.wendeHuerdeAn(h);
        }
        e.closeDay(t);
        e.huerdenTagAbschluss();
      }
      expect(
        e.s.insolvent,
        isTrue,
        reason: 'Ohne Einnahmen muessen Huerden + Fixkosten zur Insolvenz '
            'fuehren — sonst ist der Druck nicht spuerbar',
      );
    });

    test('mit Einnahmen ueberlebt die Firma trotz Huerden', () {
      final e = EconomyEngine(const Balancing(), 20000);
      for (int t = 1; t <= 90; t++) {
        for (final h in HuerdenGenerator.fuer(t)) {
          e.wendeHuerdeAn(h);
        }
        // Ein taeglicher Merge als Einnahmequelle.
        e.apply(SimEvent(t, EventType.featureMerged, 'Feature $t', 2));
        e.closeDay(t);
        e.huerdenTagAbschluss();
      }
      expect(e.s.insolvent, isFalse);
    });
  });
}
