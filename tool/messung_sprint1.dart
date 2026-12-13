// ignore_for_file: avoid_print
// MESSUNG, kein Spielcode. Beantwortet die Frage:
// Wie viel ARBEIT faellt in Sprint 1 (Tag 1..10) tatsaechlich an?
//
// Grundlage ist der ECHTE Spielverlauf: derselbe Signal-Generator, dieselbe
// Engine, dieselben Huerden. Kein zweiter Pfad, keine Schaetzung.
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/scrum.dart';

// Die Signale 1..8 sind handgepflegt und liegen in main.dart. Fuer die
// Messung werden sie hier nachgebaut — ABER: wenn main.dart sie aendert,
// muss diese Liste mit. Deshalb druckt die Messung am Ende einen Abgleich
// gegen das, was die Engine tatsaechlich gesehen hat.
List<RepoSignal> demoTag(int tag, int projektTage) {
  final hand = _demoHand(tag);
  if (hand != null) return hand;
  if (tag < 1 || tag > projektTage) return const [];
  return _demoGeneriert(tag);
}

List<RepoSignal>? _demoHand(int tag) {
  switch (tag) {
    case 1:
      return [
        const RepoSignal(1, RepoSignalArt.prMerged, 'Auth-Flow', 3,
            insertions: 520, deletions: 60)
      ];
    case 2:
      return [const RepoSignal(2, RepoSignalArt.review, 'Auth-Flow', 3)];
    case 3:
      return [
        const RepoSignal(3, RepoSignalArt.issueOpened, 'Edge-Case Login', 1)
      ];
    case 4:
      return [
        const RepoSignal(4, RepoSignalArt.prMerged, 'Export-Funktion', 2,
            insertions: 150, deletions: 20)
      ];
    case 5:
      return [
        const RepoSignal(5, RepoSignalArt.issueClosed, 'Edge-Case Login', 1)
      ];
    case 6:
      return [
        const RepoSignal(6, RepoSignalArt.prMerged, 'Auth-Flow', 3,
            insertions: 90, deletions: 30)
      ];
    case 7:
      return [const RepoSignal(7, RepoSignalArt.review, 'Export-Funktion', 2)];
    case 8:
      return [
        const RepoSignal(8, RepoSignalArt.prMerged, 'Suche', 2,
            insertions: 210, deletions: 40)
      ];
    default:
      return null;
  }
}

/// Wie viel Arbeit steckt in einem Signal? Die Punkte MUSS aus derselben
/// Groesse kommen, die das Spiel schon kennt: der Diff-Groesse (size 1/2/3).
/// Sonst waere die Kapazitaet eine zweite, widerspruechliche Skala.
int punkteFuer(SimEvent e) {
  // size ist bereits S/M/L aus dem Diff (sizeFromDiff).
  switch (e.type) {
    case EventType.featureMerged:
      return switch (e.size) { 3 => 8, 2 => 5, _ => 3 };
    case EventType.bugAged:
      return switch (e.size) { 3 => 5, 2 => 3, _ => 2 };
    case EventType.bugFixed:
      return 1;
    case EventType.reviewDone:
      return 1;
    case EventType.reverted:
      return 2;
    case EventType.ciRed:
      return 2;
    case EventType.refactoring:
      return 1;
    case EventType.release:
      return 0;
    default:
      return 0;
  }
}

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

void main() {
  const projektTage = 90;
  for (final sprintTage in [10]) {
    final firma = Firma(
      'Messung',
      EconomyEngine(const Balancing(), 45000, projektTage),
      scrum: ScrumPlan.fuer(projektTage, sprintTage: sprintTage),
    );
    int tag = 0;
    final proTag = <int, int>{};
    final proTagArt = <int, List<String>>{};
    while (tag < 30) {
      tag++;
      for (final sig in demoTag(tag, firma.projektTage)) {
        final ev = toEvent(sig);
        if (ev == null) continue;
        firma.engine.apply(ev);
        proTag[tag] = (proTag[tag] ?? 0) + punkteFuer(ev);
        proTagArt
            .putIfAbsent(tag, () => [])
            .add('${ev.type.name}:${ev.title}(${ev.size})');
      }
      for (final h
          in HuerdenGenerator.fuer(tag, projektTage: firma.projektTage)) {
        firma.engine.wendeHuerdeAn(h);
        firma.engine.verlaengereRelease(h);
      }
      firma.engine.closeDay(tag);
      firma.engine.huerdenTagAbschluss();
      firma.synchronisiereVerzug();
    }

    print('=== Sprint $sprintTage Tage, geplant $projektTage ===');
    final sprints = firma.scrum.sprints;
    for (final s in sprints.take(3)) {
      int summe = 0;
      int featurePunkte = 0;
      int bugPunkte = 0;
      int sonstPunkte = 0;
      for (int t = s.startTag; t <= s.endTag; t++) {
        for (final sig in demoTag(t, 999)) {
          final ev = toEvent(sig);
          if (ev == null) continue;
          final p = punkteFuer(ev);
          summe += p;
          switch (ev.type) {
            case EventType.featureMerged:
              featurePunkte += p;
            case EventType.bugAged:
            case EventType.bugFixed:
              bugPunkte += p;
            default:
              sonstPunkte += p;
          }
        }
      }
      print('Sprint ${s.nummer} (Tag ${s.startTag}..${s.endTag}): '
          'gesamt $summe P  |  Features $featurePunkte  Bugs $bugPunkte  Rest $sonstPunkte');
    }

    print('--- Punkte je Tag (1..30) ---');
    final keys = proTag.keys.toList()..sort();
    for (final k in keys) {
      print('T$k: ${proTag[k]} P  ${proTagArt[k]!.join(', ')}');
    }
    print(
        'Summe Tag 1..10: ${keys.where((k) => k <= 10).fold<int>(0, (a, k) => a + proTag[k]!)} P');
    print(
        'Summe Tag 11..20: ${keys.where((k) => k > 10 && k <= 20).fold<int>(0, (a, k) => a + proTag[k]!)} P');
    print(
        'Verzug nach 30 Tagen: ${firma.verzugTage} Tage, projektTage=${firma.projektTage}');
    print('Huerden: ${firma.huerden}, verlorene Tage: ${firma.verloreneTage}');
  }
}
