// SP-01: Team-Regeln — weniger, aber groessere Entscheidungen.
//
// Die Regel ist kein Zug, sondern eine Haltung: einmal gesetzt, gilt sie
// jeden Tag, bis der Spieler sie aendert. Dieses Testfile prueft, dass
//   * jede Regel ein echter Handel ist (beide Pole etwas kosten UND bringen),
//   * die Standardhaltung gruendlich ist (Qualitaet vor Tempo),
//   * die Merge-Regel nur wirkt, wenn an dem Tag ein Merge anstand,
//   * das Entscheidungs-Budget je Sprint bei zwei liegt und greift,
//   * Serialisierung verlustfrei ist (App-Neustart).
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/team_regeln.dart';

void main() {
  group('SP-01 — jede Regel ist ein echter Handel', () {
    test('alle sechs Regel/Haltung-Kombinationen haben Titel und Handel', () {
      for (final art in Regelart.values) {
        for (final h in RegelHaltung.values) {
          final r = TeamRegel(art, h);
          expect(r.titel, isNotEmpty);
          expect(r.handel, isNotEmpty,
              reason: 'Jede Regel muss ihren Handel ehrlich benennen.');
        }
      }
    });

    test('die Titel sind paarweise verschieden (kein "alles gut")', () {
      final titel = <String>{};
      for (final art in Regelart.values) {
        for (final h in RegelHaltung.values) {
          expect(titel.add(TeamRegel(art, h).titel), isTrue);
        }
      }
    });

    test('jede Regel wirkt — keine Haltung ist wirkungslos', () {
      for (final art in Regelart.values) {
        for (final h in RegelHaltung.values) {
          final w = TeamRegel(art, h).tagesWirkung();
          final summe = w.kapital.abs() +
              w.qualitaet.abs() +
              w.reputation.abs() +
              w.bugs.abs() +
              w.techDebt.abs() +
              w.tage.abs();
          expect(summe, greaterThan(0),
              reason: '${TeamRegel(art, h).titel} hat keine Wirkung.');
        }
      }
    });

    test('die schnelle Merge-Regel nimmt Debt auf, die gruendliche tilgt', () {
      final schnell =
          const TeamRegel(Regelart.merge, RegelHaltung.schnell).tagesWirkung();
      final gruendlich =
          const TeamRegel(Regelart.merge, RegelHaltung.gruendlich)
              .tagesWirkung();
      expect(schnell.techDebt, greaterThan(0));
      expect(schnell.qualitaet, lessThan(0));
      expect(gruendlich.techDebt, lessThan(0));
      expect(gruendlich.qualitaet, greaterThan(0));
    });
  });

  group('SP-01 — der Regelsatz', () {
    test('Standard arbeitet gruendlich (Qualitaet vor Tempo)', () {
      final r = TeamRegelsatz.standard();
      for (final art in Regelart.values) {
        expect(r.haltung(art), RegelHaltung.gruendlich);
      }
      expect(r.hatSchnelleRegel, isFalse);
    });

    test('setze liefert die alte Haltung zurueck, null bei Gleichstand', () {
      final r = TeamRegelsatz.standard();
      expect(r.setze(Regelart.merge, RegelHaltung.schnell),
          RegelHaltung.gruendlich);
      expect(r.setze(Regelart.merge, RegelHaltung.schnell), isNull,
          reason: 'Unveraendert -> nichts zu merken.');
      expect(r.hatSchnelleRegel, isTrue);
    });

    test('die Merge-Regel wirkt nur, wenn ein Merge anstand', () {
      final r = TeamRegelsatz.standard()
        ..setze(Regelart.merge, RegelHaltung.schnell);
      final mitMerge = r.tagesWirkung(hatMerge: true);
      final ohneMerge = r.tagesWirkung(hatMerge: false);
      expect(mitMerge.techDebt, greaterThan(ohneMerge.techDebt),
          reason: 'Ohne Merge darf die Merge-Regel kein Debt aufnehmen.');
      expect(r.wirkendeRegelnHeute(hatMerge: false).length,
          r.wirkendeRegelnHeute(hatMerge: true).length - 1);
    });
  });

  group('SP-01 — Serialisierung (App-Neustart)', () {
    test('toJson/fromJson ist verlustfrei', () {
      final r = TeamRegelsatz.standard()
        ..setze(Regelart.bug, RegelHaltung.schnell);
      final wieder = TeamRegelsatz.fromJson(r.toJson());
      for (final art in Regelart.values) {
        expect(wieder.haltung(art), r.haltung(art));
      }
    });

    test('leeres/fehlendes JSON faellt auf den Standard zurueck', () {
      expect(TeamRegelsatz.fromJson(null).haltung(Regelart.merge),
          RegelHaltung.gruendlich);
      expect(TeamRegelsatz.fromJson({}).haltung(Regelart.bug),
          RegelHaltung.gruendlich);
    });
  });

  group('SP-01 — Entscheidungs-Budget je Sprint', () {
    test('hoechstens zwei Situations-Entscheidungen pro Sprint', () {
      final b = SprintEntscheidungsBudget.leer();
      expect(SprintEntscheidungsBudget.proSprint, 2);
      expect(b.hatPlatz(1), isTrue);
      expect(b.verbuche(1), isTrue);
      expect(b.verbuche(1), isTrue);
      expect(b.hatPlatz(1), isFalse);
      expect(b.verbuche(1), isFalse,
          reason: 'Die dritte Entscheidung darf NICHT vorgelegt werden.');
      expect(b.gezaehlt(1), 2);
    });

    test('das Budget gilt je Sprint, nicht global', () {
      final b = SprintEntscheidungsBudget.leer()
        ..verbuche(1)
        ..verbuche(1);
      expect(b.hatPlatz(1), isFalse);
      expect(b.hatPlatz(2), isTrue);
    });

    test('Serialisierung ist verlustfrei', () {
      final b = SprintEntscheidungsBudget.leer()
        ..verbuche(3)
        ..verbuche(3);
      final wieder = SprintEntscheidungsBudget.fromJson(b.toJson());
      expect(wieder.gezaehlt(3), 2);
      expect(wieder.hatPlatz(3), isFalse);
    });
  });
}
