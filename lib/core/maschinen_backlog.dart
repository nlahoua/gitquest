// Backlog fuer den Maschinenbau — die zweite Projektart.
//
// Wo reine Software EIN Fundament hat (Architektur), hat eine Maschine
// DREI, die NEBENEINANDER stehen: Chassis, Elektronik, Aktorik/Sensorik.
// Erst zusammen ergeben sie ein Geraet. Das ist der ganze Unterschied,
// und er ist strukturell — nicht eine Zahl auf einem Preis.
//
// Die Software-Schicht sitzt OBEN auf: sie steuert das Geraet, das ohne
// Mechanik und Elektronik nicht existiert. Deshalb braucht sie ALLE drei
// Fundamente als Voraussetzung — der strengste Fall im ganzen Spiel.
//
// Gleiche Regeln wie beim Software-Backlog (backlog.dart):
//   * Punkte aus der echten Diff-Skala (3/5/8 fuer S/M/L).
//   * Rangstufen Muss/Soll/Kann/Spaeter.
//   * Ballast, der wertlos ist.
//   * Determinismus (SIM-01) — kein Zufall.

import 'anlagen_backlog.dart';
import 'backlog.dart';
import 'medizin_backlog.dart';
import 'projektart.dart';

/// Der Backlog fuer ein Maschinenbau-Projekt.
///
/// ABSICHTLICH groesser als ein Sprint und schwerer als Software: die
/// drei Domaenen konkurrieren um dieselbe Kapazitaet, und keine darf
/// zu kurz kommen. Wer nur Software baut, hat am Ende ein Programm ohne
/// Geraet — das Urteil kennt diesen Fall.
class MaschinenBacklog {
  /// Die Fundamente: drei Domaenen, die nebeneinander stehen.
  static const List<Anforderung> fundamente = [
    Anforderung(
      id: 'chassis',
      titel: 'Chassis entworfen',
      churn: 700, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Das Gehäuse trägt alles. Ohne Chassis gibt es '
          'keinen Ort für Elektronik und Antrieb.',
    ),
    Anforderung(
      id: 'elektronik',
      titel: 'Elektronik entworfen',
      churn: 660, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Stromlaufplan, Platinen, Versorgung. Ohne sie bewegt '
          'sich nichts — auch mit fertigem Chassis.',
    ),
    Anforderung(
      id: 'aktorik',
      titel: 'Aktorik & Sensorik',
      churn: 640, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      begruendung: 'Motoren, Getriebe, Sensoren. Das Gerät muss die '
          'Umgebung wahrnehmen und darauf wirken können.',
    ),
    Anforderung(
      id: 'steuerung',
      titel: 'Steuerungssoftware',
      churn: 520, // L -> 8 P
      rang: Rang.muss,
      istFundament: true,
      voraussetzungen: ['chassis', 'elektronik', 'aktorik'],
      begruendung: 'Die Software steuert ein Gerät, das es geben muss. '
          'Sie braucht ALLE drei Domänen — sonst steuert sie nichts.',
    ),
  ];

  /// Funktionen auf dem Geraet.
  static const List<Anforderung> funktionen = [
    Anforderung(
      id: 'navigation',
      titel: 'Navigation',
      churn: 480, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['aktorik', 'steuerung'],
      begruendung: 'Braucht Sensorik (wo bin ich?) und Steuerung '
          '(wohin fahre ich?).',
    ),
    Anforderung(
      id: 'notaus',
      titel: 'Not-Aus',
      churn: 210, // M -> 5 P
      rang: Rang.muss,
      istBug: true,
      voraussetzungen: ['elektronik', 'steuerung'],
      begruendung: 'Sicherheitsfunktion: sie muss den Stromkreis '
          'unterbrechen können und von der Software ausgelöst werden.',
    ),
    Anforderung(
      id: 'wartung',
      titel: 'Wartungsmodus',
      churn: 180, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['steuerung'],
      begruendung: 'Setzt auf der Steuerung auf.',
    ),
    Anforderung(
      id: 'fernsteuerung',
      titel: 'Fernsteuerung',
      churn: 300, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['elektronik', 'steuerung'],
      begruendung: 'Braucht die Funkstrecke aus der Elektronik.',
    ),
    Anforderung(
      id: 'kalibrierung',
      titel: 'Kalibrierung',
      churn: 140, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['aktorik'],
      begruendung: 'Ohne Sensorik gibt es nichts zu kalibrieren.',
    ),
    Anforderung(
      id: 'energie',
      titel: 'Energiemanagement',
      churn: 340, // M -> 5 P
      rang: Rang.soll,
      voraussetzungen: ['elektronik'],
      begruendung: 'Laufzeit und Versorgung — ohne Elektronik nicht '
          'zu planen. Physisch: Akku, Ladung, Verbrauch.',
    ),
    Anforderung(
      id: 'mechanik-toleranz',
      titel: 'Toleranzanalyse',
      churn: 460, // L -> 8 P
      rang: Rang.muss,
      voraussetzungen: ['chassis'],
      begruendung: 'Passungen und Toleranzen entscheiden, ob die Teile '
          'zusammenpassen. Reine Maschinenbau-Arbeit ohne Code-Entsprechung.',
    ),
  ];

