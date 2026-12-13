// TR-01: Akademie als eigener Ort — Unit Tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';

void main() {
  group('TR-01 — Akademie Kernmodell & Modulkatalog', () {
    test('Katalog enthält Lernpfad-Module mit Stufen 1 bis 3', () {
      final module = AkademieKatalog.module;
      expect(module.length, greaterThanOrEqualTo(5));

      final stufen = module.map((m) => m.stufe).toSet();
      expect(stufen, containsAll([1, 2, 3]));

      for (final m in module) {
        expect(m.id, isNotEmpty);
        expect(m.titel, isNotEmpty);
        expect(m.beschreibung, isNotEmpty);
        expect(m.thema, isNotEmpty);
        expect(m.anzahlAufgaben, greaterThanOrEqualTo(1));
      }
    });

    test(
        'modulNachId findet vorhandene Module und liefert null bei unbekannter ID',
        () {
      final m1 = AkademieKatalog.modulNachId('MOD-01');
      expect(m1, isNotNull);
      expect(m1!.titel, contains('Variablen'));

      final mUnbekannt = AkademieKatalog.modulNachId('UNBEKANNT');
      expect(mUnbekannt, isNull);
    });

    test('aufgabenFuerModul liefert Aufgaben für die Themen', () {
      final mVar = AkademieKatalog.modulNachId('MOD-01')!;
      final aufgaben = AkademieKatalog.aufgabenFuerModul(mVar);
      expect(aufgaben, isNotEmpty);
      expect(aufgaben.every((a) => a.passtZuThema('Variablen')), isTrue);
    });
  });
}
