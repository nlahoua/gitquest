// FIX-02: Ende des Aufgabenvorrats sauber behandeln.
//
// Abnahmekriterien:
// - waehle liefert nie eine beantwortete ID, solange unbeantwortete existieren
// - weicht auf andere Stufen aus, wenn die eigene Stufe erschöpft ist
// - liefert bei komplett leerem Vorrat null
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';

void main() {
  group('FIX-02 — Ende des Aufgabenvorrats sauber behandeln', () {
    test(
        'waehle liefert nie eine beantwortete ID, solange unbeantwortete existieren',
        () {
      final alle = CodeRaetselKatalog.alle;
      final beantwortet = <String>{};

      // 59 von 60 Rätseln beantworten
      for (var i = 0; i < alle.length - 1; i++) {
        beantwortet.add(alle[i].id);
      }

      expect(beantwortet.length, alle.length - 1);
      final letztesUebrig = alle.last.id;

      // waehle für Stufe 1 aufrufen (obwohl Stufe 1 komplett beantwortet ist)
      final r = CodeRaetselKatalog.waehle(
        stufe: 1,
        seed: 'test-seed',
        tag: 1,
        beantwortet: beantwortet,
      );

      expect(r, isNotNull);
      expect(r!.id, letztesUebrig);
      expect(beantwortet.contains(r.id), isFalse);
    });

    test('weicht auf andere Stufen aus, wenn aktuelle Stufe erschöpft ist', () {
      final stufe1Ids = CodeRaetselKatalog.jeStufe(1).map((r) => r.id).toSet();

      // Alle aus Stufe 1 als beantwortet markieren
      final r = CodeRaetselKatalog.waehle(
        stufe: 1,
        seed: 'seed',
        tag: 1,
        beantwortet: stufe1Ids,
      );

      expect(r, isNotNull);
      expect(stufe1Ids.contains(r!.id), isFalse,
          reason: 'Darf kein bereits gelöstes Rätsel aus Stufe 1 liefern');
      expect(r.stufe, isIn([2, 3]),
          reason: 'Muss auf Stufe 2 oder 3 ausgewichen sein');
    });

    test('bei komplett leerem Vorrat (alle 60 beantwortet) liefert waehle null',
        () {
      final alleIds = CodeRaetselKatalog.alle.map((r) => r.id).toSet();

      for (final stufe in [1, 2, 3]) {
        final r = CodeRaetselKatalog.waehle(
          stufe: stufe,
          seed: 'seed',
          tag: 5,
          beantwortet: alleIds,
        );
        expect(r, isNull, reason: 'Bei leerem Vorrat muss null zurückkommen');
      }
    });
  });
}
