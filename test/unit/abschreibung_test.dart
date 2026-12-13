// OEK-10 (Review 5): Investitionen AKTIVIEREN und ABSCHREIBEN.
//
// WAS HIER GEPRUEFT WIRD — und warum:
//   Eine Investition ist kein Aufwand, sondern ein ANLAGEGUT. Wer sie sofort
//   als Kosten bucht, verwechselt Ausgabe und Aufwand. Deshalb muss das Spiel
//   zwei Dinge zeigen:
//     * die Anschaffung bewegt die KASSE, aber NICHT das Ergebnis,
//     * der Aufwand kommt verteilt ueber die Nutzungsdauer — als Abschreibung
//       ohne jeden Geldabfluss.
//   Jeder Test rechnet das am ECHTEN Hauptbuch nach, statt es zu glauben.
//
// Reine Logik — kein UI, kein Geraet (SIM-01). Kein Zufall, kein DateTime.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenakte.dart';
import 'package:gitquest/core/investitionen.dart';

/// Ein Balancing OHNE laufende Kosten: so misst der Test NUR die Abschreibung
/// und nicht den Fixkostenblock, der jeden Tag ohnehin anfaellt.
const b = Balancing(tagesFixkosten: 0, mieteProTag: 0);

Firmenakte aktie(EconomyEngine eng) => Firmenakte.aus(
      buchungen: eng.ledger,
      kasse: eng.s.capital,
      ergebnis: eng.s.ergebnisAus(eng.ledger),
      startKapital: 20000,
      schulden: eng.s.debt,
    );

void main() {
  group('OEK-10 — die Aktivierung ist kein Aufwand', () {
    test('die Anschaffung belastet das Ergebnis NICHT', () {
      final eng = EconomyEngine(b, 20000, 90);
      final ergebnisVorher = eng.s.ergebnisAus(eng.ledger);
      final inv = InvestitionsKatalog.werkzeuge(1);

      eng.investiere(inv, investieren: true);

      expect(eng.s.ergebnisAus(eng.ledger), ergebnisVorher,
          reason: 'Aktivierung ist eine Geldbewegung, kein Aufwand.');
      expect(eng.ledger.last.art, LedgerArt.aktivierung);
      expect(eng.s.capital, closeTo(20000 - inv.kosten, 0.01),
          reason: 'die Kasse sinkt um den Preis — das Anlagegut ist bezahlt.');
    });

    test('sie steht als Anlagevermoegen in der Bilanz — und sie gleicht', () {
      final eng = EconomyEngine(b, 20000, 90);
      final inv = InvestitionsKatalog.werkzeuge(1);
      eng.investiere(inv, investieren: true);

      final a = aktie(eng);
      expect(a.anlagevermoegen, closeTo(inv.kosten, 0.01),
          reason: 'der Preis steht jetzt als Anlagegut auf der Aktivseite.');
      expect(a.aktiva, closeTo(a.kasse + inv.kosten, 0.01));
      expect(a.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${a.aktiva} vs. Passiva ${a.passiva}');
    });
  });

  group('OEK-10 — die Abschreibung verteilt den Aufwand', () {
    test('closeDay bucht einen Tagesanteil als Aufwand OHNE Geld', () {
      final eng = EconomyEngine(b, 20000, 90);
      final inv = InvestitionsKatalog.werkzeuge(1);
      eng.investiere(inv, investieren: true);
      final kasseNachKauf = eng.s.capital;
      final ergebnisNachKauf = eng.s.ergebnisAus(eng.ledger);

      eng.closeDay(2);

      final tagessatz = inv.kosten / abschreibungNutzungsdauerTage;
      final abschreibungen = eng.ledger
          .where((e) => e.art == LedgerArt.abschreibung)
          .fold<double>(0, (a, e) => a + e.amount);
      expect(abschreibungen, closeTo(-tagessatz, 0.01),
          reason: 'ein Tag Nutzung = Kosten / Nutzungsdauer.');
      expect(eng.s.ergebnisAus(eng.ledger) - ergebnisNachKauf,
          closeTo(-tagessatz, 0.01),
          reason: 'der Aufwand steht im Ergebnis.');
      expect(eng.s.capital, closeTo(kasseNachKauf, 0.01),
          reason: 'die Abschreibung bewegt KEIN Geld.');
    });

    test('ueber die Nutzungsdauer ist das Anlagegut voll abgeschrieben', () {
      final eng = EconomyEngine(b, 20000, 90);
      final inv = InvestitionsKatalog.werkzeuge(1);
      eng.investiere(inv, investieren: true);

      for (var tag = 2; tag <= 1 + abschreibungNutzungsdauerTage; tag++) {
        eng.closeDay(tag);
      }

      final a = aktie(eng);
      expect(a.anlagevermoegen, closeTo(0, 1.0),
          reason: 'nach der Nutzungsdauer ist nichts mehr aktiviert.');
      expect(eng.s.ergebnisAus(eng.ledger), closeTo(-inv.kosten, 1.0),
          reason: 'der GANZE Aufwand steht jetzt im Ergebnis.');
      expect(a.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${a.aktiva} vs. Passiva ${a.passiva}');
    });

    test('die Abschreibung ist aufsummiert genau die Anschaffung', () {
      final eng = EconomyEngine(b, 20000, 90);
      final inv = InvestitionsKatalog.werkzeuge(1);
      eng.investiere(inv, investieren: true);
      for (var tag = 2; tag <= 1 + abschreibungNutzungsdauerTage; tag++) {
        eng.closeDay(tag);
      }
      expect(abschreibungGebucht(eng.ledger), closeTo(inv.kosten, 0.5));
      expect(anlagevermoegenAus(eng.ledger), closeTo(0, 0.5));
    });

    test('zweimal am selben Tag schliesst nichts doppelt ab', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.investiere(InvestitionsKatalog.werkzeuge(1), investieren: true);
      eng.closeDay(2);
      final nach1 = abschreibungGebucht(eng.ledger);
      eng.closeDay(2); // derselbe Tag noch einmal
      expect(abschreibungGebucht(eng.ledger), closeTo(nach1, 0.001),
          reason: 'die faellige Abschreibung ist rein abgeleitet, nicht '
              'fortgeschrieben — ein zweiter Aufruf bucht nichts.');
    });
  });

  group('OEK-10 — die Buchhaltungs-Regeln gelten', () {
    test('die neuen Arten sind eingeordnet und fix', () {
      expect(gruppeVon(LedgerArt.aktivierung), 'Investitionen');
      expect(gruppeVon(LedgerArt.abschreibung), 'Abschreibung');
      expect(istFixkosten(LedgerArt.abschreibung), isTrue,
          reason:
              'ein Anlagegut nutzt sich unabhaengig von der Auslastung ab.');
      expect(istFixkosten(LedgerArt.aktivierung), isFalse);
    });

    test('die Anschaffung selbst ist kein Kassenverlust im Ergebnis', () {
      final eng = EconomyEngine(b, 20000, 90);
      eng.investiere(InvestitionsKatalog.markenaufbau(1), investieren: true);
      // Markenaufbau ist aktiviert: die Kasse sinkt, das Ergebnis bleibt.
      expect(eng.s.ergebnisAus(eng.ledger), 0,
          reason: 'eine Investition ist kein Aufwand.');
      expect(eng.s.capital, lessThan(20000));
    });
  });
}