  /// Nachrangiges — bleibt in der Realitaet regelmaessig liegen.
  static const List<Anforderung> nachrangig = [
    Anforderung(
      id: 'app-anbindung',
      titel: 'App-Anbindung',
      churn: 380, // M -> 5 P
      rang: Rang.spaeter,
      voraussetzungen: ['steuerung'],
      begruendung: 'Ein zweiter Client — nach dem Geraet.',
    ),
    Anforderung(
      id: 'protokollierung',
      titel: 'Fehlerprotokollierung',
      churn: 190, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['steuerung'],
    ),
    Anforderung(
      id: 'ersatzteile',
      titel: 'Ersatzteilliste',
      churn: 200, // M -> 5 P
      rang: Rang.kann,
      voraussetzungen: ['chassis'],
    ),
    Anforderung(
      id: 'gehaeuse-farbe',
      titel: 'Gehäusefarbe',
      churn: 30, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
    Anforderung(
      id: 'aufkleber',
      titel: 'Aufkleber entworfen',
      churn: 20, // S -> 3 P
      rang: Rang.spaeter,
      istBallast: true,
    ),
    Anforderung(
      id: 'handbuch',
      titel: 'Handbuch geschrieben',
      churn: 160, // M -> 5 P
      rang: Rang.spaeter,
      voraussetzungen: ['chassis'],
    ),
  ];

  /// Alle Positionen in der Reihenfolge Fundament -> Funktion -> Rest.
  static const List<Anforderung> alle = [
    ...fundamente,
    ...funktionen,
    ...nachrangig,
  ];

  /// Gesamtumfang in Story Points.
  static int get gesamtPunkte => alle.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte der Fundamente — der Aufwand, der eine Maschine ausmacht.
  static int get fundamentPunkte =>
      fundamente.fold(0, (summe, a) => summe + a.punkte);

  /// Punkte des Ballasts (Wert = 0).
  static int get ballastPunkte =>
      alle.where((a) => a.istBallast).fold(0, (summe, a) => summe + a.punkte);

  /// Punkte je Rangstufe.
  static int punkteVonRang(Rang rang) =>
      alle.where((a) => a.rang == rang).fold(0, (s, a) => s + a.punkte);

  /// Findet eine Position — ueber den gemeinsamen Namensraum beider
  /// Backlogs hinweg, damit der SprintPlan mit einer Liste arbeitet.
  static Anforderung? finde(String id) {
    for (final a in alle) {
      if (a.id == id) return a;
    }
    return null;
  }
}

/// Der Zugriff auf den Backlog je Projektart.
///
/// Der SprintPlan arbeitet mit EINER Liste — hier wird entschieden,
/// welche das ist. So bleibt die Planungslogik (Kapazitaet, Abhaengigkeit,
/// Urteil) fuer jede Projektart dieselbe: nur der Inhalt aendert sich.
class BacklogQuelle {
  static List<Anforderung> fuer(Projektart art) => switch (art) {
        Projektart.software => Backlog.sprint1,
        Projektart.maschine => MaschinenBacklog.alle,
        Projektart.anlage => AnlagenBacklog.alle,
        Projektart.medizinprodukt => MedizinBacklog.alle,
      };

  static List<Anforderung> alle(Projektart art) => switch (art) {
        Projektart.software => Backlog.alle,
        Projektart.maschine => MaschinenBacklog.alle,
        Projektart.anlage => AnlagenBacklog.alle,
        Projektart.medizinprodukt => MedizinBacklog.alle,
      };

