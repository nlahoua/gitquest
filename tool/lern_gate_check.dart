// TEC-05 — Lern-Gate: der Lauf auf einer GESPIELTEN Partie.
//
// Der Pruefstand selbst steht in `tool/lern_gate.dart`. Dieses Werkzeug faehrt
// ihn auf einem echten Spielverlauf (dieselben Signale wie das Spiel:
// `demoTag` -> `toEvent` -> `closeDay`) und meldet das Urteil auf der Konsole.
//
// Es prueft ZWEI Dinge, denn ein Gate, das nicht fallen kann, ist keines:
//   1. Die Partie traegt eine pruefbare Lernmessung: das Gate besteht fuer
//      eine Kohorte, die von den benannten Fehlvorstellungen zur Lehre der
//      Partie kommt.
//   2. Dasselbe Gate FAELLT, wenn dieselbe Kohorte ihre Fehlvorstellung
//      behaelt. Sonst wuerde es jedes Ergebnis durchwinken.
//
// Rueckgabewert: 0 = beide Proben bestanden, 1 = Gate rot (CI blockiert).
//
// SIM-01: kein Random, kein DateTime — derselbe Verlauf, dasselbe Urteil.

import 'dart:io';

import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/spiel/demo_signale.dart';

import 'lern_gate.dart';

/// Ein echter Spielverlauf: 30 Tage ueber dieselben Signale wie das Spiel.
AbschlussReport _partie() {
  final eng = EconomyEngine(const Balancing(), 10000, 90);
  for (var tag = 1; tag <= 30; tag++) {
    for (final sig in demoTag(tag)) {
      final ev = toEvent(sig);
      if (ev != null) eng.apply(ev);
    }
    eng.closeDay(tag);
  }
  return AbschlussReport.aus(
    Firma('Lern-Gate-Probe', eng,
        projektart: Projektart.software, startKapital: 10000),
  );
}

/// Dieselbe Kohorte, aber die Fehlvorstellungen bleiben stehen: der Nachtest
/// antwortet WIE der Vortest. Das Gate MUSS hier fallen.
List<LernGatePerson> _unbelehrbar(List<LernGatePerson> muster) => [
      for (final p in muster)
        LernGatePerson(
            name: 'Uneinsichtig', vorher: p.vorher, nachher: p.vorher),
    ];

void main() {
  final report = _partie();
  final fragen = report.wissenscheck;
  print('=== Lern-Gate (TEC-05) ===');
  print('Partie: ${report.umsatz.toStringAsFixed(2)} EUR Umsatz, '
      '${report.aufwand.toStringAsFixed(2)} EUR Aufwand, '
      '${report.ergebnis.toStringAsFixed(2)} EUR Ergebnis');
  print('Prüffragen der Partie: ${fragen.length} '
      '(${fragen.map((f) => f.lernziel).join(', ')})');

  var fails = 0;
  void check(String name, bool ok, String detail) {
    print('${ok ? '[OK]  ' : '[FAIL]'} $name\n       $detail');
    if (!ok) fails++;
  }

  final gate = LernGate.pruefe(
    fragen: fragen,
    kohorte: pruefmuster(fragen),
  );
  check('Gate besteht fuer die Lehre der Partie', gate.bestanden, gate.bericht);
  check(
    'Die Partie traegt eine vollstaendige Messung',
    gate.geforderteLernziele.length >= 4 && gate.fehlendeLernziele.isEmpty,
    'gefordert: ${gate.geforderteLernziele}',
  );

  final ohneZuwachs = LernGate.pruefe(
    fragen: fragen,
    kohorte: _unbelehrbar(pruefmuster(fragen)),
  );
  check(
    'Gate FAELLT, wenn die Fehlvorstellung stehen bleibt',
    !ohneZuwachs.bestanden,
    ohneZuwachs.bericht,
  );

  final zuKlein = LernGate.pruefe(
    fragen: fragen,
    kohorte: pruefmuster(fragen, lernende: LernGateRegler.mindestLernende - 1),
  );
  check(
    'Gate FAELLT unter der Kohortengroesse',
    !zuKlein.bestanden,
    zuKlein.bericht,
  );

  print('\n${fails == 0 ? 'LERN-GATE GRUEN' : '$fails PRUEFUNGEN ROT'}');
  exit(fails == 0 ? 0 : 1);
}
