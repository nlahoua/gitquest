// FIX-03: Stufen nach Schwierigkeit, nicht nach Serie.
//
// Abnahmekriterien:
// 1. Unit-Test mit lauter richtigen Antworten: im ersten Sprint höchstens Stufe 2
// 2. Über 60 Antworten erscheint jede Aufgabe genau einmal
// 3. Prüfliste: jede Stufe-3-Aufgabe verlangt mindestens zwei Konzepte
// 4. Innerhalb einer Stufe sieht der Spieler zuerst alle Themen, bevor es aufwärts geht.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/code_review.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('FIX-03 — Stufen nach Schwierigkeit', () {
    test('Katalog-Verteilung: genau 20 Aufgaben je Stufe', () {
      expect(CodeRaetselKatalog.jeStufe(1).length, 20);
      expect(CodeRaetselKatalog.jeStufe(2).length, 20);
      expect(CodeRaetselKatalog.jeStufe(3).length, 20);
      expect(CodeRaetselKatalog.alle.length, 60);
    });

    test('im ersten Sprint höchstens Stufe 2 bei lauter richtigen Antworten',
        () {
      final engine = EconomyEngine();
      expect(engine.raetselStufe, 1);

      // In Sprint 0 (Tage 0..9, sprintTage=10) lösen wir lauter Aufgaben richtig
      for (var t = 0; t < 10; t++) {
        final r = CodeRaetselKatalog.waehle(
          stufe: engine.raetselStufe,
          seed: 'fix03-seed',
          tag: t,
          beantwortet: engine.beantworteteRaetsel.toSet(),
        );
        if (r == null) break;
        engine.beantworteRaetsel(
          raetselId: r.id,
          gewaehlt: r.richtig,
          richtig: r.richtig,
          bonus: 200,
          tag: t,
          titel: 'Task $t',
          sprintTage: 10,
        );
        expect(
          engine.raetselStufe,
          lessThanOrEqualTo(2),
          reason: 'Tag $t in Sprint 0 darf Stufe 2 nicht überschreiten',
        );
      }
    });

    test(
        'innerhalb einer Stufe müssen alle Themen gesehen werden vor Stufenaufstieg',
        () {
      final stufe = RaetselStufe(1);
      final alleThemenStufe1 =
          CodeRaetselKatalog.jeStufe(1).map((r) => r.thema).toSet();
      expect(alleThemenStufe1.length, greaterThan(1));

      // 3 richtige Antworten, aber nicht alle Themen gesehen
      stufe.meldeAntwort(richtig: true, sprint: 0, alleThemenGesehen: false);
      stufe.meldeAntwort(richtig: true, sprint: 0, alleThemenGesehen: false);
      stufe.meldeAntwort(richtig: true, sprint: 0, alleThemenGesehen: false);
      expect(stufe.stufe, 1,
          reason: 'Ohne alle Themen gesehen darf Stufe nicht steigen');

      // Nun mit allen Themen gesehen
      stufe.meldeAntwort(richtig: true, sprint: 0, alleThemenGesehen: true);
      expect(stufe.stufe, 2,
          reason: 'Mit allen Themen gesehen steigt die Stufe auf 2');

      // Im selben Sprint darf sie nicht noch einmal steigen
      for (var i = 0; i < 5; i++) {
        stufe.meldeAntwort(richtig: true, sprint: 0, alleThemenGesehen: true);
      }
      expect(stufe.stufe, 2, reason: 'Höchstens ein Stufenaufstieg pro Sprint');

      // In Sprint 1 kann sie bei Erfüllung aller Bedingungen auf Stufe 3 steigen
      stufe.meldeAntwort(richtig: true, sprint: 1, alleThemenGesehen: true);
      stufe.meldeAntwort(richtig: true, sprint: 1, alleThemenGesehen: true);
      stufe.meldeAntwort(richtig: true, sprint: 1, alleThemenGesehen: true);
      expect(stufe.stufe, 3);
    });

    test('über 60 Antworten erscheint jede Aufgabe genau einmal', () {
      final engine = EconomyEngine();
      final geseheneIds = <String>[];

      for (var t = 0; t < 60; t++) {
        final r = CodeRaetselKatalog.waehle(
          stufe: engine.raetselStufe,
          seed: 'alle-60-seed',
          tag: t,
          beantwortet: engine.beantworteteRaetsel.toSet(),
        );
        expect(r, isNotNull, reason: 'Aufgabe $t darf nicht null sein');
        geseheneIds.add(r!.id);

        engine.beantworteRaetsel(
          raetselId: r.id,
          gewaehlt: r.richtig,
          richtig: r.richtig,
          bonus: 200,
          tag: t,
          titel: 'Task $t',
          sprintTage: 10,
        );
      }

      // Alle 60 Aufgaben genau einmal gesehen
      expect(geseheneIds.length, 60);
      expect(geseheneIds.toSet().length, 60);
      for (final r in CodeRaetselKatalog.alle) {
        expect(geseheneIds.contains(r.id), isTrue,
            reason: 'Aufgabe ${r.id} muss vorkommen');
      }

      // 61. Anfrage liefert null
      final r61 = CodeRaetselKatalog.waehle(
        stufe: engine.raetselStufe,
        seed: 'alle-60-seed',
        tag: 61,
        beantwortet: engine.beantworteteRaetsel.toSet(),
      );
      expect(r61, isNull);
    });

    test(
        'Prüfliste: jede Stufe-3-Aufgabe verlangt mindestens zwei Konzepte oder Fehlersuche',
        () {
      final stufe3 = CodeRaetselKatalog.jeStufe(3);
      expect(stufe3.length, 20);

      // Verifikation: Jede Stufe-3-Aufgabe ist entweder Fehlersuche (typ == fehlerzeile)
      // oder eine Kombination aus mindestens zwei Konzepten.
      const nachweisZweiKonzepte = <String, String>{
        'CR-002':
            'Schleife range(1, len) + Listen-Indizierung + Akkumulator-Summe (3 Konzepte)',
        'CR-021':
            'Schleife range(1, ?) + Endwert-Berechnung + Summation (2 Konzepte)',
        'CR-022':
            'Listen-Referenz vs. Kopie + In-place Mutation mit .add() (2 Konzepte)',
        'CR-023':
            'Funktionen ohne return + JS undefined Semantik (Fehlersuche)',
        'CR-025':
            'Git Flow Hotfix-Lifecycle + Merge-Commit + Tagging (3 Konzepte)',
        'CR-026':
            'Schleifen-Grenzbedingung i <= length + Off-by-one IndexOutOfBounds (Fehlersuche)',
        'CR-030':
            'Nullable Type + Null-Dereferenzierung / NoSuchMethodError (Fehlersuche)',
        'CR-036':
            'Array Spread-Kopie [...a] + Referenzunabhängigkeit bei Mutation (2 Konzepte)',
        'CR-040':
            'String-Länge + charAt Index-Grenzen Off-by-one (Fehlersuche)',
        'CR-041': 'Variablen-Aliasing + Listenmutation über Alias (2 Konzepte)',
        'CR-042':
            'Operator-Vorrang + Punkt-vor-Strich + Ganzzahl-Division ~/ (3 Konzepte)',
        'CR-043':
            'Schleifen-Ablaufsteuerung + continue Sprungbedingung (2 Konzepte)',
        'CR-044':
            'range(len + 1) Grenzwert + Listen-Zugriffsfehler (Fehlersuche)',
        'CR-045':
            'Git Flow Release Finish + Dual-Merge (main & develop) + Tagging (3 Konzepte)',
        'CR-049':
            'Git Flow Hotfix Finish + Dual-Merge + Branch-Cleanup (3 Konzepte)',
        'CR-050':
            'Nullable String + Null-Coalescing Operator ?? mit Fallback (2 Konzepte)',
        'CR-052':
            'Objekt-Referenzierung + Eigenschafts-Mutation über Alias (2 Konzepte)',
        'CR-053':
            'Git History + Revert-Commit statt History-Rewrite (2 Konzepte)',
        'CR-055':
            'Bedingungs-Syntax + Zuweisungsoperator = vs Vergleich == (Fehlersuche)',
        'CR-057':
            'Remote Branch Safety + Force Push Historien-Überschreibung (2 Konzepte)',
      };

      for (final r in stufe3) {
        expect(
          nachweisZweiKonzepte.containsKey(r.id),
          isTrue,
          reason: 'Aufgabe ${r.id} muss in der Stufe-3-Prüfliste belegt sein',
        );
        final istFehlersuche = r.typ == RaetselTyp.fehlerzeile;
        final istKombination = nachweisZweiKonzepte[r.id]!.contains('Konzepte');
        expect(
          istFehlersuche || istKombination,
          isTrue,
          reason: '${r.id} muss Fehlersuche oder Kombination sein',
        );
      }
    });
  });
}
