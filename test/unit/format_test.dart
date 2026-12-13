import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/ui/format.dart';

void main() {
  group('TXT-04 Formatierer — Geld, Zahlen, Prozente, Tage', () {
    test('formatZahl formatiert Tausenderpunkte und echtes Minus', () {
      expect(formatZahl(0), equals('0'));
      expect(formatZahl(999), equals('999'));
      expect(formatZahl(1000), equals('1.000'));
      expect(formatZahl(10000), equals('10.000'));
      expect(formatZahl(1000000), equals('1.000.000'));
      expect(formatZahl(-1155), equals('−1.155'));
    });

    test('formatGeld formatiert Betraege mit Euro-Symbol und Tausenderpunkt',
        () {
      expect(formatGeld(0), equals('0 €'));
      expect(formatGeld(10000), equals('10.000 €'));
      expect(formatGeld(-1155), equals('−1.155 €'));
      expect(formatGeld(1500, mitVorzeichen: true), equals('+1.500 €'));
      expect(formatGeld(45000), equals('45.000 €'));
    });

    test('formatProzent formatiert Prozentsatz mit Leerzeichen vor %', () {
      expect(formatProzent(16), equals('16 %'));
      expect(formatProzent(95), equals('95 %'));
      expect(formatProzent(12.5, dezimalstellen: 1), equals('12,5 %'));
    });

    test('formatTage beachtet Singular und Plural und echtes Minus', () {
      expect(formatTage(1), equals('1 Tag'));
      expect(formatTage(2), equals('2 Tage'));
      expect(formatTage(1, mitVorzeichen: true), equals('+1 Tag'));
      expect(formatTage(-5), equals('−5 Tage'));
    });

    test('TXT-03 plural Helfer formatiert ohne (en)-Klammern', () {
      expect(plural(1, 'Tag', 'Tage'), equals('1 Tag'));
      expect(plural(2, 'Tag', 'Tage'), equals('2 Tage'));
      expect(plural(1, 'Änderung', 'Änderungen'), equals('1 Änderung'));
      expect(plural(3, 'Änderung', 'Änderungen'), equals('3 Änderungen'));
    });
  });
}
