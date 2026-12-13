// Schnittstelle Repo -> Engine. INT-04: GitHub-Import.
// Hier als Abstraktion; die Demo nutzt einen Simulator statt eines Webhook-Servers
// (ADR-0001: Mobile-only, keine Webhooks).
import 'economy.dart';

/// #102: Die Signal-Art als Enum statt String — Tippfehler fallen beim
/// Kompilieren auf, statt still ins Leere zu laufen.
enum RepoSignalArt {
  prMerged,
  issueClosed,
  issueOpened,
  review,
  revert,
  ciRed,
  release,
  refactoring, // #93: tilgt Tech-Debt
}

class RepoSignal {
  final int day;
  final RepoSignalArt art;
  final String title;
  final int size; // aus Diff-Groesse abgeleitet (S/M/L)
  final int insertions;
  final int deletions;
  const RepoSignal(
    this.day,
    this.art,
    this.title,
    this.size, {
    this.insertions = 0,
    this.deletions = 0,
  });
}

/// Wandelt ein Repo-Signal in ein Simulationsereignis.
SimEvent? toEvent(RepoSignal r) {
  switch (r.art) {
    case RepoSignalArt.prMerged:
      return SimEvent(r.day, EventType.featureMerged, r.title, r.size);
    case RepoSignalArt.issueClosed:
      return SimEvent(r.day, EventType.bugFixed, r.title, r.size);
    case RepoSignalArt.issueOpened:
      return SimEvent(r.day, EventType.bugAged, r.title, r.size);
    case RepoSignalArt.review:
      return SimEvent(r.day, EventType.reviewDone, r.title, r.size);
    case RepoSignalArt.revert:
      return SimEvent(r.day, EventType.reverted, r.title, r.size);
    case RepoSignalArt.ciRed:
      return SimEvent(r.day, EventType.ciRed, r.title, r.size);
    case RepoSignalArt.release:
      return SimEvent(r.day, EventType.release, r.title, r.size);
    case RepoSignalArt.refactoring:
      return SimEvent(r.day, EventType.refactoring, r.title, r.size);
  }
}

/// Diff-Groesse -> S/M/L. Wichtig (Konzept): Zahl der Zeilen zaehlt, nicht die Zahl der PRs.
int sizeFromDiff(int insertions, int deletions) {
  final churn = insertions + deletions;
  if (churn >= 400) return 3; // L
  if (churn >= 80) return 2; // M
  return 1; // S
}
