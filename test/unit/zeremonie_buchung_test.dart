import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/scrum.dart';

void main() {
  Zeremonie z(int tag, ZeremonieArt art) => Zeremonie(
        tag: tag,
        art: art,
        titel: 'Testzeremonie',
        leitung: 'Team',
        zweck: 'Test',
      );

  group('Zeremonien: genau-einmal-Buchung (GP-LOOP-03)', () {
    test('Halten bucht genau EINMAL, der zweite Aufruf ist ein No-Op', () {
      final e = EconomyEngine(const Balancing(), 10000);
      final z1 = z(12, ZeremonieArt.retro);
      final vorher = e.ledger.length;
      e.halteZeremonieAb(z1);
      final nachErstem = e.ledger.length;
      expect(nachErstem, greaterThan(vorher));
      e.halteZeremonieAb(z1);
      expect(e.ledger.length, nachErstem,
          reason: 'zweiter Aufruf darf nicht erneut buchen');
    });

    test('Auslassen bucht genau EINMAL, der zweite Aufruf ist ein No-Op', () {
      final e = EconomyEngine(const Balancing(), 10000);
      final z1 = z(12, ZeremonieArt.retro);
      e.lasseZeremonieAus(z1);
      final nachErstem = e.ledger.length;
      e.lasseZeremonieAus(z1);
      expect(e.ledger.length, nachErstem);
    });

    test('Halten und Auslassen derselben Zeremonie: nur das erste zaehlt', () {
      final e = EconomyEngine(const Balancing(), 10000);
      final z1 = z(15, ZeremonieArt.planning);
      e.halteZeremonieAb(z1);
      final nachHalten = e.ledger.length;
      e.lasseZeremonieAus(z1);
      expect(e.ledger.length, nachHalten,
          reason: 'nach dem Halten darf das Auslassen nicht mehr buchen');
      expect(e.istZeremonieGebucht(z1), isTrue);
    });

    test('verschiedene Zeremonien sind unabhaengig', () {
      final e = EconomyEngine(const Balancing(), 10000);
      final a = z(12, ZeremonieArt.retro);
      final b = z(12, ZeremonieArt.review);
      e.halteZeremonieAb(a);
      final nachA = e.ledger.length;
      e.halteZeremonieAb(b);
      expect(e.ledger.length, greaterThan(nachA));
    });

    test('markiereZeremonieGebucht sperrt eine Zeremonie (Wiederaufnahme)', () {
      final e = EconomyEngine(const Balancing(), 10000);
      final z1 = z(20, ZeremonieArt.retro);
      e.markiereZeremonieGebucht('20:retro');
      expect(e.istZeremonieGebucht(z1), isTrue);
      final vorher = e.ledger.length;
      e.halteZeremonieAb(z1);
      expect(e.ledger.length, vorher);
    });
  });
}
