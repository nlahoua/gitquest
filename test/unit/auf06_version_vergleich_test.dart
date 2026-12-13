// AUF-06: Welche Version würdest du mergen? — Unit-Tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';

void main() {
  group('AUF-06 Versionen vergleichen - Unit Tests', () {
    test('CodeRaetsel.versionVergleich erzeugt gültige Vergleichsaufgabe', () {
      final raetsel = CodeRaetsel.versionVergleich(
        id: 'AUF-VER-01',
        sprache: RaetselSprache.dart,
        stufe: 2,
        thema: 'Fehlerbehandlung',
        codeA: ['int parseZahl(String s) {', '  return int.parse(s);', '}'],
        codeB: ['int? parseZahl(String s) {', '  return int.tryParse(s);', '}'],
        frage: 'Welche Version würdest du in den main-Branch mergen?',
        bessereVersion: 1, // Version B ist besser
        kriterien: [
          'Besser lesbar und kürzer',
          'Behandelt den Fehlerfall ohne Crash',
          'Einfacher automatisiert testbar',
        ],
        richtigesKriterium: 1, // Kriterium 1: Behandelt Fehlerfall
        erklaerung:
            'int.tryParse verhindert ungefangene FormatExceptions bei ungültigen Eingaben.',
      );

      expect(raetsel.istGueltig, isTrue);
      expect(raetsel.format, AufgabenFormat.versionVergleich);
      expect(raetsel.bessereVersion, 1);
      expect(raetsel.kriterien?.length, 3);
      expect(raetsel.richtigesKriterium, 1);
    });

    test('Validierung harter Grenzen für versionVergleich', () {
      final ungueltigeVersion = CodeRaetsel.versionVergleich(
        id: 'UNG-VER-1',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Syntax',
        codeA: ['x = 1'],
        codeB: ['x = 2'],
        frage: 'Welche Version?',
        bessereVersion: 2, // Ungültig: muss 0 oder 1 sein
        kriterien: ['A', 'B'],
        richtigesKriterium: 0,
        erklaerung: 'Erklaerung',
      );
      expect(ungueltigeVersion.istGueltig, isFalse);

      const leereKriterien = CodeRaetsel(
        id: 'UNG-VER-2',
        sprache: RaetselSprache.python,
        stufe: 1,
        thema: 'Syntax',
        typ: RaetselTyp.ausgabe,
        format: AufgabenFormat.versionVergleich,
        code: ['x = 1'],
        codeB: ['x = 2'],
        frage: 'Frage',
        bessereVersion: 0,
        kriterien: ['Nur ein Kriterium'],
        richtigesKriterium: 0,
        erklaerung: 'Erklaerung',
      );
      expect(leereKriterien.istGueltig, isFalse);
    });
  });
}
