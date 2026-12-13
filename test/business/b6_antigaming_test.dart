// Business-Test-Suite: Block 6 - Anti-Gaming & SIM-03 Mini-PR-Deckel (B6)
// ERWARTUNG (nach #93): GRUEN in der Hinsicht, dass der Reset-Exploit zu ist.
// Der Mini-PR-Deckel bleibt ueber Interleaving mit Medium-PRs jetzt bestehen
// (zeitbasierte Serie). Die PRO-ZEILE-Ungleichheit bleibt als offener
// Balance-Punkt dokumentiert (FT-05): die Einnahme haengt an `size`, nicht an
// den Diff-Zeilen.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('B6: Anti-Gaming (SIM-03) & Mini-PR-Spam Analyse', () {
    test('Deckel greift absolut UND der Reset-Exploit ist geschlossen', () {
      // 1. Absoluter Ertrag: 5 Mini-PRs hintereinander vs. 1 grosser PR.
      final engineMiniPure = EconomyEngine();
      for (int i = 1; i <= 5; i++) {
        engineMiniPure
            .apply(SimEvent(i, EventType.featureMerged, 'Mini PR $i', 1));
      }
      final double umsatz5Mini = engineMiniPure.ledger
          .where((l) => l.cause.startsWith('Merge'))
          .fold(0.0, (sum, l) => sum + l.amount);

      final engineGross = EconomyEngine();
      engineGross
          .apply(const SimEvent(1, EventType.featureMerged, 'Grosser PR', 3));
      final double umsatz1Gross = engineGross.ledger.first.amount;

      // Der degressive Deckel greift auf absoluter Ebene klar.
      expect(umsatz5Mini, lessThan(umsatz1Gross),
          reason: '5 Mini-PRs duerfen nicht mehr bringen als 1 grosser PR.');

      // 2. Der Reset-Exploit ist zu: Mini- und Medium-PRs im Wechsel setzen die
      // Serie NICHT mehr zurueck (#93, zeitbasierte Serie). Der Anteil der
      // Mini-PRs bleibt dadurch unter dem Wert ohne Deckel.
      final engineInterleaved = EconomyEngine();
      for (int i = 0; i < 5; i++) {
        engineInterleaved.apply(
          SimEvent(i * 2 + 1, EventType.featureMerged, 'Mini PR $i', 1),
        );
        engineInterleaved.apply(
          SimEvent(i * 2 + 2, EventType.featureMerged, 'Medium PR $i', 2),
        );
      }
      final double miniAnteil = engineInterleaved.ledger
          .where((l) => l.cause.contains('Mini'))
          .fold(0.0, (sum, l) => sum + l.amount);

      // Ohne den Fix haette jeder Mini wieder den vollen Satz gebracht:
      // 5 * (voller Mini-Satz) EUR. Mit Fix liegt der Mini-Anteil deutlich
      // darunter. BALANCING-PASS 2026-10-02: der volle Satz enthaelt jetzt den
      // Qualitaets-Bonus, daher aus [Balancing] abgeleitet statt als Konstante.
      const b = Balancing();
      const qAtStart = 60.0;
      final fQVoll = (0.5 + (qAtStart / 100) * b.qualitaetsGewicht + 0.2) *
          b.qualitaetsBonus(qAtStart);
      final double ohneDeckel = b.basisWert * 1.0 * fQVoll * 1 * 0.1; // 235.0
      expect(miniAnteil, lessThan(ohneDeckel * 5),
          reason:
              'Der Mini-Deckel darf durch Interleaving nicht ausgehebelt werden.');

      // Jeder Mini nach dem ersten liegt unter dem vollen Satz (Deckel greift).
      final miniBetraege = engineInterleaved.ledger
          .where((l) => l.cause.contains('Mini'))
          .map((l) => l.amount)
          .toList();
      for (int i = 1; i < miniBetraege.length; i++) {
        expect(miniBetraege[i], lessThan(ohneDeckel),
            reason: 'Mini-PR $i darf nicht zum vollen Satz verguetet werden.');
      }

      // 3. OFFENER BALANCE-PUNKT (FT-05), bewusst als Messzahl festgehalten:
      // Die Einnahme haengt am `size`-Enum, nicht an den Diff-Zeilen. Bezogen
      // auf den Arbeitsaufwand liefert ein Mini-PR (size 1) damit weiterhin
      // mehr Ertrag/Zeile als ein grosser PR (size 3). Das ist KEIN
      // Sicherheits-/Exploit-Loch mehr (der Deckel greift), sondern eine
      // Balancing-Entscheidung: Revenue muesste auf Diff-Zeilen skalieren.
      final engine10Mini = EconomyEngine();
      for (int i = 1; i <= 10; i++) {
        engine10Mini
            .apply(SimEvent(i, EventType.featureMerged, 'Mini PR $i', 1));
      }
      final double umsatz10Mini = engine10Mini.ledger
          .where((l) => l.cause.startsWith('Merge'))
          .fold(0.0, (sum, l) => sum + l.amount);
      final double ertragProZeileMini = umsatz10Mini / 10;
      final double ertragProZeileGross = umsatz1Gross / 400;

      // Dokumentiert (nicht als Fehler behauptet): der Pro-Zeile-Vorteil bleibt.
      expect(ertragProZeileMini, greaterThan(ertragProZeileGross),
          reason: 'OFFEN (FT-05): Revenue skaliert nicht mit Diff-Zeilen. '
              'Mini-PR bringt ${ertragProZeileMini.toStringAsFixed(2)} EUR/Zeile, '
              'grosser PR ${ertragProZeileGross.toStringAsFixed(3)} EUR/Zeile. '
              'Das ist ein Balancing-Punkt, kein Exploit mehr.');
    });
  });
}
