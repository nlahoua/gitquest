// SP-01: Die Aufgabe kommt aus der Story.
//
// Abnahmekriterien:
// 1. Jedes Story-Tag hat mindestens drei passende Aufgaben im Katalog.
// 2. Die Anfrage trägt Titel und Thema derselben Story.
// 3. Titel und Frage nennen die Story.
// 4. Ein Bug-Ereignis bringt eine „Wo steckt der Fehler?“-Aufgabe (fehlerzeile).
// 5. Ein Hotfix bringt eine Git-Hotfix-Aufgabe.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/code_review.dart';
import 'package:gitquest/core/economy.dart';

void main() {
  group('SP-01: Die Aufgabe kommt aus der Story', () {
    test('Jedes Story-Tag hat mindestens drei passende Aufgaben', () {
      expect(Anforderung.alleThemenTags.isNotEmpty, isTrue);

      for (final tag in Anforderung.alleThemenTags) {
        final passende =
            CodeRaetselKatalog.alle.where((r) => r.passtZuThema(tag)).toList();
        expect(
          passende.length,
          greaterThanOrEqualTo(3),
          reason:
              'Story-Tag „$tag“ benötigt mindestens 3 passende Aufgaben, hat aber nur ${passende.length}',
        );
      }
    });

    test('Die Anfrage trägt Titel und Thema derselben Story', () {
      final gemergtePrs = [
        const SimEvent(1, EventType.featureMerged, 'Dashboard', 2),
      ];

      final anfrage = ermittleOffeneReviewAnfrage(
        gemergtePrs: gemergtePrs,
        aktuellerTag: 1,
        sprintTage: 10,
        seed: 'story-seed-1',
        stufe: 1,
        tagesPersonalkosten: 1000.0,
      );

      expect(anfrage, isNotNull);
      expect(anfrage!.prTitel, 'Dashboard');
      expect(anfrage.raetsel.herkunft, 'Dashboard');
      expect(anfrage.raetsel.thema, 'Listen');
      expect(anfrage.raetsel.frage, contains('Dashboard'));
    });

    test('Verschiedene Story-Themen wählen passende Aufgaben', () {
      final storiesMitTags = {
        'Auth-Flow': 'Bedingungen',
        'Export-Funktion': 'Funktionen',
        'Suchfunktion': 'Schleifen',
        'Dashboard': 'Listen',
      };

      for (final entry in storiesMitTags.entries) {
        final storyTitel = entry.key;
        final erwartetesThema = entry.value;

        final gemergtePrs = [
          SimEvent(1, EventType.featureMerged, storyTitel, 2),
        ];

        final anfrage = ermittleOffeneReviewAnfrage(
          gemergtePrs: gemergtePrs,
          aktuellerTag: 1,
          sprintTage: 10,
          seed: 'seed-${entry.key}',
          stufe: 1,
          tagesPersonalkosten: 1000.0,
        );

        expect(anfrage, isNotNull);
        expect(anfrage!.prTitel, storyTitel);
        expect(anfrage.raetsel.herkunft, storyTitel);
        expect(anfrage.raetsel.thema, erwartetesThema);
        expect(anfrage.raetsel.frage, contains(storyTitel));
      }
    });

    test(
        'Ein Bug-Ereignis bringt eine Fehlerzeilen-Aufgabe (Wo steckt der Fehler?)',
        () {
      final gemergtePrs = [
        const SimEvent(1, EventType.featureMerged, 'Alt-Bug entdeckt', 2),
      ];

      final anfrage = ermittleOffeneReviewAnfrage(
        gemergtePrs: gemergtePrs,
        aktuellerTag: 1,
        sprintTage: 10,
        seed: 'bug-seed',
        stufe: 1,
        tagesPersonalkosten: 1000.0,
      );

      expect(anfrage, isNotNull);
      expect(anfrage!.prTitel, 'Alt-Bug entdeckt');
      expect(anfrage.raetsel.herkunft, 'Alt-Bug entdeckt');
      expect(anfrage.raetsel.frage, contains('Alt-Bug entdeckt'));
      expect(
        anfrage.raetsel.typ == RaetselTyp.fehlerzeile ||
            anfrage.raetsel.format == AufgabenFormat.fehlerzeile,
        isTrue,
        reason: 'Bug-Ereignisse müssen eine fehlerzeile-Aufgabe bringen',
      );
    });

    test('Ein Hotfix bringt eine Git-Hotfix-Aufgabe', () {
      final gemergtePrs = [
        const SimEvent(1, EventType.featureMerged, 'Hotfix 1.0.1', 2),
      ];

      final anfrage = ermittleOffeneReviewAnfrage(
        gemergtePrs: gemergtePrs,
        aktuellerTag: 1,
        sprintTage: 10,
        seed: 'hotfix-seed',
        stufe: 1,
        tagesPersonalkosten: 1000.0,
      );

      expect(anfrage, isNotNull);
      expect(anfrage!.prTitel, 'Hotfix 1.0.1');
      expect(anfrage.raetsel.herkunft, 'Hotfix 1.0.1');
      expect(anfrage.raetsel.frage, contains('Hotfix 1.0.1'));
      expect(
        anfrage.raetsel.sprache == RaetselSprache.git ||
            anfrage.raetsel.thema == 'Git Flow',
        isTrue,
        reason: 'Hotfix-Ereignisse müssen eine Git/Hotfix-Aufgabe bringen',
      );
    });

    test('Anforderung themenTag bleibt über kopie und JSON erhalten', () {
      const a = Anforderung(
        id: 'test-story',
        titel: 'Test-Story',
        churn: 100,
        themenTag: 'Listen',
      );
      expect(a.tag, 'Listen');

      final kopie = a.kopie(titel: 'Neuer Titel');
      expect(kopie.tag, 'Listen');

      final geaendert = a.kopie(themenTag: 'Schleifen');
      expect(geaendert.tag, 'Schleifen');

      final json = a.toJson();
      expect(json['themenTag'], 'Listen');

      final wiederhergestellt = Anforderung.fromJson(json);
      expect(wiederhergestellt.themenTag, 'Listen');
      expect(wiederhergestellt.tag, 'Listen');
    });
  });
}
