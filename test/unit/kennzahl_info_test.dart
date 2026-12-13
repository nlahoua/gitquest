import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/kennzahl_info.dart';

void main() {
  group('Klartext-Hilfe je Kennzahl (GP-ONB-05)', () {
    test('die zentralen Kennzahlen haben eine Erklaerung', () {
      for (final k in [
        'firmenwert',
        'kapital',
        'schulden',
        'reputation',
        'qualitaet',
      ]) {
        final info = KennzahlInfo.fuer(k);
        expect(info, isNotNull, reason: 'Erklaerung fuer "$k" fehlt');
        expect(info!.titel.isNotEmpty, isTrue);
        expect(info.was.isNotEmpty, isTrue);
        expect(info.wie.isNotEmpty, isTrue);
        expect(info.warum.isNotEmpty, isTrue);
      }
    });
    test('der Schluessel im Eintrag stimmt mit dem Katalog-Schluessel', () {
      for (final e in KennzahlInfo.katalog.entries) {
        expect(e.value.schluessel, e.key);
      }
    });

    test('unbekannte Kennzahl => null (kein Absturz)', () {
      expect(KennzahlInfo.fuer('gibt-es-nicht'), isNull);
    });

    test('keine Erklaerung ist leer und jede beginnt nicht mit Leerzeichen',
        () {
      for (final info in KennzahlInfo.katalog.values) {
        for (final text in [info.was, info.wie, info.warum]) {
          expect(text.trim().length, greaterThan(10),
              reason: 'zu kurz in "${info.titel}"');
          expect(text.startsWith(' '), isFalse,
              reason: 'beginnt mit Leerzeichen in "${info.titel}"');
          expect(text.trim(), equals(text),
              reason: 'ueberzaehlige Rand-Leerzeichen in "${info.titel}"');
        }
      }
    });
  });
}
