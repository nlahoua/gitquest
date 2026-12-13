// Tests fuer MEC-04 — Die Kampagne als Lehrplan (Review 5).
//
// Der Kern liegt in lib/core/lehrplan.dart (reines Dart). Geprueft wird:
// jede Station lehrt mindestens ein Lernziel, der Weg deckt ZUSAMMEN alle
// Lernziele ab, die Stufen sind ein Aufbau (nicht schrumpfend), die Stationen
// leiten ihre Ziele aus ihren eigenen Mechaniken ab (kein zweites Modell),
// und die „naechste Lektion" folgt ehrlich aus dem Rekordbuch.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/kampagne.dart';
import 'package:gitquest/core/lehrplan.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/szenario.dart';
import 'package:gitquest/core/sterne.dart';

Sterne _sterne(int anzahl) => Sterne(
      released: anzahl >= 1,
      imPlus: anzahl >= 2,
      ohneVerzug: anzahl >= 3,
      qualitaet: anzahl >= 3 ? 90 : 50,
    );

/// Ein Rekordbuch, in dem ALLE Szenarien gemeistert sind (3 Sterne).
Rekordbuch _durchgespielt() {
  final buch = Rekordbuch();
  for (final s in SzenarioKatalog.alle) {
    buch.aufnehmen(LaufErgebnis(
      szenarioId: s.id,
      seed: '',
      sterne: _sterne(3),
      score: 100,
    ));
  }
  return buch;
}

