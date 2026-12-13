// LRN-08 (Review 5): Huerden tragen LEKTIONEN — und sie haengen an der
// Lernschicht.
//
// Eine Huerde soll nicht nur stoeren, sondern etwas beibringen. Der Test haelt
// fest, dass JEDE Huerden-Art Titel, Begruendung und Lektion traegt und dass
// die Lektion mit einem Lernziel verbunden ist (statt nur im Text zu stehen).
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/lernziele.dart';

void main() {
  group('LRN-08 — jede Huerde lehrt etwas', () {
    test('jede Huerden-Art hat Titel, Begruendung und Lektion', () {
      for (final art in HuerdenArt.values) {
        expect(HuerdenKatalog.name(art).trim(), isNotEmpty,
            reason: '${art.name} ohne Titel.');
        expect(HuerdenKatalog.warum(art).trim(), isNotEmpty,
            reason: '${art.name} ohne Begruendung.');
        expect(HuerdenKatalog.lektion(art).trim(), isNotEmpty,
            reason: '${art.name} ohne Lektion.');
        expect(HuerdenKatalog.lektion(art).length, greaterThan(20),
            reason: '${art.name}: die Lektion ist keine Worthuelle.');
      }
    });

    test('jede Huerden-Art haengt an einer Mechanik und einem Lernziel', () {
      for (final art in HuerdenArt.values) {
        expect(huerdenMechanik.containsKey(art), isTrue,
            reason: '${art.name} ist keiner Mechanik zugeordnet.');
        expect(fuerHuerde(art), isNotEmpty,
            reason: '${art.name} zeigt auf kein Lernziel.');
        for (final z in fuerHuerde(art)) {
          expect(z.mechaniken, contains(huerdenMechanik[art]));
        }
      }
    });

    test('eine gebaute Huerde traegt ihre Lektion mit', () {
      for (final art in HuerdenArt.values) {
        final h = HuerdenKatalog.baue(20, art, HuerdenSchwere.mittel);
        expect(h.lektion.trim(), isNotEmpty, reason: 'gebaut: ${art.name}');
        expect(h.lektion, HuerdenKatalog.lektion(art));
        expect(h.warum, HuerdenKatalog.warum(art));
      }
    });

    test('die Lektionen sind unterscheidbar (keine Wiederholung)', () {
      final gesehen = <String>{};
      for (final art in HuerdenArt.values) {
        expect(gesehen.add(HuerdenKatalog.lektion(art)), isTrue,
            reason: 'Doppelte Lektion bei ${art.name}.');
      }
    });
  });
}
