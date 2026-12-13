// Tests fuer #119 — eine ausgelassene Zeremonie ist KEINE Einnahme.
//
// Vorher buchte lasseZeremonieAus() die "Ersparnis" (60 % der Kosten) als
// positiven Betrag ins Hauptbuch. Damit stieg das Kapital, obwohl nichts
// eingenommen wurde, und der Abschluss-Report zaehlte "Uebersprungene
// Zeremonien" als Umsatzquelle.
//
// Neu: gebucht wird nur das Feuerloeschen (40 % der Kosten) als Ausgabe.
// Die Ersparnis ist eine eigene Kennzahl (EngineState.zeremonienErsparnis).
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/scrum.dart';

Zeremonie _retro(int tag) => Zeremonie(
      tag: tag,
      art: ZeremonieArt.retro,
      titel: 'Retro',
      leitung: 'Team',
      zweck: 'Aus Fehlern lernen.',
    );

void main() {
  group('#119 Ausgelassene Zeremonie senkt das Kapital', () {
    test('nach lasseZeremonieAus(retro) sinkt das Kapital um 96 EUR', () {
      final eng = EconomyEngine();
      final vorher = eng.s.capital;
      // Retro kostet 240 EUR -> Feuerloeschen 40 % = 96 EUR.
      eng.lasseZeremonieAus(_retro(3));
      expect(eng.s.capital, lessThan(vorher),
          reason: 'Auslassen darf das Kapital nicht erhoehen.');
      expect(vorher - eng.s.capital, closeTo(96.0, 1e-9));
    });

    test('es wird KEINE positive Buchung fuer die Ersparnis erzeugt', () {
      final eng = EconomyEngine();
      eng.lasseZeremonieAus(_retro(3));
      final buchung = eng.ledger.single;
      expect(buchung.amount, lessThan(0),
          reason: 'Die Buchung ist eine Ausgabe, keine Einnahme.');
      expect(buchung.cause, startsWith('Übersprungen: '));
    });

    test('die Ersparnis wird als Kennzahl gefuehrt (60 % der Kosten)', () {
      final eng = EconomyEngine();
      eng.lasseZeremonieAus(_retro(3));
      expect(eng.s.zeremonienErsparnis, closeTo(240 * 0.6, 1e-9));
    });
  });

  group('#119 Der Abschluss-Report fuehrt keine Einnahme daraus', () {
    test('kein Posten "Uebersprungene Zeremonien" unter den Einnahmen', () {
      final firma = Firma('Test GmbH', EconomyEngine());
      firma.engine.lasseZeremonieAus(_retro(3));
      firma.engine.lasseZeremonieAus(_retro(6));

      final report = AbschlussReport.aus(firma);
      // Die Einnahmen enthalten keinen Posten aus uebersprungenen Zeremonien.
      for (final e in report.einnahmen) {
        expect(e.titel, isNot(contains('Übersprungen')));
        expect(e.titel, isNot(contains('Zeremonie')));
      }
      // Als KOSTEN tauchen sie dagegen auf.
      expect(
        report.kosten.any((k) => k.titel.contains('Übersprungen')),
        isTrue,
        reason: 'Das Feuerlöschen ist ein Kostenposten.',
      );
    });
  });
}
