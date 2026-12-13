// Unit-Tests: URSSACHENKETTE einer Buchung (Review 5, DAR-04).
//
// DIE ANFORDERUNG, die hier belegt wird:
//   Antippen einer Buchung zeigt ihre Herkunft als Kette, z. B.
//   „Huerde Anforderung geaendert -> 3 Punkte Nacharbeit -> 24 h x 52 EUR/h
//   -> -1.248 EUR". ABNAHME: Jede Buchung MIT Ursache hat eine Kette mit
//   mindestens zwei Gliedern.
//
// WAS DER TEST FESTHAELT:
//   1. Der Aufbau ist ehrlich: die Glieder kommen aus den eigenen Angaben der
//      Buchung (Ausloeser, Zwischenschritte, Formel) plus dem Betrag als
//      Schlussglied — nichts wird dazuerfunden.
//   2. Jede Buchung mit Ursache ergibt mindestens zwei Glieder.
//   3. Eine echte Huerde traegt den Zwischenschritt (Qualitaets-Daempfer) aus
//      der Engine — dieselbe Rechnung, die den Betrag gebucht hat.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/buchung_kette.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';

void main() {
  group('DAR-04 — der Aufbau der Kette', () {
    test('Ausloeser -> Zwischenschritt -> Formel -> Betrag, in Reihenfolge',
        () {
      const b = LedgerEntry(
        3,
        'Huerde: Anforderung geaendert',
        'Nacharbeit — Schwere mittel',
        -1248,
        8752,
        art: LedgerArt.huerde,
        kette: ['3 Punkte Nacharbeit', '24 h x 52 EUR/h'],
      );
      final k = b.ursachenkette;

      expect(k.glieder, [
        'Huerde: Anforderung geaendert',
        '3 Punkte Nacharbeit',
        '24 h x 52 EUR/h',
        'Nacharbeit — Schwere mittel',
        '−1.248 €',
      ]);
      expect(k.text, contains(' → '));
      expect(k.laenge, 5);
    });

    test('der Betrag wird als Vorzeichen + Tausenderpunkt angehaengt', () {
      const plus = LedgerEntry(1, 'Merge: Auth', 'size=3', 1234, 11234);
      const leer = LedgerEntry(1, 'Nullbuchung', 'nichts', 0, 0);

      expect(plus.ursachenkette.glieder.last, '+1.234 €');
      expect(leer.ursachenkette.glieder.last, '0 €');
    });

    test('ohne Formel bleibt die Kette bei zwei Gliedern stehen', () {
      const b = LedgerEntry(2, 'Reaktion: Abwarten', '', -50, 950,
          art: LedgerArt.huerde);

      final k = b.ursachenkette;
      expect(k.glieder, ['Reaktion: Abwarten', '−50 €']);
      expect(k.laenge, greaterThanOrEqualTo(2));
    });

    test('kein Glied steht doppelt — sonst wirkt die Kette wie ein Fehler', () {
      const b = LedgerEntry(2, 'Gleiche Zeile', 'Gleiche Zeile', -10, 90);

      expect(b.ursachenkette.glieder, ['Gleiche Zeile', '−10 €']);
    });
  });

  group('DAR-04 — die Kette an echten Buchungen', () {
    test('eine Huerde traegt den Zwischenschritt der Engine', () {
      final e = EconomyEngine();
      final h = HuerdenKatalog.baue(
        10,
        HuerdenArt.wechselndeAnforderung,
        HuerdenSchwere.mittel,
      );
      e.wendeHuerdeAn(h);
      final k = e.ledger.last.ursachenkette;

      expect(k.glieder.first, contains('Hürde'));
      expect(k.glieder, anyElement(contains('dämpft auf')),
          reason: 'der Qualitaets-Daempfer ist ein echtes Glied der Herkunft');
      expect(k.glieder.last, endsWith('€'));
      expect(k.laenge, greaterThanOrEqualTo(3));
    });

    test('JEDE Buchung mit Ursache hat mindestens zwei Glieder', () {
      final e = EconomyEngine();
      // Ein kurzer, deterministischer Verlauf: Arbeit, Bug, Review, Huerde,
      // Tageskosten. Genug Arten, um den Aufbau breit zu belegen.
      e.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
      e.apply(const SimEvent(2, EventType.bugFixed, 'Login-Bug', 2));
      e.apply(const SimEvent(3, EventType.reviewDone, 'Dark Mode', 1));
      e.wendeHuerdeAn(
        HuerdenKatalog.baue(4, HuerdenArt.umbau, HuerdenSchwere.schwer),
      );
      e.closeDay(5);

      expect(e.ledger, isNotEmpty);
      for (final b in e.ledger) {
        if (b.cause.trim().isEmpty) continue;
        final k = b.ursachenkette;
        expect(k.laenge, greaterThanOrEqualTo(2),
            reason: 'Buchung "${b.cause}" hat nur ${k.laenge} Glied(er)');
        expect(k.glieder.first, b.cause.trim());
        expect(k.glieder.last, endsWith('€'));
      }
    });
  });
}
