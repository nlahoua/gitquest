import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_review.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('SP-05: Teammitglieder stellen die Aufgaben (Unit-Tests)', () {
    test('Standard-Teammitglieder sind vorhanden und decken Kernrollen ab', () {
      const team = TeamMitgliedAutor.standardTeam;
      expect(team.length, greaterThanOrEqualTo(4));

      final namen = team.map((m) => m.name).toList();
      expect(namen, contains('Alex'));
      expect(namen, contains('Sam'));
      expect(namen, contains('Kim'));
      expect(namen, contains('Robin'));

      for (final m in team) {
        expect(m.name, isNotEmpty);
        expect(m.rolle, isNotEmpty);
        expect(m.kuerzel, isNotEmpty);
        expect(m.avatar, isNotEmpty);
      }
    });

    test('waehleFuerPr ist deterministisch (SIM-01)', () {
      final a1 = TeamMitgliedAutor.waehleFuerPr(tag: 5, prTitel: 'Auth-Flow');
      final a2 = TeamMitgliedAutor.waehleFuerPr(tag: 5, prTitel: 'Auth-Flow');
      expect(a1.name, equals(a2.name));
      expect(a1.rolle, equals(a2.rolle));

      final a3 = TeamMitgliedAutor.waehleFuerPr(tag: 6, prTitel: 'Auth-Flow');
      expect(a3.name, isNotEmpty);
    });

    test('ermittleOffeneReviewAnfrage belegt Autor-Felder der ReviewAnfrage',
        () {
      final anfrage = ermittleOffeneReviewAnfrage(
        gemergtePrs: const [
          SimEvent(2, EventType.featureMerged, 'Refactor Core Logic', 2),
        ],
        aktuellerTag: 2,
        sprintTage: 10,
        seed: 'test-seed',
        stufe: 1,
        tagesPersonalkosten: 800,
      );

      expect(anfrage, isNotNull);
      expect(anfrage!.autorName, isNotEmpty);
      expect(anfrage.autorRolle, isNotEmpty);
      expect(anfrage.autorAvatar, isNotEmpty);
      expect(anfrage.autorKuerzel, isNotEmpty);
    });

    test('ReviewAnfrage besitzt Standardwerte für Rückwärtskompatibilität', () {
      const raetsel = CodeRaetsel(
        id: 'test-r1',
        thema: 'Test-Thema',
        frage: 'Frage?',
        code: ['line 1'],
        optionen: ['A', 'B'],
        richtig: 0,
        erklaerung: 'Erklärung',
        sprache: RaetselSprache.python,
        typ: RaetselTyp.ausgabe,
        stufe: 1,
      );

      const anfrage = ReviewAnfrage(
        anfrageTag: 1,
        prTitel: 'Feature X',
        raetsel: raetsel,
        bonus: 100,
      );

      expect(anfrage.autorName, 'Alex');
      expect(anfrage.autorRolle, 'Senior-Entwickler');
      expect(anfrage.autorKuerzel, 'AL');
    });
  });
}
