// DAR-01 (Review 5): Das Finanz-Cockpit — Kasse, Reichweite, Monatsergebnis
// und offene Forderungen.
//
// Der Test nagelt die vier Regeln fest:
//   * das Monatsergebnis zaehlt NUR den laufenden Monat (30-Tage-Blatt),
//   * die Reichweite folgt dem ECHTEN Netto-Burn (und warnt unter 30 Tagen),
//   * offene Forderungen sind im heutigen Modell 0 (jede Einnahme ist sofort
//     kassenwirksam, OEK-01) — die Zeile erfindet nichts,
//   * alles ist deterministisch (SIM-01) und die Kasse kommt von aussen.
//
// Reine Logik — kein Geraet, kein UI.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/dynamik.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/finanz_cockpit.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/spiel/demo_signale.dart';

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

LedgerEntry _b(int tag, double betrag, {LedgerArt art = LedgerArt.merge}) =>
    LedgerEntry(tag, 'Test', 'Formel', betrag, 0, art: art);

void main() {
  group('DAR-01 — Finanz-Cockpit', () {
    test('ohne Buchungen ist das Cockpit leer', () {
      final c = FinanzCockpit.aus(buchungen: const [], kasse: 1000, tag: 0);
      expect(c.kasse, 1000);
      expect(c.ergebnisMonat, 0);
      expect(c.ergebnisGesamt, 0);
      expect(c.offeneForderungen, 0);
      expect(c.reichweiteTage, isNull,
          reason: 'Ohne Verbrauch gibt es keine Reichweite.');
      expect(c.reichweiteWarnung, isFalse);
    });

    test('das Monatsergebnis zaehlt nur den laufenden Monat', () {
      final buchungen = [
        _b(10, 1000), // Monat 1 (Tage 1..30)
        _b(40, -200, art: LedgerArt.personal), // Monat 2 (Tage 31..60)
      ];

      final m2 = FinanzCockpit.aus(buchungen: buchungen, kasse: 800, tag: 40);
      expect(m2.ergebnisMonat, -200,
          reason: 'Tag 40 liegt im zweiten Monat — Tag 10 zaehlt nicht mehr.');
      expect(m2.ergebnisGesamt, 800,
          reason: 'Ueber das ganze Projekt bleibt es 1000 - 200.');

      final m1 = FinanzCockpit.aus(buchungen: buchungen, kasse: 800, tag: 30);
      expect(m1.ergebnisMonat, 1000,
          reason: 'Tag 30 ist der letzte Tag des ersten Monats.');
    });

    test('die Reichweite folgt dem echten Netto-Burn', () {
      // 14 Tage je 10 EUR Kosten — der Burn ist 10 EUR/Tag.
      final buchungen = [
        for (var t = 1; t <= 14; t++) _b(t, -10, art: LedgerArt.personal),
      ];

      final locker =
          FinanzCockpit.aus(buchungen: buchungen, kasse: 300, tag: 14);
      expect(locker.reichweiteTage, 30);
      expect(locker.reichweiteWarnung, isFalse,
          reason: 'Genau 30 Tage sind noch keine Warnung.');

      final knapp =
          FinanzCockpit.aus(buchungen: buchungen, kasse: 290, tag: 14);
      expect(knapp.reichweiteTage, 29);
      expect(knapp.reichweiteWarnung, isTrue,
          reason: 'Unter 30 Tagen faerbt sich das Cockpit in die Warnfarbe.');
    });

    test('eine Firma ohne Verbrauch hat keine Reichweite', () {
      final buchungen = [_b(1, 5000)];
      final c = FinanzCockpit.aus(buchungen: buchungen, kasse: 5000, tag: 5);
      expect(c.reichweiteTage, isNull);
      expect(c.reichweiteWarnung, isFalse,
          reason: 'Wer nicht verbrennt, kann nicht in die Warnung laufen.');
    });

    test('START-03: Cockpit und BurnRate teilen EINE Reichweite-Rechnung', () {
      // Negatives Tagesergebnis (die Firma verbrennt Geld): 14 Tage je
      // 10 EUR Ausgaben, Kasse 300. Die Reichweite muss aus DERSELBEN
      // Rechnung kommen — Cockpit und BurnRate duerfen nicht auseinanderlaufen.
      final buchungen = [
        for (var t = 1; t <= 14; t++) _b(t, -10, art: LedgerArt.personal),
      ];

      final cockpit =
          FinanzCockpit.aus(buchungen: buchungen, kasse: 300, tag: 14);
      expect(cockpit.reichweiteTage, isNotNull,
          reason: 'Bei negativem Tagesergebnis gibt es eine Reichweite.');
      expect(
        cockpit.reichweiteTage,
        BurnRate.reichweite(300, buchungen, 14),
        reason: 'Cockpit und BurnRate muessen dieselbe Reichweite liefern.',
      );

      // Der Burn ist positiv (verbrennt Geld), nicht "im Plus".
      expect(BurnRate.burnProTag(buchungen, 14), greaterThan(0));
    });

    test('offene Forderungen sind heute 0 — jede Einnahme ist sofort Geld', () {
      // Die Behauptung steht in der Wirkungstabelle: keine Einnahmeart ist
      // "Ertrag ohne Kasse". Genau das prueft das Cockpit mit.
      for (final art in [
        LedgerArt.merge,
        LedgerArt.abnahme,
        LedgerArt.grossauftrag,
      ]) {
        expect(wirkungVon(art).kasse, isTrue,
            reason: '$art muss kassenwirksam sein (OEK-01).');
      }

      final c =
          FinanzCockpit.aus(buchungen: [_b(1, 1200)], kasse: 11200, tag: 1);
      expect(c.offeneForderungen, 0);
    });

    test('das Gesamtergebnis stimmt mit der Engine ueberein', () {
      final eng = _spiele(40);
      final c = FinanzCockpit.aus(
        buchungen: eng.ledger,
        kasse: eng.s.capital,
        tag: 40,
      );
      expect(c.ergebnisGesamt, closeTo(eng.s.ergebnisAus(eng.ledger), 0.001),
          reason: 'Das Cockpit darf kein zweites Ergebnis erfinden.');
      expect(c.kasse, eng.s.capital);
      expect(c.kasseNegativ, eng.s.capital < 0);
    });

    test('Determinismus (SIM-01): gleicher Verlauf, gleiches Cockpit', () {
      List<double?> lauf() {
        final eng = _spiele(50);
        final c = FinanzCockpit.aus(
          buchungen: eng.ledger,
          kasse: eng.s.capital,
          tag: 50,
        );
        return [
          c.kasse,
          c.ergebnisMonat,
          c.ergebnisGesamt,
          c.offeneForderungen,
          c.reichweiteTage?.toDouble(),
        ];
      }

      expect(lauf(), lauf());
    });
  });
}
