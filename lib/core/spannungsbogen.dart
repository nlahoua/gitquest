// Spannungsbogen — SP-03: der Sprint hat einen Bogen, nicht nur Tage.
//
// WARUM ES DIESE DATEI GIBT
//   Ein Sprint ist ein Fenster von Tagen. Bisher war er genau das: ein
//   Zaehler, der irgendwann auf Review stand. Der Spieler konnte nicht
//   sehen, ob er am Anfang steht (noch ist alles moeglich) oder im Endspurt
//   (jetzt zaehlt jeder Tag). Damit war die Zeit gleichfoermig — und
//   Gleichfoermigkeit ist der Feind jeder Spannung.
//
//   Der Spannungsbogen gibt dem Sprint eine FORM. Er hat drei Akte:
//
//     * AUFBAU   — das erste Drittel. Jetzt wird Umfang gelegt; Fehler sind
//                  noch billig, weil Zeit zum Korrigieren bleibt.
//     * KRISE    — das mittlere Drittel. Jetzt steht die MEILENSTEIN-HUERDE:
//                  der Punkt, an dem das Versprechen auf dem Spiel steht.
//                  Wer hier scheitert, verschiebt das Release.
//     * ENDSPURT — das letzte Drittel. Jetzt gibt es keine Ausreden mehr.
//                  Jeder offene Bug zaehlt doppelt; das Ziel ist greifbar
//                  oder es ist zu spaet.
//
//   Alles ist deterministisch (SIM-01): aus Sprint-Anfang, Sprint-Ende und
//   Tag ergibt sich der Akt, der Countdown, die Zielerreichung und der
//   Review-Bonus/-Abzug — ohne Zufall, ohne Zustand.

import 'projektart.dart';

/// Die drei Akte eines Sprints.
enum SprintAkt {
  /// Erstes Drittel — Umfang legen, billig korrigieren.
  aufbau(
      'Aufbau',
      'Der Umfang steht. Jetzt wird gebaut — Fehler kosten '
          'noch wenig, weil Zeit zum Nachbessern bleibt.'),

  /// Mittleres Drittel — die Meilenstein-Huerde.
  krise(
      'Krise',
      'Der Meilenstein ruht. Jetzt zeigt sich, ob das Versprechen '
          'trägt — oder ob das Release wandert.'),

  /// Letztes Drittel — kein Raum mehr.
  endspurt(
      'Endspurt',
      'Die Zeit wird knapp. Jetzt zählt jeder Tag, jeder '
          'offene Bug, jeder Handgriff.');

  const SprintAkt(this.bezeichnung, this.beschreibung);
  final String bezeichnung;
  final String beschreibung;
}

/// Der Spannungsbogen EINES Sprints, abgeleitet aus seinen Grenzen und dem
/// heutigen Tag. Flutter-frei und ohne Seiteneffekt: die Klasse LESEN
/// Zustand, sie bucht nichts.
class Spannungsbogen {
  /// Erster Tag des Sprints (inklusiv).
  final int sprintStart;

  /// Letzter Tag des Sprints (inklusiv).
  final int sprintEnde;

  /// Der heutige Tag (darf vor/nach dem Sprint liegen — clamp greift).
  final int tag;

  /// Das messbare Sprintziel: wie viele Merkmale/Punkte der Sprint schaffen
  /// soll. Aus der Planung, hier nur durchgereicht.
  final int zielPunkte;

  /// Wie viele Punkte bereits geschafft sind.
  final int geschafftePunkte;

  /// Der Projektart-Kontext — die Krisen-Schwelle haengt an ihr (ein
  /// Medizinprodukt hat eine hoehere Huerde als reine Software).
  final Projektart projektart;

  const Spannungsbogen({
    required this.sprintStart,
    required this.sprintEnde,
    required this.tag,
    required this.zielPunkte,
    required this.geschafftePunkte,
    this.projektart = Projektart.software,
  });

  int get _laenge {
    final l = sprintEnde - sprintStart + 1;
    return l < 1 ? 1 : l;
  }

  /// Wie viele Tage der Sprint noch laeuft (0 = heute ist der letzte Tag,
  /// negativ wird auf 0 gekappt).
  int get countdown {
    final rest = sprintEnde - tag;
    return rest < 0 ? 0 : rest;
  }

  /// Der fortgeschrittene Anteil des Sprints in [0,1].
  double get fortschritt {
    final t = (tag - sprintStart + 1) / _laenge;
    return t.clamp(0.0, 1.0);
  }

