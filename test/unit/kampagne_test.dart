// Tests fuer SD-07 — Kampagne und Rekorde (Review 3).
//
// Der Kern liegt in lib/core/kampagne.dart (reines Dart). Geprueft wird:
// Rekorde je Szenario UND Seed (persistent ueber die injizierte Ablage),
// Sterne schalten das naechste Szenario frei, und ein neuer Rekord wird
// ERKANNT (die Ansicht feiert ihn dann mit der Sterne-Feier).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/kampagne.dart';
import 'package:gitquest/core/sterne.dart';

Sterne _sterne(int anzahl) => Sterne(
      released: anzahl >= 1,
      imPlus: anzahl >= 2,
      ohneVerzug: anzahl >= 3,
      qualitaet: anzahl >= 3 ? 90 : 50,
    );

void main() {
  group('RekordEintrag — neuer Rekord wird erkannt', () {
    test('leerer Rekord: jeder erste Lauf ist ein neuer Rekord', () {
      expect(RekordEintrag.leer.istNeuerRekord(1, 100), isTrue);
    });

    test('mehr Sterne schlaegt weniger Sterne', () {
      const alt = RekordEintrag(sterne: 2, score: 5000);
      expect(alt.istNeuerRekord(3, 10), isTrue);
      expect(alt.istNeuerRekord(1, 99999), isFalse);
    });

    test('bei gleicher Sternzahl entscheidet das bessere Ergebnis', () {
      const alt = RekordEintrag(sterne: 2, score: 5000);
      expect(alt.istNeuerRekord(2, 6000), isTrue);
      expect(alt.istNeuerRekord(2, 4000), isFalse);
      expect(alt.istNeuerRekord(2, 5000), isFalse); // Gleichstand: kein Rekord
    });

    test('besserVon behaelt den besseren Stand', () {
      const alt = RekordEintrag(sterne: 2, score: 5000);
      expect(alt.besserVon(3, 100).sterne, 3);
      expect(alt.besserVon(2, 4000).sterne, 2);
      expect(alt.besserVon(2, 4000).score, 5000);
    });
  });

  group('Rekordbuch — je Szenario und Seed', () {
    test('nimmt einen Lauf auf und meldet den neuen Rekord', () {
      final buch = Rekordbuch();
      final neu = buch.aufnehmen(LaufErgebnis(
        szenarioId: 'erstes-produkt',
        seed: '',
        sterne: _sterne(2),
        score: 4500,
      ));
      expect(neu, isTrue);
      expect(buch.fuerSzenario('erstes-produkt', '').sterne, 2);
      expect(buch.fuerSzenario('erstes-produkt', '').score, 4500);
    });

    test('ein schlechterer Lauf ist KEIN neuer Rekord und aendert nichts', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 's', seed: 'x', sterne: _sterne(3), score: 9000));
      final neu = buch.aufnehmen(LaufErgebnis(
          szenarioId: 's', seed: 'x', sterne: _sterne(1), score: 100));
      expect(neu, isFalse);
      expect(buch.fuerSzenario('s', 'x').sterne, 3);
    });

    test('verschiedene Seeds sind verschiedene Rekorde', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 's', seed: 'a', sterne: _sterne(1), score: 1000));
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 's', seed: 'b', sterne: _sterne(2), score: 2000));
      expect(buch.fuerSzenario('s', 'a').sterne, 1);
      expect(buch.fuerSzenario('s', 'b').sterne, 2);
      expect(buch.alle.length, 2);
    });

    test('leerer und "standard"-Seed teilen den Schluessel', () {
      expect(Rekordbuch.schluessel('s', ''), Rekordbuch.schluessel('s', '  '));
      expect(Rekordbuch.schluessel('s', ''), 's::standard');
    });

    test('besteSterne findet das Beste ueber ALLE Seeds', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 's', seed: 'a', sterne: _sterne(1), score: 1000));
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 's', seed: 'b', sterne: _sterne(3), score: 2000));
      expect(buch.besteSterne('s'), 3);
      expect(buch.besteSterne('unbekannt'), 0);
    });
  });

  group('Rekordbuch — Persistenz (runder Tisch)', () {
    test('toJson/fromJson ist verlustfrei', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 's1', seed: 'a', sterne: _sterne(3), score: 7777));
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 's2', seed: '', sterne: _sterne(1), score: 100));
      final zurueck = Rekordbuch.fromJson(buch.toJson());
      expect(zurueck.fuerSzenario('s1', 'a').sterne, 3);
      expect(zurueck.fuerSzenario('s1', 'a').score, 7777);
      expect(zurueck.fuerSzenario('s2', '').sterne, 1);
    });

    test('die Ablage ist injizierbar (headless, ohne Plugin)', () async {
      final speicher = RekordSpeicherImSpeicher();
      await speicher.schreib('{"x":1}');
      expect(await speicher.lies(), '{"x":1}');
    });
  });

  group('Kampagne — Sterne schalten den Weg frei', () {
    test('das erste Szenario ist immer offen, die weiteren zu', () {
      final kampagne = Kampagne.standard();
      final stand = kampagne.wegMitStand(Rekordbuch());
      expect(stand.first.offen, isTrue);
      expect(stand.skip(1).every((p) => !p.offen), isTrue);
    });

    test('ein Stern im ersten Szenario schaltet das zweite frei', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
        szenarioId: 'erstes-produkt',
        seed: '',
        sterne: _sterne(1),
        score: 1000,
      ));
      final stand = Kampagne.standard().wegMitStand(buch);
      expect(stand[0].offen, isTrue);
      expect(stand[1].offen, isTrue, reason: 'ein Stern reicht fuer Stufe 2');
      expect(stand[2].offen, isFalse, reason: 'Stufe 3 braucht Stufe-2-Sterne');
    });

    test('ohne Stern bleibt das zweite Szenario verschlossen', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
        szenarioId: 'erstes-produkt',
        seed: '',
        sterne: _sterne(0), // Insolvenz => kein Stern
        score: -500,
      ));
      final stand = Kampagne.standard().wegMitStand(buch);
      expect(stand[1].offen, isFalse);
      expect(stand[1].fehlendeSterne, 1);
    });

    test('hoehere Schwelle verlangt mehr Sterne', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 'erstes-produkt',
          seed: '',
          sterne: _sterne(2),
          score: 1));
      expect(Kampagne.standard(schwelleProStufe: 2).wegMitStand(buch)[1].offen,
          isTrue);
      expect(Kampagne.standard(schwelleProStufe: 3).wegMitStand(buch)[1].offen,
          isFalse);
    });

    test('naechstesOffenes liefert das erste offene, nicht gemeisterte', () {
      final buch = Rekordbuch();
      // Szenario 1 gemeistert (3 Sterne) => naechstes ist Szenario 2.
      buch.aufnehmen(LaufErgebnis(
        szenarioId: 'erstes-produkt',
        seed: '',
        sterne: _sterne(3),
        score: 1000,
      ));
      final naechstes = Kampagne.standard().naechstesOffenes(buch);
      expect(naechstes.id, isNot('erstes-produkt'));
    });

    test('gesammelteSterne summiert das Beste je Szenario', () {
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 'erstes-produkt',
          seed: 'a',
          sterne: _sterne(2),
          score: 1));
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 'erstes-produkt',
          seed: 'b',
          sterne: _sterne(3),
          score: 2));
      buch.aufnehmen(LaufErgebnis(
          szenarioId: 'wachstum', seed: '', sterne: _sterne(1), score: 3));
      expect(Kampagne.standard().gesammelteSterne(buch), 4); // 3 + 1
    });

    test('maximalSterne ist Szenarien * 3', () {
      final k = Kampagne.standard();
      expect(k.maximalSterne, k.weg.length * Sterne.maximum);
    });

    test('durchgespielt erst, wenn alle gemeistert sind', () {
      final buch = Rekordbuch();
      final k = Kampagne.standard();
      // Noch nichts: nicht durchgespielt.
      expect(k.durchgespielt(buch), isFalse);
      // Alle Szenarien auf 3 Sterne setzen.
      for (final s in k.weg) {
        buch.aufnehmen(LaufErgebnis(
            szenarioId: s.id, seed: '', sterne: _sterne(3), score: 100));
      }
      expect(k.durchgespielt(buch), isTrue);
    });
  });
}
