// TEC-05 — das Lern-Gate im CI.
//
// WOZU
//
// Die Lernschicht ist gebaut und einzeln getestet (LRN-01 bis LRN-12), aber
// die Zusage des Reviews stand bisher NUR im Dokument: „Vor- und Nachtest mit
// fuenf Lernenden zeigt Zuwachs je Lernziel" (Phase-3-Gate). Kein CI-Lauf
// pruefte sie. Dieses Modul macht die Zusage ausfuehrbar: es stellt die Fragen
// EINER gespielten Partie ([AbschlussReport.wissenscheck]) einer Kohorte VOR
// und NACH dem Spiel und faellt ein Urteil — bestanden oder gefallen, mit
// Begruendung.
//
// WARUM EIN WERKZEUG UND KEIN SPIELCODE
//
// Das Gruppen-Urteil ist keine Spielregel: eine Partie hat EINEN Spieler. Es
// ist eine Messung ueber eine Kohorte und gehoert deshalb neben die uebrigen
// Pruefstaende (`tool/b9_guard_check.dart` & Co.), nicht ins Spiel.
// `tool/lern_gate_check.dart` faehrt das Gate auf einer gespielten Partie und
// meldet es auf der Konsole; `test/business/lern_gate_test.dart` haelt das
// Urteil fest.
//
// KEINE ZWEITE WAHRHEIT
//
// Das Urteil ist `Lerngruppe.gateErfuellt` (LRN-12) plus zwei Luecken, die das
// Gate allein nicht schliesst:
//   * ABDECKUNG — eine Kohorte darf nicht bestehen, indem sie die schweren
//     Lernziele einfach UNBEANTWORTET laesst. `Lerngruppe` zaehlt nur, was
//     beantwortet wurde; hier muss JEDES geforderte Lernziel gemessen sein.
//   * FREMDES — eine Antwort zu einer Kennung, die diese Partie gar nicht
//     gestellt hat, zaehlt nicht. Es wird nichts erfunden, was nicht gefragt
//     wurde.
//
// ES KANN FALLEN
//
// Ein Gate, das nie fallen kann, ist keines. Bleibt eine Fehlvorstellung in
// der ganzen Kohorte stehen, meldet `ohneZuwachs` sie und das Gate faellt.
//
// SIM-01: reine Werte, kein Random, kein DateTime. Dieselben Antworten
// ergeben dasselbe Urteil.

import 'package:gitquest/core/lerneffekt.dart';
import 'package:gitquest/core/wissenscheck.dart';

/// TEC-05: die Schwellen des Lern-Gates.
///
/// Bewusst aus [LerneffektRegler] uebernommen statt neu gesetzt: „fuenf
/// Lernende" ist EINE Zusage, sie gehoert an EINE Stelle.
abstract final class LernGateRegler {
  /// Das Gate der Phase 3 verlangt „fuenf Lernende". Darunter ist die
  /// Messung eine Einzelbeobachtung, kein Befund (LRN-12).
  static const int mindestLernende = LerneffektRegler.mindestLernende;
}

/// TEC-05: EIN Lernender im Gate — seine Antworten vor und nach dem Spiel.
///
/// Schluessel sind die Frage-Kennungen der Partie ([WissensFrage.id]), Wert
/// ist der Index der getippten Option. Wer eine Frage nicht beantwortet,
/// laesst sie einfach weg — Schweigen ist kein Wissen (LRN-05/07).
class LernGatePerson {
  /// Name/Kennung der lernenden Person (leer erlaubt).
  final String name;

  /// Die getippte Option je Frage-Kennung im Vortest.
  final Map<String, int> vorher;

  /// Die getippte Option je Frage-Kennung im Nachtest.
  final Map<String, int> nachher;

  const LernGatePerson({
    required this.name,
    this.vorher = const {},
    this.nachher = const {},
  });
}

/// TEC-05: das Urteil des Lern-Gates — und WARUM es so lautet.
///
/// Der [bericht] nennt jede Luecke beim Namen: zu wenige Lernende, ein
/// nicht gemessenes Lernziel, ein Ziel ohne Zuwachs. Ein „bestanden" ohne
/// Begruendung waere nicht pruefbar.
class LernGateBefund {
  /// Zahl der Lernenden in der Kohorte.
  final int lernende;

