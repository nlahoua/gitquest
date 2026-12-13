// LRN-04 (Review 5): Die Nachbesprechung mit URSSACHENKETTE.
//
// Der Abschluss soll nicht nur sagen, WAS teuer war, sondern WARUM — und
// welche Lektion dahinter steckt. Die Kette laeuft:
//   groesster Kostenblock -> seine Ursache (Mechanik + Lernziel) -> Lehre.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/spiel/demo_signale.dart';

Firma _firma(int tage) {
  final eng = EconomyEngine();
  for (var tag = 1; tag <= tage; tag++) {
    for (final sig in demoTag(tag)) {
      final ev = toEvent(sig);
      if (ev != null) eng.apply(ev);
    }
    eng.closeDay(tag);
  }
  return Firma('Kettenfirma', eng);
}

void main() {
  group('LRN-04 — die Zuordnung Gruppe -> Lernziel', () {
    test('die Hauptgruppen sind einer Mechanik zugeordnet', () {
      for (final gruppe in [
        'Hürden',
        'Personalkosten',
        'Miete',
        'Review-Aufwand',
        'Tech-Debt',
        'Alt-Bugs',
        'Zinsen',
      ]) {
        expect(gruppenMechanik.containsKey(gruppe), isTrue,
            reason: '$gruppe ist keiner Mechanik zugeordnet.');
      }
    });

    test('fuerKostenGruppe liefert die Lernziele der Mechanik', () {
      final ziele = fuerKostenGruppe('Hürden');
      expect(ziele, isNotEmpty);
      for (final z in ziele) {
        expect(z.mechaniken, contains(Mechanik.huerden));
      }
    });

    test('eine unbekannte Gruppe erfindet keine Lektion', () {
      expect(fuerKostenGruppe('GibtsNicht'), isEmpty);
    });
  });

  group('LRN-04 — die Ursachenkette im Abschluss', () {
    test('das Kapitel steht im Bericht und nennt den groessten Posten', () {
      final r = AbschlussReport.aus(_firma(40));
      final titel = r.kapitel.map((k) => k.titel).toList();
      expect(titel, contains('Die Ursachenkette'));

      final kapitel =
          r.kapitel.firstWhere((k) => k.titel == 'Die Ursachenkette');
      expect(kapitel.text, isNotEmpty);
      expect(r.kosten, isNotEmpty);
      expect(kapitel.text, contains(r.groessterPosten!.titel),
          reason: 'Die Kette beginnt beim groessten Kostenblock.');
    });

    test('ohne Kosten bleibt die Kette ehrlich leer', () {
      final r = AbschlussReport.aus(Firma('Ohne', EconomyEngine()));
      // Ohne Buchungen gibt es keinen Kostenposten — das Kapitel erscheint
      // dann gar nicht (keine erfundene Kausalitaet).
      final titel = r.kapitel.map((k) => k.titel).toList();
      expect(titel, isNot(contains('Die Ursachenkette')));
    });

    test('Determinismus (SIM-01): gleicher Verlauf, gleiche Kette', () {
      String kette(int tage) {
        final r = AbschlussReport.aus(_firma(tage));
        final k = r.kapitel.firstWhere((k) => k.titel == 'Die Ursachenkette');
        return k.text;
      }

      expect(kette(40), kette(40));
    });
  });
}
