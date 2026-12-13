// Unit-Tests: Prozessmodell, Konfiguration und Repo-Signal-Abbildung.
// Prueft die Vereinbarung: Werkzeuge sind Sichtbarkeit ueber EINEM Kern.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/repo_signal.dart';

void main() {
  group('Prozessmodell', () {
    test('es gibt sechs Phasen und sechs Werkzeuge', () {
      expect(ProzessPhase.values, hasLength(6));
      expect(prozessTools, hasLength(6));
    });

    test('jede Phase hat genau ein Werkzeug', () {
      final phasenDerTools = prozessTools.map((t) => t.phase).toSet();
      expect(phasenDerTools, equals(ProzessPhase.values.toSet()));
    });

    test('jedes Werkzeug hat Titel, Untertitel und Bausteine', () {
      for (final t in prozessTools) {
        expect(t.titel, isNotEmpty, reason: 'Titel fehlt bei ${t.phase}');
        expect(
          t.untertitel,
          isNotEmpty,
          reason: 'Untertitel fehlt bei ${t.phase}',
        );
        expect(
          t.bausteine,
          isNotEmpty,
          reason: 'Bausteine fehlen bei ${t.phase}',
        );
      }
    });

    test('drei Werkzeug-Stile stehen zur Wahl', () {
      expect(ToolStil.values, hasLength(3));
      expect(
        ToolStil.values,
        containsAll(
            [ToolStil.klassisch, ToolStil.boardOps, ToolStil.repoNative]),
      );
    });
  });

  group('SpielKonfiguration', () {
    test('schnell: sofort startbar, Default-Stil boardOps', () {
      const k = SpielKonfiguration.schnell;
      expect(k.stil, ToolStil.boardOps);
      expect(k.firmenname, 'Unsere Firma');
      expect(k.startKapital, 10000);
      expect(k.projektTage, 90);
      expect(k.turboModus, isFalse);
    });

    test('schnell deckt nicht die Phase Betrieb ab (Erfahrungsmodus)', () {
      expect(
        SpielKonfiguration.schnell.aktivePhasen.contains(ProzessPhase.betrieb),
        isFalse,
      );
    });

    test('vollstaendig: alle sechs Phasen, Stil repoNative', () {
      const k = SpielKonfiguration.vollstaendig;
      expect(k.stil, ToolStil.repoNative);
      expect(k.aktivePhasen, hasLength(6));
      expect(k.aktivePhasen.contains(ProzessPhase.betrieb), isTrue);
    });

    test('schnell und vollstaendig sind verschiedene Konfigurationen', () {
      expect(
        SpielKonfiguration.schnell.stil,
        isNot(SpielKonfiguration.vollstaendig.stil),
      );
    });
  });

  group('Repo-Signal -> Ereignis (INT-04)', () {
    test('pr_merged wird zu featureMerged', () {
      final e = toEvent(const RepoSignal(1, RepoSignalArt.prMerged, 'X', 3));
      expect(e, isNotNull);
      expect(e!.type, EventType.featureMerged);
      expect(e.day, 1);
    });

    test('issue_closed wird zu bugFixed', () {
      expect(
        toEvent(const RepoSignal(1, RepoSignalArt.issueClosed, 'X', 1))!.type,
        EventType.bugFixed,
      );
    });

    test('issue_opened wird zu bugAged', () {
      expect(
        toEvent(const RepoSignal(1, RepoSignalArt.issueOpened, 'X', 1))!.type,
        EventType.bugAged,
      );
    });

    test('review wird zu reviewDone', () {
      expect(
        toEvent(const RepoSignal(1, RepoSignalArt.review, 'X', 1))!.type,
        EventType.reviewDone,
      );
    });

    test('revert wird zu reverted', () {
      expect(
        toEvent(const RepoSignal(1, RepoSignalArt.revert, 'X', 1))!.type,
        EventType.reverted,
      );
    });

    test('ci_red wird zu ciRed', () {
      expect(
        toEvent(const RepoSignal(1, RepoSignalArt.ciRed, 'X', 1))!.type,
        EventType.ciRed,
      );
    });

    test('release wird zu release', () {
      expect(
        toEvent(const RepoSignal(1, RepoSignalArt.release, 'X', 1))!.type,
        EventType.release,
      );
    });

    test('refactoring wird zu refactoring', () {
      expect(
        toEvent(const RepoSignal(1, RepoSignalArt.refactoring, 'X', 1))!.type,
        EventType.refactoring,
      );
    });

    test('Diff-Groesse bildet auf S/M/L ab — Zeilen zaehlen, nicht PRs', () {
      expect(sizeFromDiff(10, 5), 1); //  15 Churn -> S
      expect(sizeFromDiff(50, 50), 2); // 100 Churn -> M
      expect(sizeFromDiff(300, 150), 3); // 450 Churn -> L
    });

    test('Grenzwerte der Diff-Groesse sind exakt', () {
      expect(sizeFromDiff(79, 0), 1); // knapp unter M
      expect(sizeFromDiff(80, 0), 2); // genau M
      expect(sizeFromDiff(399, 0), 2); // knapp unter L
      expect(sizeFromDiff(400, 0), 3); // genau L
    });
  });

  group('Integration Signal -> Engine', () {
    test('ein pr_merged erzeugt eine Hauptbuch-Buchung', () {
      final eng = EconomyEngine();
      final ev = toEvent(
        const RepoSignal(1, RepoSignalArt.prMerged, 'Auth-Flow', 3,
            insertions: 520, deletions: 60),
      );
      eng.apply(ev!);
      expect(eng.ledger, hasLength(1));
      expect(eng.ledger.first.cause, contains('Auth-Flow'));
      expect(eng.s.merged, 1);
    });

    test('ein ci_red setzt die CI im Zustand auf rot', () {
      final eng = EconomyEngine();
      final ev = toEvent(const RepoSignal(1, RepoSignalArt.ciRed, 'Flaky', 1));
      eng.apply(ev!);
      expect(eng.s.ciGreen, isFalse);
    });
  });
}
