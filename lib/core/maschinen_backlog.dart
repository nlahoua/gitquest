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

  static const List<Anforderung> _maschineFolge = [
    Anforderung(
      id: 'masch-folge-lastwechsel',
      titel: 'Lastwechsel-Prüfzyklus',
      churn: 460,
      rang: Rang.muss,
      voraussetzungen: ['chassis'],
      begruendung: 'Nachweis der Dauerfestigkeit unter Nennlast.',
    ),
    Anforderung(
      id: 'masch-folge-schutzhaube',
      titel: 'Schutzeinhausung & Verriegelung',
      churn: 140,
      rang: Rang.muss,
      voraussetzungen: ['chassis'],
      begruendung: 'Maschinensicherheit nach Richtlinie.',
    ),
    Anforderung(
      id: 'masch-folge-kabelbaum',
      titel: 'Serien-Kabelbaum',
      churn: 130,
      rang: Rang.muss,
      voraussetzungen: ['elektronik'],
      begruendung: 'Fertigungsgerechte Leitungsführung.',
    ),
    Anforderung(
      id: 'masch-folge-emv-test',
      titel: 'EMV-Labormessung',
      churn: 160,
      rang: Rang.soll,
      voraussetzungen: ['elektronik'],
      begruendung: 'Prüfnachweis gegen Störaussendung.',
    ),
    Anforderung(
      id: 'masch-folge-kalibrierung',
      titel: 'Sensor-Werkskalibrierung',
      churn: 120,
      rang: Rang.muss,
      voraussetzungen: ['aktorik'],
      begruendung: 'Reproduzierbare Messgenauigkeit ab Werk.',
    ),
    Anforderung(
      id: 'masch-folge-diagnose',
      titel: 'Fehlerdiagnose-Schnittstelle',
      churn: 150,
      rang: Rang.soll,
      voraussetzungen: ['elektronik'],
      begruendung: 'Schnelle Ursachenanalyse im Servicefall.',
    ),
    Anforderung(
      id: 'masch-folge-ersatzteile',
      titel: 'Ersatzteil-Stückliste',
      churn: 110,
      rang: Rang.soll,
      voraussetzungen: ['chassis'],
      begruendung: 'Verfügbarkeit von Verschleißteilen in Serie.',
    ),
    Anforderung(
      id: 'masch-folge-verpackung',
      titel: 'Transportsicherung & Gestell',
      churn: 90,
      rang: Rang.kann,
      voraussetzungen: ['chassis'],
      begruendung: 'Schadenfreier Versand beim Kunden.',
    ),
    Anforderung(
      id: 'masch-folge-montage',
      titel: 'Montage-Arbeitsanweisung',
      churn: 140,
      rang: Rang.soll,
      voraussetzungen: ['chassis'],
      begruendung: 'Kurze Durchlaufzeit in der Endmontage.',
    ),
    Anforderung(
      id: 'masch-folge-abnahme',
      titel: 'Werksabnahmeprotokoll (FAT)',
      churn: 450,
      rang: Rang.muss,
      voraussetzungen: ['chassis'],
      begruendung: 'Dokumentierte Übergabe an den Kunden.',
    ),
  ];

  static const List<Anforderung> _anlageFolge = [
    Anforderung(
      id: 'anl-folge-fundament',
      titel: 'Bodenanker & Aufstellplan',
      churn: 450,
      rang: Rang.muss,
      voraussetzungen: ['chassis-anlage'],
      begruendung: 'Sichere Verankerung in der Kundenhalle.',
    ),
    Anforderung(
      id: 'anl-folge-schaltschrank',
      titel: 'Schaltschrank-CE-Prüfung',
      churn: 150,
      rang: Rang.muss,
      voraussetzungen: ['elektronik-anlage'],
      begruendung: 'Abnahme der elektrischen Schutzorgane.',
    ),
    Anforderung(
      id: 'anl-folge-notaus',
      titel: 'Not-Aus-Sicherheitskreis',
      churn: 140,
      rang: Rang.muss,
      voraussetzungen: ['elektronik-anlage'],
      begruendung: 'Zweikanalige Abschaltung bei Störung.',
    ),
    Anforderung(
      id: 'anl-folge-pneumatik',
      titel: 'Pneumatik & Medienanschluss',
      churn: 130,
      rang: Rang.muss,
      voraussetzungen: ['aktorik-anlage'],
      begruendung: 'Stabile Versorgung aller Aktoren.',
    ),
    Anforderung(
      id: 'anl-folge-taktlauf',
      titel: '72h-Dauerlauftest',
      churn: 480,
      rang: Rang.muss,
      voraussetzungen: ['chassis-anlage'],
      begruendung: 'Nachweis der Anlagenverfügbarkeit.',
    ),
    Anforderung(
      id: 'anl-folge-enersatz',
      titel: 'Erstausstattung Verschleißteile',
      churn: 120,
      rang: Rang.soll,
      voraussetzungen: ['chassis-anlage'],
      begruendung: 'Verhindert Stillstand nach Hochlauf.',
    ),
    Anforderung(
      id: 'anl-folge-wartungsplan',
      titel: 'Präventiver Wartungsplan',
      churn: 110,
      rang: Rang.soll,
      voraussetzungen: ['aktorik-anlage'],
      begruendung: 'Grundlage für planbaren Service-Umsatz.',
    ),
    Anforderung(
      id: 'anl-folge-schnittstelle',
      titel: 'MES-/ERP-Anbindung',
      churn: 160,
      rang: Rang.soll,
      voraussetzungen: ['elektronik-anlage'],
      begruendung: 'Automatische Produktions- und Zählerdaten.',
    ),
    Anforderung(
      id: 'anl-folge-abluft',
      titel: 'Energie- & Medienmonitoring',
      churn: 100,
      rang: Rang.kann,
      voraussetzungen: ['elektronik-anlage'],
      begruendung: 'Senkt laufende Betriebskosten beim Kunden.',
    ),
    Anforderung(
      id: 'anl-folge-sat',
      titel: 'Standort-Abnahme (SAT)',
      churn: 460,
      rang: Rang.muss,
      voraussetzungen: ['chassis-anlage'],
      begruendung: 'Formale Freigabe für den Produktivbetrieb.',
    ),
  ];

  static const List<Anforderung> _medizinFolge = [
    Anforderung(
      id: 'med-folge-biokomp',
      titel: 'Biokompatibilitäts-Nachweis',
      churn: 470,
      rang: Rang.muss,
      voraussetzungen: ['chassis-medizin'],
      begruendung: 'Prüfung patientenberührender Materialien (ISO 10993).',
    ),
    Anforderung(
      id: 'med-folge-hygiene',
      titel: 'Reinigungs- & Sterilvalidierung',
      churn: 450,
      rang: Rang.muss,
      voraussetzungen: ['chassis-medizin'],
      begruendung: 'Nachweis sicherer Aufbereitung im Klinikalltag.',
    ),
    Anforderung(
      id: 'med-folge-iec60601',
      titel: 'Elektrische Sicherheit (IEC 60601)',
      churn: 160,
      rang: Rang.muss,
      voraussetzungen: ['elektronik-medizin'],
      begruendung: 'Ableitstrom- und Isolationsprüfungen.',
    ),
    Anforderung(
      id: 'med-folge-risikoakte',
      titel: 'Risikomanagementakte (ISO 14971)',
      churn: 480,
      rang: Rang.muss,
      voraussetzungen: ['chassis-medizin'],
      begruendung: 'Lückenlose Bewertung aller Restrisiken.',
    ),
    Anforderung(
      id: 'med-folge-redundanz',
      titel: 'Sensor-Redundanzkonzept',
      churn: 150,
      rang: Rang.muss,
      voraussetzungen: ['aktorik-medizin'],
      begruendung: 'Sicherer Zustand bei Einzelfehler.',
    ),
    Anforderung(
      id: 'med-folge-cyber',
      titel: 'Medizin-Cybersecurity-Akte',
      churn: 140,
      rang: Rang.soll,
      voraussetzungen: ['elektronik-medizin'],
      begruendung: 'Schutz vor Manipulation und Datenabfluss.',
    ),
    Anforderung(
      id: 'med-folge-lieferant',
      titel: 'Lieferanten-Qualifizierung',
      churn: 120,
      rang: Rang.soll,
      voraussetzungen: ['chassis-medizin'],
      begruendung: 'Freigegebene Fertigungspartner nach ISO 13485.',
    ),
    Anforderung(
      id: 'med-folge-ifu',
      titel: 'Gebrauchsanweisung (IFU)',
      churn: 130,
      rang: Rang.soll,
      voraussetzungen: ['chassis-medizin'],
      begruendung: 'Prüffähige Anwenderhinweise und Warnlabel.',
    ),
    Anforderung(
      id: 'med-folge-audit',
      titel: 'Internes QMS-Audit',
      churn: 140,
      rang: Rang.soll,
      voraussetzungen: ['chassis-medizin'],
      begruendung: 'Vorbereitung auf das Audit der Benannten Stelle.',
    ),
    Anforderung(
      id: 'med-folge-udi',
      titel: 'UDI-Kennzeichnung & EUDAMED',
      churn: 110,
      rang: Rang.kann,
      voraussetzungen: ['chassis-medizin'],
      begruendung: 'Eindeutige Geräteidentifikation für den Markt.',
    ),
  ];

  static List<Anforderung> alle(Projektart art) => switch (art) {
        Projektart.software => Backlog.alle,
        Projektart.maschine => [...MaschinenBacklog.alle, ..._maschineFolge],
        Projektart.anlage => [...AnlagenBacklog.alle, ..._anlageFolge],
        Projektart.medizinprodukt => [...MedizinBacklog.alle, ..._medizinFolge],
      };

  static List<Anforderung> wartungsStories(
    Projektart art,
    int sprintNummer, {
    int welle = 1,
  }) {
    final idSuffix = welle > 1 ? '-w$welle' : '';
    final titelSuffix = welle > 1 ? ' ($welle)' : '';
    return switch (art) {
      Projektart.software => welle == 1
          ? Backlog.wartungsStories(sprintNummer)
          : [
              for (final a in Backlog.wartungsStories(sprintNummer))
                Anforderung(
                  id: '${a.id}$idSuffix',
                  titel: '${a.titel}$titelSuffix',
                  churn: a.churn,
                  rang: a.rang,
                  begruendung: a.begruendung,
                ),
            ],
      Projektart.maschine => [
          Anforderung(
            id: 'maschine-pruefstand-$sprintNummer$idSuffix',
            titel: 'Dauerlauf & Prüfstand $sprintNummer$titelSuffix',
            churn: 450,
            rang: Rang.muss,
            begruendung: 'Laufender Dauertest von Mechanik und Antrieb.',
          ),
          Anforderung(
            id: 'maschine-toleranz-$sprintNummer$idSuffix',
            titel: 'Serientoleranzen & Fertigung $sprintNummer$titelSuffix',
            churn: 130,
            rang: Rang.muss,
            begruendung: 'Sicherung von Passungen und Maßhaltigkeit in Serie.',
          ),
          Anforderung(
            id: 'maschine-emv-$sprintNummer$idSuffix',
            titel: 'EMV- & Sicherheitsprüfung $sprintNummer$titelSuffix',
            churn: 120,
            rang: Rang.soll,
            begruendung: 'Prüfnachweise für elektrische Sicherheit und EMV.',
          ),
          Anforderung(
            id: 'maschine-firmware-$sprintNummer$idSuffix',
            titel: 'Regelungs-Feinabstimmung $sprintNummer$titelSuffix',
            churn: 480,
            rang: Rang.soll,
            begruendung: 'Optimierung von Regelkreisen und Taktzeiten.',
          ),
        ],
      Projektart.anlage => [
          Anforderung(
            id: 'anlage-wartung-$sprintNummer$idSuffix',
            titel: 'Wartungszyklus & Verschleiß $sprintNummer$titelSuffix',
            churn: 130,
            rang: Rang.muss,
            begruendung: 'Planbare Instandhaltung und Verschleißteilstausch.',
          ),
          Anforderung(
            id: 'anlage-logistik-$sprintNummer$idSuffix',
            titel: 'Verbrauchsmaterial-Logistik $sprintNummer$titelSuffix',
            churn: 450,
            rang: Rang.muss,
            begruendung:
                'Zuverlässige Nachschubkette für den laufenden Betrieb.',
          ),
          Anforderung(
            id: 'anlage-takt-$sprintNummer$idSuffix',
            titel: 'SPS-Taktzeitoptimierung $sprintNummer$titelSuffix',
            churn: 480,
            rang: Rang.soll,
            begruendung: 'Durchsatzsteigerung und stabiler Anlagenbetrieb.',
          ),
          Anforderung(
            id: 'anlage-audit-$sprintNummer$idSuffix',
            titel: 'Verfügbarkeits-Audit $sprintNummer$titelSuffix',
            churn: 120,
            rang: Rang.soll,
            begruendung: 'Prüfung der SLA-Ziele und Störfallprotokolle.',
          ),
        ],
      Projektart.medizinprodukt => [
          Anforderung(
            id: 'med-capa-$sprintNummer$idSuffix',
            titel: 'CAPA- & Vigilanz-Prüfung $sprintNummer$titelSuffix',
            churn: 130,
            rang: Rang.muss,
            begruendung: 'Bearbeitung von Korrektur- und Vorbeugemaßnahmen.',
          ),
          Anforderung(
            id: 'med-charge-$sprintNummer$idSuffix',
            titel: 'Chargen- & Sterilfreigabe $sprintNummer$titelSuffix',
            churn: 450,
            rang: Rang.muss,
            begruendung: 'Freigabeprüfung steriler Verbrauchschargen.',
          ),
          Anforderung(
            id: 'med-pms-$sprintNummer$idSuffix',
            titel: 'PMS-Felddatenbericht $sprintNummer$titelSuffix',
            churn: 120,
            rang: Rang.soll,
            begruendung: 'Auswertung der Post-Market-Surveillance-Daten.',
          ),
          Anforderung(
            id: 'med-revalidierung-$sprintNummer$idSuffix',
            titel: 'Re-Validierung & Audit-Akte $sprintNummer$titelSuffix',
            churn: 480,
            rang: Rang.soll,
            begruendung:
                'Aktualisierung der technischen Dokumentation für Audits.',
          ),
        ],
    };
  }

  static Anforderung? finde(Projektart art, String id) {
    final direkt = switch (art) {
      Projektart.software => Backlog.finde(id),
      Projektart.maschine =>
        MaschinenBacklog.finde(id) ?? _findeIn(_maschineFolge, id),
      Projektart.anlage =>
        AnlagenBacklog.finde(id) ?? _findeIn(_anlageFolge, id),
      Projektart.medizinprodukt =>
        MedizinBacklog.finde(id) ?? _findeIn(_medizinFolge, id),
    };
    if (direkt != null) return direkt;
    final teile = id.split('-');
    if (teile.length >= 2) {
      var welle = 1;
      var nrIndex = teile.length - 1;
      if (teile.last.startsWith('w') && teile.length >= 3) {
        final w = int.tryParse(teile.last.substring(1));
        if (w != null && w >= 1) {
          welle = w;
          nrIndex = teile.length - 2;
        }
      }
      final nr = int.tryParse(teile[nrIndex]);
      if (nr != null) {
        for (final a in wartungsStories(art, nr, welle: welle)) {
          if (a.id == id) return a;
        }
      }
    }
    return null;
  }

  static Anforderung? _findeIn(List<Anforderung> liste, String id) {
    for (final a in liste) {
      if (a.id == id) return a;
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