  /// Der aktuelle Akt — aus dem Fortschritt, deterministisch an den Drittel-
  /// Grenzen. Bei sehr kurzen Sprints (1–2 Tage) gewinnt der Endspurt, denn
  /// dann ist tatsaechlich immer Endspurt.
  SprintAkt get akt {
    if (_laenge <= 2) return SprintAkt.endspurt;
    final f = fortschritt;
    if (f < 1 / 3) return SprintAkt.aufbau;
    if (f < 2 / 3) return SprintAkt.krise;
    return SprintAkt.endspurt;
  }

  /// Ist heute die Meilenstein-Huerde faellig? Sie steht in der MITTE des
  /// Sprints — genau am Uebergang von Aufbau zu Krise. Nur der Krisen-Akt
  /// traegt sie, damit sie ein Hoehepunkt bleibt und kein Dauerzustand wird.
  bool get meilensteinHeute => akt == SprintAkt.krise && _istMeilensteinTag;

  /// Der genaue Meilenstein-Tag: die Mitte des Sprints.
  int get meilensteinTag => sprintStart + (_laenge ~/ 2);

  bool get _istMeilensteinTag => tag == meilensteinTag;

  /// Die Krisen-Schwelle: der Anteil des Ziels, der am Meilenstein erreicht
  /// sein MUSS, sonst verschiebt sich das Release. Projektart und Akt
  /// bestimmen sie — ein Medizinprodukt prueft strenger als Software, und
  /// im Endspurt gibt es keine Nachsicht mehr.
  double get krisenSchwelle {
    final grund = switch (projektart) {
      Projektart.software => 0.5,
      Projektart.maschine => 0.55,
      Projektart.anlage => 0.55,
      Projektart.medizinprodukt => 0.65,
    };
    return switch (akt) {
      SprintAkt.aufbau => grund - 0.15,
      SprintAkt.krise => grund,
      SprintAkt.endspurt => grund + 0.2,
    }
        .clamp(0.0, 1.0);
  }

  /// Die messbare Zielerreichung in [0,1] (bei Ziel 0 gilt: erreicht).
  double get zielerreichung {
    if (zielPunkte <= 0) return 1.0;
    return (geschafftePunkte / zielPunkte).clamp(0.0, 1.0);
  }

  /// Ist das Sprintziel erreicht?
  bool get zielErreicht => zielerreichung >= 1.0;

  /// Ist die Krisen-Schwelle erreicht (also kein Verschieben noetig)?
  bool get kriseUeberstanden => zielerreichung >= krisenSchwelle;

  /// SP-03: Der Review-Hoehepunkt. Der Kunde reagiert auf die Zielerreichung
  /// mit Bonus oder Abzug — als Kapital-Delta und Ruf-Delta.
  ///
  /// Die Zahlen sind bewusst an der Zielerreichung gemessen, nicht geraten:
  /// volle Zielerreichung gibt einen Bonus, jede Lücke zieht proportional
  /// ab. Ein Projekt, das knapp daneben liegt, zahlt nur mild.
  ReviewReaktion reviewReaktion() {
    final e = zielerreichung;
    if (e >= 1.0) {
      return const ReviewReaktion(
        kapital: 2500,
        reputation: 6,
        urteil: 'Der Kunde ist begeistert — der Sprint trägt sich.',
      );
    }
    if (e >= 0.8) {
      return const ReviewReaktion(
        kapital: 500,
        reputation: 1,
        urteil: 'Knapp geschafft. Der Kunde nimmt an, ohne zu jubeln.',
      );
    }
    if (e >= 0.5) {
      return const ReviewReaktion(
        kapital: -800,
        reputation: -3,
        urteil: 'Zur Hälfte geliefert. Der Kunde fragt nach dem Rest.',
      );
    }
    return const ReviewReaktion(
      kapital: -1800,
      reputation: -6,
      urteil: 'Der Sprint ist gerissen. Der Kunde verliert Vertrauen.',
    );
  }

  /// Eine kurze Zeile fuer den Kopf/Buero-Indikator.
  String get indikator => '${akt.bezeichnung} · ${countdown}d · '
      '${(zielerreichung * 100).round()}%';
}

/// Das Ergebnis der Review-Reaktion (SP-03) — ein Datenpaar, das die Engine
/// bucht.
class ReviewReaktion {
  final double kapital;
  final double reputation;
  final String urteil;

  const ReviewReaktion({
    required this.kapital,
    required this.reputation,
    required this.urteil,
  });
}
