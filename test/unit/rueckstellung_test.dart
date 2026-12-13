// Unit-Tests: RUECKSTELLUNG und GEWAEHRLEISTUNG (Review 5, OEK-11).
//
// DIE ANFORDERUNG, die hier belegt wird:
//   Ein gealterter Bug bildet eine Rueckstellung (Aufwand ohne Geldabfluss),
//   die bei der Behebung VERBRAUCHT wird. Fehler nach der Abnahme sind
//   Gewaehrleistung: Kosten ohne neue Einnahme. Die Rueckstellung steht in der
//   Bilanz; die Kasse aendert sich erst bei der Behebung.
//
// DAS PROBLEM, das dieser Test abschliesst:
//   Die Rueckstellung entstand mit der Meldung, wurde aber beim Fix NICHT
//   verbraucht — sie blieb fuer immer in der Bilanz stehen. Der einzige
//   Pfad, der Geld bewegte (der eskalierte Alt-Bug), buchte den GANZEN
//   doppelten Betrag als Auszahlung: die Rueckstellung wurde dadurch NEGATIV
//   statt NULL, und der Aufpreis des spaeten Fixes tauchte im Ergebnis gar
//   nicht auf. Beides erzaehlt eine Buchhaltung, die es nicht gibt.
//
// DIE LOESUNG, die hier belegt wird:
//   Der Fix VERBRAUCHT die Rueckstellung genau in ihrer Hoehe
//   ([LedgerArt.altBugZahlung]: Geld ohne zweiten Aufwand). Was ein SPAETER
//   Fix darueber hinaus kostet, ist GEWAEHRLEISTUNG
//   ([LedgerArt.gewaehrleistung]: echter Aufwand mit Geld, ohne neue
//   Einnahme). So bleibt die Rueckstellung bei NULL und die Bilanz
//   ausgeglichen.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenakte.dart';

const b = Balancing();

double rueckstellung(int size) => b.schnellzugKosten(size * 180.0);

Firmenakte akte(EconomyEngine eng) => Firmenakte.aus(
      buchungen: eng.ledger,
      kasse: eng.s.capital,
      ergebnis: eng.s.ergebnisAus(eng.ledger),
    );

