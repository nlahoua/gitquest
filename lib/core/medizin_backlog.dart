// Backlog fuer das Medizinprodukt — die vierte Projektart.
//
// Ein Medizinprodukt ist keine teurere Anlage. Die harte Grenze ist nicht
// "funktioniert es beim Kunden?", sondern "darf es überhaupt betrieben
// werden?". Deshalb endet das Fundament nicht bei der Inbetriebnahme:
// die Zulassung ist selbst ein Fundament und steht als Existenzbedingung
// vor jedem Betriebs-Euro.
//
// Die Produktlogik dahinter:
//   * Vier Domänen bauen das Gerät.
//   * Die Inbetriebnahme zeigt, dass Software und Anlage zusammen laufen.
//   * Die Zulassung entscheidet, ob der Betrieb erlaubt ist.
//   * Erst danach tragen Verbrauch, Wartung, Schulung und Vigilanz den
//     Folgeumsatz.
//
// SIM-01: feste Reihenfolge, feste Punkte, kein Zufall.

import 'backlog.dart';

/// Der Backlog fuer ein Medizinprodukt.
class MedizinBacklog {
  /// Die Fundamente: vier Domänen, Inbetriebnahme und zuletzt Zulassung.
  static const List<Anforderung> fundamente = [
    Anforderung(
      id: 'chassis-medizin',
      titel: 'Medizinisches Tragwerk',
      churn: 720, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Das Tragwerk trägt Patient, Sensorik und Schutzhüllen. '
          'Wenn hier etwas nachgibt, ist es kein Komfortfehler, sondern '
          'ein Sicherheitsrisiko.',
    ),
    Anforderung(
      id: 'elektronik-medizin',
      titel: 'Sichere Elektronik',
      churn: 680, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Medizinische Elektronik muss ausfallsicher und '
          'nachweisbar sein. Ein loser Strompfad ist hier ein '
          'Zulassungsproblem, nicht nur Nacharbeit.',
    ),
    Anforderung(
      id: 'aktorik-medizin',
      titel: 'Präzise Aktorik & Sensorik',
      churn: 660, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Die Anlage wirkt direkt auf Behandlung oder Diagnose. '
          'Präzision ist deshalb kein Extra, sondern die Grundlage der '
          'Risikoakte.',
    ),
    Anforderung(
      id: 'steuerung-medizin',
      titel: 'Validierbare Steuerung',
      churn: 540, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Die Software muss erklärbar und prüfbar steuern. '
          'Ohne nachvollziehbare Steuerung gibt es keine Freigabe.',
    ),
    Anforderung(
      id: 'inbetriebnahme-medizin',
      titel: 'Validierte Inbetriebnahme',
      churn: 520, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      voraussetzungen: [
        'chassis-medizin',
        'elektronik-medizin',
        'aktorik-medizin',
        'steuerung-medizin',
      ],
      begruendung: 'Die Zulassung prüft kein Wunschbild. Erst die '
          'Inbetriebnahme zeigt, dass die vier Domänen als medizinisches '
          'System zusammen funktionieren.',
    ),
    Anforderung(
      id: 'zulassung',
      titel: 'Zulassung erteilt',
      churn: 720, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      voraussetzungen: [
        'chassis-medizin',
        'elektronik-medizin',
        'aktorik-medizin',
        'steuerung-medizin',
        'inbetriebnahme-medizin',
      ],
      begruendung: 'Das ist die Existenzbedingung des Produkts. Der Kunde '
          'darf vorher nicht abnehmen; Betrieb ohne Zulassung ist verboten '
          'und erzeugt Stillstand statt Umsatz.',
    ),
  ];

