// LRN-02 (Review 5): Das Glossar als Vertrag.
//
// Die Anforderung nennt eine Zahl (>= 40 Begriffe). Der Test haelt sie fest —
// und dazu, dass jeder Begriff wirklich erklaert ist und sich finden laesst.
//
// Reine Daten — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/glossar.dart';
import 'package:gitquest/core/lernziele.dart';

void main() {
  group('LRN-02 — das Glossar', () {
    test('es gibt mindestens 40 Begriffe', () {
      expect(Glossar.alle.length, greaterThanOrEqualTo(40),
          reason: 'Die Anforderung nennt >= 40 Begriffe; '
              'es sind ${Glossar.alle.length}.');
    });

    test('jeder Begriff hat Namen und Erklaerung', () {
      for (final e in Glossar.alle) {
        expect(e.begriff.trim(), isNotEmpty);
        expect(e.kurz.trim(), isNotEmpty,
            reason: '${e.begriff} ohne Erklaerung.');
        expect(e.kurz.length, greaterThan(15),
            reason: '${e.begriff}: die Erklaerung ist keine Worthuelle.');
      }
    });

    test('die Begriffe sind eindeutig', () {
      final gesehen = <String>{};
      for (final e in Glossar.alle) {
        final k = e.begriff.toLowerCase();
        expect(gesehen.add(k), isTrue,
            reason: 'Doppelter Begriff: ${e.begriff}');
      }
    });

    test('die Kernbegriffe des Modells sind dabei', () {
      for (final begriff in [
        'Kasse',
        'Ergebnis',
        'Bilanz',
        'Rückstellung',
        'Überschuldung',
        'Angebot',
        'Marge',
        'Tech-Debt',
      ]) {
        expect(Glossar.finde(begriff), isNotNull,
            reason: '$begriff fehlt im Glossar.');
      }
    });

    test('finde arbeitet ohne Ruecksicht auf Gross-/Kleinschreibung', () {
      expect(Glossar.finde('kasse')?.begriff, 'Kasse');
      expect(Glossar.finde('  BILANZ ')?.begriff, 'Bilanz');
      expect(Glossar.finde('gibtesnicht'), isNull);
    });

    test('das Glossar haengt an der Lernschicht (erreichbar)', () {
      expect(glossar, same(Glossar.alle));
      expect(glossar.length, Glossar.alle.length);
    });

    test('wo es eine Rechnung gibt, steht sie dabei', () {
      final mitFormel = Glossar.alle.where((e) => e.formel != null).length;
      expect(mitFormel, greaterThanOrEqualTo(10),
          reason:
              'Die Erklaerschicht soll die Formeln zeigen, nicht nur Worte.');
    });
  });
}
