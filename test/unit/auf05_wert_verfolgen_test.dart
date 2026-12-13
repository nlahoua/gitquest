// AUF-05: Werte Schritt für Schritt verfolgen — Unit-Tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';

void main() {
  group('AUF-05 Werte Schritt für Schritt verfolgen - Unit Tests', () {
    test('CodeRaetsel.wertVerfolgen erzeugt gültiges Rätsel mit Spuren', () {
      final raetsel = CodeRaetsel.wertVerfolgen(
        id: 'AUF-TR-01',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Variablen & Schleifen',
        code: ['x = 3', 'x = x * 2', 'y = x + 1'],
        frage: 'Verfolge den Code Schritt für Schritt:',
        zielVariable: 'y',
        zielZeile: 3,
        optionen: ['7', '6', '8', '5'],
        richtig: 0,
        spuren: [
          {'zeile': 1, 'code': 'x = 3', 'x': '3', 'y': '-'},
          {'zeile': 2, 'code': 'x = x * 2', 'x': '6', 'y': '-'},
          {'zeile': 3, 'code': 'y = x + 1', 'x': '6', 'y': '7'},
        ],
        erklaerung:
            'In Zeile 1 ist x=3, in Zeile 2 ist x=6, in Zeile 3 ergibt 6+1=7.',
      );

      expect(raetsel.istGueltig, isTrue);
      expect(raetsel.format, AufgabenFormat.wertVerfolgen);
      expect(raetsel.zielVariable, 'y');
      expect(raetsel.zielZeile, 3);
      expect(raetsel.spuren?.length, 3);
      expect(raetsel.istRichtig(0), isTrue);
      expect(raetsel.istRichtig(1), isFalse);
    });

    test('Validierung harter Grenzen für wertVerfolgen', () {
      const ohneVariable = CodeRaetsel(
        id: 'UNG-TR-1',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Variablen',
        typ: RaetselTyp.wert,
        format: AufgabenFormat.wertVerfolgen,
        code: ['a = 1'],
        frage: 'Frage',
        optionen: ['1', '2'],
        richtig: 0,
        zielZeile: 1,
        erklaerung: 'Erklaerung',
      );
      expect(ohneVariable.istGueltig, isFalse);

      final ungueltigeZielzeile = CodeRaetsel.wertVerfolgen(
        id: 'UNG-TR-2',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Variablen',
        code: ['a = 1'],
        frage: 'Frage',
        zielVariable: 'a',
        zielZeile: 5, // out of bounds
        optionen: ['1', '2'],
        richtig: 0,
        spuren: [],
        erklaerung: 'Erklaerung',
      );
      expect(ungueltigeZielzeile.istGueltig, isFalse);
    });
  });
}
