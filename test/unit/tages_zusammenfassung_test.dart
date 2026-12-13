import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/juice.dart';

void main() {
  LedgerEntry b(int tag, double betrag, LedgerArt art) =>
      LedgerEntry(tag, 'Test', 'formel', betrag, 0, art: art);

  group('Tages-Zusammenfassung (GP-LOOP-10)', () {
    test('leerer Tag: leer, Netto 0, klarer Text', () {
      final z = TagesZusammenfassung.aus([], 5);
      expect(z.leer, isTrue);
      expect(z.netto, 0);
      expect(z.richtung, 0);
      expect(z.text, contains('nichts gebucht'));
    });

    test('Einnahmen-Tag: Netto positiv, Richtung +1', () {
      final z = TagesZusammenfassung.aus([
        b(5, 2500, LedgerArt.merge),
        b(5, 800, LedgerArt.release),
      ], 5);
      expect(z.netto, closeTo(3300, 0.01));
      expect(z.richtung, 1);
      expect(z.anzahl, 2);
      expect(z.text, contains('+3.300 €'));
    });

    test('Kosten-Tag: Netto negativ, Richtung -1', () {
      final z = TagesZusammenfassung.aus([
        b(7, -220, LedgerArt.fixkosten),
        b(7, -1800, LedgerArt.huerde),
      ], 7);
      expect(z.netto, closeTo(-2020, 0.01));
      expect(z.richtung, -1);
    });

    test('nur der gefragte Tag zaehlt', () {
      final z = TagesZusammenfassung.aus([
        b(5, 1000, LedgerArt.merge),
        b(6, 2000, LedgerArt.merge),
      ], 5);
      expect(z.netto, closeTo(1000, 0.01));
      expect(z.anzahl, 1);
    });

    test('Buchung mit Betrag 0 zaehlt als Buchung, Netto bleibt 0', () {
      final z = TagesZusammenfassung.aus([
        b(3, 0, LedgerArt.verzug),
      ], 3);
      expect(z.anzahl, 1);
      expect(z.netto, 0);
      expect(z.richtung, 0);
    });

    test('die Posten sind der Tages-Feed in Reihenfolge', () {
      final z = TagesZusammenfassung.aus([
        b(4, 500, LedgerArt.merge),
        b(4, -100, LedgerArt.fixkosten),
      ], 4);
      expect(z.posten.length, 2);
      expect(z.posten.first.titel.isNotEmpty, isTrue);
    });
  });
}
