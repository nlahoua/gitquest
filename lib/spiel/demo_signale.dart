// AV-01 — Die simulierten Repo-Signale (aus main.dart gezogen).
//
// WARUM AUSGELAGERT:
//   `demoTag` und seine beiden Helfer sind reine, deterministische Daten —
//   sie brauchen weder Widget noch State. In main.dart lagen sie zwischen
//   dem Bildschirm-Apparat. Hier stehen sie als eigenes Modul: SIM-01
//   (kein ungeseedetes Random) bleibt gewahrt, weil alles aus der Tageszahl
//   abgeleitet ist.

import '../core/repo_signal.dart';

/// Simulierte Repo-Signale je Tag (INT-04). In Produktion: GitHub-Import.
///
/// #84: Die Tage 1-8 sind der handgepflegte Demo-Verlauf (unveraendert, damit
/// bestehende Tests weiter gelten). Ab Tag 9 erzeugt ein deterministischer
/// Generator (SIM-01, kein ungeseedetes Random) fuer JEDEN Tag Signale.
///
/// Die Obergrenze ist nicht mehr das feste Quartal, sondern [projektTage]:
/// Huerden verschieben das Release, und die verlaengerte Zeit wird auch
/// bespielt. Sonst waere der Rueckstand leer — also genau die Zeit, in der
/// das Projekt am meisten zu tun hat.
List<RepoSignal> demoTag(int tag, {int projektTage = 90}) {
  final hand = _demoHand(tag);
  if (hand != null) return hand;
  if (tag < 1 || tag > projektTage) return const [];
  return _demoGeneriert(tag);
}

List<RepoSignal>? _demoHand(int tag) {
  switch (tag) {
    case 1:
      return [
        const RepoSignal(
          1,
          RepoSignalArt.prMerged,
          'Auth-Flow',
          3,
          insertions: 520,
          deletions: 60,
        ),
      ];
    case 2:
      return [const RepoSignal(2, RepoSignalArt.review, 'Auth-Flow', 3)];
    case 3:
      return [
        const RepoSignal(3, RepoSignalArt.issueOpened, 'Edge-Case Login', 1),
      ];
    case 4:
      return [
        const RepoSignal(
          4,
          RepoSignalArt.prMerged,
          'Export-Funktion',
          2,
          insertions: 150,
          deletions: 20,
        ),
      ];
    case 5:
      return [
        const RepoSignal(5, RepoSignalArt.issueClosed, 'Edge-Case Login', 1),
      ];
    case 6:
      return [const RepoSignal(6, RepoSignalArt.ciRed, 'Flaky Test', 1)];
    case 7:
      return [
        const RepoSignal(
          7,
          RepoSignalArt.prMerged,
          'CI entflakt',
          1,
          insertions: 30,
          deletions: 10,
        ),
      ];
    case 8:
      return [const RepoSignal(8, RepoSignalArt.release, 'v1.0', 1)];
    default:
      return null;
  }
}

/// Deterministischer Generator fuer die Tage 9-90 (#84).
///
/// Kein Random: jeder Tag bekommt aus seiner Nummer abgeleitete, wiederholbare
/// Signale. Jeder Tag traegt mindestens ein Ereignis, damit Weiterklicken
/// durchgehend Belohnung und Lernsignal liefert.
List<RepoSignal> _demoGeneriert(int tag) {
  final signale = <RepoSignal>[];
  final runde = tag % 7; // Wochenrhythmus
  final klein = tag % 5; // kleine Fixes an anderen Tagen

  // Woechentlicher Rhythmus: Release am Wochenende, Planung/Reviews davor.
  switch (runde) {
    case 0:
      signale.add(
        RepoSignal(tag, RepoSignalArt.release, 'Release v${1 + (tag ~/ 7)}', 1),
      );
    case 1:
      signale.add(RepoSignal(tag, RepoSignalArt.review, 'Sprint-Review', 1));
    case 2:
      signale.add(
        RepoSignal(tag, RepoSignalArt.issueOpened, 'Neue Anforderung', 1),
      );
    case 3:
      signale.add(
        RepoSignal(
          tag,
          RepoSignalArt.prMerged,
          'Feature ${tag ~/ 7}-${tag % 7}',
          2,
          insertions: 120 + tag,
          deletions: 18,
        ),
      );
    case 4:
      signale.add(RepoSignal(tag, RepoSignalArt.review, 'Code-Review', 1));
    case 5:
      signale.add(
        RepoSignal(
          tag,
          RepoSignalArt.prMerged,
          'Fix ${tag ~/ 7}-${tag % 7}',
          1,
          insertions: 30,
          deletions: 8,
        ),
      );
    case 6:
      signale.add(RepoSignal(tag, RepoSignalArt.issueClosed, 'Bugfix', 1));
  }

  // Zusaetzliche Dichte: an jedem zweiten Tag ein kleines Update.
  if (tag.isEven && runde != 5) {
    signale.add(
      RepoSignal(
        tag,
        RepoSignalArt.prMerged,
        'Patch ${tag ~/ 2}',
        1,
        insertions: 24,
        deletions: 6,
      ),
    );
  }

  // Regelmaessige Selbstpflege: Refactoring tilgt Tech-Debt (Gegenmittel, #93).
  if (tag % 11 == 0) {
    signale.add(
      RepoSignal(tag, RepoSignalArt.refactoring, 'Tech-Debt-Tilgung', 1),
    );
  }

  // Gelegentliche Risiken, damit das Quartal nicht nur linear nach oben laeuft.
  if (tag % 13 == 0) {
    signale.add(RepoSignal(tag, RepoSignalArt.ciRed, 'CI rot', 1));
  }
  if (tag % 17 == 0) {
    signale.add(
      RepoSignal(tag, RepoSignalArt.issueOpened, 'Alt-Bug entdeckt', 2),
    );
  }

  // Kleinigkeit an Tagen, die sonst nur ein grosses Signal haetten.
  if (klein == 0 && runde == 6) {
    signale.add(
      RepoSignal(tag, RepoSignalArt.review, 'Abschluss-Review', 1),
    );
  }

  return signale;
}
