// CR-01/CR-02/CR-03/CR-08/CR-11: Katalogpruefung der Code-Raetsel.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';

void main() {
  final alle = CodeRaetselKatalog.alle;
  group('CR-11 — harte Grenzen je Raetsel', () {
    test('jedes Raetsel erfuellt die Grenzen', () {
      for (final r in alle) {
        expect(r.istGueltig, isTrue, reason: '${r.id} ist ungueltig');
        expect(r.code.length, inInclusiveRange(1, 8), reason: r.id);
        for (final z in r.code) {
          expect(z.length, lessThanOrEqualTo(38),
              reason: '${r.id}: Zeile "$z" zu lang');
        }
        expect(r.optionen.length, 4, reason: r.id);
        expect(r.richtig, inInclusiveRange(0, 3), reason: r.id);
      }
    });

    test('IDs sind eindeutig', () {
      final ids = alle.map((r) => r.id).toSet();
      expect(ids.length, alle.length, reason: 'doppelte IDs');
    });

    test('ein Raetsel mit 9 Zeilen, 3 Optionen oder richtig=4 ist ungueltig',
        () {
      CodeRaetsel kaputt({
        List<String>? code,
        List<String>? optionen,
        int? richtig,
      }) =>
          CodeRaetsel(
            id: 'CR-X',
            sprache: RaetselSprache.dart,
            stufe: 1,
            thema: 'Test',
            typ: RaetselTyp.ausgabe,
            code: code ??
                ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'], // 9 Zeilen
            frage: '?',
            optionen: optionen ?? const ['1', '2', '3'],
            richtig: richtig ?? 0,
            erklaerung: 'weil',
            fehlschluss: const {1: 'a', 2: 'b', 3: 'c'},
          );
      expect(kaputt().istGueltig, isFalse, reason: '9 Zeilen');
      expect(
          kaputt(code: const ['a'], optionen: const ['1', '2', '3', '4'])
              .istGueltig,
          isTrue,
          reason: 'gueltig mit 1 Zeile und 4 Optionen');
      expect(
          kaputt(
            code: const ['a'],
            richtig: 4,
            optionen: const ['1', '2', '3', '4'],
          ).istGueltig,
          isFalse,
          reason: 'richtig=4');
    });
  });

  group('CR-02 — fuenf Fragetypen', () {
    test('jeder Typ kommt mindestens 8-mal vor', () {
      for (final typ in RaetselTyp.values) {
        final n = alle.where((r) => r.typ == typ).length;
        expect(n, greaterThanOrEqualTo(8), reason: typ.name);
      }
    });
  });

  group('CR-03 — 60 Raetsel, 20 je Stufe', () {
    test('Gesamtzahl und Stufenverteilung', () {
      expect(alle.length, greaterThanOrEqualTo(60));
      for (final stufe in [1, 2, 3]) {
        final n = alle.where((r) => r.stufe == stufe).length;
        expect(n, greaterThanOrEqualTo(20), reason: 'Stufe $stufe');
      }
    });

    test('alle Sprachen sind vertreten', () {
      for (final sp in RaetselSprache.values) {
        expect(alle.any((r) => r.sprache == sp), isTrue, reason: sp.name);
      }
    });
  });

  group('CR-08 — Determinismus und keine Wiederholung', () {
    test('gleicher Seed ergibt gleiche Raetsel in gleicher Reihenfolge', () {
      final a = <String>[];
      final b = <String>[];
      for (var t = 1; t <= 10; t++) {
        a.add(CodeRaetselKatalog.waehle(stufe: 1, seed: 's', tag: t)!.id);
        b.add(CodeRaetselKatalog.waehle(stufe: 1, seed: 's', tag: t)!.id);
      }
      expect(a, b);
    });

    test('ueber 20 Anfragen je Stufe keine Wiederholung (bis Stufe erschoepft)',
        () {
      for (final stufe in [1, 2, 3]) {
        final beantwortet = <String>{};
        final gesehen = <String>{};
        for (var t = 1; t <= 20; t++) {
          final r = CodeRaetselKatalog.waehle(
            stufe: stufe,
            seed: 'x',
            tag: t,
            beantwortet: beantwortet,
          )!;
          expect(gesehen.add(r.id), isTrue,
              reason: 'Stufe $stufe, Wiederholung bei Tag $t: ${r.id}');
          beantwortet.add(r.id);
        }
      }
    });
  });

  group('VER-02 — Antworten mischen', () {
    test('richtige Antwort faellt gleichmaessig auf A bis D', () {
      // Reihum ueber den Katalog: Position = Index modulo 4. Ueber alle 60
      // Raetsel liegt die richtige Antwort so auf jeder Position mindestens
      // 12-mal (15 je Position bei 60 Raetseln).
      final jePosition = [0, 0, 0, 0];
      for (var i = 0; i < alle.length; i++) {
        final gemischt = alle[i].gemischt(seed: 'spiel', zielPosition: i % 4);
        jePosition[gemischt.richtig]++;
        // Die Optionen bleiben dieselbe Menge, nur umsortiert.
        expect(gemischt.optionen.toSet(), alle[i].optionen.toSet(),
            reason: alle[i].id);
      }
      for (final n in jePosition) {
        expect(n, greaterThanOrEqualTo(12), reason: 'Position zu selten');
      }
    });

    test('gleicher Seed ergibt dieselbe Mischung (deterministisch)', () {
      final a = alle[0].gemischt(seed: 's', zielPosition: 2);
      final b = alle[0].gemischt(seed: 's', zielPosition: 2);
      expect(a.optionen, b.optionen);
      expect(a.richtig, b.richtig);
      expect(a.frage, b.frage);
    });

    test('Fehlschluesse wandern mit ihren Optionen mit', () {
      final r = alle[0];
      final g = r.gemischt(seed: 's', zielPosition: 3);
      // Jede falsche Option behaelt ihren Fehlschluss-Text.
      for (var i = 0; i < 4; i++) {
        if (i == g.richtig) continue;
        final text = g.fehlschluss[i] ?? '';
        expect(text, isNotEmpty, reason: '${r.id} Position $i');
        expect(r.optionen.contains(g.optionen[i]), isTrue);
      }
    });
  });
}
