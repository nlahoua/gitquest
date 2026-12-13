// Backlog fuer den Anlagenbau — die dritte Projektart.
//
// Eine Anlage ist KEINE größere Maschine. Der Unterschied ist nicht die
// Menge, sondern WOHIN das Geld fliesst:
//
//   * Eine Maschine wird VERKAUFT. Mit dem Release ist das Geschäft
//     abgeschlossen — ein Gerät, ein Preis, fertig.
//
//   * Eine Anlage wird AUFGESTELLT und BETRIEBEN. Der Aufbau ist die
//     Eintrittskarte, verdient wird danach: Verbrauchsmaterial, Zubehör,
//     Wartung, je Nutzung. Wer nur bis zur Inbetriebnahme rechnet, sieht
//     die Hälfte des Geschäfts nicht.
//
// DESHALB hat der Backlog zwei Stufen, die es sonst nirgends gibt:
//
//   1. AUFBAU — was nötig ist, damit die Anlage läuft. Ohne sie kein
//      Betrieb und kein einziger Folge-Euro.
//   2. BETRIEB — was nötig ist, damit die Anlage WEITER Geld bringt.
//      Service, Verbrauchsmaterial, Ausbau. Das ist die Stufe, die den
//      Unterschied macht: sie kostet Aufwand, aber sie ist keine Ausgabe,
//      sie ist die Einnahmequelle.
//
// Die Versuchung, die das Spiel sichtbar macht: wer nach dem Aufbau
// aufhört, hat ein fertiges Produkt und einen toten Kunden. Wer beim
// Aufbau zu viel verbaut, hat keinen Aufwand mehr für den Betrieb.
//
// Gleiche Regeln wie bei den anderen Backlogs:
//   * Punkte aus der echten Diff-Skala (3/5/8 fuer S/M/L).
//   * Rangstufen Muss/Soll/Kann/Spaeter.
//   * Ballast, der wertlos ist.
//   * Determinismus (SIM-01) — kein Zufall.

import 'backlog.dart';

/// Der Backlog fuer ein Anlagenbau-Projekt.
class AnlagenBacklog {
  /// Die Fundamente: drei Domänen plus die Inbetriebnahme.
  ///
  /// Die Inbetriebnahme ist hier ein FUNDAMENT und keine Zeremonie. Das
  /// ist die Aussage: eine Anlage, die nicht hochgefahren ist, existiert
  /// geschäftlich nicht. Sie ist der Moment, in dem aus Technik ein
  /// Bestand wird.
  static const List<Anforderung> fundamente = [
    Anforderung(
      id: 'chassis-anlage',
      titel: 'Tragwerk & Aufstellung',
      churn: 720, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Das Tragwerk trägt die Anlage und hält sie in der '
          'Position, in der sie arbeitet. Ohne Aufstellung kein Betrieb.',
    ),
    Anforderung(
      id: 'elektronik-anlage',
      titel: 'Elektrik & Versorgung',
      churn: 680, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Antriebe, Versorgung, Schaltschrank. Ohne Elektrik '
          'steht die Anlage still, auch wenn das Tragwerk fertig ist.',
    ),
    Anforderung(
      id: 'aktorik-anlage',
      titel: 'Antrieb & Sensorik',
      churn: 660, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Ohne Antrieb passiert nichts, ohne Sensorik merkt es '
          'niemand. Beides ist die Voraussetzung für jede Automatik.',
    ),
    Anforderung(
      id: 'steuerung-anlage',
      titel: 'Automatisierung & Steuerung',
      churn: 540, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      voraussetzungen: ['elektronik-anlage', 'aktorik-anlage'],
      begruendung: 'Die Automatik steuert ein Gerät, das es geben muss. '
          'Sie braucht Elektrik und Antrieb — sonst steuert sie nichts.',
    ),
    Anforderung(
      id: 'inbetriebnahme',
      titel: 'Inbetriebnahme & Schulung',
      churn: 520, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      voraussetzungen: [
        'chassis-anlage',
        'elektronik-anlage',
        'aktorik-anlage',
        'steuerung-anlage',
      ],
      begruendung: 'Erst die Inbetriebnahme macht aus Technik einen '
          'Bestand. Sie braucht ALLE vier Domänen — und sie ist die '
          'Eintrittskarte: ohne sie beginnt der Betrieb nicht.',
    ),
  ];

