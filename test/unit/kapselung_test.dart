// Unit-Tests fuer #102 — Code-Hygiene: Kapselung von EngineState und Hauptbuch.
// Die UI/Testseite darf den Spielstand nicht mehr direkt veraendern.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('#102 Hauptbuch ist von aussen nicht veraenderbar', () {
    test('ledger.add wirft UnsupportedError', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugFixed, 'X', 1));
      expect(
        () => eng.ledger.add(
          const LedgerEntry(2, 'Manipulation', 'x', 999, 999),
        ),
        throwsUnsupportedError,
      );
    });

    test('ledger.clear und removeAt werfen UnsupportedError', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugFixed, 'X', 1));
      expect(() => eng.ledger.clear(), throwsUnsupportedError);
      expect(() => eng.ledger.removeAt(0), throwsUnsupportedError);
    });

    test('ereignisse ist ebenfalls nur lesbar', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugFixed, 'X', 1));
      expect(
        () => eng.ereignisse.add(
          const SimEvent(2, EventType.release, 'y', 1),
        ),
        throwsUnsupportedError,
      );
    });

    test('Lesen bleibt moeglich', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugFixed, 'X', 2));
      expect(eng.ledger, hasLength(1));
      expect(eng.ledger.first.amount, 100);
      expect(eng.ereignisse, hasLength(1));
    });
  });

  group('#102 EngineState ist nach aussen nur lesbar', () {
    test('Firma-Fassade liefert die Werte statt engine.s', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'X', 3));
      // Nur-Lese-Getter am State.
      expect(eng.s.merged, 1);
      expect(eng.s.quality, greaterThan(60));
      expect(eng.s.ciGreen, isTrue);
    });

    test('setzeFuerEngine aendert den Zustand kontrolliert', () {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(
        capital: 500,
        reputation: 10,
        quality: 20,
        debt: 100,
        openBugs: 3,
        merged: 4,
        reverted: 1,
        reviews: 2,
        ciGreen: false,
      );
      expect(eng.s.capital, 500);
      expect(eng.s.reputation, 10);
      expect(eng.s.quality, 20);
      expect(eng.s.debt, 100);
      expect(eng.s.openBugs, 3);
      expect(eng.s.merged, 4);
      expect(eng.s.reverted, 1);
      expect(eng.s.reviews, 2);
      expect(eng.s.ciGreen, isFalse);
    });
  });
}
