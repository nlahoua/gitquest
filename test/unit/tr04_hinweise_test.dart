import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';

void main() {
  group('TR-04: Hinweise in zwei Stufen - Unit Tests', () {
    test('Benutzerdefinierte Hinweise werden vorrangig zurückgegeben', () {
      const r = CodeRaetsel(
        id: 'HINT-01',
        sprache: RaetselSprache.dart,
        stufe: 1,
        typ: RaetselTyp.ausgabe,
        thema: 'Test',
        frage: 'Was passiert hier?',
        code: ['final x = 42;'],
        optionen: ['42', 'null'],
        richtig: 0,
        erklaerung: 'x ist 42.',
        hinweis1: 'Schau dir die Konstante genau an.',
        hinweis2: 'Der Wert 42 wird direkt zugewiesen.',
      );

      expect(r.hinweis1, 'Schau dir die Konstante genau an.');
      expect(r.hinweis2, 'Der Wert 42 wird direkt zugewiesen.');
      expect(r.hinweisStufe1, 'Schau dir die Konstante genau an.');
      expect(r.hinweisStufe2, 'Der Wert 42 wird direkt zugewiesen.');
    });

    test('Themenspezifische Fallback-Hinweise für Stufe 1', () {
      const rSchleife = CodeRaetsel(
        id: 'HINT-LOOP',
        sprache: RaetselSprache.python,
        stufe: 1,
        typ: RaetselTyp.ausgabe,
        thema: 'Schleifen & Bedingungen',
        frage: 'Frage',
        code: ['for i in range(3): pass'],
        optionen: ['A', 'B'],
        richtig: 0,
        erklaerung: 'Erklärung',
      );
      expect(rSchleife.hinweisStufe1.toLowerCase(), contains('schleife'));

      const rListen = CodeRaetsel(
        id: 'HINT-LST',
        sprache: RaetselSprache.python,
        stufe: 1,
        typ: RaetselTyp.ausgabe,
        thema: 'Listen & Indizierung',
        frage: 'Frage',
        code: ['items[0]'],
        optionen: ['A', 'B'],
        richtig: 0,
        erklaerung: 'Erklärung',
      );
      expect(rListen.hinweisStufe1.toLowerCase(), contains('index'));

      const rGit = CodeRaetsel(
        id: 'HINT-GIT',
        sprache: RaetselSprache.git,
        stufe: 1,
        typ: RaetselTyp.git,
        thema: 'Git Branches',
        frage: 'Frage',
        code: ['git checkout main'],
        optionen: ['A', 'B'],
        richtig: 0,
        erklaerung: 'Erklärung',
      );
      expect(rGit.hinweisStufe1.toLowerCase(), contains('git'));
    });

    test('Formatspezifische Fallback-Hinweise für Stufe 2', () {
      const rFehler = CodeRaetsel(
        id: 'HINT-ERR',
        sprache: RaetselSprache.dart,
        stufe: 2,
        typ: RaetselTyp.fehlerzeile,
        thema: 'Fehlersuche',
        frage: 'Welche Zeile enthält den Fehler?',
        code: ['int x = 1;', 'String y = x;', 'print(y);'],
        optionen: ['Zeile 1', 'Zeile 2', 'Zeile 3', 'Kein Fehler'],
        richtig: 1,
        erklaerung: 'Typfehler in Zeile 2.',
        format: AufgabenFormat.fehlerzeile,
        fehlerZeile: 2,
      );
      expect(rFehler.hinweisStufe2, contains('Zeile 2'));

      final rOrdnen = CodeRaetsel.ordnen(
        id: 'HINT-ORD',
        sprache: RaetselSprache.dart,
        stufe: 2,
        thema: 'Logik',
        frage: 'Bringe die Zeilen in Reihenfolge',
        ungeordneteZeilen: ['print(a);', 'final a = 1;'],
        richtigeReihenfolge: [1, 0],
        erklaerung: 'Erst Zuweisung, dann Ausgabe.',
      );
      expect(rOrdnen.hinweisStufe2.toLowerCase(), contains('zuweisung'));

      final rLuecke = CodeRaetsel.luecke(
        id: 'HINT-GAP',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Syntax',
        frage: 'Ergänze den Code',
        code: ['def add(a, b):', '    ___ a + b'],
        bausteine: ['return', 'yield'],
        gueltigeLoesungen: [
          ['return']
        ],
        erklaerung: 'return gibt den Wert zurück.',
      );
      expect(rLuecke.hinweisStufe2.toLowerCase(), contains('lücke'));

      final rWert = CodeRaetsel.wertVerfolgen(
        id: 'HINT-TRC',
        sprache: RaetselSprache.dart,
        stufe: 2,
        thema: 'Trace',
        frage: 'Was ist der Endwert?',
        code: ['int counter = 0;', 'counter += 5;'],
        zielVariable: 'counter',
        zielZeile: 2,
        spuren: [
          {
            'zeile': 1,
            'werte': {'counter': 0}
          },
          {
            'zeile': 2,
            'werte': {'counter': 5}
          },
        ],
        optionen: ['0', '5'],
        richtig: 1,
        erklaerung: 'counter ist 5.',
      );
      expect(rWert.hinweisStufe2, contains('counter'));
    });

    test('Fabriken und gemischt erhalten Hinweise', () {
      final orig = CodeRaetsel.ordnen(
        id: 'HINT-FAC',
        sprache: RaetselSprache.python,
        stufe: 2,
        thema: 'Ordnen',
        frage: 'Sortiere',
        ungeordneteZeilen: ['b', 'a'],
        richtigeReihenfolge: [1, 0],
        erklaerung: 'a kommt vor b.',
        hinweis1: 'Alphabetisch denken.',
        hinweis2: 'a ist der erste Buchstabe.',
      );
      expect(orig.hinweis1, 'Alphabetisch denken.');
      expect(orig.hinweis2, 'a ist der erste Buchstabe.');

      final kopie = orig.gemischt(seed: 'test', zielPosition: 0);
      expect(kopie.hinweis1, 'Alphabetisch denken.');
      expect(kopie.hinweis2, 'a ist der erste Buchstabe.');
    });
  });
}
