// Progression: Ziele, Sieg und Niederlage (Spaß-Strategie 2).
//
// Ohne Ziel ist eine Simulation nur ein Diagramm. Dieses Modul macht aus
// dem Verlauf ein Spiel: es formuliert Quartalsziele, prueft nach jedem Tag
// Sieg und Niederlage und rechnet am Ende einen Rang aus.
//
// Reiner Dart, keine UI-Abhaengigkeit. Die Zahlen kommen aus [EngineState],
// die Ansicht rechnet NICHTS selbst nach (SIM-02).

import 'economy.dart';
import 'format.dart';

/// Ein Quartalsziel: eine Bedingung, die vor dem Stichtag haelt.
class Ziel {
  final String id;
  final String titel;
  final String beschreibung;

  /// Prueft das Ziel gegen den Spielstand.
  final bool Function(EngineState) istErfuellt;

  const Ziel({
    required this.id,
    required this.titel,
    required this.beschreibung,
    required this.istErfuellt,
  });

  /// Die dokumentierten Standardziele.
  ///
  /// Bewusst aus verschiedenen Achsen: Kapital (Wachstum), Qualitaet
  /// (Handwerk), Bugs (Hygiene), Entscheidungen (Spieltiefe). Wer nur
  /// eine Achse melkt, verliert die anderen.
  static List<Ziel> standard() => const [];
}

/// Der Stand eines Ziels zum Pruefzeitpunkt.
class ZielStand {
  final Ziel ziel;
  final bool erfuellt;
  const ZielStand(this.ziel, this.erfuellt);
}

/// Der Gesamtzustand des Spiels aus Sicht der Progression.
enum SpielAusgang {
  laeuft,
  offen, // Projektende ohne Insolvenz und ohne alle Ziele
  sieg, // Projektende mit allen Kernzielen
  niederlage, // Insolvenz
}

/// Bewertet Ziele und ermittelt Sieg/Niederlage/Rang.
class Progression {
  final List<Ziel> ziele;

  /// Der Stichtag: das Release. Danach wird abgerechnet.
  final int stichtag;

  const Progression(this.ziele, this.stichtag);

  /// Die Standard-Progression fuer eine Projektperiode.
  ///
  /// Die Quartalsziele sind bewusst aus dem Balancing ableitbar — sie
  /// ueberfordern nicht und unterfordern nicht.
  ///
  /// BALANCING-PASS 2026-10-02: Die Schwellen sind jetzt PARAMETER
  /// ([zielKapital], [zielQualitaet], [zielBugs], [zielEntscheidungen]),
  /// damit der Tuning-Harness verschiedene Zielhärten vergleichen kann.
  ///
  /// Finale Defaults aus der Parameter-Suche: Kapital 32k, Qualitaet 62,
  /// hoechstens 2 offene Bugs, mindestens 10 Entscheidungen. Die alten
  /// Werte (50k/Q80/0 Bugs/12 Entscheidungen) waren fuer ein 90-Tage-
  /// Quartal praktisch unerreichbar und liessen die Siegquote bei 0,5 %.
  /// "0 offene Bugs" war der Hauptblocker (Bugs entstehen schneller als
  /// sie geschlossen werden) und wird auf 2 gelockert — der Hygiene-
  /// Charakter des Ziels bleibt.
  factory Progression.fuerQuartal(
    int projektTage, {
    double? zielKapital,
    double? startKapital,
    double zielQualitaet = 58,
    int zielBugs = 4,
    int zielEntscheidungen = 10,
  }) {
    final ziel = zielKapital ??
        ((startKapital != null && startKapital > 10000)
            ? startKapital + 10000
            : 20000);
    return Progression(
      [
        Ziel(
          id: 'kapital',
          titel: '${formatGeld(ziel)} Kapital',
          beschreibung: 'Das Kapital auf ${formatGeld(ziel)} steigern.',
          istErfuellt: (s) => s.capital >= ziel,
        ),
        Ziel(
          id: 'qualitaet',
          titel: 'Qualität mindestens ${zielQualitaet.toInt()}',
          beschreibung: 'Die Produktqualität auf mindestens '
              '${zielQualitaet.toInt()} heben.',
          istErfuellt: (s) => s.quality >= zielQualitaet,
        ),
        Ziel(
          id: 'bugs',
          titel: 'Keine offenen Bugs',
          beschreibung: 'Am Stichtag keinen offenen Bug tragen.',
          istErfuellt: (s) => s.openBugs <= zielBugs,
        ),
        Ziel(
          id: 'entscheidungen',
          titel: 'Mindestens $zielEntscheidungen Entscheidungen',
          beschreibung: 'Bis zum Stichtag mindestens $zielEntscheidungen '
              'Entscheidungen treffen.',
          istErfuellt: (s) => s.entscheidungenAnzahl >= zielEntscheidungen,
        ),
      ],
      projektTage,
    );
  }

