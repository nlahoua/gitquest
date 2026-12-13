// GF-02: Der Git-Flow-Verlauf wird im Spielstand gespeichert und beim Laden
// exakt wiederhergestellt. Alte Staende (≤ 2) bekommen einen Ersatzverlauf
// aus den Zaehlern.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/git_flow.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';

({Firma firma, PlanungsZyklus zyklus}) _partie({int tage = 9}) {
  final firma = Firma(
    'GitFlow GmbH',
    EconomyEngine(const Balancing(), 50000, 90),
    projektart: Projektart.software,
    startKapital: 50000,
    scrum: ScrumPlan.fuer(90, sprintTage: 10),
  );
  final zyklus = PlanungsZyklus.starten(
    firma.scrum,
    sprintTage: 10,
    art: Projektart.software,
  );
  for (int t = 1; t <= tage; t++) {
    firma.engine.apply(SimEvent(t, EventType.featureMerged, 'Feature $t', 2));
    firma.engine.closeDay(t);
  }
  return (firma: firma, zyklus: zyklus);
}

void main() {
  group('GF-02 — Speichern und Laden', () {
    test('repoVerlauf ueberlebt den Rundtrip mit gleichen Hashes', () {
      final p = _partie();
      final stand = Spielstand.aus(
        firmenname: 'GitFlow GmbH',
        projektart: Projektart.software,
        startKapital: 50000,
        projektTage: 90,
        sprintTage: 10,
        mitDailies: false,
        mitTutorial: false,
        tag: 9,
        phaseIndex: 0,
        firma: p.firma,
        zyklus: p.zyklus,
      );

      final graphVor = GitFlow.aus(p.firma.engine.s.repoVerlauf);
      final geladen = Spielstand.fromJson(stand.toJson());
      final graphNach = GitFlow.aus(geladen.repoVerlauf);

      expect(geladen.repoVerlauf.length, p.firma.engine.s.repoVerlauf.length);
      expect(
        graphNach.commits.map((c) => c.hash).toList(),
        graphVor.commits.map((c) => c.hash).toList(),
      );
    });

    test('ein alter Stand (Version 2) laedt ohne Fehler mit Ersatzverlauf', () {
      final p = _partie();
      final stand = Spielstand.aus(
        firmenname: 'GitFlow GmbH',
        projektart: Projektart.software,
        startKapital: 50000,
        projektTage: 90,
        sprintTage: 10,
        mitDailies: false,
        mitTutorial: false,
        tag: 9,
        phaseIndex: 0,
        firma: p.firma,
        zyklus: p.zyklus,
      );
      // Einen Stand der Version 2 vortaeuschen (ohne repoVerlauf).
      final roh = Map<String, Object?>.from(stand.toJson())
        ..['version'] = 2
        ..remove('repoVerlauf');

      final ladung = const SpielstandLader().ausRoh(roh);
      expect(ladung.status, SpielstandLadeStatus.migriert);
      expect(ladung.stand, isNotNull);
      // Der Ersatzverlauf ist nicht leer: die Zaehler (merged) ergeben
      // Releases im Graphen.
      expect(ladung.stand!.repoVerlauf, isNotEmpty);
      final graph = GitFlow.aus(ladung.stand!.repoVerlauf);
      expect(graph.versionen.length, greaterThanOrEqualTo(1));
    });
  });
}
