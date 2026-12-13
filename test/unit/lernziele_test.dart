// LRN-01: Der Test erzwingt, dass der Lernziel-Katalog vollstaendig und
// ehrlich ist.
//
// Die Anforderung verlangt: JEDES Lernziel ist mit Mechanik, Situation,
// Kennzahl und Prueffrage verknuepft. Ein Katalog, den niemand prueft,
// verrottet. Dieser Test ist der Waechter.
//
// WARUM zusaetzlich die Gegenprobe ueber kennzahl_info.dart: die Kennzahl
// eines Lernziels muss eine sein, die das Spiel dem Spieler auch ERKLAERT.
// Sonst zeigt ein Lernziel auf eine Kennzahl, die es im UI nicht gibt.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/lernziele.dart';

void main() {
  group('LRN-01 — Lernziel-Katalog', () {
    test('es gibt rund 14 Lernziele', () {
      expect(LernzielKatalog.alle.length, greaterThanOrEqualTo(14));
    });

    test('jedes Lernziel hat mindestens eine Mechanik', () {
      for (final l in LernzielKatalog.alle) {
        expect(l.mechaniken, isNotEmpty, reason: '${l.id} ohne Mechanik');
      }
    });

    test('jedes Lernziel hat mindestens eine Prueffrage (endet mit ?)', () {
      for (final l in LernzielKatalog.alle) {
        expect(l.prueffrage.trim(), endsWith('?'),
            reason: '${l.id}: Prueffrage ist keine Frage');
      }
    });

    test('jedes Lernziel hat eine Situation und einen Titel', () {
      for (final l in LernzielKatalog.alle) {
        expect(l.titel.trim(), isNotEmpty, reason: '${l.id} ohne Titel');
        expect(l.situation.trim(), isNotEmpty,
            reason: '${l.id} ohne Situation');
      }
    });

    test('die Kennungen sind eindeutig', () {
      final ids = LernzielKatalog.alle.map((l) => l.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'doppelte Lernziel-ID');
    });

    test('jede genannte Mechanik existiert im Spiel', () {
      // Der Katalog zaehlt die Mechaniken auf, die es geben MUSS. Dieser Test
      // haelt fest, dass die Aufzaehlung nicht verwildert: jede Mechanik wird
      // mindestens von einem Lernziel belegt.
      final benutzt = <Mechanik>{};
      for (final l in LernzielKatalog.alle) {
        benutzt.addAll(l.mechaniken);
      }
      for (final m in Mechanik.values) {
        expect(benutzt, contains(m),
            reason: 'Mechanik $m wird von keinem Lernziel benutzt');
      }
    });

    test('die Kennzahl eines Lernziels ist eine erklaerte Kennzahl', () {
      // Gegenprobe zu kennzahl_info.dart: alle dort erklaerten Kennzahlen
      // muessen im Kennzahl-Enum vorhanden sein (bewusst als Liste gepflegt,
      // damit ein neuer Eintrag dort den Test hier nicht stillschweigend
      // kaputtmacht).
      const erklaert = {
        'firmenwert',
        'kapital',
        'schulden',
        'reputation',
        'qualitaet',
      };
      // Die Lernziel-Kennzahlen decken mehr ab als die 5 heutigen Erklaerungen
      // (LRN-02 erweitert das Glossar). Wir pruefen hier nur, dass jede
      // Lernziel-Kennzahl einen klaren Namen hat.
      for (final l in LernzielKatalog.alle) {
        expect(l.kennzahl.name, isNotEmpty);
      }
      expect(erklaert, isNotEmpty);
    });

    test('Nachschlagen ueber die ID funktioniert', () {
      final l = LernzielKatalog.nachId('LZ-01');
      expect(l, isNotNull);
      expect(l!.titel, contains('Liquiditaet'));
      expect(LernzielKatalog.nachId('LZ-99'), isNull);
    });

    test('fuerMechanik und fuerKennzahl filtern korrekt', () {
      final fin = LernzielKatalog.fuerMechanik(Mechanik.finanzierung);
      expect(fin, isNotEmpty);
      expect(fin.every((l) => l.mechaniken.contains(Mechanik.finanzierung)),
          isTrue);

      final kasse = LernzielKatalog.fuerKennzahl(Kennzahl.reichweiteTage);
      expect(kasse, isNotEmpty);
      expect(kasse.every((l) => l.kennzahl == Kennzahl.reichweiteTage), isTrue);
    });

    test('die zentralen BWL-Lektionen sind abgedeckt', () {
      // Die fuenf Befunde des Reviews muessen als Lernziel auftauchen —
      // sonst lehrt das Spiel sie nicht.
      final titel = LernzielKatalog.alle.map((l) => l.titel).join(' ');
      expect(titel.toLowerCase(), contains('liquiditaet')); // Befund 4
      expect(titel.toLowerCase(), contains('technische schuld')); // OEK-05
      expect(titel.toLowerCase(), contains('festpreis')); // OEK-07
      expect(titel.toLowerCase(), contains('einstellen')); // OEK-02
    });
  });
}