  /// Die Betriebsstufe trägt Folgeumsatz, aber nur hinter der Zulassung.
  static const List<Anforderung> betrieb = [
    Anforderung(
      id: 'verbrauchsmaterial-medizin',
      titel: 'Steriles Verbrauchsmaterial',
      churn: 460, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['zulassung'],
      begruendung: 'Der laufende Umsatz entsteht erst, wenn zugelassenes '
          'Material an einem zugelassenen System verwendet werden darf.',
    ),
    Anforderung(
      id: 'wartungsvertrag',
      titel: 'Validierter Wartungsvertrag',
      churn: 300, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['zulassung'],
      begruendung: 'Wartung ist Teil der regulatorischen Verantwortung. '
          'Sie hält das zugelassene System im zugelassenen Zustand.',
    ),
    Anforderung(
      id: 'schulung-anwender',
      titel: 'Anwenderschulung',
      churn: 200, // M -> 5 P
      rang: Rang.muss,
      voraussetzungen: ['zulassung'],
      begruendung: 'Ein zugelassenes Produkt kann durch falsche Anwendung '
          'unsicher werden. Schulung schützt Patient und Zulassung.',
    ),
    Anforderung(
      id: 'dokumentation-laufend',
      titel: 'Laufende technische Dokumentation',
      churn: 300, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['zulassung'],
      begruendung: 'Die Akte endet nicht mit der Freigabe. Änderungen, '
          'Service und Felddaten müssen die Zulassung weiter tragen.',
    ),
    Anforderung(
      id: 'rueckverfolgbarkeit',
      titel: 'Serialisierung & Chargen',
      churn: 200, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['zulassung'],
      begruendung: 'Bei einem Fehler muss klar sein, welches Gerät und '
          'welche Charge betroffen sind. Ohne Spur wird jeder Fehler zum '
          'Rückruf aller Einheiten.',
    ),
    Anforderung(
      id: 'meldepflicht',
      titel: 'Vigilanz & Meldepflicht',
      churn: 300, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['zulassung'],
      begruendung: 'Der Hersteller bleibt verantwortlich. Felddaten und '
          'Vorkommnisse müssen gemeldet werden, sonst kostet der Betrieb '
          'die Zulassung.',
    ),
  ];

  /// Nachrangiges — inklusive Ballast, der Kapazitaet frisst.
  static const List<Anforderung> nachrangig = [
    Anforderung(
      id: 'klinische-studie',
      titel: 'Klinischer Nachweis',
      churn: 720, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['inbetriebnahme-medizin'],
      begruendung: 'Der klinische Nachweis erklärt, warum die Zulassung '
          'teuer ist. Er ist wichtig, aber die härteste Hürde bleibt die '
          'formale Freigabe durch das Prüfverfahren.',
    ),
    Anforderung(
      id: 'gebrauchstauglichkeit',
      titel: 'Usability-Akte',
      churn: 300, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['steuerung-medizin'],
    ),
    Anforderung(
      id: 'post-market-plan',
      titel: 'Post-Market-Surveillance-Plan',
      churn: 200, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['zulassung'],
      begruendung: 'Nach der Freigabe beginnt die Beobachtung. Sie macht '
          'Probleme früh sichtbar, bevor sie den Bestand stilllegen.',
    ),
    Anforderung(
      id: 'messe-demo',
      titel: 'Messe-Demo-Modus',
      churn: 40, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
    Anforderung(
      id: 'gehaeuse-glanz',
      titel: 'Hochglanz-Gehäuse',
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

  /// Punkte der Fundamente — inklusive Zulassung.
  static int get fundamentPunkte =>
      fundamente.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte der Betriebsstufe hinter der Zulassung.
  static int get betriebsPunkte =>
      betrieb.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte des Ballasts (Wert = 0).
  static int get ballastPunkte =>
      alle.where((a) => a.istBallast).fold(0, (summe, a) => summe + a.punkte);

  /// Punkte je Rangstufe.
  static int punkteVonRang(Rang rang) =>
      alle.where((a) => a.rang == rang).fold(0, (s, a) => s + a.punkte);

  /// Findet eine Position im gemeinsamen Namensraum.
  static Anforderung? finde(String id) {
    for (final a in alle) {
      if (a.id == id) return a;
    }
    return null;
  }
}
