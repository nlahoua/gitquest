// PERF-01 / BAL-03 / ARC-06: Asynchrone Berechnung der Simulationsberatung.
//
// PERF-01: Simulationen duerfen NIE synchron im build()-Pfad laufen.
// Diese Klasse fuehrt Berechnungen standardmaessig in echten Isolates aus
// (via `compute`). Fuer Web oder gezielt injizierte Widget-Tests (FakeAsync)
// kann der Rechenweg und die Laufzahl ueber [SimBeratungsRechner.konfiguriere]
// oder Methodenparameter injiziert werden — ohne Umgebungsvariablen-Abfrage im
// Produktivcode (ARC-06).

import 'package:flutter/foundation.dart';

import '../core/entscheidung.dart';
import '../core/ki.dart';
import '../core/monte_carlo.dart';
import '../core/sim_beratung.dart';
import '../core/vertrag.dart';

class SituationsBeratungErgebnis {
  final SimBeratung basis;
  final List<OptionBeratungEintrag> optionen;

  const SituationsBeratungErgebnis({
    required this.basis,
    required this.optionen,
  });
}

class _SimAuftrag {
  final SimSzenario szenario;
  final SimSpieler spieler;
  final int laeufe;

  const _SimAuftrag(this.szenario, this.spieler, this.laeufe);
}

class _TeamAuftrag {
  final SimSzenario basis;
  final List<Rolle> rollen;
  final KiAbo? ki;
  final SimSpieler spieler;
  final int laeufe;

  const _TeamAuftrag(
      this.basis, this.rollen, this.ki, this.spieler, this.laeufe);
}

class _SituationsAuftrag {
  final SimSzenario basis;
  final List<EntscheidungsOption> optionen;
  final SimSpieler spieler;
  final int laeufe;

  const _SituationsAuftrag(
      this.basis, this.optionen, this.spieler, this.laeufe);
}

SimBeratung _simWorker(_SimAuftrag a) {
  return SimBeratungswerk.berate(
    szenario: a.szenario,
    spieler: a.spieler,
    laeufe: a.laeufe,
  );
}

SimBeratung _teamWorker(_TeamAuftrag a) {
  return SimBeratungswerk.berateTeam(
    basis: a.basis,
    rollen: a.rollen,
    ki: a.ki,
    spieler: a.spieler,
    laeufe: a.laeufe,
  );
}

SituationsBeratungErgebnis _situationsWorker(_SituationsAuftrag a) {
  final basis = SimBeratungswerk.berate(
    szenario: a.basis,
    spieler: a.spieler,
    laeufe: a.laeufe,
  );
  final optionen = <OptionBeratungEintrag>[];
  for (final opt in a.optionen) {
    final optBeratung = SimBeratungswerk.berateOption(
      basis: a.basis,
      wirkung: opt.wirkung,
      spieler: a.spieler,
      laeufe: a.laeufe,
    );
    optionen.add(OptionBeratungEintrag(
      id: opt.id,
      titel: opt.titel,
      beratung: optBeratung,
    ));
  }
  return SituationsBeratungErgebnis(basis: basis, optionen: optionen);
}

abstract final class SimBeratungsRechner {
  static bool _nutzeIsolate = !kIsWeb;
  static int? _laeufeOverride;

  /// ARC-06: Injiziert Rechenweg (Isolate via `compute` vs. lokales Future)
  /// und optionale Laufzahl fuer Tests ohne Umgebungsvariablen-Weiche.
  static void konfiguriere({bool? nutzeIsolate, int? laeufe}) {
    _nutzeIsolate = nutzeIsolate ?? !kIsWeb;
    _laeufeOverride = laeufe;
  }

  /// Setzt die Konfiguration auf den Produktionsstandard zurueck.
  static void zuruecksetzen() {
    _nutzeIsolate = !kIsWeb;
    _laeufeOverride = null;
  }

  static Future<SimBeratung> berechneSimBeratungAsync(
    SimSzenario szenario, {
    SimSpieler spieler = SimSpieler.pragmatiker,
    int laeufe = SimBeratungswerk.standardLaeufe,
    bool? nutzeIsolate,
  }) {
    final effektiveLaeufe = _laeufeOverride ?? laeufe;
    final auftrag = _SimAuftrag(szenario, spieler, effektiveLaeufe);
    if (kIsWeb) {
      return Future<SimBeratung>.delayed(
        const Duration(milliseconds: 20),
        () => _simWorker(auftrag),
      );
    }
    if (!(nutzeIsolate ?? _nutzeIsolate)) {
      return Future<SimBeratung>.microtask(() => _simWorker(auftrag));
    }
    return compute(_simWorker, auftrag);
  }

  static Future<SimBeratung> berechneTeamBeratungAsync({
    required SimSzenario basis,
    required List<Rolle> rollen,
    required KiAbo? ki,
    SimSpieler spieler = SimSpieler.pragmatiker,
    int laeufe = SimBeratungswerk.standardLaeufe,
    bool? nutzeIsolate,
  }) {
    final effektiveLaeufe = _laeufeOverride ?? laeufe;
    final auftrag = _TeamAuftrag(basis, rollen, ki, spieler, effektiveLaeufe);
    if (kIsWeb) {
      return Future<SimBeratung>.delayed(
        const Duration(milliseconds: 20),
        () => _teamWorker(auftrag),
      );
    }
    if (!(nutzeIsolate ?? _nutzeIsolate)) {
      return Future<SimBeratung>.microtask(() => _teamWorker(auftrag));
    }
    return compute(_teamWorker, auftrag);
  }

  static Future<SituationsBeratungErgebnis> berechneSituationsBeratungAsync({
    required SimSzenario basis,
    required List<EntscheidungsOption> optionen,
    SimSpieler spieler = SimSpieler.pragmatiker,
    int laeufe = SimBeratungswerk.standardLaeufe,
    bool? nutzeIsolate,
  }) {
    final effektiveLaeufe = _laeufeOverride ?? laeufe;
    final auftrag =
        _SituationsAuftrag(basis, optionen, spieler, effektiveLaeufe);
    if (kIsWeb) {
      return Future<SituationsBeratungErgebnis>.delayed(
        const Duration(milliseconds: 20),
        () => _situationsWorker(auftrag),
      );
    }
    if (!(nutzeIsolate ?? _nutzeIsolate)) {
      return Future<SituationsBeratungErgebnis>.microtask(
        () => _situationsWorker(auftrag),
      );
    }
    return compute(_situationsWorker, auftrag);
  }
}