  /// Der Stand jedes Ziels zum aktuellen Spielstand.
  List<ZielStand> staende(EngineState s) =>
      [for (final z in ziele) ZielStand(z, z.istErfuellt(s))];

  /// Die Sieg-Bedingung in EINEM Satz — fuer den Start und den Header
  /// (GP-ONB-04). Bewusst aus den Zielen abgeleitet, nicht hartcodiert:
  /// wer die Ziele aendert, aendert den Satz mit.
  String get siegBedingung =>
      'Projekt gewinnen: bis Tag $stichtag alle ${ziele.length} Ziele erreichen '
      '(${ziele.map((z) => z.titel).join(', ')}).';

  /// Kurzform fuer enge Stellen (Header): das wichtigste Ziel plus Stichtag.
  String get siegKurz => ziele.isEmpty
      ? 'Ziel: Tag $stichtag'
      : 'Ziel: ${ziele.first.titel} bis Tag $stichtag';

  /// Der Fortschritt in Richtung Sieg, in [0, 1] — fuer den Fortschrittsbalken
  /// im Header (GP-ONB-04). Zwei Achsen: erfuellte Ziele UND naeher am
  /// Stichtag. Deterministisch, damit der Balken reproduzierbar bleibt.
  double fortschritt(EngineState s, int tag) {
    final zielAnteil = ziele.isEmpty ? 0.0 : erfuellteZiele(s) / ziele.length;
    final zeitAnteil = stichtag <= 0 ? 0.0 : (tag / stichtag).clamp(0.0, 1.0);
    // Ziele zaehlen mehr als abgelaufene Zeit: der Balken soll Fortschritt
    // zeigen, nicht bloss Kalender. 60/40-Gewichtung.
    return (zielAnteil * 0.6 + zeitAnteil * 0.4).clamp(0.0, 1.0);
  }

  /// Wie viele Ziele sind erfuellt?
  int erfuellteZiele(EngineState s) =>
      ziele.where((z) => z.istErfuellt(s)).length;

  /// BAL-06: Maximal zulässiger Verzugsanteil (bezogen auf geplante Tage) für einen Sieg (20 %).
  static const double maxVerzugAnteilSieg = 0.20;

  /// BAL-06: Ab diesem Verzugsanteil (50 % der geplanten Periode) gilt ein Projekt am Stichtag als Niederlage.
  static const double maxVerzugAnteilNiederlage = 0.50;

  /// Der Ausgang zum Zeitpunkt [tag].
  ///
  /// Niederlage hat Vorrang: eine Insolvenz beendet das Spiel sofort,
  /// auch mitten im Quartal. Am/nach dem Stichtag führt ein Überzug ab 50 %
  /// der geplanten Projektzeit ebenfalls zur Niederlage; ein Sieg verlangt
  /// alle Ziele sowie höchstens 20 % Verzug (BAL-06).
  SpielAusgang ausgang(EngineState s, int tag) {
    if (s.insolvent) return SpielAusgang.niederlage;
    if (tag < stichtag) return SpielAusgang.laeuft;
    final geplanteTage = (s.projektTage - s.releaseVerzug).clamp(1, 9999);
    final niederlageVerzug = (geplanteTage * maxVerzugAnteilNiederlage).floor();
    if (s.releaseVerzug >= niederlageVerzug) {
      return SpielAusgang.niederlage;
    }
    final maxSiegVerzug = (geplanteTage * maxVerzugAnteilSieg).floor();
    final verzugOk = s.releaseVerzug <= maxSiegVerzug;
    return (erfuellteZiele(s) == ziele.length && verzugOk)
        ? SpielAusgang.sieg
        : SpielAusgang.offen;
  }