  /// Die Lernziele, die die Partie ABFRAGT (gefordert, sortiert).
  final List<String> geforderteLernziele;

  /// Die Lernziele, zu denen die Kohorte wirklich geantwortet hat.
  final List<String> gemesseneLernziele;

  /// Die geforderten Lernziele, die NIEMAND beantwortet hat.
  final List<String> fehlendeLernziele;

  /// Die gemessenen Lernziele ohne Zuwachs (gruen erst, wenn leer).
  final List<String> ohneZuwachs;

  /// Der mittlere Zuwachs je gemessenem Lernziel.
  final Map<String, double> zuwachsJeLernziel;

  const LernGateBefund({
    required this.lernende,
    required this.geforderteLernziele,
    required this.gemesseneLernziele,
    required this.fehlendeLernziele,
    required this.ohneZuwachs,
    required this.zuwachsJeLernziel,
  });

  /// Sind genug Lernende gemessen (Gate der Phase 3)?
  bool get genugLernende => lernende >= LernGateRegler.mindestLernende;

  /// Das Urteil: genug Lernende UND jedes geforderte Ziel gemessen UND
  /// Zuwachs in JEDEM gemessenen Ziel. Ein einzelnes stehendes Ziel oder
  /// ein uebersprungenes Ziel laesst das Gate fallen.
  bool get bestanden =>
      genugLernende &&
      geforderteLernziele.isNotEmpty &&
      fehlendeLernziele.isEmpty &&
      gemesseneLernziele.isNotEmpty &&
      ohneZuwachs.isEmpty;

  /// Der Bericht als Spieler-Text (echte Umlaute). Er nennt immer die
  /// Messung, auch wenn er „bestanden" sagt.
  String get bericht {
    final kopf = 'Lern-Gate: $lernende Lernende, '
        '${gemesseneLernziele.length} von ${geforderteLernziele.length} '
        'Lernzielen gemessen.';
    if (bestanden) {
      final mittel = _mittel;
      return '$kopf Zuwachs in allen ${gemesseneLernziele.length} '
          'Lernzielen (im Mittel ${_prozent(mittel)}) — Gate erfüllt.';
    }
    final gruende = <String>[
      if (!genugLernende)
        'zu wenige Lernende (nötig: ${LernGateRegler.mindestLernende})',
      if (fehlendeLernziele.isNotEmpty)
        'ohne Messung: ${fehlendeLernziele.join(', ')}',
      if (ohneZuwachs.isNotEmpty) 'ohne Zuwachs: ${ohneZuwachs.join(', ')}',
      if (geforderteLernziele.isEmpty) 'die Partie stellt keine prüfbare Frage',
      if (geforderteLernziele.isNotEmpty && gemesseneLernziele.isEmpty)
        'niemand hat geantwortet',
    ];
    return '$kopf Gate gefallen — ${gruende.join('; ')}.';
  }

  /// Der mittlere Zuwachs ueber die gemessenen Lernziele (0 ohne Messung).
  double get _mittel => zuwachsJeLernziel.isEmpty
      ? 0
      : zuwachsJeLernziel.values.reduce((a, b) => a + b) /
          zuwachsJeLernziel.length;

  Map<String, Object?> toJson() => {
        'lernende': lernende,
        'genugLernende': genugLernende,
        'bestanden': bestanden,
        'geforderteLernziele': geforderteLernziele,
        'gemesseneLernziele': gemesseneLernziele,
        'fehlendeLernziele': fehlendeLernziele,
        'ohneZuwachs': ohneZuwachs,
        'zuwachsJeLernziel': {
          for (final e in zuwachsJeLernziel.entries)
            e.key: double.parse(e.value.toStringAsFixed(2)),
        },
      };
}

