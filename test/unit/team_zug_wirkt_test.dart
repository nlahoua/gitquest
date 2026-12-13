// SD-04 — Die Teamwahl ist ein echter Spielzug, kein Schild.
//
// WAS DIESER TEST BELEGT
//   Der laufende Zug (Aufstockung/Entlassung im Team-Screen) war bislang
//   nur als "gebucht" getestet (Kosten, Deckel). Hier steht der DURCHSTICH:
//   eine Aenderung der Besetzung muss die WIRKSAME Tageskapazitaet messbar
//   verschieben — ueber denselben Pfad, den die Spiel-Shell geht
//   (`_aktuelleRollen` -> `teamKapazitaetProTag`).
//
//   Der Test rechnet NICHT selbst nach, sondern ruft die echte Funktion
//   [teamKapazitaetProTag] — dieselbe, die die Shell als Override setzt.
//
// WARUM KEIN UI-TEST
//   Die Verkabelung (Start-Team -> Aenderungen -> Kapazitaet) ist Logik.
//   Ein Widget-Test koennte nur klicken; die Zahl aber waere dieselbe. Wir
//   pruefen die Zahl direkt — das ist der ehrliche Nachweis.
//
// Determinismus (SIM-01): feste Katalogdaten, keine Zeit, kein Zufall.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/kapazitaet.dart';
import 'package:gitquest/core/team.dart';
import 'package:gitquest/core/teamwahl.dart';
import 'package:gitquest/core/vertrag.dart';

// Die Rollen kommen aus dem KATALOG — die Shell arbeitet mit denselben
// Instanzen (`RollenKatalog.nachId` liefert das Objekt aus [alle], nicht
// eine Kopie). Das ist wichtig: [TeamAenderungen] findet die zu
// entlassende Rolle ueber Identitaet, ein selbst gebautes [Rolle]-Objekt
// traefe sie nicht.
Rolle _rolle(String id) => RollenKatalog.nachId(id);

/// Die laufende Besetzung so, wie die Shell sie bildet: Startteam minus
/// Entlassungen plus Aufstockungen. Reine Funktion — die Shell haelt
/// denselben Ablauf in `_aktuelleRollen`.
List<Rolle> laufendeRollen(
  List<Rolle> start,
  TeamAenderungen aenderungen,
) {
  final rollen = <Rolle>[...start];
  for (final e in aenderungen.entlassungen) {
    rollen.remove(e.rolle);
  }
  for (final a in aenderungen.aufstockungen) {
    rollen.add(a.rolle);
  }
  return rollen;
}

void main() {
  group('SD-04 — die laufende Teamaenderung wirkt auf die Kapazitaet', () {
    final Rolle senior = _rolle('senior');
    final Rolle junior = _rolle('junior');

    test('eine Entlassung SENKT die Tageskapazitaet messbar', () {
      // Startbesetzung: zwei Kraefte.
      final List<Rolle> start = [senior, junior];
      final vorher = teamKapazitaetProTag(start, projektTage: 90);

      // Die laufende Entlassung der Senior-Kraft.
      final nachAenderung =
          const TeamAenderungen().plusEntlassung(Entlassung(senior, 30));
      final rollen = laufendeRollen(start, nachAenderung);
      final nachher = teamKapazitaetProTag(rollen, projektTage: 90);

      // Die Besetzung ist wirklich kleiner ...
      expect(rollen.length, start.length - 1);
      // ... und das schlaegt sich in der Leistung nieder (kein Schild).
      expect(nachher, lessThan(vorher),
          reason: 'Eine Entlassung muss die Kapazitaet senken, '
              'nicht nur Geld kosten.');
    });

    test('eine Aufstockung HEBT die Tageskapazitaet messbar', () {
      final List<Rolle> start = [senior];
      final vorher = teamKapazitaetProTag(start, projektTage: 90);

      final nachAenderung =
          const TeamAenderungen().plusAufstockung(Aufstockung(junior, 20));
      final rollen = laufendeRollen(start, nachAenderung);
      final nachher = teamKapazitaetProTag(rollen, projektTage: 90);

      expect(rollen.length, start.length + 1);
      expect(nachher, greaterThan(vorher),
          reason: 'Eine neue Kraft muss die Kapazitaet heben — sonst '
              'ist sie reine Anzeige.');
    });

    test('die Wirkung haengt am WER, nicht nur am WIEVIEL', () {
      // Zwei Kraefte, aber unterschiedliche Qualitaet: eine Senior- gegen
      // eine Junior-Verstaerkung darf NICHT dieselbe Kapazitaet ergeben.
      final mitSenior = teamKapazitaetProTag([senior, senior], projektTage: 90);
      final mitJunior = teamKapazitaetProTag([senior, junior], projektTage: 90);

      expect(mitSenior, isNot(equals(mitJunior)),
          reason: 'Wer im Team sitzt, muss zaehlen — die Kernlektion '
              '„billig ist teuer".');
      expect(mitJunior, lessThan(mitSenior));
    });

    test('ohne Aenderungen ist die Kapazitaet unveraendert (Referenz)', () {
      final List<Rolle> start = [senior, junior];
      final vorher = teamKapazitaetProTag(start, projektTage: 90);
      final nachher = teamKapazitaetProTag(
        laufendeRollen(start, const TeamAenderungen()),
        projektTage: 90,
      );
      expect(nachher, vorher);
    });

    test('der Deckel bleibt ein Handel, kein Schieberegler', () {
      // Zwei Aenderungen pro Sprint sind erlaubt, die dritte nicht.
      final imSprint = const TeamAenderungen()
          .plusAufstockung(Aufstockung(junior, 5))
          .plusAufstockung(Aufstockung(junior, 6));
      expect(imSprint.darfAendern(0, 10), isFalse);
      expect(const TeamAenderungen().darfAendern(0, 10), isTrue);
    });

    test('die Einarbeitung ist ein echter Abzug, kein Schild', () {
      // Die abgeleitete Tagesleistung muss UNTER der Nennleistung liegen:
      // Die Aufwaermphase wird als echte Zeit gerechnet, in der eine neue
      // Kraft noch nicht voll liefert. Waere die Zahl gleich der Nennung,
      // waere die Einarbeitung reine Anzeige.
      final List<Rolle> rollen = [senior, junior];
      final team = Team(
        mitglieder: [for (final r in rollen) Teamkatalog.besetzung(r, 90)],
        projektTage: 90,
      );
      final nennProTag = team.nennLeistung / 90;
      final echt = teamKapazitaetProTag(rollen, projektTage: 90);

      expect(echt, greaterThan(0));
      expect(echt, lessThan(nennProTag),
          reason: 'Die ehrliche Tagesleistung muss unter der Nennung '
              'liegen — sonst waere die Einarbeitung nur Anzeige.');
    });
  });
}