  static List<Anforderung> wartungsStories(Projektart art, int sprintNummer) =>
      switch (art) {
        Projektart.software => Backlog.wartungsStories(sprintNummer),
        Projektart.maschine => [
            Anforderung(
              id: 'maschine-pruefstand-$sprintNummer',
              titel: 'Dauerlauf & Prüfstand $sprintNummer',
              churn: 450,
              rang: Rang.muss,
              begruendung: 'Laufender Dauertest von Mechanik und Antrieb.',
            ),
            Anforderung(
              id: 'maschine-toleranz-$sprintNummer',
              titel: 'Serientoleranzen & Fertigung $sprintNummer',
              churn: 130,
              rang: Rang.muss,
              begruendung:
                  'Sicherung von Passungen und Maßhaltigkeit in Serie.',
            ),
            Anforderung(
              id: 'maschine-emv-$sprintNummer',
              titel: 'EMV- & Sicherheitsprüfung $sprintNummer',
              churn: 120,
              rang: Rang.soll,
              begruendung: 'Prüfnachweise für elektrische Sicherheit und EMV.',
            ),
            Anforderung(
              id: 'maschine-firmware-$sprintNummer',
              titel: 'Regelungs-Feinabstimmung $sprintNummer',
              churn: 480,
              rang: Rang.soll,
              begruendung: 'Optimierung von Regelkreisen und Taktzeiten.',
            ),
          ],
        Projektart.anlage => [
            Anforderung(
              id: 'anlage-wartung-$sprintNummer',
              titel: 'Wartungszyklus & Verschleiß $sprintNummer',
              churn: 130,
              rang: Rang.muss,
              begruendung: 'Planbare Instandhaltung und Verschleißteilstausch.',
            ),
            Anforderung(
              id: 'anlage-logistik-$sprintNummer',
              titel: 'Verbrauchsmaterial-Logistik $sprintNummer',
              churn: 450,
              rang: Rang.muss,
              begruendung:
                  'Zuverlässige Nachschubkette für den laufenden Betrieb.',
            ),
            Anforderung(
              id: 'anlage-takt-$sprintNummer',
              titel: 'SPS-Taktzeitoptimierung $sprintNummer',
              churn: 480,
              rang: Rang.soll,
              begruendung: 'Durchsatzsteigerung und stabiler Anlagenbetrieb.',
            ),
            Anforderung(
              id: 'anlage-audit-$sprintNummer',
              titel: 'Verfügbarkeits-Audit $sprintNummer',
              churn: 120,
              rang: Rang.soll,
              begruendung: 'Prüfung der SLA-Ziele und Störfallprotokolle.',
            ),
          ],
        Projektart.medizinprodukt => [
            Anforderung(
              id: 'med-capa-$sprintNummer',
              titel: 'CAPA- & Vigilanz-Prüfung $sprintNummer',
              churn: 130,
              rang: Rang.muss,
              begruendung: 'Bearbeitung von Korrektur- und Vorbeugemaßnahmen.',
            ),
            Anforderung(
              id: 'med-charge-$sprintNummer',
              titel: 'Chargen- & Sterilfreigabe $sprintNummer',
              churn: 450,
              rang: Rang.muss,
              begruendung: 'Freigabeprüfung steriler Verbrauchschargen.',
            ),
            Anforderung(
              id: 'med-pms-$sprintNummer',
              titel: 'PMS-Felddatenbericht $sprintNummer',
              churn: 120,
              rang: Rang.soll,
              begruendung: 'Auswertung der Post-Market-Surveillance-Daten.',
            ),
            Anforderung(
              id: 'med-revalidierung-$sprintNummer',
              titel: 'Re-Validierung & Audit-Akte $sprintNummer',
              churn: 480,
              rang: Rang.soll,
              begruendung:
                  'Aktualisierung der technischen Dokumentation für Audits.',
            ),
          ],
      };

  static Anforderung? finde(Projektart art, String id) {
    final direkt = switch (art) {
      Projektart.software => Backlog.finde(id),
      Projektart.maschine => MaschinenBacklog.finde(id),
      Projektart.anlage => AnlagenBacklog.finde(id),
      Projektart.medizinprodukt => MedizinBacklog.finde(id),
    };
    if (direkt != null) return direkt;
    final teile = id.split('-');
    if (teile.length >= 2) {
      final nr = int.tryParse(teile.last);
      if (nr != null) {
        for (final a in wartungsStories(art, nr)) {
          if (a.id == id) return a;
        }
      }
    }
    return null;
  }

  static int gesamtPunkte(Projektart art) => switch (art) {
        Projektart.software => Backlog.gesamtPunkte,
        Projektart.maschine => MaschinenBacklog.gesamtPunkte,
        Projektart.anlage => AnlagenBacklog.gesamtPunkte,
        Projektart.medizinprodukt => MedizinBacklog.gesamtPunkte,
      };

  static int ballastPunkte(Projektart art) => switch (art) {
        Projektart.software => Backlog.ballastPunkte,
        Projektart.maschine => MaschinenBacklog.ballastPunkte,
        Projektart.anlage => AnlagenBacklog.ballastPunkte,
        Projektart.medizinprodukt => MedizinBacklog.ballastPunkte,
      };
}