/// TEC-05: das Lern-Gate selbst.
///
/// Es nimmt die Fragen EINER Partie und die Antworten einer Kohorte und
/// liefert das [LernGateBefund]. Die Messung selbst wird NICHT nachgebaut:
/// je Lernendem entsteht ein [Lerneffekt] (LRN-12), aus allen zusammen eine
/// [Lerngruppe].
abstract final class LernGate {
  /// Das Urteil zu einer Partie und einer Kohorte.
  ///
  /// [fragen] sind die Fragen der Partie. Antworten zu Kennungen, die darin
  /// nicht vorkommen, werden ignoriert; fehlende Antworten bleiben fehlend.
  static LernGateBefund pruefe({
    required List<WissensFrage> fragen,
    required List<LernGatePerson> kohorte,
  }) {
    final effekte = [
      for (final p in kohorte)
        Lerneffekt.aus(
          lernende: p.name,
          vorher: _ergebnis(fragen, p.vorher),
          nachher: _ergebnis(fragen, p.nachher),
        ),
    ];
    final gruppe = Lerngruppe(effekte);
    final gefordert = _lernziele(fragen);
    final gemessen = gruppe.lernziele;
    return LernGateBefund(
      lernende: kohorte.length,
      geforderteLernziele: gefordert,
      gemesseneLernziele: gemessen,
      fehlendeLernziele: [
        for (final z in gefordert)
          if (!gemessen.contains(z)) z,
      ],
      ohneZuwachs: gruppe.ohneZuwachs,
      zuwachsJeLernziel: gruppe.zuwachsJeLernziel,
    );
  }

  /// Baut ein Antwort-Ergebnis aus den ECHTEN Fragen der Partie.
  ///
  /// Nur bekannte Fragen zaehlen (sonst waere eine getippte Kennung eine
  /// erfundene Frage), und nur gueltige Options-Indizes — ein Index ausserhalb
  /// der Optionen ist keine Antwort.
  static WissenscheckErgebnis _ergebnis(
    List<WissensFrage> fragen,
    Map<String, int> antworten,
  ) {
    final e = WissenscheckErgebnis();
    for (final f in fragen) {
      final wahl = antworten[f.id];
      if (wahl == null) continue;
      if (wahl < 0 || wahl >= f.optionen.length) continue;
      e.beantworte(f, wahl);
    }
    return e;
  }

  /// Die geforderten Lernziele einer Partie (sortiert, ohne Leerziele).
  static List<String> _lernziele(List<WissensFrage> fragen) {
    final ids = <String>{
      for (final f in fragen)
        if (f.lernziel.isNotEmpty) f.lernziel,
    };
    return ids.toList()..sort();
  }
}

/// TEC-05: die Kohorte als PRUEFMUSTER fuer den CI-Lauf.
///
/// Der Vortest ist das, was das Spiel SELBST als Denkfehler kennt: je Frage
/// die benannte Fehlvorstellung ([WissensFrage.fehlschluss]) — wer sie tippt,
/// verwechselt genau die Groessen, um die es in der Lektion geht. Der
/// Nachtest ist die Lehre der Partie ([WissensFrage.richtig]).
///
/// Das ist eine PRUEFUNG DER MESSUNG, keine Spielerstudie: es belegt, dass die
/// Fragen der Partie richtig von falsch trennen und dass das Gate die
/// Vollstaendigkeit verlangt. Echte Antworten kommen aus dem Spiel
/// ([WissenscheckErgebnis], LRN-05) — dieselbe [LernGate.pruefe] nimmt sie
/// ohne Aenderung an.
///
/// Hat eine Frage keine benannte Fehlvorstellung, tippt der Vortest die
/// naechste Option — irgendeine falsche, nie die richtige.
List<LernGatePerson> pruefmuster(List<WissensFrage> fragen,
    {int lernende = LernGateRegler.mindestLernende}) {
  final vorher = <String, int>{};
  final nachher = <String, int>{};
  for (final f in fragen) {
    vorher[f.id] = _denkfehlerOption(f);
    nachher[f.id] = f.richtig;
  }
  return [
    for (var i = 0; i < lernende; i++)
      LernGatePerson(
          name: 'Lernende ${i + 1}', vorher: vorher, nachher: nachher),
  ];
}

/// Die Option, die als benannte Fehlvorstellung gilt — sonst die naechste
/// Option (nie die richtige).
int _denkfehlerOption(WissensFrage f) {
  if (f.fehlschluss.isNotEmpty) {
    // Deterministisch: die kleinste Kennung mit benannter Fehlvorstellung.
    final indizes = f.fehlschluss.keys.toList()..sort();
    return indizes.first;
  }
  return (f.richtig + 1) % f.optionen.length;
}

/// Ganze Prozent mit Vorzeichen — fuer Zuwaechse („+38 %").
String _prozent(double v) {
  final p = (v * 100).round();
  return '${p > 0 ? '+' : ''}$p %';
}
