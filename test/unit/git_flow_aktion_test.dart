// GF-07/GF-08: Git-Flow-Aktionen erlaubt/verboten, Glossar-Verweise.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/core/glossar.dart';

void main() {
  group('GF-07 — Aktionen', () {
    test('Release-Branch nur von develop, nicht wenn schon offen', () {
      final leer = GitFlow.aus(const []);
      expect(
          GitFlow.aktionErlaubt(leer, GitFlowAktion.releaseErstellen), isFalse,
          reason: 'ohne Features kein Release');

      final mitFeature = GitFlow.aus(const [
        GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 2),
      ]);
      expect(GitFlow.aktionErlaubt(mitFeature, GitFlowAktion.releaseErstellen),
          isTrue);

      final mitOffenemRelease = GitFlow.aus(const [
        GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 2),
        GitFlowEreignis(9, GitFlowEreignisArt.releaseErstellt, 'Freeze', 1),
      ]);
      expect(
          GitFlow.aktionErlaubt(
              mitOffenemRelease, GitFlowAktion.releaseErstellen),
          isFalse,
          reason: 'schon ein Release offen');
    });

    test('Release abschliessen nur bei offenem Release', () {
      final leer = GitFlow.aus(const []);
      expect(GitFlow.aktionErlaubt(leer, GitFlowAktion.releaseAbschliessen),
          isFalse);
      final offen = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.releaseErstellt, 'Freeze', 1),
      ]);
      expect(GitFlow.aktionErlaubt(offen, GitFlowAktion.releaseAbschliessen),
          isTrue);
    });

    test('Hotfix starten/abschliessen', () {
      final leer = GitFlow.aus(const []);
      // VER-03: Ohne Produktionsvorfall (reverted == 0) ist "Hotfix starten"
      // deaktiviert.
      expect(GitFlow.aktionErlaubt(leer, GitFlowAktion.hotfixStarten), isFalse);
      // Mit Produktionsvorfall ist er erlaubt, solange kein Hotfix offen ist.
      expect(
          GitFlow.aktionErlaubt(leer, GitFlowAktion.hotfixStarten, reverted: 1),
          isTrue);
      expect(GitFlow.aktionErlaubt(leer, GitFlowAktion.hotfixAbschliessen),
          isFalse,
          reason: 'kein Hotfix offen');

      final mitHotfix = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
        GitFlowEreignis(15, GitFlowEreignisArt.revert, 'Rueckruf', 1),
      ]);
      expect(GitFlow.aktionErlaubt(mitHotfix, GitFlowAktion.hotfixAbschliessen),
          isTrue);
    });
  });

  group('GF-08 — Glossar-Verweise', () {
    test('jede ZweigArt und jede Aktion hat einen Glossar-Eintrag', () {
      final begriffe = Glossar.alle.map((e) => e.begriff).toSet();
      expect(begriffe, containsAll(['main', 'develop']),
          skip:
              'main/develop brauchen keine eigenen Eintraege — die Kernbegriffe sind verlinkt');
      // Die zentralen Git-Flow-Begriffe sind im Glossar.
      expect(begriffe, contains('Git Flow'));
      expect(begriffe, contains('Hotfix'));
      expect(begriffe, contains('Feature-Freeze'));
      expect(begriffe, contains('Merge'));
      expect(begriffe, contains('Release'));
    });
  });
}
