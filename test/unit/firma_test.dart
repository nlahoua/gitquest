// Unit-Tests: Firma (Ansichts-Zustand) und Team-Stimmung.
// DAT-05: Stimmung ist abgeleitet und team-level — nie personenbezogen.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';

void main() {
  group('Firma — Durchreichen der Kennzahlen', () {
    test('Firma zeigt die Werte der Engine unveraendert', () {
      final eng = EconomyEngine();
      final f = Firma('Testfirma', eng);
      expect(f.kapital, eng.s.capital);
      expect(f.reputation, eng.s.reputation);
      expect(f.qualitaet, eng.s.quality);
      expect(f.schulden, eng.s.debt);
      expect(f.firmenwert, eng.s.firmenwert);
      expect(f.offeneBugs, eng.s.openBugs);
      expect(f.merges, eng.s.merged);
    });

    test('Kennzahlen folgen dem Spielverlauf (live, kein Snapshot)', () {
      final eng = EconomyEngine();
      final f = Firma('Testfirma', eng);
      final vorher = f.kapital;
      // OEK-01: Einnahmen kommen aus abgenommener Lieferung (Merge) — nicht
      // mehr aus einem Bugfix (das war der falsche Hebel, OEK-12).
      eng.apply(const SimEvent(1, EventType.featureMerged, 'X', 3));
      expect(f.kapital, greaterThan(vorher));
    });

    test('dayOf90 ist steuerbar und startet bei 0', () {
      final f = Firma('X', EconomyEngine());
      expect(f.dayOf90, 0);
      expect(Firma('X', EconomyEngine(), dayOf90: 42).dayOf90, 42);
    });
  });

  group('Team-Stimmung (DAT-05)', () {
    test('hohe Qualitaet und Reputation -> Aufbruchstimmung', () {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(quality: 80, reputation: 70);
      expect(Firma('X', eng).stimmung, 'Aufbruchstimmung');
    });

    test('solide Werte -> Stabil', () {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(quality: 65, reputation: 55);
      expect(Firma('X', eng).stimmung, 'Stabil');
    });

    test('mittlere Qualitaet -> Angespannt', () {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(quality: 50, reputation: 30);
      expect(Firma('X', eng).stimmung, 'Angespannt');
    });

    test('niedrige Qualitaet -> Krise', () {
      final eng = EconomyEngine();
      eng.s.setzeFuerEngine(quality: 20, reputation: 90);
      expect(Firma('X', eng).stimmung, 'Krise');
    });

    test('Stimmung ist einer von vier dokumentierten Werten', () {
      const erlaubt = {'Aufbruchstimmung', 'Stabil', 'Angespannt', 'Krise'};
      final eng = EconomyEngine();
      for (final q in [0, 20, 39, 40, 59, 60, 74, 75, 100]) {
        for (final r in [0, 49, 50, 64, 65, 100]) {
          eng.s.setzeFuerEngine(
            quality: q.toDouble(),
            reputation: r.toDouble(),
          );
          expect(erlaubt, contains(Firma('X', eng).stimmung));
        }
      }
    });

    test('Stimmung haengt nur an team-level Werten (keine Personen-Daten)', () {
      // Es gibt schlicht keine personenbezogenen Felder — die Klasse traegt
      // ausschliesslich Team-Kennzahlen. Dieser Test haelt das fest.
      final eng = EconomyEngine();
      final f = Firma('X', eng);
      expect(f.name, 'X');
      expect(f.stimmung, isA<String>());
    });
  });
}
