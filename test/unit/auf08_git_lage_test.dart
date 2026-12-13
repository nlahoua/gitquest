// AUF-08: Git-Aufgaben aus der echten Git-Flow-Lage — Unit-Tests.
// Akzeptanzkriterium: Unit-Test: Für einen Graphen mit offenem release/1.0 entsteht eine Aufgabe mit genau diesem Namen.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/git_flow.dart';

void main() {
  group('AUF-08 Git-Aufgaben aus der echten Git-Flow-Lage', () {
    test(
        'Für einen Graphen mit offenem release/1.0 entsteht eine Aufgabe mit genau diesem Namen',
        () {
      final verlauf = [
        const GitFlowEreignis(
            1, GitFlowEreignisArt.start, 'Initialer Commit', 1),
        const GitFlowEreignis(2, GitFlowEreignisArt.feature, 'Login-Screen', 2),
        const GitFlowEreignis(
            3, GitFlowEreignisArt.releaseErstellt, 'Release vorbereiten', 1),
      ];

      final graph = GitFlow.aus(verlauf);

      // Verifiziere, dass release/1.0 offen ist
      final offenesRelease = graph.zweige.where(
        (z) => z.art == ZweigArt.release && z.tagGemergt == null,
      );
      expect(offenesRelease.isNotEmpty, isTrue);
      expect(offenesRelease.last.name, 'release/1.0');

      // Aufgabe aus Lage erzeugen
      final aufgabe = GitFlow.aufgabeAusLage(graph);
      expect(aufgabe, isNotNull);

      // Akzeptanzkriterium: Aufgabe mit genau diesem Namen ('release/1.0')
      expect(aufgabe!.herkunft, 'release/1.0');
      expect(aufgabe.frage, contains('release/1.0'));
      expect(aufgabe.code.any((cmd) => cmd.contains('release/1.0')), isTrue);
      expect(
          aufgabe.ungeordneteZeilen!.any((cmd) => cmd.contains('release/1.0')),
          isTrue);

      // Muss eine gültige Ordnen-Aufgabe sein
      expect(aufgabe.format, AufgabenFormat.ordnen);
      expect(aufgabe.sprache, RaetselSprache.git);
      expect(aufgabe.istGueltig, isTrue);

      // Auch über CodeRaetselKatalog abrufbar
      final katalogAufgabe = CodeRaetselKatalog.waehleFuerGitLage(graph);
      expect(katalogAufgabe?.herkunft, 'release/1.0');
    });

    test('Für einen Graphen mit offenem Hotfix entsteht eine Hotfix-Aufgabe',
        () {
      final verlauf = [
        const GitFlowEreignis(
            1, GitFlowEreignisArt.start, 'Initialer Commit', 1),
        const GitFlowEreignis(
            2, GitFlowEreignisArt.revert, 'Kritischer Fehler', 1),
      ];

      final graph = GitFlow.aus(verlauf);
      final offenerHotfix = graph.zweige.where(
        (z) => z.art == ZweigArt.hotfix && z.tagGemergt == null,
      );
      expect(offenerHotfix.isNotEmpty, isTrue);
      final hotfixName = offenerHotfix.last.name;

      final aufgabe = GitFlow.aufgabeAusLage(graph);
      expect(aufgabe, isNotNull);
      expect(aufgabe!.herkunft, hotfixName);
      expect(aufgabe.frage, contains(hotfixName));
      expect(aufgabe.code.any((cmd) => cmd.contains(hotfixName)), isTrue);
      expect(aufgabe.format, AufgabenFormat.ordnen);
      expect(aufgabe.istGueltig, isTrue);
    });

    test(
        'Für einen Graphen ohne offene Release/Hotfix-Branches entsteht keine Lage-Aufgabe',
        () {
      final verlauf = [
        const GitFlowEreignis(
            1, GitFlowEreignisArt.start, 'Initialer Commit', 1),
        const GitFlowEreignis(2, GitFlowEreignisArt.feature, 'Feature A', 1),
      ];

      final graph = GitFlow.aus(verlauf);
      final aufgabe = GitFlow.aufgabeAusLage(graph);
      expect(aufgabe, isNull);
    });
  });
}
