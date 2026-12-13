// AUF-04: Lücke mit Bausteinen füllen — Unit-Test der Lösungsregel mit zwei gültigen Varianten.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';

void main() {
  group('AUF-04 Lösungsregel mit zwei gültigen Varianten', () {
    test(
        'loesungsRegel akzeptiert mindestens zwei verschiedene gültige Varianten',
        () {
      final raetsel = CodeRaetsel.luecke(
        id: 'AUF-LUE-01',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Schleifen',
        code: ['for i in ___:', '    print(i)'],
        frage: 'Fülle die Lücke für 3 Durchläufe (0, 1, 2):',
        bausteine: ['range(3)', '[0, 1, 2]', 'range(4)', '[1, 2, 3]'],
        loesungsRegel: (gesetzte) {
          if (gesetzte.length != 1) return false;
          final val = gesetzte.first.trim();
          return val == 'range(3)' || val == '[0, 1, 2]';
        },
        erklaerung:
            'Sowohl range(3) als auch [0, 1, 2] erzeugen die Sequenz 0, 1, 2.',
      );

      expect(raetsel.istGueltig, isTrue);
      expect(raetsel.anzahlLuecken, 1);

      // Variante 1: range(3)
      expect(raetsel.istGueltigeLueckenLoesung(['range(3)']), isTrue);

      // Variante 2: [0, 1, 2]
      expect(raetsel.istGueltigeLueckenLoesung(['[0, 1, 2]']), isTrue);

      // Ungültige Varianten
      expect(raetsel.istGueltigeLueckenLoesung(['range(4)']), isFalse);
      expect(raetsel.istGueltigeLueckenLoesung(['[1, 2, 3]']), isFalse);
      expect(raetsel.istGueltigeLueckenLoesung([]), isFalse);
      expect(raetsel.istGueltigeLueckenLoesung(['range(3)', '[0, 1, 2]']),
          isFalse);
    });

    test('gueltigeLoesungen mit 2 Lücken und zwei gültigen Varianten', () {
      final raetsel = CodeRaetsel.luecke(
        id: 'AUF-LUE-02',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Bedingungen',
        code: ['while i ___ ___:', '    i += 1'],
        frage:
            'Fülle Vergleich und Grenzwert, sodass die Schleife bei 10 stoppt:',
        bausteine: ['<', '<=', '10', '9'],
        gueltigeLoesungen: [
          ['<', '10'],
          ['<=', '9'],
        ],
        erklaerung:
            '„i < 10“ und „i <= 9“ beenden die Schleife beide exakt vor der 10.',
      );

      expect(raetsel.istGueltig, isTrue);
      expect(raetsel.anzahlLuecken, 2);

      // Variante A: < 10
      expect(raetsel.istGueltigeLueckenLoesung(['<', '10']), isTrue);

      // Variante B: <= 9
      expect(raetsel.istGueltigeLueckenLoesung(['<=', '9']), isTrue);

      // Falsche Kombinationen
      expect(raetsel.istGueltigeLueckenLoesung(['<', '9']), isFalse);
      expect(raetsel.istGueltigeLueckenLoesung(['<=', '10']), isFalse);
      expect(raetsel.istGueltigeLueckenLoesung(['<']), isFalse);
    });

    test('Validierung harter Grenzen für Format luecke', () {
      final ohneBausteine = CodeRaetsel.luecke(
        id: 'UNG-1',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Syntax',
        code: ['x = ___'],
        frage: 'Frage',
        bausteine: [],
        gueltigeLoesungen: [
          ['1']
        ],
        erklaerung: 'Erklaerung',
      );
      expect(ohneBausteine.istGueltig, isFalse);

      final ohneLoesungOderRegel = CodeRaetsel.luecke(
        id: 'UNG-2',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Syntax',
        code: ['x = ___'],
        frage: 'Frage',
        bausteine: ['1', '2'],
        erklaerung: 'Erklaerung',
      );
      expect(ohneLoesungOderRegel.istGueltig, isFalse);
    });
  });
}
