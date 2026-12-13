// LRN-09 (Review 5): Realitaetsbezug und MODELLGRENZEN.
//
// Ein Wirtschaftsspiel, das seine Vereinfachungen verschweigt, lehrt falsch.
// Der Test haelt fest, dass die Grenzen BENANNT sind — mit beidem: was das
// Modell tut und was die Wirklichkeit stattdessen tut.
//
// Reine Daten — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/glossar.dart';

void main() {
  group('LRN-09 — die Modellgrenzen', () {
    test('es gibt mindestens acht benannte Grenzen', () {
      expect(modellgrenzen.length, greaterThanOrEqualTo(8));
    });

    test('jede Grenze nennt Modell UND Wirklichkeit', () {
      for (final g in modellgrenzen) {
        expect(g.thema.trim(), isNotEmpty);
        expect(g.modell.trim(), isNotEmpty,
            reason: '${g.thema} ohne Beschreibung des Modells.');
        expect(g.realitaet.trim(), isNotEmpty,
            reason: '${g.thema} ohne Beschreibung der Wirklichkeit.');
        expect(g.realitaet.length, greaterThan(20),
            reason: '${g.thema}: die Wirklichkeit ist keine Worthuelle.');
      }
    });

    test('die Themen sind eindeutig', () {
      final gesehen = <String>{};
      for (final g in modellgrenzen) {
        expect(gesehen.add(g.thema.toLowerCase()), isTrue,
            reason: 'Doppeltes Thema: ${g.thema}');
      }
    });

    test('die zentralen Grenzen sind genannt', () {
      final themen = modellgrenzen.map((g) => g.thema).toSet();
      for (final t in ['Zeit', 'Steuern', 'Kunden', 'Preise']) {
        expect(themen.contains(t), isTrue, reason: '$t fehlt.');
      }
    });

    test(
        'die Grenze ist eine Grenze — Modell und Wirklichkeit unterscheiden '
        'sich im Text', () {
      for (final g in modellgrenzen) {
        expect(g.modell == g.realitaet, isFalse,
            reason: '${g.thema}: Modell und Wirklichkeit sind derselbe Text.');
      }
    });
  });
}
