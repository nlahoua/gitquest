// OEK-09 + DAR-02 (Review 5): Die FIRMENAKTE — Kostenrechnung, GuV, Bilanz
// und Kapitalfluss.
//
// Der Test nagelt fest, dass alle vier Ansichten aus DEMSELBEN Hauptbuch und
// DERSELBEN Gruppenzuordnung folgen — und dass die Bilanz AUSGEGLICHEN ist
// (Aktiva = Passiva), solange die Schulden nicht ausserhalb des Buchs wechseln.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firmenakte.dart';

void main() {
  group('OEK-09 — Gruppenzuordnung ist EINE Quelle', () {
    test('jede Buchungsart hat eine Gruppe', () {
      for (final art in LedgerArt.values) {
        expect(gruppeVon(art).trim(), isNotEmpty,
            reason: '${art.name} ohne Gruppe.');
      }
    });

    test('Fixkosten sind, was unabhaengig von der Leistung laeuft', () {
      for (final art in [
        LedgerArt.fixkosten,
        LedgerArt.personal,
        LedgerArt.miete,
        LedgerArt.kiBetrieb,
        LedgerArt.zins,
      ]) {
        expect(istFixkosten(art), isTrue, reason: '${art.name} ist fix.');
      }
      for (final art in [
        LedgerArt.huerde,
        LedgerArt.review,
        LedgerArt.rueckruf,
      ]) {
        expect(istFixkosten(art), isFalse, reason: '${art.name} ist variabel.');
      }
    });
  });

  group('OEK-09 — Kostenrechnung', () {
    test('trennt Fixkosten von variablen Kosten und rechnet je Punkt', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.closeDay(1); // Personal/Miete bzw. Pauschal-Fixkosten
      eng.apply(const SimEvent(2, EventType.ciRed, 'C', 1)); // variabel

      final akte = Firmenakte.aus(
        buchungen: eng.ledger,
        kasse: eng.s.capital,
        ergebnis: eng.s.ergebnisAus(eng.ledger),
        punkte: 3,
        startKapital: 10000,
      );

      expect(akte.kostenGesamt, greaterThan(0));
      expect(akte.fixkostenGesamt, greaterThan(0),
          reason: 'Der Tagesabschluss ist ein Fixkostenblock.');
      expect(akte.variableKostenGesamt, greaterThan(0),
          reason: 'Der CI-Ausfall ist variabel.');
      expect(akte.fixkostenGesamt + akte.variableKostenGesamt,
          closeTo(akte.kostenGesamt, 0.001));
      expect(akte.kostenProPunkt, closeTo(akte.kostenGesamt / 3, 0.001));
      expect(akte.fixkostenAnteil, inInclusiveRange(0.0, 1.0));
    });

    test('ohne Punkte gibt es keine Kosten je Punkt (keine Division durch 0)',
        () {
      final akte = Firmenakte.aus(
        buchungen: const [],
        kasse: 10000,
        ergebnis: 0,
      );
      expect(akte.kostenProPunkt, 0);
      expect(akte.kostenGesamt, 0);
    });
  });

  group('DAR-02 — GuV, Kapitalfluss, Bilanz', () {
    Firmenakte baue(EconomyEngine eng) => Firmenakte.aus(
          buchungen: eng.ledger,
          kasse: eng.s.capital,
          ergebnis: eng.s.ergebnisAus(eng.ledger),
          startKapital: 10000,
          schulden: eng.s.debt,
        );

    test('die GuV summiert genau die erfolgswirksamen Betraege', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.apply(const SimEvent(2, EventType.ciRed, 'C', 1));
      final akte = baue(eng);
      final ertrag = akte.ertraege.fold<double>(0, (s, p) => s + p.betrag);
      final aufwand = akte.aufwendungen.fold<double>(0, (s, p) => s + p.betrag);
      expect(ertrag - aufwand, closeTo(akte.ergebnis, 0.001));
    });

    test('der Kapitalfluss trennt Ein- und Auszahlungen', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.apply(const SimEvent(2, EventType.ciRed, 'C', 1));
      final akte = baue(eng);
      final ein = akte.einzahlungen.fold<double>(0, (s, p) => s + p.betrag);
      final aus = akte.auszahlungen.fold<double>(0, (s, p) => s + p.betrag);
      expect(ein, greaterThan(0));
      expect(aus, greaterThan(0));
      expect(10000 + ein - aus, closeTo(eng.s.capital, 0.001));
    });

    test('die Bilanz ist ausgeglichen (Aktiva = Passiva)', () {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'F', 3));
      eng.apply(const SimEvent(2, EventType.ciRed, 'C', 1));
      eng.apply(const SimEvent(3, EventType.bugAged, 'B', 2)); // Rueckstellung
      eng.buche(4, 'Alt-Bug bezahlt', 'Fix', -720, LedgerArt.altBugZahlung);
      final akte = baue(eng);
      expect(akte.rueckstellungen, isNot(0),
          reason: 'Der Alt-Bug bildet eine Rueckstellung.');
      expect(akte.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${akte.aktiva} vs. Passiva ${akte.passiva}');
    });

    test('auch eine reine Kostenpartie bleibt ausgeglichen', () {
      final eng = EconomyEngine();
      for (var t = 1; t <= 5; t++) {
        eng.closeDay(t);
      }
      final akte = baue(eng);
      expect(akte.bilanzAusgeglichen, isTrue,
          reason: 'Aktiva ${akte.aktiva} vs. Passiva ${akte.passiva}');
      expect(akte.ergebnis, lessThan(0), reason: 'Nur Fixkosten = Verlust.');
    });
  });
}