void main() {
  group('OEK-11 — die Rueckstellung entsteht ohne Geldabfluss', () {
    test('der gealterte Bug bucht einen Aufwand, aber kein Geld', () {
      final eng = EconomyEngine();
      final kasseVorher = eng.s.capital;
      eng.apply(const SimEvent(1, EventType.bugAged, 'Alter Bug', 2));

      expect(eng.s.capital, kasseVorher,
          reason: 'die Rueckstellung ist noch kein Geldabfluss');
      expect(eng.s.ergebnisAus(eng.ledger), -rueckstellung(2),
          reason: 'der Aufwand steht aber im Ergebnis (Rueckstellung 2*180)');
      expect(eng.ledger.last.art, LedgerArt.altBug);
    });

    test('sie steht als Verbindlichkeit in der Bilanz — und sie gleicht', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugAged, 'Alter Bug', 2));
      final a = akte(eng);

      expect(a.rueckstellungen, rueckstellung(2),
          reason: 'die Rueckstellung steht in der Bilanz');
      expect(a.verbindlichkeiten, rueckstellung(2));
      expect(a.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${a.aktiva} vs. Passiva ${a.passiva}');
    });
  });

  group('OEK-11 — die Behebung VERBRAUCHT die Rueckstellung', () {
    test('der Fix zahlt genau die Rueckstellung aus — kein zweiter Aufwand',
        () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugAged, 'Alter Bug', 2));
      final ergebnisNachMeldung = eng.s.ergebnisAus(eng.ledger);
      final kasseNachMeldung = eng.s.capital;

      eng.schliesseBug(3, 'Alter Bug', 2);

      expect(eng.s.capital, kasseNachMeldung - rueckstellung(2),
          reason: 'erst jetzt bewegt sich die Kasse — um genau die Reserve');
      expect(eng.s.ergebnisAus(eng.ledger), ergebnisNachMeldung,
          reason: 'der Aufwand wurde schon bei der Meldung gebucht');
      expect(akte(eng).rueckstellungen, 0,
          reason: 'die Rueckstellung ist verbraucht, nicht negativ');
      expect(akte(eng).bilanzAusgeglichen, isTrue,
          reason:
              'Aktiva ${akte(eng).aktiva} vs. Passiva ${akte(eng).passiva}');
    });

    test('ein Fix OHNE Meldung kostet kein Geld (keine stille Nullbuchung)',
        () {
      final eng = EconomyEngine();
      final kasse = eng.s.capital;
      eng.apply(const SimEvent(1, EventType.bugFixed, 'Nie gemeldet', 2));

      expect(eng.s.capital, kasse,
          reason: 'ohne Rueckstellung gibt es nichts zu verbrauchen');
      expect(
        eng.ledger.where((e) => e.art == LedgerArt.altBugZahlung),
        isEmpty,
        reason: 'keine Auszahlung ohne gebildete Rueckstellung',
      );
    });

    test('mehrere Meldungen desselben Titels werden einzeln verbraucht', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugAged, 'Neue Anforderung', 1));
      eng.apply(const SimEvent(2, EventType.bugAged, 'Neue Anforderung', 1));
      expect(akte(eng).rueckstellungen, rueckstellung(1) * 2);

      eng.schliesseBug(3, 'Neue Anforderung', 1);
      expect(akte(eng).rueckstellungen, rueckstellung(1),
          reason: 'erst die zweite Schliessung raeumt die zweite Reserve');

      eng.schliesseBug(4, 'Neue Anforderung', 1);
      expect(akte(eng).rueckstellungen, 0);
      expect(akte(eng).bilanzAusgeglichen, isTrue);
    });
  });

  group('OEK-11 — der spaete Fix ist Gewaehrleistung', () {
    test('der eskalierte Alt-Bug kostet das Doppelte — in zwei Buchungen', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugAged, 'Alter Bug', 2));
      final kasseNachMeldung = eng.s.capital;

      expect(eng.eskaliereAlteBugs(5, 3), ['Alter Bug']);

      // Der spaete Fix kostet 2*360 statt 2*180 — also das Doppelte.
      expect(eng.s.capital, kasseNachMeldung - b.schnellzugKosten(2 * 360.0),
          reason: 'der spaete Fix ist teuer, aber nicht doppelt so teuer '
              'wie die Buchhaltung behauptet');
      final a = akte(eng);
      expect(a.rueckstellungen, 0,
          reason: 'die Rueckstellung faellt auf NULL — nie ins Negative');
      expect(a.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${a.aktiva} vs. Passiva ${a.passiva}');
    });

    test('der Aufpreis ist ein Aufwand ohne neue Einnahme', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.bugAged, 'Alter Bug', 2));
      final ergebnisNachMeldung = eng.s.ergebnisAus(eng.ledger);
      eng.eskaliereAlteBugs(5, 3);

      final aufpreis = b.schnellzugKosten(2 * 360.0) - rueckstellung(2);
      expect(aufpreis, greaterThan(0));
      expect(eng.s.ergebnisAus(eng.ledger), ergebnisNachMeldung - aufpreis,
          reason: 'die Gewaehrleistung traegt den Aufpreis im Ergebnis');

      final gw =
          eng.ledger.where((e) => e.art == LedgerArt.gewaehrleistung).toList();
      expect(gw, hasLength(1));
      expect(gw.single.amount, -aufpreis);
      expect(gw.single.amount, lessThan(0),
          reason: 'Gewaehrleistung ist ein Aufwand, keine Einnahme');
    });

    test('die Wirkungstabelle trennt Aufwand, Auszahlung und Aufpreis', () {
      // Rueckstellung: Aufwand im Ergebnis, noch kein Geld.
      expect(wirkungVon(LedgerArt.altBug).kasse, isFalse);
      expect(wirkungVon(LedgerArt.altBug).erfolg, isTrue);
      // Verbrauch: Geld, aber kein zweiter Aufwand.
      expect(wirkungVon(LedgerArt.altBugZahlung).kasse, isTrue);
      expect(wirkungVon(LedgerArt.altBugZahlung).erfolg, isFalse);
      // Gewaehrleistung: beides — ein echter Fehler nach der Abnahme.
      expect(wirkungVon(LedgerArt.gewaehrleistung).kasse, isTrue);
      expect(wirkungVon(LedgerArt.gewaehrleistung).erfolg, isTrue);
    });
  });
}
