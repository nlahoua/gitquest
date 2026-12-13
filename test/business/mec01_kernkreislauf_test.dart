// MEC-01 (Review 5): Der KERNKREISLAUF traegt das Spiel.
//
// Der Kreislauf: Angebot -> Team -> Sprint -> liefern -> abnehmen -> Ergebnis
// -> Bilanz. Dieser Test spielt ihn gegen die ECHTE Engine durch — Tag fuer
// Tag, mit denselben Signalen wie das Spiel (`demoTag` -> `toEvent` ->
// `closeDay`).
//
// Er prueft das PHASE-1-GATE des Reviews woertlich:
//   * „Aktiva = Passiva nach JEDEM Spieltag" — die Bilanz wird an jedem Tag
//     geprueft, nicht nur am Ende.
//   * „Eine Partie ohne gelieferte Story endet mit 0 EUR Umsatz."
// Und dass der Kreislauf TRAEGT: die Einnahmen kommen aus gelieferter,
// abgenommener Leistung — und decken beim fairen Angebot die Kalkulation.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/angebot.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenakte.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/demo_signale.dart';

/// Die Firmenakte eines Zwischenstands — derselbe Rechenweg wie im Abschluss.
Firmenakte _akte(EconomyEngine eng) => Firmenakte.aus(
      buchungen: eng.ledger,
      kasse: eng.s.capital,
      ergebnis: eng.s.ergebnisAus(eng.ledger),
      startKapital: 10000,
      schulden: eng.s.debt,
      punkte: eng.s.merged,
    );

void main() {
  group('MEC-01 — Phase-1-Gate: Aktiva = Passiva nach JEDEM Spieltag', () {
    test('60 Tage Spielverlauf: die Bilanz bleibt taeglich ausgeglichen', () {
      final eng = EconomyEngine();
      for (var tag = 1; tag <= 60; tag++) {
        for (final sig in demoTag(tag)) {
          final ev = toEvent(sig);
          if (ev != null) eng.apply(ev);
        }
        eng.closeDay(tag);
        final a = _akte(eng);
        expect(a.bilanzAusgeglichen, isTrue,
            reason: 'Tag $tag: Aktiva ${a.aktiva} vs. Passiva ${a.passiva}');
      }
    });

    test('auch mit Team, Darlehen und Rueckstellung bleibt sie ausgeglichen',
        () {
      final eng = EconomyEngine();
      eng.teamRollenFuerKi = RollenKatalog.startteam(Projektart.software);
      for (var tag = 1; tag <= 30; tag++) {
        for (final sig in demoTag(tag)) {
          final ev = toEvent(sig);
          if (ev != null) eng.apply(ev);
        }
        if (tag == 5) eng.darlehen(tag, 20000);
        eng.closeDay(tag);
        final a = _akte(eng);
        expect(a.bilanzAusgeglichen, isTrue,
            reason: 'Tag $tag mit Team/Darlehen: '
                'Aktiva ${a.aktiva} vs. Passiva ${a.passiva}');
      }
    });
  });

  group('MEC-01 — ohne gelieferte Story 0 EUR Umsatz', () {
    test('nur Fixkosten: keine Erloese, nur Verlust', () {
      final eng = EconomyEngine();
      for (var tag = 1; tag <= 30; tag++) {
        eng.closeDay(tag); // kein Merge, kein Release, kein Grossauftrag
      }
      final a = _akte(eng);
      expect(a.ertraege, isEmpty,
          reason: 'Ohne gelieferte Story gibt es keinen Ertrag.');
      expect(a.ergebnis, lessThan(0), reason: 'Nur Kosten = Verlust.');
      expect(a.bilanzAusgeglichen, isTrue);
    });
  });

  group('MEC-01 — der Kreislauf traegt (Geld kommt aus Lieferung)', () {
    test('mit Spielverlauf entstehen Erloese — und nur aus Lieferung', () {
      final eng = EconomyEngine();
      for (var tag = 1; tag <= 60; tag++) {
        for (final sig in demoTag(tag)) {
          final ev = toEvent(sig);
          if (ev != null) eng.apply(ev);
        }
        eng.closeDay(tag);
      }
      final a = _akte(eng);
      expect(a.ertraege, isNotEmpty);
      final gruppen = a.ertraege.map((p) => p.gruppe).toSet();
      expect(gruppen, anyOf(contains('Merges'), contains('Auftragseingänge')),
          reason: 'Der Ertrag kommt aus gelieferter, abgenommener Leistung.');
    });

    test('das faire Angebot deckt die Kalkulation (Kreislauf traegt sich)', () {
      final team = RollenKatalog.startteam(Projektart.software);
      final kosten = Angebot.kostenJePunkt(team, Projektart.software);
      final fair = Angebot.preisJePunkt(team, Projektart.software);
      expect(fair, greaterThan(kosten));
      expect(fair / kosten, closeTo(1.35, 0.01),
          reason: 'Der faire Preis ist Kosten + Standard-Marge.');
    });

    test('Determinismus (SIM-01): gleicher Verlauf, gleiche Zahlen', () {
      List<double> lauf() {
        final eng = EconomyEngine();
        for (var tag = 1; tag <= 40; tag++) {
          for (final sig in demoTag(tag)) {
            final ev = toEvent(sig);
            if (ev != null) eng.apply(ev);
          }
          eng.closeDay(tag);
        }
        final a = _akte(eng);
        return [a.kasse, a.ergebnis, a.aktiva, a.passiva];
      }

      expect(lauf(), lauf());
    });
  });
}
