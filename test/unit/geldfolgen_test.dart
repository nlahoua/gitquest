// OEK-15 (Review 5): Kunde und Wettbewerb mit GELDFOLGEN.
//
// WARUM EIN EIGENER TEST:
//   Kundenlaune und Markt-Rennen waren reine Anzeige (Review 3). Ab OEK-15
//   bewegen sie GELD. Dieser Test haelt fest, dass die Ableitung rein und
//   deterministisch ist (SIM-01), dass ein neutraler Kunde GENAU den
//   vereinbarten Preis zahlt (kein stiller Balancing-Hebel) und dass die
//   Betraege als echte Buchungen in Kasse UND Ergebnis landen.
//
// Reine Logik — kein UI, kein Geraet.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/gegenspieler.dart';
import 'package:gitquest/core/geldfolgen.dart';

/// Die Launen der vier Stufen — deterministisch gebaut.
Kundenlaune _laune(LauneStufe stufe) => switch (stufe) {
      // 50 + 3*12 = 86 -> begeistert
      LauneStufe.begeistert => Kundenlaune.ausLage(erfuellteZusagen: 3),
      // Startwert 50 -> zufrieden
      LauneStufe.zufrieden => Kundenlaune.start,
      // 50 - 2*8 = 34 -> ungeduldig
      LauneStufe.ungeduldig => Kundenlaune.ausLage(schlechteEntscheidungen: 2),
      // 50 - 2*18 = 14 -> veraergert
      LauneStufe.veraergert => Kundenlaune.ausLage(gerisseneZusagen: 2),
    };