void main() {
  group('Lehrplan — der Weg hat eine Lektion je Station', () {
    test('jede Station lehrt mindestens ein Lernziel', () {
      final plan = Lehrplan.standard();
      for (final s in plan.stationen) {
        expect(s.lernziele, isNotEmpty,
            reason: 'Station ${s.titel} lehrt nichts — kein Lehrplan.');
      }
    });

    test('die Stufen sind 1..n in Katalog-Reihenfolge', () {
      final plan = Lehrplan.standard();
      for (var i = 0; i < plan.stationen.length; i++) {
        expect(plan.stationen[i].stufe, i + 1);
        expect(plan.stationen[i].szenario.id, SzenarioKatalog.alle[i].id);
      }
    });

    test('die Lektion der Station ist die Lehre des Szenarios', () {
      final plan = Lehrplan.standard();
      for (final s in plan.stationen) {
        expect(s.lektion, s.szenario.lehre);
      }
    });
  });

  group('Lehrplan — Vollstaendigkeit (das Fertig-Kriterium)', () {
    test('der Weg deckt ALLE Lernziele ab', () {
      final plan = Lehrplan.standard();
      expect(plan.unabgedeckt, isEmpty,
          reason: 'Diese Lernziele lehrt keine Station: '
              '${[for (final z in plan.unabgedeckt) z.id]}');
      expect(plan.vollstaendig, isTrue);
    });

    test('die Zaehlung stimmt mit dem Katalog ueberein', () {
      final plan = Lehrplan.standard();
      expect(plan.gesamtAnzahl, LernzielKatalog.alle.length);
      expect(plan.abgedecktAnzahl, LernzielKatalog.alle.length);
    });

    test('der Weg baut auf (Projektlaenge schrumpft nie)', () {
      expect(Lehrplan.standard().aufsteigend, isTrue);
    });
  });

  group('Lehrplan — Ableitung statt zweitem Modell', () {
    test('die Ziele sind genau die Vereinigung der Station-Mechaniken', () {
      final plan = Lehrplan.standard();
      for (final s in plan.stationen) {
        final erwartet = <String>{};
        for (final m in s.mechaniken) {
          for (final z in LernzielKatalog.fuerMechanik(m)) {
            erwartet.add(z.id);
          }
        }
        expect(s.zielIds.toSet(), erwartet,
            reason: 'Station ${s.titel} erfindet Ziele oder verschweigt sie.');
      }
    });

    test('jede Station nennt eine Mechanik, die es wirklich gibt', () {
      for (final s in SzenarioKatalog.alle) {
        expect(stationMechaniken[s.id], isNotNull,
            reason: 'Szenario ${s.id} hat keine Mechanik im Lehrplan.');
        expect(stationMechaniken[s.id], isNotEmpty);
      }
    });

    test('zweimal bauen ergibt denselben Plan (SIM-01)', () {
      final a = Lehrplan.standard();
      final b = Lehrplan.standard();
      expect([for (final s in a.stationen) s.zielIds],
          [for (final s in b.stationen) s.zielIds]);
    });
  });

  group('Lehrplan — didaktischer Fortschritt', () {
    test('Stufe 1 bringt ihre Ziele als NEUE Ziele', () {
      final plan = Lehrplan.standard();
      expect(plan.neueZiele(1), plan.stationen.first.lernziele);
    });

    test('neueZiele nennt nichts, was eine fruehere Stufe schon lehrte', () {
      final plan = Lehrplan.standard();
      final vorher = <String>{};
      for (final s in plan.stationen) {
        for (final z in plan.neueZiele(s.stufe)) {
          expect(vorher.contains(z.id), isFalse,
              reason: '${z.id} wird in ${s.titel} faelschlich als neu '
                  'ausgegeben.');
        }
        vorher.addAll(s.zielIds);
      }
    });

    test('die letzte Stufe bringt mindestens ein neues Ziel', () {
      final plan = Lehrplan.standard();
      final letzte = plan.stationen.last;
      expect(plan.neueZiele(letzte.stufe), isNotEmpty);
    });

    test('JEDE Stufe bringt mindestens ein neues Ziel', () {
      final plan = Lehrplan.standard();
      for (final s in plan.stationen) {
        expect(plan.neueZiele(s.stufe), isNotEmpty,
            reason: 'Stufe ${s.stufe} (${s.szenario.titel}) wiederholt nur '
                '— der Weg ist dort kein Aufbau.');
      }
    });

    test('eine unbekannte Stufe hat keine neuen Ziele', () {
      expect(Lehrplan.standard().neueZiele(99), isEmpty);
    });
  });

  group('Lehrplan — Anschluss an Fortschritt und Kampagne', () {
    test('ohne gemeisterte Stufe liegen alle Lernziele noch vor dem Spieler',
        () {
      final offen = Lehrplan.standard().offeneLernziele(Rekordbuch());
      expect(offen.length, LernzielKatalog.alle.length);
    });

    test('wer alles gemeistert hat, hat nichts mehr offen', () {
      final offen = Lehrplan.standard().offeneLernziele(_durchgespielt());
      expect(offen, isEmpty);
    });

    test('eine gemeisterte Stufe nimmt ihre Ziele aus dem offenen Rest', () {
      final buch = Rekordbuch();
      // Stufe 1 und 2 meistern — Stufe 2 ist damit offen und bestanden.
      for (final id in ['erstes-produkt', 'wachstum']) {
        buch.aufnehmen(LaufErgebnis(
          szenarioId: id,
          seed: '',
          sterne: _sterne(3),
          score: 100,
        ));
      }
      final offen = Lehrplan.standard().offeneLernziele(buch);
      // LZ-06 (Finanzierung) und LZ-01 (Liquiditaet) lehrt NUR Stufe 2.
      expect(offen.any((z) => z.id == 'LZ-06'), isFalse,
          reason: 'Eine gemeisterte Stufe darf ihre Ziele nicht offen lassen.');
      expect(offen.any((z) => z.id == 'LZ-01'), isFalse);
      // Der Rest (Stufe 3-5) liegt weiter vor dem Spieler.
      expect(offen, isNotEmpty);
    });

    test('die naechste Lektion ist das erste Ziel der naechsten Station', () {
      final plan = Lehrplan.standard();
      final lektion = plan.naechsteLektion(Rekordbuch());
      expect(lektion, isNotNull);
      expect(lektion!.id, plan.stationen.first.lernziele.first.id);
    });

    test('durchgespielt: keine naechste Lektion mehr', () {
      expect(Lehrplan.standard().naechsteLektion(_durchgespielt()), isNull);
    });

    test('fuerSzenario findet die Station, unbekannte Kennung ergibt null', () {
      final plan = Lehrplan.standard();
      expect(plan.fuerSzenario('anlage')!.stufe, 4);
      expect(plan.fuerSzenario('gibt-es-nicht'), isNull);
    });
  });
}
