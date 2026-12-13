// LRN-03 (Review 5): Erst vorhersagen, dann sehen.
//
// Der Test haelt fest, dass die Vorhersage-Fragen BENANNT und BELEGT sind:
// jede Frage hat mindestens zwei Optionen und genau eine richtige, jede
// traegt eine Aufloesung ("sehen") UND einen Beleg ("woraus folgt das") —
// und die richtige Antwort ist die RECHNUNG des Spiels, nicht Geschmack.
//
// Reine Werte — kein UI, kein Geraet, kein Random (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/schaetzung.dart';
import 'package:gitquest/core/vorhersage.dart';

/// Eine feste Schaetzung fuer die Intervall-Fragen (kein Random).
Schaetzung schaetzung({double punkte = 5, double range = 1}) => Schaetzung(
      punkte: punkte,
      range: range,
      beleg: Beleg.gemessen,
      stichproben: 8,
      abstand: 0,
    );

void main() {
  group('LRN-03 — die Vorhersage-Fragen', () {
    test('die Huerden-Frage hat die drei Schwere-Optionen', () {
      final h = HuerdenGenerator.fuer(20, projektTage: 90).first;
      final v = VorhersageKatalog.fuerHuerde(h);
      expect(v.istGueltig, isTrue);
      expect(v.optionen, ['Leicht', 'Mittel', 'Schwer']);
      expect(v.frage, contains(h.titel));
    });

    test('die richtige Antwort ist die Schwere der Huerde', () {
      // Jede Huerde des Kalenders wird geprueft — nicht nur eine.
      for (var tag = 1; tag <= 90; tag++) {
        for (final h in HuerdenGenerator.fuer(tag, projektTage: 90)) {
          final v = VorhersageKatalog.fuerHuerde(h);
          expect(v.richtigeOption, VorhersageKatalog.schwereName(h.schwere),
              reason: 'Tag $tag: die Vorhersage nennt die falsche Schwere.');
          // Der Beleg nennt den Faktor, der aus der Schwere folgt.
          expect(v.aufloesung, contains(h.faktor.toStringAsFixed(1)),
              reason: 'Tag $tag: die Aufloesung nennt den Faktor nicht.');
        }
      }
    });

    test('dieselbe Lage ergibt dieselbe Frage und dieselbe Antwort', () {
      final h = HuerdenGenerator.fuer(8, projektTage: 90).first;
      final a = VorhersageKatalog.fuerHuerde(h);
      final b = VorhersageKatalog.fuerHuerde(h);
      expect(a.id, b.id);
      expect(a.frage, b.frage);
      expect(a.richtig, b.richtig);
      expect(a.aufloesung, b.aufloesung);
    });

    test('jede Frage hat Optionen, Aufloesung und Beleg', () {
      final fragen = [
        VorhersageKatalog.fuerHuerde(
            HuerdenGenerator.fuer(5, projektTage: 90).first),
        VorhersageKatalog.fuerLieferung(geplant: 21, geliefert: 18),
        VorhersageKatalog.fuerSchaetzung(schaetzung: schaetzung(), wahr: 6),
      ];
      for (final v in fragen) {
        expect(v.istGueltig, isTrue, reason: '${v.id}: ungueltig.');
        expect(v.frage.trim(), isNotEmpty);
        expect(v.aufloesung.length, greaterThan(10),
            reason: '${v.id}: die Aufloesung ist keine Worthuelle.');
        expect(v.beleg.length, greaterThan(10),
            reason: '${v.id}: der Beleg ist keine Worthuelle.');
      }
    });

    test('die Liefer-Frage kippt mit dem Ergebnis', () {
      final reicht =
          VorhersageKatalog.fuerLieferung(geplant: 21, geliefert: 21);
      expect(reicht.istRichtig(0), isTrue, reason: 'Punktlandung reicht.');
      final fehlt = VorhersageKatalog.fuerLieferung(geplant: 21, geliefert: 18);
      expect(fehlt.istRichtig(1), isTrue);
      expect(fehlt.aufloesung, contains('-3 P'));
      expect(fehlt.aufloesung, contains('18'));
    });

    test('die Schaetzungs-Frage folgt dem Konfidenzintervall', () {
      final s = schaetzung(punkte: 5, range: 1); // Intervall 4..6
      expect(VorhersageKatalog.fuerSchaetzung(schaetzung: s, wahr: 5.5).richtig,
          0);
      expect(
          VorhersageKatalog.fuerSchaetzung(schaetzung: s, wahr: 6).richtig, 0);
      expect(
          VorhersageKatalog.fuerSchaetzung(schaetzung: s, wahr: 10).richtig, 1);
    });
  });

  group('LRN-03 — die Trefferbilanz', () {
    Vorhersage jaNein(String id, bool wahr) => Vorhersage(
          id: id,
          frage: 'Frage $id?',
          optionen: const ['Ja', 'Nein'],
          richtig: wahr ? 0 : 1,
          aufloesung: 'Aufloesung $id.',
          beleg: 'Beleg $id.',
        );

    test('ohne Antworten ist die Quote 0 (nicht 1)', () {
      final b = VorhersageBilanz();
      expect(b.anzahl, 0);
      expect(b.quote, 0);
      expect(b.rueckmeldung.trim(), isNotEmpty);
    });

    test('zaehlt richtig und falsch', () {
      final b = VorhersageBilanz();
      b.verbuche(jaNein('a', true), 0); // richtig
      b.verbuche(jaNein('b', true), 0); // richtig
      b.verbuche(jaNein('c', true), 0); // richtig
      b.verbuche(jaNein('d', false), 0); // falsch (richtig waere 1)
      expect(b.anzahl, 4);
      expect(b.richtig, 3);
      expect(b.falsch, 1);
      expect(b.quote, closeTo(0.75, 1e-9));
      expect(b.rueckmeldung, contains('3 von 4'));
      expect(b.rueckmeldung, contains('75 %'));
    });

    test('dieselbe Frage zaehlt nur einmal', () {
      final b = VorhersageBilanz();
      b.verbuche(jaNein('a', true), 0); // richtig
      b.verbuche(jaNein('a', true), 1); // zweite Antwort darf nicht zaehlen
      expect(b.anzahl, 1);
      expect(b.richtig, 1);
      expect(b.hat('a'), isTrue);
    });

    test('eine schwache Quote mahnt den Beleg an', () {
      final b = VorhersageBilanz();
      b.verbuche(jaNein('a', true), 1); // falsch
      b.verbuche(jaNein('b', true), 1); // falsch
      expect(b.quote, 0);
      expect(b.rueckmeldung, contains('Beleg'));
    });
  });

  group('LRN-03 — an der Lernschicht', () {
    test('jede Huerden-Vorhersage nennt Lernziele, die es gibt', () {
      final bekannt = {for (final z in LernzielKatalog.alle) z.id};
      var geprueft = 0;
      for (var tag = 1; tag <= 90; tag++) {
        for (final h in HuerdenGenerator.fuer(tag, projektTage: 90)) {
          final v = vorhersageFuerHuerde(h);
          expect(v.lernziele, isNotEmpty,
              reason: 'Tag $tag: Vorhersage ohne Lernziel ist Quiz ohne '
                  'Lehre.');
          for (final id in v.lernziele) {
            expect(bekannt, contains(id),
                reason: 'Tag $tag: unbekanntes Lernziel $id.');
          }
          geprueft++;
        }
      }
      expect(geprueft, greaterThan(0));
    });

    test('die Lernziel-Bindung aendert Frage und Antwort nicht', () {
      final h = HuerdenGenerator.fuer(8, projektTage: 90).first;
      final roh = VorhersageKatalog.fuerHuerde(h);
      final gebunden = vorhersageFuerHuerde(h);
      expect(gebunden.id, roh.id);
      expect(gebunden.frage, roh.frage);
      expect(gebunden.richtig, roh.richtig);
      expect(gebunden.aufloesung, roh.aufloesung);
    });
  });
}