void main() {
  group('OEK-15 — der Kunde wird als Geld spuerbar', () {
    test('die Faktor-Tabelle ist symmetrisch um den vereinbarten Preis', () {
      expect(Kundengeldfolge.faktorFuer(LauneStufe.zufrieden), 1.00,
          reason: 'ein zufriedener Kunde zahlt GENAU den vereinbarten Preis');
      expect(Kundengeldfolge.faktorFuer(LauneStufe.begeistert), greaterThan(1));
      expect(Kundengeldfolge.faktorFuer(LauneStufe.ungeduldig), lessThan(1));
      expect(Kundengeldfolge.faktorFuer(LauneStufe.veraergert),
          lessThan(Kundengeldfolge.faktorFuer(LauneStufe.ungeduldig)),
          reason: 'schlechtere Laune = mehr Einbehalt');
    });

    test('zufrieden ist ein Nullsatz — kein stiller Hebel', () {
      final folge = Kundengeldfolge.aus(_laune(LauneStufe.zufrieden), 10000);
      expect(folge.saldo, 0);
      expect(folge.istBonus, isFalse);
      expect(folge.istEinbehalt, isFalse);
    });

    test('begeistert zahlt einen Aufschlag, veraergert behaelt ein', () {
      final gut = Kundengeldfolge.aus(_laune(LauneStufe.begeistert), 10000);
      final boese = Kundengeldfolge.aus(_laune(LauneStufe.veraergert), 10000);
      expect(gut.saldo, 1000, reason: '+10 % von 10.000');
      expect(gut.istBonus, isTrue);
      expect(boese.saldo, -2500, reason: '-25 % von 10.000');
      expect(boese.istEinbehalt, isTrue);
    });

    test('derselbe Auftrag ergibt je Laune einen anderen Betrag', () {
      final betraege = <double>{
        for (final stufe in LauneStufe.values)
          Kundengeldfolge.aus(_laune(stufe), 10000).saldo,
      };
      expect(betraege.length, 4,
          reason: 'jede Laune-Stufe muss sich in Geld unterscheiden');
    });

    test('die Ableitung ist deterministisch (SIM-01)', () {
      final a = Kundengeldfolge.aus(_laune(LauneStufe.begeistert), 7300);
      final b = Kundengeldfolge.aus(_laune(LauneStufe.begeistert), 7300);
      expect(a.saldo, b.saldo);
      expect(a.begruendung, b.begruendung);
    });

    test('die Begruendung nennt die Stufe mit echten Umlauten', () {
      final boese = Kundengeldfolge.aus(_laune(LauneStufe.veraergert), 10000);
      expect(boese.begruendung, contains('verärgert'),
          reason: 'Spieler-sichtbarer Text braucht echte Umlaute');
    });
  });

  group('OEK-15 — der Wettbewerb wird als Geld spuerbar', () {
    final rennen = MarktRennen.standard(releaseTag: 80);

    test('wer zuerst liefert, holt den Markt-Bonus', () {
      final folge = Wettbewerbsgeldfolge.aus(rennen, 50);
      expect(folge.spielerZuerst, isTrue);
      expect(folge.marktbonus, 5000);
      expect(folge.preisdruck, 0);
      expect(folge.saldo, 5000);
      expect(folge.istBonus, isTrue);
    });

    test('wer zu spaet kommt, verliert einen Teil als Preis-Druck', () {
      final folge = Wettbewerbsgeldfolge.aus(rennen, 100);
      expect(folge.spielerZuerst, isFalse);
      expect(folge.marktbonus, 0);
      expect(folge.preisdruck,
          (5000 * Wettbewerbsgeldfolge.preisdruckAnteil).roundToDouble());
      expect(folge.saldo, lessThan(0));
      expect(folge.istDruck, isTrue);
    });

    test('Gleichstand geht an den Rivalen (echter Vorsprung noetig)', () {
      final folge = Wettbewerbsgeldfolge.aus(rennen, 80);
      expect(folge.spielerZuerst, isFalse);
      expect(folge.istDruck, isTrue);
    });
  });

  group('OEK-15 — die Geldfolgen landen im Hauptbuch', () {
    test('Kundenbonus bewegt Kasse UND Ergebnis', () {
      final eng = EconomyEngine();
      final vorher = eng.s.capital;
      eng.kundenfolge(
          10, Kundengeldfolge.aus(_laune(LauneStufe.begeistert), 10000));

      expect(eng.s.capital, vorher + 1000);
      expect(eng.s.ergebnisAus(eng.ledger), 1000);
      expect(eng.ledger.last.art, LedgerArt.kundenbonus);
    });

    test('Einbehalt senkt Kasse und Ergebnis', () {
      final eng = EconomyEngine();
      final vorher = eng.s.capital;
      eng.kundenfolge(
          10, Kundengeldfolge.aus(_laune(LauneStufe.veraergert), 10000));

      expect(eng.s.capital, vorher - 2500);
      expect(eng.s.ergebnisAus(eng.ledger), -2500);
      expect(eng.ledger.last.art, LedgerArt.einbehalt);
    });

    test('ein Nullsaldo bucht NICHTS (keine Leerbuchung)', () {
      final eng = EconomyEngine();
      eng.kundenfolge(
          10, Kundengeldfolge.aus(_laune(LauneStufe.zufrieden), 10000));
      expect(eng.ledger, isEmpty);
    });

    test('Markt-Bonus und Preis-Druck werden gebucht', () {
      final rennen = MarktRennen.standard(releaseTag: 80);
      final eng = EconomyEngine();
      eng.wettbewerbsfolge(5, Wettbewerbsgeldfolge.aus(rennen, 50));
      expect(eng.s.capital, 10000 + 5000);
      expect(eng.ledger.last.art, LedgerArt.marktbonus);

      final eng2 = EconomyEngine();
      eng2.wettbewerbsfolge(5, Wettbewerbsgeldfolge.aus(rennen, 100));
      expect(eng2.s.capital, 10000 - 1250);
      expect(eng2.ledger.last.art, LedgerArt.preisdruck);
    });

    test('die Buchungen gehen in die Bilanz ein (Aktiva = Passiva)', () {
      final eng = EconomyEngine();
      eng.kundenfolge(
          10, Kundengeldfolge.aus(_laune(LauneStufe.begeistert), 10000));
      eng.kundenfolge(
          11, Kundengeldfolge.aus(_laune(LauneStufe.veraergert), 10000));
      // Kasse 10.000 + 1.000 - 2.500 = 8.500; Ergebnis = Eigenkapital.
      expect(eng.s.capital, 8500);
      expect(eng.s.ergebnisAus(eng.ledger), -1500);
      expect(eng.s.capital, 10000 + eng.s.ergebnisAus(eng.ledger),
          reason: 'ohne Fremdkapital ist die Kasse = Start + Ergebnis');
    });
  });

  group('OEK-15 — die Firma reicht die Geldfolgen durch', () {
    test('Firma.kundengeldfolge folgt der Kundenlaune', () {
      final firma = Firma('Test', EconomyEngine());
      final folge = firma.kundengeldfolge(10000);
      expect(folge, isA<Kundengeldfolge>());
      expect(folge.stufe, firma.kundenlaune.stufe);
    });

    test('Firma.wettbewerbsgeldfolge folgt dem Markt-Rennen', () {
      final firma = Firma('Test', EconomyEngine());
      expect(firma.wettbewerbsgeldfolge(1), isA<Wettbewerbsgeldfolge>());
    });
  });
}