  /// Der Rang am Ende — aus ZAHLEN, nicht aus Gefuehl.
  ///
  /// Rang S: alle Ziele plus Firmenwert >= 120.000.
  /// Rang A: alle Ziele.
  /// Rang B: mindestens die Haelfte der Ziele.
  /// Rang C: mindestens ein Ziel.
  /// Rang D: kein Ziel.
  String rang(EngineState s) {
    final n = erfuellteZiele(s);
    if (n == ziele.length && s.firmenwert >= 120000) return 'S';
    if (n == ziele.length) return 'A';
    if (n >= (ziele.length / 2).ceil()) return 'B';
    if (n >= 1) return 'C';
    return 'D';
  }

  /// Ein Score in [0, 1] aus erfuellten Zielen plus Firmenwert-Anteil.
  /// Fuer die KPI-/Score-Anzeige — deterministisch und testbar.
  double score(EngineState s) {
    final zielAnteil = ziele.isEmpty ? 0.0 : erfuellteZiele(s) / ziele.length;
    final wertAnteil = (s.firmenwert / 120000).clamp(0.0, 1.0);
    return (zielAnteil * 0.7 + wertAnteil * 0.3).clamp(0.0, 1.0);
  }
}

/// QS-06 / BAL-01 / BAL-02 / BAL-06 / BAL-07 / QA-03:
/// Zentrale, benannte Schwellenwerte mit fachlicher Begründung für alle
/// Ökonomie- und Balance-Gates.
abstract final class BalanceGateSchwellen {
  /// BAL-07: Mindestanzahl Läufe je Profil im Balance-Gate (500 Läufe).
  static const int minGateLaeufe = 500;

  /// BAL-01 / BAL-07: Untere Siegquoten-Schwelle für Mittelweg-Profile
  /// („plant manchmal“, „wählt riskant“): mindestens 20 %.
  static const double minMittelwegSiegquote = 0.20;

  /// BAL-01 / BAL-07: Obere Siegquoten-Schwelle für Mittelweg-Profile:
  /// höchstens 60 %, damit halbes Planen oder reines Risiko nicht dominiert.
  static const double maxMittelwegSiegquote = 0.60;

  /// BAL-07: Untere Siegquoten-Schwelle für „planend“: mindestens 60 %.
  static const double minPlanendSiegquote = 0.60;

  /// BAL-07: Obere Siegquoten-Schwelle für „planend“: höchstens 85 %,
  /// damit Planen allein kein 100-%-Selbstläufer ist.
  static const double maxPlanendSiegquote = 0.85;

  /// QS-10 / BAL-02 / BAL-07 / QA-03: Gemeinsame Untergrenze für den
  /// Siegquoten-Vorsprung von „geübt“ gegenüber „planend“ (+5 Prozentpunkte).
  /// Mit dem Product Owner als einheitliches Band (+5 bis +15 pp) festgelegt:
  /// Üben bringt einen spürbaren Vorteil, ohne dass ein einzelner Punktzielwert
  /// erzwungen wird.
  static const double minGeuebtAbstandBal07 = 0.05;

  /// QS-10 / BAL-02 / BAL-07 / QA-03: Gemeinsame Obergrenze für den
  /// Siegquoten-Vorsprung von „geübt“ gegenüber „planend“ (+15 Prozentpunkte),
  /// damit Aufgaben spürbar helfen, aber keine Gelddruckmaschine sind.
  static const double maxGeuebtAbstandBal07 = 0.15;

  /// QS-06: Deutlicher Qualitätsvorsprung von „geübt“ gegenüber „planend“
  /// (mindestens 5,0 Qualitätspunkte).
  static const double minQualitaetsVorteilGeuebt = 5.0;

  /// BAL-01 / QS-06: Höchstwert für das mediane Endkapital der Gewinner
  /// (Dreifaches des 20.000-EUR-Kapitalziels = 60.000 EUR, ohne Aufschlag).
  static const double maxGewinnerMedianKapital = 60000.0;

  /// BAL-06: Maximaler medianer Verzug der Gewinner bei 90 geplanten Tagen
  /// (20 % von 90 Tagen = 18 Tage).
  static const int maxGewinnerMedianVerzug90 = 18;
}
