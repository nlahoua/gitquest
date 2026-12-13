// GF-01/GF-03/GF-09: Das Git-Flow-Modell im Kern — jede Zeile der
// Abbildungstabelle aus Abschnitt 6 ist ein eigener Test.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/git_flow.dart';

void main() {
  group('GF-01 — Projektstart', () {
    test('main traegt v0.1.0, develop zweigt von main ab', () {
      final g = GitFlow.aus(const []);
      expect(g.zweige.map((z) => z.name), containsAll(['main', 'develop']));
      final main = g.zweige.firstWhere((z) => z.name == 'main');
      final develop = g.zweige.firstWhere((z) => z.name == 'develop');
      expect(main.art, ZweigArt.main);
      expect(develop.art, ZweigArt.develop);
      expect(develop.ursprung, 'main');
      expect(g.kopf.bezeichnung, 'v0.1.0');
    });
  });

  group('GF-01 — PR gemergt', () {
    test(
        'feature/<slug> zweigt von develop ab, Commits je Groesse, Merge zurueck',
        () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 3),
      ]);
      final feature = g.zweige.firstWhere((z) => z.art == ZweigArt.feature);
      expect(feature.name, 'feature/auth-flow');
      expect(feature.ursprung, 'develop');
      expect(feature.tagGemergt, isNotNull);
      expect(feature.ziele, ['develop']);
      // 3 Commits + 1 Merge-Commit auf develop.
      final featureCommits =
          g.commits.where((c) => c.zweig == 'feature/auth-flow').toList();
      expect(featureCommits.length, 3);
      expect(
        g.commits.any((c) => c.zweig == 'develop' && c.art == CommitArt.merge),
        isTrue,
      );
    });

    test('Groesse S/M/L ergibt 1/2/3 Commits', () {
      for (final (size, erwartet) in [(1, 1), (2, 2), (3, 3)]) {
        final g = GitFlow.aus([
          GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Feature $size', size),
        ]);
        final n =
            g.commits.where((c) => c.zweig == 'feature/feature-$size').length;
        expect(n, erwartet, reason: 'size $size');
      }
    });
  });

  group('GF-01 — Refactoring', () {
    test('Commit "refactor: …" liegt auf develop', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(5, GitFlowEreignisArt.refactoring, 'Altcode', 1),
      ]);
      expect(
        g.commits.any((c) =>
            c.zweig == 'develop' &&
            c.art == CommitArt.commit &&
            c.titel == 'refactor: Altcode'),
        isTrue,
      );
    });
  });

  group('GF-01/GF-03 — Release', () {
    test('Release-Branch zweigt von develop ab (Feature-Freeze)', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.releaseErstellt, 'Freeze', 1),
      ]);
      final release = g.zweige.firstWhere((z) => z.art == ZweigArt.release);
      expect(release.ursprung, 'develop');
      expect(release.tagGemergt, isNull); // noch offen
    });

    test('Release abschliessen: merge nach main, Tag v1.0.0, Rueck-Merge', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.releaseErstellt, 'Freeze', 1),
        GitFlowEreignis(12, GitFlowEreignisArt.release, 'v1.0.0', 1),
      ]);
      expect(g.versionen.map((v) => v.bezeichnung), contains('v1.0.0'));
      expect(g.kopf.bezeichnung, 'v1.0.0');
      final release = g.zweige.firstWhere((z) => z.art == ZweigArt.release);
      expect(release.ziele, containsAll(['main', 'develop']));
    });

    test('erstes Kunden-Release springt von v0.1.0 auf v1.0.0', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
      ]);
      expect(g.versionen.map((v) => v.bezeichnung), ['v0.1.0', 'v1.0.0']);
    });

    test('zweites Release erhoeht Minor auf v1.1.0', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
        GitFlowEreignis(19, GitFlowEreignisArt.release, 'v1.1.0', 1),
      ]);
      expect(g.kopf.bezeichnung, 'v1.1.0');
    });

    test('Bug waehrend der Release-Phase landet als "fix:" auf release/*', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.releaseErstellt, 'Freeze', 1),
        GitFlowEreignis(10, GitFlowEreignisArt.fix, 'Login kaputt', 1),
      ]);
      expect(
        g.commits.any((c) =>
            c.zweig.startsWith('release/') && c.titel == 'fix: Login kaputt'),
        isTrue,
      );
    });
  });

  group('GF-01/GF-03 — Hotfix', () {
    test('Rueckruf legt hotfix/* vom letzten Tag auf main an', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
        GitFlowEreignis(15, GitFlowEreignisArt.revert, 'Rueckruf', 1),
      ]);
      final hotfix = g.zweige.firstWhere((z) => z.art == ZweigArt.hotfix);
      expect(hotfix.ursprung, 'main');
      expect(hotfix.name, 'hotfix/1.0.1');
      expect(hotfix.tagGemergt, isNull);
    });

    test('Hotfix abschliessen: Patch +1 und Rueck-Merge nach develop', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
        GitFlowEreignis(15, GitFlowEreignisArt.revert, 'Rueckruf', 1),
        GitFlowEreignis(16, GitFlowEreignisArt.hotfix, 'Fix', 1),
      ]);
      expect(g.kopf.bezeichnung, 'v1.0.1');
      final hotfix = g.zweige.firstWhere((z) => z.art == ZweigArt.hotfix);
      expect(hotfix.ziele, containsAll(['main', 'develop']));
    });
  });

  group('GF-03 — Invarianten', () {
    test('feature/* muendet nie in main', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 3),
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
      ]);
      for (final z in g.zweige.where((z) => z.art == ZweigArt.feature)) {
        expect(z.ziele.contains('main'), isFalse, reason: z.name);
      }
    });

    test('Tags stehen nur auf main', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 3),
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
      ]);
      for (final c in g.commits.where((c) => c.art == CommitArt.tag)) {
        expect(c.zweig, 'main');
      }
    });

    test('Versionen steigen streng', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
        GitFlowEreignis(15, GitFlowEreignisArt.revert, 'Rueckruf', 1),
        GitFlowEreignis(16, GitFlowEreignisArt.hotfix, 'Fix', 1),
        GitFlowEreignis(19, GitFlowEreignisArt.release, 'v1.1.0', 1),
      ]);
      for (var i = 1; i < g.versionen.length; i++) {
        final a = g.versionen[i - 1];
        final b = g.versionen[i];
        final aKey = a.major * 10000 + a.minor * 100 + a.patch;
        final bKey = b.major * 10000 + b.minor * 100 + b.patch;
        expect(bKey, greaterThan(aKey),
            reason: '${a.bezeichnung} < ${b.bezeichnung}');
      }
    });

    test('gleicher Seed/Verlauf ergibt gleiche Hashes', () {
      const verlauf = [
        GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 3),
        GitFlowEreignis(9, GitFlowEreignisArt.release, 'v1.0.0', 1),
      ];
      final a = GitFlow.aus(verlauf);
      final b = GitFlow.aus(verlauf);
      expect(a.commits.map((c) => c.hash).toList(),
          b.commits.map((c) => c.hash).toList());
    });
  });

  group('GF-01 — CI rot', () {
    test('ciRed erzeugt einen Commit auf dem betroffenen Zweig', () {
      final g = GitFlow.aus(const [
        GitFlowEreignis(3, GitFlowEreignisArt.feature, 'Auth-Flow', 1),
        GitFlowEreignis(4, GitFlowEreignisArt.ciRed, 'Flaky Test', 1),
      ]);
      expect(
        g.commits.any((c) => c.titel.startsWith('CI rot:')),
        isTrue,
      );
    });
  });

  group('GF-01 — Slug', () {
    test('Umlaute und Sonderzeichen werden aufgeloest', () {
      expect(GitFlow.slug('Überweisung & Export'), 'ueberweisung-export');
      expect(GitFlow.slug('Auth-Flow'), 'auth-flow');
      expect(GitFlow.slug('  Gross/Klein  '), 'gross-klein');
    });
  });
}
