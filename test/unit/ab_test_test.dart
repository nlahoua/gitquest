import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/ab_test.dart';

void main() {
  group('Lokale A/B-Flags, stickig (GP-DATA-04)', () {
    test('gleiche Geraete-Kennung => immer dieselbe Variante', () {
      final a = AbZuordnung('geraet-abc');
      final b = AbZuordnung('geraet-abc');
      for (final e in AbKatalog.alle) {
        expect(a.varianteFuer(e), b.varianteFuer(e));
      }
    });
    test('stickig: eine bereits gezogene Variante bleibt', () {
      final z = AbZuordnung('geraet-abc');
      const e = AbKatalog.einstiegHinweis;
      final erste = z.varianteFuer(e);
      // Zweiter Aufruf aendert nichts.
      expect(z.varianteFuer(e), erste);
      // Wiederherstellung aus dem Speicher behaelt sie ebenfalls.
      final wieder = AbZuordnung('geraet-abc', z.zuordnungen);
      expect(wieder.varianteFuer(e), erste);
    });

    test('die Variante liegt immer im Katalog', () {
      for (var i = 0; i < 50; i++) {
        final z = AbZuordnung('geraet-$i');
        for (final e in AbKatalog.alle) {
          expect(e.varianten.map((v) => v.id), contains(z.varianteFuer(e)));
        }
      }
    });

    test('verschiedene Geraete streuen ueber die Varianten', () {
      final gesehen = <String>{};
      for (var i = 0; i < 40; i++) {
        gesehen.add(
            AbZuordnung('geraet-$i').varianteFuer(AbKatalog.einstiegHinweis));
      }
      expect(gesehen.length, greaterThan(1),
          reason: 'Der Hash muss ueber die Varianten streuen.');
    });

    test('Zuordnungen sind serialisierbar und wiederherstellbar', () {
      final z = AbZuordnung('geraet-x');
      for (final e in AbKatalog.alle) {
        z.varianteFuer(e);
      }
      final wieder = AbZuordnung('geraet-x', z.zuordnungen);
      expect(wieder.zuordnungen, z.zuordnungen);
    });

    test('nachId findet bekannte Experimente, unbekannte => null', () {
      expect(AbKatalog.nachId('einstieg-hinweis'), isNotNull);
      expect(AbKatalog.nachId('gibt-es-nicht'), isNull);
    });
  });
}
