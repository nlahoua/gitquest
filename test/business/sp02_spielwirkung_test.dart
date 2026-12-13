// SP-02: Wirkung im Projekt statt Bargeld.
//
// Abnahmekriterien:
// 1. Richtige Antwort verhindert den Bug des PR (dieser PR erzeugt keinen Bug).
// 2. Falsche Antwort erhöht die Bug-Chance messbar (+1 offener Bug, vermerkt als durchgerutscht).
// 3. Keine direkte reviewBonus-Buchung mehr (Kasse steigt nicht direkt durch Quiz-Antwort).
// 4. Geld fließt nur indirekt (weniger Gewährleistung / verhinderte Rückstellungen).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('SP-02: Wirkung im Projekt statt Bargeld', () {
    test('Richtige Antwort verhindert den Bug des PR und hebt Qualität', () {
      final engine = EconomyEngine();
      final bugsVorher = engine.openBugs;

      // PR wird gemergt
      engine.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 2));

      final qualitaetNachMerge = engine.s.quality;
      final kasseNachMerge = engine.s.capital;

      // Review für diesen PR wird richtig beantwortet
      final ok = engine.beantworteRaetsel(
        raetselId: 'CR-001',
        gewaehlt: 0,
        richtig: 0,
        bonus: 250,
        tag: 1,
        titel: 'Auth-Flow',
      );

      expect(ok, isTrue);
      // Keine direkte reviewBonus-Buchung / kein direkter Bargeldzufluss
      expect(engine.s.capital, kasseNachMerge);
      expect(
        engine.ledger.any((l) => l.art == LedgerArt.reviewBonus),
        isFalse,
        reason: 'Es darf keine direkte reviewBonus-Buchung mehr geben (SP-02).',
      );

      // Qualität ist gestiegen
      expect(engine.s.quality, greaterThan(qualitaetNachMerge));
      // PR-Bug ist als verhindert registriert
      expect(engine.istPrBugVerhindert('Auth-Flow'), isTrue);

      // Späteres Bug-Ereignis für denselben PR tritt NICHT ein
      final kasseVorBug = engine.s.capital;
      engine.apply(const SimEvent(3, EventType.bugAged, 'Auth-Flow', 2));

      expect(engine.openBugs, bugsVorher,
          reason: 'Verhinderter Bug darf openBugs nicht erhöhen.');
      expect(engine.s.capital, kasseVorBug,
          reason: 'Verhinderter Bug darf keine Rückstellung buchen.');

      // Auch ein Rückruf/Revert für diesen PR wird abgefangen
      engine.apply(const SimEvent(4, EventType.reverted, 'Auth-Flow', 2));
      expect(engine.s.capital, kasseVorBug,
          reason: 'Verhinderter Bug darf keine Revert-Kosten verursachen.');
    });

    test(
        'Falsche Antwort erhöht die Bug-Chance messbar und mindert Qualität leicht',
        () {
      final engine = EconomyEngine();
      final bugsVorher = engine.openBugs;

      engine.apply(const SimEvent(1, EventType.featureMerged, 'Dashboard', 2));

      final qualitaetNachMerge = engine.s.quality;

      final ok = engine.beantworteRaetsel(
        raetselId: 'CR-002',
        gewaehlt: 1, // falsch
        richtig: 0,
        bonus: 250,
        tag: 1,
        titel: 'Dashboard',
      );

      expect(ok, isTrue);
      // Bug-Chance bzw. offene Bugs erhöht
      expect(engine.openBugs, greaterThan(bugsVorher));
      expect(engine.durchgerutschtePrBugs, contains('Dashboard'));
      expect(engine.s.quality, lessThan(qualitaetNachMerge));

      // Späteres Bug-Ereignis für durchgerutschten Bug verweist auf das Review
      engine.apply(const SimEvent(5, EventType.bugAged, 'Dashboard', 2));
      final letzteBuchung = engine.ledger.last;
      expect(letzteBuchung.formula, contains('Review'));
    });

    test(
        'Balancing erlaubt symbolischen Bargeldbonus nur bei expliziter Konfiguration',
        () {
      // Default: reviewBargeldBonus ist false
      const standard = Balancing();
      expect(standard.reviewBargeldBonus, isFalse);

      // Mit expliziter Konfiguration
      const mitBonus = Balancing(reviewBargeldBonus: true);
      expect(mitBonus.reviewBargeldBonus, isTrue);

      final engineMitBonus = EconomyEngine(mitBonus);
      final kasseVorher = engineMitBonus.s.capital;
      engineMitBonus.beantworteRaetsel(
        raetselId: 'CR-003',
        gewaehlt: 0,
        richtig: 0,
        bonus: 50,
        tag: 1,
        titel: 'Test-PR',
      );
      expect(engineMitBonus.s.capital, kasseVorher + 50);
      expect(
        engineMitBonus.ledger.any((l) => l.art == LedgerArt.reviewBonus),
        isTrue,
      );
    });
  });
}
