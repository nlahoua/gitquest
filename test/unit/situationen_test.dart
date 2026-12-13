// Tests fuer SP-02 (Situationen-Katalog) und SP-01-Budget-Anbindung.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/situationen.dart';
import 'package:gitquest/core/team_regeln.dart';
import 'package:gitquest/render/ereignis_karte.dart';

void main() {
  group('SituationsKatalog — Umfang', () {
    test('haelt mindestens 30 Situationen vor (SP-02)', () {
      expect(SituationsKatalog.anzahl, greaterThanOrEqualTo(30));
      expect(SituationsKatalog.alle().length, SituationsKatalog.anzahl);
    });

    test('jede Situation hat genau drei Optionen', () {
      for (final s in SituationsKatalog.alle()) {
        expect(s.optionen.length, 3, reason: 'Situation ${s.id}');
      }
    });

    test('jede Situation hat Titel und nicht-leere Szene', () {
      for (final s in SituationsKatalog.alle()) {
        expect(s.titel.trim(), isNotEmpty, reason: s.id);
        expect(s.szene.trim(), isNotEmpty, reason: s.id);
        expect(s.szene.length, greaterThan(30), reason: 'Szene ${s.id}');
      }
    });

    test('jede Option hat Titel, Handel, Wirkung und Chance in [0,1]', () {
      for (final s in SituationsKatalog.alle()) {
        for (final o in s.optionen) {
          expect(o.titel.trim(), isNotEmpty, reason: o.id);
          expect(o.handel.trim(), isNotEmpty, reason: o.id);
          expect(o.chance, inInclusiveRange(0.0, 1.0), reason: o.id);
        }
      }
    });

    test('jede Option ist ein echter Handel (mind. eine Sorge)', () {
      // "Echter Handel" heisst: es gibt KEINE Option, die nur gewinnt.
      // Geprueft wird, dass jede Option mindestens ein weggenommenes Gut
      // traegt (negatives Kapital ODER negative Qualitaet ODER negativer
      // Ruf ODER zusaetzliche Schuld ODER Zeit) ODER dafuer ein anderes
      // opfert. Eine reine "alles besser"-Option waere keine Wahl.
      for (final s in SituationsKatalog.alle()) {
        for (final o in s.optionen) {
          final w = o.wirkung;
          final gibtEtwas =
              w.kapital > 0 || w.qualitaet > 0 || w.reputation > 0;
          final nimmtEtwas = w.kapital < 0 ||
              w.qualitaet < 0 ||
              w.reputation < 0 ||
              w.techDebt > 0 ||
              w.tage > 0;
          expect(gibtEtwas && nimmtEtwas, isTrue,
              reason: 'Option ${o.id} ist kein Handel');
        }
      }
    });

    test('IDs sind eindeutig', () {
      final ids = <String>{};
      for (final s in SituationsKatalog.alle()) {
        expect(ids.add(s.id), isTrue, reason: 'doppelte Situations-ID ${s.id}');
        for (final o in s.optionen) {
          expect(ids.add(o.id), isTrue, reason: 'doppelte Options-ID ${o.id}');
        }
      }
    });

    test('finde() liefert die Situation zur ID — und null sonst', () {
      final erste = SituationsKatalog.alle().first;
      expect(SituationsKatalog.finde(erste.id)?.id, erste.id);
      expect(SituationsKatalog.finde('gibt-es-nicht'), isNull);
    });
  });

  group('SituationsKatalog — deterministische Auswahl (SIM-01)', () {
    test('gleicher Seed + Sprint => gleiche Situationen', () {
      final a = SituationsKatalog.fuerSprint(sprint: 3, seed: 42);
      final b = SituationsKatalog.fuerSprint(sprint: 3, seed: 42);
      expect([for (final s in a) s.id], [for (final s in b) s.id]);
    });

    test('liefert genau Budget.proSprint Situationen, keine Doppelten', () {
      final liste = SituationsKatalog.fuerSprint(sprint: 5, seed: 7);
      expect(liste.length, SprintEntscheidungsBudget.proSprint);
      final ids = {for (final s in liste) s.id};
      expect(ids.length, liste.length);
    });

    test('Bereich ist gueltig (jede Wahl ist eine Katalog-Situation)', () {
      for (var sprint = 1; sprint <= 20; sprint++) {
        for (final s in SituationsKatalog.fuerSprint(sprint: sprint, seed: 0)) {
          expect(SituationsKatalog.finde(s.id), isNotNull);
        }
      }
    });

    test('proSprint=0 liefert nichts', () {
      expect(SituationsKatalog.fuerSprint(sprint: 1, seed: 1, proSprint: 0),
          isEmpty);
    });
  });

  group('SituationsKatalog — Ketten mit Folgen (SD-03)', () {
    test('mindestens ein Drittel der Grundsituationen hat eine Folge', () {
      // Gefordert: >= 12 Ketten. Der Katalog fuehrt sie als eigene
      // Folge-Bausteine; ein Drittel der 36 Grundsituationen sind 12.
      expect(SituationsKatalog.anzahlKetten, greaterThanOrEqualTo(12));
      expect(
        SituationsKatalog.anzahlKetten * 3,
        greaterThanOrEqualTo(SituationsKatalog.anzahl),
        reason: 'jede dritte Grundsituation sollte eine Kette tragen',
      );
    });

    test('jede Grundsituation mit Folge nennt Folgen-Schluessel und Texte', () {
      for (final s in SituationsKatalog.grundsituationenMitFolge()) {
        expect(s.folgeNachTagen, isNotNull, reason: s.id);
        expect(s.folgeNachTagen!, greaterThan(0), reason: s.id);
        expect(s.folgeSchluessel.length, 3, reason: s.id);
        expect(s.folgeTexte.length, 3, reason: s.id);
      }
    });

    test('folgeFuer() ist deterministisch und liefert die Folge-Wahl', () {
      final grund = SituationsKatalog.grundsituationenMitFolge().first;
      final optionId = grund.optionen.first.id; // endet auf -schnell
      final a = SituationsKatalog.folgeFuer(grund.id, optionId);
      final b = SituationsKatalog.folgeFuer(grund.id, optionId);
      expect(a, isNotNull, reason: 'Folge zu ${grund.id} fehlt');
      expect(a!.id, b!.id);
      expect(a.istFolge, isTrue);
      expect(a.folgeVon, isNotNull,
          reason: 'die Grund-Baustein-Id verbindet beide');
      expect(grund.folgeVon, isNull,
          reason: 'die Grundsituation selbst ist keine Folge');
      expect(a.folgeText, isNotNull);
    });

    test('jede Folge-Situation ist selbst eine vollwertige Situation', () {
      for (final f in SituationsKatalog.alleFolgen()) {
        expect(f.istFolge, isTrue, reason: f.id);
        expect(f.folgeVon, isNotNull, reason: f.id);
        expect(f.optionen.length, 3, reason: f.id);
        expect(f.szene.trim(), isNotEmpty, reason: f.id);
      }
    });
  });

  group('KartenKategorie & Kopfbilder (GFX-07)', () {
    test('jede Situation im Katalog hat eine Kategorie mit Bild', () {
      for (final s in SituationsKatalog.alle()) {
        expect(s.kategorie, isNotNull, reason: 'Situation ${s.id}');
        expect(s.kategorie.label, isNotEmpty, reason: 'Situation ${s.id}');
        expect(EreignisKopfbild.hatBildFuer(s.kategorie), isTrue,
            reason: 'Bild für ${s.kategorie} fehlt');
      }
    });

    test('alle 8 Kategorien werden mit Bild unterstützt', () {
      expect(KartenKategorie.values.length, 8);
      for (final kat in KartenKategorie.values) {
        expect(EreignisKopfbild.hatBildFuer(kat), isTrue);
      }
    });
  });
}
