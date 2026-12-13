// AUF-07: Welcher Test findet den Fehler? — Unit-Tests.
// Akzeptanzkriterium: Katalog enthält mindestens 5 solcher Aufgaben; Unit-Test prüft, dass genau ein Testfall fehlschlägt.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';

void main() {
  group('AUF-07 Welcher Test findet den Fehler? - Unit Tests', () {
    test('Katalog enthält mindestens 5 solcher Aufgaben', () {
      final aufgaben = CodeRaetselKatalog.testAuswahlAufgaben;
      expect(aufgaben.length, greaterThanOrEqualTo(5));

      for (final r in aufgaben) {
        expect(r.istGueltig, isTrue, reason: '${r.id} ist ungültig');
        expect(r.format, AufgabenFormat.testAuswahl);
        expect(r.testFaelle, isNotNull);
        expect(r.testFaelle!.length, inInclusiveRange(3, 4));
        expect(r.fehlschlagenderTest, isNotNull);
        expect(r.fehlschlagenderTest!,
            inInclusiveRange(0, r.testFaelle!.length - 1));
      }
    });

    test(
        'Unit-Test prüft, dass in jeder Aufgabe genau ein Testfall fehlschlägt',
        () {
      final aufgaben = CodeRaetselKatalog.testAuswahlAufgaben;

      // 1. TST-01: ist_volljaehrig(alter) { return alter > 18 }
      final tst1 = aufgaben.firstWhere((r) => r.id == 'TST-01');
      bool fn1(int alter) => alter > 18;
      final results1 = [
        fn1(17) == false, // Test 0: erwartet false -> true (PASS)
        fn1(18) == true, // Test 1: erwartet true, liefert false -> false (FAIL)
        fn1(19) == true, // Test 2: erwartet true -> true (PASS)
        fn1(21) == true, // Test 3: erwartet true -> true (PASS)
      ];
      final failingIndices1 = [
        for (var i = 0; i < results1.length; i++)
          if (!results1[i]) i
      ];
      expect(failingIndices1.length, 1,
          reason: 'Genau ein Testfall muss fehlschlagen');
      expect(failingIndices1.first, tst1.fehlschlagenderTest);

      // 2. TST-02: mittelwert(zahlen) { if (zahlen == null) return 0.0; return sum/len; }
      final tst2 = aufgaben.firstWhere((r) => r.id == 'TST-02');
      double? fn2(List<int>? zahlen) {
        if (zahlen == null) return 0.0;
        if (zahlen.isEmpty) {
          return null; // Simuliert ZeroDivisionError als Null/Fehlschlag
        }
        return zahlen.reduce((a, b) => a + b) / zahlen.length;
      }

      final results2 = [
        fn2([2, 4]) == 3.0,
        fn2([10]) == 10.0,
        fn2([]) == 0.0, // liefert null != 0.0 -> FAIL
        fn2(null) == 0.0,
      ];
      final failingIndices2 = [
        for (var i = 0; i < results2.length; i++)
          if (!results2[i]) i
      ];
      expect(failingIndices2.length, 1);
      expect(failingIndices2.first, tst2.fehlschlagenderTest);

      // 3. TST-03: ist_schaltjahr(jahr) { return jahr % 4 == 0; }
      final tst3 = aufgaben.firstWhere((r) => r.id == 'TST-03');
      bool fn3(int jahr) => jahr % 4 == 0;
      final results3 = [
        fn3(2024) == true,
        fn3(2023) == false,
        fn3(1900) == false, // liefert true != false -> FAIL
        fn3(2000) == true,
      ];
      final failingIndices3 = [
        for (var i = 0; i < results3.length; i++)
          if (!results3[i]) i
      ];
      expect(failingIndices3.length, 1);
      expect(failingIndices3.first, tst3.fehlschlagenderTest);

      // 4. TST-04: rabatt(betrag) { if (b > 100) return 20; if (b > 50) return 10; return 0; }
      final tst4 = aufgaben.firstWhere((r) => r.id == 'TST-04');
      int fn4(int betrag) {
        if (betrag > 100) return 20;
        if (betrag > 50) return 10;
        return 0;
      }

      final results4 = [
        fn4(30) == 0,
        fn4(75) == 10,
        fn4(100) == 20, // liefert 10 != 20 -> FAIL
        fn4(150) == 20,
      ];
      final failingIndices4 = [
        for (var i = 0; i < results4.length; i++)
          if (!results4[i]) i
      ];
      expect(failingIndices4.length, 1);
      expect(failingIndices4.first, tst4.fehlschlagenderTest);

      // 5. TST-05: klammern_ok(s) { return s.count('(') == s.count(')'); }
      final tst5 = aufgaben.firstWhere((r) => r.id == 'TST-05');
      bool fn5(String s) =>
          RegExp(r'\(').allMatches(s).length ==
          RegExp(r'\)').allMatches(s).length;
      final results5 = [
        fn5('()') == true,
        fn5('(())') == true,
        fn5('(') == false,
        fn5(')(') == false, // liefert true != false -> FAIL
      ];
      final failingIndices5 = [
        for (var i = 0; i < results5.length; i++)
          if (!results5[i]) i
      ];
      expect(failingIndices5.length, 1);
      expect(failingIndices5.first, tst5.fehlschlagenderTest);

      // 8. INH-03 — TST-08: istLeer(text) { return text.length === 1; }
      final tst8 = aufgaben.firstWhere((r) => r.id == 'TST-08');
      bool fn8(String text) => text.length == 1;
      final results8 = [
        fn8('ab') == false,
        fn8('') == true, // liefert false != true -> FAIL
        fn8('abc') == false,
        fn8('hallo') == false,
      ];
      final failingIndices8 = [
        for (var i = 0; i < results8.length; i++)
          if (!results8[i]) i,
      ];
      expect(failingIndices8, [tst8.fehlschlagenderTest]);

      // 12. INH-03 — TST-12: findeIndex (mit schließender Klammer)
      final tst12 = aufgaben.firstWhere((r) => r.id == 'TST-12');
      expect(tst12.code.join('\n').trim().endsWith('}'), isTrue);
      int fn12(List<int> a, int x) {
        int l = 0, r = a.length - 1;
        while (l < r) {
          int m = (l + r) ~/ 2;
          if (a[m] == x) return m;
          if (a[m] < x) {
            l = m + 1;
          } else {
            r = m;
          }
        }
        return -1;
      }

      final results12 = [
        fn12([1, 3, 5], 1) == 0,
        fn12([1, 3, 5], 3) == 1,
        fn12([1, 3, 5], 5) == 2, // liefert -1 != 2 -> FAIL
        fn12([1, 3, 5], 2) == -1,
      ];
      final failingIndices12 = [
        for (var i = 0; i < results12.length; i++)
          if (!results12[i]) i,
      ];
      expect(failingIndices12, [tst12.fehlschlagenderTest]);
    });

    test('Validierung harter Grenzen für testAuswahl', () {
      const zuWenigTests = CodeRaetsel(
        id: 'UNG-TST-1',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Tests',
        typ: RaetselTyp.ausgabe,
        format: AufgabenFormat.testAuswahl,
        code: ['x = 1'],
        frage: 'Frage',
        testFaelle: ['Test 1', 'Test 2'], // min 3 erforderlich
        fehlschlagenderTest: 0,
        erklaerung: 'Erklaerung',
      );
      expect(zuWenigTests.istGueltig, isFalse);

      final ungueltigerIndex = CodeRaetsel.testAuswahl(
        id: 'UNG-TST-2',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Tests',
        code: ['x = 1'],
        frage: 'Frage',
        testFaelle: ['Test 1', 'Test 2', 'Test 3'],
        fehlschlagenderTest: 3, // out of range 0..2
        erklaerung: 'Erklaerung',
      );
      expect(ungueltigerIndex.istGueltig, isFalse);
    });
  });
}