  /// Die BETRIEBS-Stufe — das, was den Folgeumsatz trägt.
  ///
  /// Sie ist der Kern der Anforderung aus dem Video: der Aufbau ist nicht
  /// das Geschäft, der Betrieb ist es. Jede Position hier kostet Aufwand
  /// und erhöht den Ertrag je Betriebsmonat.
  static const List<Anforderung> betrieb = [
    Anforderung(
      id: 'verbrauchsmaterial',
      titel: 'Verbrauchsmaterial',
      churn: 460, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['inbetriebnahme'],
      begruendung: 'Das Material, das im Betrieb verbraucht wird. Genau '
          'hier verdient die Anlage ihr Geld — und genau hier hängt der '
          'Kunde an dir, weil die Anlage ohne Nachschub nicht läuft.',
    ),
    Anforderung(
      id: 'wartungsvertrag',
      titel: 'Wartungsvertrag',
      churn: 300, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['inbetriebnahme'],
      begruendung: 'Der Kunde zahlt für Verfügbarkeit, nicht für das '
          'Gerät. Der Vertrag macht den Folgeumsatz planbar.',
    ),
    Anforderung(
      id: 'zubehoer',
      titel: 'Zubehör & Erweiterung',
      churn: 280, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['inbetriebnahme'],
      begruendung: 'Was der Kunde nachkauft, wenn die Anlage läuft. '
          'Jedes Zubehör erhöht den Bestandsertrag.',
    ),
    Anforderung(
      id: 'fernwartung',
      titel: 'Fernwartung eingerichtet',
      churn: 320, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['steuerung-anlage', 'inbetriebnahme'],
      begruendung: 'Ohne Fernwartung fährt bei jeder Störung jemand '
          'hin. Das frisst den Folgeumsatz, den die Anlage erzeugt.',
    ),
    Anforderung(
      id: 'ausbau-flaeche',
      titel: 'Ausbau auf zweite Linie',
      churn: 480, // L -> 8 P
      rang: Rang.kann,
      voraussetzungen: ['inbetriebnahme', 'verbrauchsmaterial'],
      begruendung: 'Der Bestand wächst nur, wenn die Anlage mehr kann. '
          'Ein zweiter Kunde ist ein zweiter Folgeumsatz.',
    ),
    Anforderung(
      id: 'schulung-personal',
      titel: 'Personalschulung',
      churn: 240, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['inbetriebnahme'],
      begruendung: 'Wer die Anlage nicht bedienen kann, nutzt sie zu '
          'wenig — und wer sie zu wenig nutzt, bestellt kein Verbrauchs-'
          'material.',
    ),
    Anforderung(
      id: 'zustandsmonitoring',
      titel: 'Zustandsmonitoring',
      churn: 340, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['fernwartung'],
      begruendung: 'Wenn die Anlage selbst meldet, wann Material alle '
          'ist, verbraucht sie mehr davon. Monitoring ist Vertrieb.',
    ),
  ];

  /// Nachrangiges — und Ballast.
  static const List<Anforderung> nachrangig = [
    Anforderung(
      id: 'ausbau-doku',
      titel: 'Ausbaudokumentation',
      churn: 160, // M -> 5 P
      rang: Rang.spaeter,
      voraussetzungen: ['inbetriebnahme'],
    ),
    Anforderung(
      id: 'leitstand',
      titel: 'Leitstand für mehrere Anlagen',
      churn: 380, // M -> 5 P
      rang: Rang.spaeter,
      voraussetzungen: ['ausbau-flaeche'],
      begruendung: 'Ein zweiter Leitstand erst, wenn es mehr als eine '
          'Anlage zu steuern gibt.',
    ),
    Anforderung(
      id: 'anlage-lackierung',
      titel: 'Anlage lackiert',
      churn: 30, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
    Anforderung(
      id: 'werbeschild',
      titel: 'Firmenschild am Werk',
      churn: 20, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
  ];

  /// Alle Positionen in der Reihenfolge Fundament -> Betrieb -> Rest.
  static const List<Anforderung> alle = [
    ...fundamente,
    ...betrieb,
    ...nachrangig,
  ];

  /// Gesamtumfang in Story Points.
  static int get gesamtPunkte => alle.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte der Fundamente — der Aufwand bis zum Betrieb.
  static int get fundamentPunkte =>
      fundamente.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte der BETRIEBS-Stufe. Das ist der Aufwand, der den Folgeumsatz
  /// trägt — und der Posten, den man am ehesten liegen lässt.
  static int get betriebsPunkte =>
      betrieb.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte des Ballasts (Wert = 0).
  static int get ballastPunkte =>
      alle.where((a) => a.istBallast).fold(0, (summe, a) => summe + a.punkte);

  /// Punkte je Rangstufe.
  static int punkteVonRang(Rang rang) =>
      alle.where((a) => a.rang == rang).fold(0, (s, a) => s + a.punkte);

  /// Findet eine Position — über den gemeinsamen Namensraum hinweg,
  /// damit der SprintPlan mit einer Liste arbeitet.
  static Anforderung? finde(String id) {
    for (final a in alle) {
      if (a.id == id) return a;
    }
    return null;
  }
}
