// TEC-05 (Review 5): das Lern-Gate im CI.
//
// Der Test haelt fest, was der CI-Job „Lern-Gate" prueft:
//   1. Eine GESPIELTE Partie traegt eine vollstaendige Lernmessung — die
//      Fragen des Wissenschecks (LRN-05) aus dem Abschluss-Report.
//   2. Das Gate der Phase 3 wird ueber eine Kohorte gefaellt und besteht,
//      wenn die Lehre der Partie ankommt (`LernGate.pruefe`).
//   3. Es KANN fallen: stehen gebliebene Fehlvorstellungen, ein
//      uebersprungenes Lernziel, zu wenige Lernende und erfundene Kennungen
//      lassen es durchfallen. Ein Gate, das nie faellt, ist keines.
//   4. Die Messung selbst ist keine zweite Wahrheit: sie ist
//      `Lerngruppe.gateErfuellt` (LRN-12) plus Abdeckung.
//
// Reine Werte — kein UI, kein Geraet, kein Random (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/wissenscheck.dart';
import 'package:gitquest/spiel/demo_signale.dart';

import '../../tool/lern_gate.dart';

/// Ein echter Spielverlauf ueber dieselben Signale wie das Spiel.
AbschlussReport partie() {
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

/// Eine Kohorte, die in JEDEM Nachtest wie im Vortest antwortet: nichts
/// gelernt. So MUSS das Gate fallen.
List<LernGatePerson> unbelehrbar(List<LernGatePerson> muster) => [
      for (final p in muster)
        LernGatePerson(name: p.name, vorher: p.vorher, nachher: p.vorher),
    ];

/// Eine Kohorte ohne jede Antwort zu Fragen des Lernziels [lernziel] —
/// sonst wie das Pruefmuster. So entsteht eine Abdeckungs-Luecke.
List<LernGatePerson> ohneZiel(
  List<LernGatePerson> muster,
  List<WissensFrage> fragen,
  String lernziel,
) {
  final ids = {
    for (final f in fragen)
      if (f.lernziel == lernziel) f.id,
  };
  Map<String, int> ohne(Map<String, int> m) => {
        for (final e in m.entries)
          if (!ids.contains(e.key)) e.key: e.value
      };
  return [
    for (final p in muster)
      LernGatePerson(
        name: p.name,
        vorher: ohne(p.vorher),
        nachher: ohne(p.nachher),
      ),
  ];
}

void main() {
  group('TEC-05 — die Partie traegt eine pruefbare Lernmessung', () {
    test('der Wissenscheck der Partie deckt die vier Ecken des Modells', () {
      final fragen = partie().wissenscheck;
      expect(fragen.length, greaterThanOrEqualTo(4));
      expect(
        {for (final f in fragen) f.lernziel},
        containsAll(<String>['LZ-14', 'LZ-09', 'LZ-13', 'LZ-06']),
      );
      for (final f in fragen) {
        expect(f.istGueltig, isTrue,
            reason: '${f.lernziel}: keine eindeutige Frage');
      }
    });

    test('das Pruefmuster ist ehrlich: Vortest falsch, Nachtest richtig', () {
      final fragen = partie().wissenscheck;
      final muster = pruefmuster(fragen);
      expect(muster, hasLength(LernGateRegler.mindestLernende));
      for (final p in muster) {
        for (final f in fragen) {
          expect(p.vorher[f.id], isNot(f.richtig),
              reason: '${f.lernziel}: der Vortest muss danebenliegen');
          expect(p.nachher[f.id], f.richtig,
              reason: '${f.lernziel}: der Nachtest ist die Lehre der Partie');
        }
      }
    });
  });

  group('TEC-05 — das Urteil des Gates', () {
    test('die Lehre der Partie besteht das Gate', () {
      final fragen = partie().wissenscheck;
      final befund = LernGate.pruefe(
        fragen: fragen,
        kohorte: pruefmuster(fragen),
      );
      expect(befund.genugLernende, isTrue);
      expect(befund.fehlendeLernziele, isEmpty);
      expect(befund.ohneZuwachs, isEmpty);
      expect(befund.bestanden, isTrue);
      expect(befund.bericht, contains('Gate erfüllt'));
      expect(befund.bericht, contains('Zuwachs in allen'));
      expect(befund.zuwachsJeLernziel.values.every((z) => z > 0), isTrue);
    });

    test('das Gate FAELLT, wenn die Fehlvorstellung stehen bleibt', () {
      final fragen = partie().wissenscheck;
      final befund = LernGate.pruefe(
        fragen: fragen,
        kohorte: unbelehrbar(pruefmuster(fragen)),
      );
      expect(befund.bestanden, isFalse);
      expect(befund.ohneZuwachs, isNotEmpty);
      expect(befund.bericht, contains('Gate gefallen'));
      expect(befund.bericht, contains('ohne Zuwachs'));
    });

    test('das Gate FAELLT, wenn ein gefordertes Lernziel fehlt', () {
      final fragen = partie().wissenscheck;
      final befund = LernGate.pruefe(
        fragen: fragen,
        kohorte: ohneZiel(pruefmuster(fragen), fragen, 'LZ-13'),
      );
      expect(befund.geforderteLernziele, contains('LZ-13'));
      expect(befund.fehlendeLernziele, ['LZ-13']);
      expect(befund.ohneZuwachs, isEmpty,
          reason: 'gemessene Ziele wachsen — nur die Abdeckung fehlt');
      expect(befund.bestanden, isFalse);
      expect(befund.bericht, contains('ohne Messung: LZ-13'));
    });

    test('das Gate FAELLT unter fuenf Lernenden', () {
      final fragen = partie().wissenscheck;
      final befund = LernGate.pruefe(
        fragen: fragen,
        kohorte: pruefmuster(fragen, lernende: 4),
      );
      expect(befund.genugLernende, isFalse);
      expect(befund.bestanden, isFalse);
      expect(befund.bericht, contains('zu wenige Lernende'));
    });

    test('erfundene Kennungen zaehlen nicht als Antwort', () {
      final fragen = partie().wissenscheck;
      final befund = LernGate.pruefe(
        fragen: fragen,
        kohorte: [
          for (var i = 0; i < 5; i++)
            const LernGatePerson(
              name: 'Erfunden',
              vorher: {'gibt-es-nicht': 0},
              nachher: {'gibt-es-nicht': 1},
            ),
        ],
      );
      expect(befund.gemesseneLernziele, isEmpty);
      expect(befund.bestanden, isFalse);
      expect(befund.bericht, contains('niemand hat geantwortet'));
    });

    test('ohne pruefbare Frage faellt das Gate', () {
      final befund = LernGate.pruefe(
        fragen: const [],
        kohorte: const [],
      );
      expect(befund.bestanden, isFalse);
      expect(befund.bericht, contains('keine prüfbare Frage'));
    });

    test('dieselben Antworten ergeben dasselbe Urteil (SIM-01)', () {
      final fragen = partie().wissenscheck;
      final a = LernGate.pruefe(fragen: fragen, kohorte: pruefmuster(fragen));
      final b = LernGate.pruefe(fragen: fragen, kohorte: pruefmuster(fragen));
      expect(a.toJson(), b.toJson());
      expect(a.bericht, b.bericht);
    });
  });

  group('TEC-05 — die Schwellen stehen an einer Stelle', () {
    test('das Gate verlangt fuenf Lernende (wie LRN-12)', () {
      expect(LernGateRegler.mindestLernende, 5);
    });
  });
}
