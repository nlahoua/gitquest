// Katalog der isometrischen 2.5D-Branchen-Campus-Welten (Stufe 1–3).
//
// Reines Dart ohne Flutter-Abhängigkeit (ARC-02).
// Definiert für jede [Projektart] die Gewerke, ihre normierten Anker auf dem
// 16:9-Alpha-WebP-Diorama, verknüpfte Fundament-Stories, Spezialisten-Rollen,
// Lieferpfade für die diegetische Animation sowie den Deep-Link ins bestehende
// Navigationssystem.

import 'projektart.dart';

/// Die drei Kategorien eines Campus-Gewerks.
enum GewerkKategorie {
  /// Wertschöpfungs-Kern (entspricht den technischen Fundamenten).
  kern('Wertschöpfung'),

  /// Unternehmens-Rückgrat (HR, Finanzen, Vertrieb, Logistik, Service).
  rueckgrat('Rückgrat'),

  /// Nachhaltigkeits- & Kreislauf-Gewerk (ESG-CapEx-Upgrade).
  nachhaltigkeit('ESG');

  final String bezeichnung;
  const GewerkKategorie(this.bezeichnung);
}

/// Der visuelle und logische Bau-/Betriebsstatus eines Gewerks.
enum GewerkBauStatus {
  geplant('Geplant'),
  imBau('Im Bau'),
  aktiv('Aktiv'),
  gestoert('Störung');

  final String bezeichnung;
  const GewerkBauStatus(this.bezeichnung);
}

/// Ziel-Route für den 1-Klick-Deep-Link aus der Abteilungs-KPI-Karte.
enum CampusZielArt {
  planungSprint,
  entwicklungReview,
  integrationVersionen,
  teamBesetzung,
  teamKalender,
  akademie,
  finanzInvestitionen,
  finanzGeldfluss,
  firmaAnalyse,
  firmaZiele,
}

/// Ein einzelner normalisierter Punkt (0..1) auf dem 16:9-Campus-Diorama.
class CampusPunkt {
  final double u;
  final double v;
  const CampusPunkt(this.u, this.v);
}

/// Eine animierte Liefer- oder Service-Verbindung zwischen Gebäuden.
class CampusLieferPfad {
  final String id;
  final List<CampusPunkt> punkte;
  final String beschreibung;

  const CampusLieferPfad({
    required this.id,
    required this.punkte,
    required this.beschreibung,
  });
}

/// Beschreibung eines Gebäudes / Gewerks auf dem jeweiligen Branchen-Campus.
class CampusGewerk {
  final String id;
  final Projektart projektart;
  final String titel;
  final String kurzname;
  final GewerkKategorie kategorie;
  final String beschreibung;

  /// Normierte Anker-Position im 16:9-Bildkoordinatenraum (0.0..1.0).
  final double ankerU;
  final double ankerV;

  /// Zugeordnete Fundament-Story-IDs (steuern Baustatus: geplant/imBau/aktiv).
  final List<String> fundamentStoryIds;

  /// Zugeordnete Spezialisten-IDs aus `RollenKatalog` (für Team-Kontext).
  final List<String> spezialistenIds;

  /// Ist dieses Gewerk an das branchenspezifische ESG-CapEx-Upgrade gekoppelt?
  final bool istEsgInvestition;

  /// Zielansicht für den primären Aktionsknopf in der KPI-Karte.
  final CampusZielArt zielArt;
  final String zielLabel;

  /// Symbol-Kennung für die UI (reines Dart — Mapping in der Render-Schicht).
  final String symbolKey;

  const CampusGewerk({
    required this.id,
    required this.projektart,
    required this.titel,
    required this.kurzname,
    required this.kategorie,
    required this.beschreibung,
    required this.ankerU,
    required this.ankerV,
    this.fundamentStoryIds = const [],
    this.spezialistenIds = const [],
    this.istEsgInvestition = false,
    required this.zielArt,
    required this.zielLabel,
    required this.symbolKey,
  });
}

/// Zentrale Quelle aller 4 Branchen-Campus-Konfigurationen.
abstract final class CampusKatalog {
  static String assetPfadFuer(Projektart art) => switch (art) {
        Projektart.software => 'assets/campus/campus_software.webp',
        Projektart.maschine => 'assets/campus/campus_maschine.webp',
        Projektart.anlage => 'assets/campus/campus_anlage.webp',
        Projektart.medizinprodukt => 'assets/campus/campus_medizinprodukt.webp',
      };

  static String campusTitelFuer(Projektart art) => switch (art) {
        Projektart.software => 'Software-Ringcampus',
        Projektart.maschine => 'Maschinenbau-Präzisionswerk',
        Projektart.anlage => 'Anlagenbau-Prozesstechnikum',
        Projektart.medizinprodukt => 'Medizintechnik-Reinraumcampus',
      };

  static String campusUntertitelFuer(Projektart art) => switch (art) {
        Projektart.software => 'Gläserner Holz-Ring · Cloud & 24/7 Ops',
        Projektart.maschine => 'Robotikhalle · Hochregal & Recycling',
        Projektart.anlage => 'Digital-Twin-Leitstand · Flotte & Kreislauf',
        Projektart.medizinprodukt =>
          'ISO-Reinraum · Behörden-Audit & Refurbishment',
      };

  static List<CampusGewerk> gewerkeFuer(Projektart art) => switch (art) {
        Projektart.software => _softwareGewerke,
        Projektart.maschine => _maschineGewerke,
        Projektart.anlage => _anlageGewerke,
        Projektart.medizinprodukt => _medizinGewerke,
      };

  static List<CampusLieferPfad> lieferPfadeFuer(Projektart art) =>
      switch (art) {
        Projektart.software => _softwarePfade,
        Projektart.maschine => _maschinePfade,
        Projektart.anlage => _anlagePfade,
        Projektart.medizinprodukt => _medizinPfade,
      };

  // -------------------------------------------------------------------------
  // 1. Software-Ringcampus
  // -------------------------------------------------------------------------
  static const List<CampusGewerk> _softwareGewerke = [
    CampusGewerk(
      id: 'sw-architektur',
      projektart: Projektart.software,
      titel: 'Architektur & Dev',
      kurzname: 'Architektur',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Technisches Fundament im Holz-Ringcampus: Systemarchitektur, '
          'Core-Module und Sprint-Entwicklung.',
      ankerU: 0.43,
      ankerV: 0.38,
      fundamentStoryIds: ['architektur'],
      spezialistenIds: ['senior', 'entwickler', 'architekt'],
      zielArt: CampusZielArt.planungSprint,
      zielLabel: 'Zum Sprint-Planning',
      symbolKey: 'code',
    ),
    CampusGewerk(
      id: 'sw-qa',
      projektart: Projektart.software,
      titel: 'QA & Release',
      kurzname: 'QA / Release',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Qualitätssicherung, Code-Reviews, automatisierte Tests und '
          'saubere Git-Flow-Auslieferung.',
      ankerU: 0.58,
      ankerV: 0.42,
      fundamentStoryIds: ['architektur'],
      spezialistenIds: ['qa', 'senior'],
      zielArt: CampusZielArt.entwicklungReview,
      zielLabel: 'Zum Code-Review',
      symbolKey: 'verified',
    ),
    CampusGewerk(
      id: 'sw-hr',
      projektart: Projektart.software,
      titel: 'HR & Talent-Akademie',
      kurzname: 'HR / Akademie',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Besetzung, Einarbeitung und kontinuierliches Training gegen '
          'Wissensverlust und Fluktuation.',
      ankerU: 0.26,
      ankerV: 0.31,
      spezialistenIds: ['junior', 'entwickler'],
      zielArt: CampusZielArt.akademie,
      zielLabel: 'Zur Akademie',
      symbolKey: 'school',
    ),
    CampusGewerk(
      id: 'sw-finanzen',
      projektart: Projektart.software,
      titel: 'Finanzen & PMO',
      kurzname: 'Finanzen',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Liquidität, Hauptbuch, Investitionen und Portfolio-Kennzahlen '
          '(EVM, CPM, Monte-Carlo).',
      ankerU: 0.24,
      ankerV: 0.63,
      zielArt: CampusZielArt.firmaAnalyse,
      zielLabel: 'Zur Analyse',
      symbolKey: 'analytics',
    ),
    CampusGewerk(
      id: 'sw-cloud',
      projektart: Projektart.software,
      titel: 'Cloud-Delivery & IT-Logistik',
      kurzname: 'Cloud-Ops',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Auslieferungs-Pipelines, Hardware-Rollout und zuverlässige '
          'Deployment-Infrastruktur.',
      ankerU: 0.65,
      ankerV: 0.19,
      zielArt: CampusZielArt.integrationVersionen,
      zielLabel: 'Zum Git-Flow',
      symbolKey: 'cloud',
    ),
    CampusGewerk(
      id: 'sw-support',
      projektart: Projektart.software,
      titel: '24/7 Support & Ops',
      kurzname: 'Support',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Laufender Betrieb, Fehlerbearbeitung nach Release und schnelle '
          'Reaktion auf Ausfälle.',
      ankerU: 0.80,
      ankerV: 0.36,
      zielArt: CampusZielArt.entwicklungReview,
      zielLabel: 'Offene Bugs prüfen',
      symbolKey: 'support',
    ),
    CampusGewerk(
      id: 'sw-vertrieb',
      projektart: Projektart.software,
      titel: 'Vertrieb & Kunden-Arena',
      kurzname: 'Kunden-Arena',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung: 'Kundenabnahmen, Reviews und Marktpositionierung gegenüber '
          'Wettbewerbern.',
      ankerU: 0.74,
      ankerV: 0.64,
      zielArt: CampusZielArt.firmaZiele,
      zielLabel: 'Zu den Zielen',
      symbolKey: 'groups',
    ),
    CampusGewerk(
      id: 'sw-esg',
      projektart: Projektart.software,
      titel: 'Energie & Mobilität',
      kurzname: 'Eigenstrom',
      kategorie: GewerkKategorie.nachhaltigkeit,
      beschreibung:
          'Solar-Carports, Kleinwindräder und grüne Cloud-Laststeuerung '
          'senken die täglichen Betriebskosten.',
      ankerU: 0.51,
      ankerV: 0.77,
      istEsgInvestition: true,
      zielArt: CampusZielArt.finanzInvestitionen,
      zielLabel: 'Zu Investitionen',
      symbolKey: 'bolt',
    ),
  ];

  static const List<CampusLieferPfad> _softwarePfade = [
    CampusLieferPfad(
      id: 'sw-pfad-delivery',
      punkte: [
        CampusPunkt(0.45, 0.40),
        CampusPunkt(0.58, 0.42),
        CampusPunkt(0.65, 0.22),
      ],
      beschreibung: 'Build- & Cloud-Delivery-Fluss',
    ),
    CampusLieferPfad(
      id: 'sw-pfad-kunde',
      punkte: [
        CampusPunkt(0.56, 0.52),
        CampusPunkt(0.71, 0.62),
      ],
      beschreibung: 'Release-Übergabe in die Kunden-Arena',
    ),
  ];

  // -------------------------------------------------------------------------
  // 2. Maschinenbau-Präzisionswerk
  // -------------------------------------------------------------------------
  static const List<CampusGewerk> _maschineGewerke = [
    CampusGewerk(
      id: 'ma-chassis',
      projektart: Projektart.maschine,
      titel: 'Chassis & Robotik',
      kurzname: 'Chassis',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Präzisionsfertigung mit Roboterarmen: Tragwerk, Gehäuse und '
          'mechanische Toleranzen.',
      ankerU: 0.47,
      ankerV: 0.48,
      fundamentStoryIds: ['chassis', 'aktorik'],
      spezialistenIds: ['maschinenbau'],
      zielArt: CampusZielArt.planungSprint,
      zielLabel: 'Zum Sprint-Planning',
      symbolKey: 'precision',
    ),
    CampusGewerk(
      id: 'ma-elektronik',
      projektart: Projektart.maschine,
      titel: 'Elektronik & Software',
      kurzname: 'Elektronik',
      kategorie: GewerkKategorie.kern,
      beschreibung: 'Stromlaufpläne, Sensorik, Steuerungssoftware und Not-Aus-'
          'Absicherung im Elektroniklabor.',
      ankerU: 0.70,
      ankerV: 0.58,
      fundamentStoryIds: ['elektronik', 'steuerung'],
      spezialistenIds: ['elektro', 'senior'],
      zielArt: CampusZielArt.entwicklungReview,
      zielLabel: 'Zum Prüfstand',
      symbolKey: 'memory',
    ),
    CampusGewerk(
      id: 'ma-hq',
      projektart: Projektart.maschine,
      titel: 'Finanzen & HQ',
      kurzname: 'Finanzen',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Zentrale Steuerung, Hauptbuch, Stückkosten-Kalkulation und '
          'Investitionen.',
      ankerU: 0.37,
      ankerV: 0.27,
      zielArt: CampusZielArt.firmaAnalyse,
      zielLabel: 'Zur Analyse',
      symbolKey: 'analytics',
    ),
    CampusGewerk(
      id: 'ma-einkauf',
      projektart: Projektart.maschine,
      titel: 'Einkauf & Disposition',
      kurzname: 'Einkauf',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Beschaffung von Bauteilen, Terminverfolgung und Puffer gegen '
          'Lieferketten-Hürden.',
      ankerU: 0.53,
      ankerV: 0.19,
      zielArt: CampusZielArt.finanzGeldfluss,
      zielLabel: 'Zum Geldfluss',
      symbolKey: 'inventory',
    ),
    CampusGewerk(
      id: 'ma-logistik',
      projektart: Projektart.maschine,
      titel: 'Logistik & Hochregallager',
      kurzname: 'Logistik',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Baugruppen-Lagerung, Verladung und termingerechte Auslieferung '
          'fertiger Maschinen.',
      ankerU: 0.76,
      ankerV: 0.27,
      zielArt: CampusZielArt.integrationVersionen,
      zielLabel: 'Zu den Releases',
      symbolKey: 'local_shipping',
    ),
    CampusGewerk(
      id: 'ma-hr',
      projektart: Projektart.maschine,
      titel: 'HR & Akademie',
      kurzname: 'HR / Akademie',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Fachkräftegewinnung (Maschinenbau/Elektro), Einarbeitung und '
          'Qualifizierung.',
      ankerU: 0.26,
      ankerV: 0.60,
      spezialistenIds: ['maschinenbau', 'elektro'],
      zielArt: CampusZielArt.teamBesetzung,
      zielLabel: 'Zur Besetzung',
      symbolKey: 'school',
    ),
    CampusGewerk(
      id: 'ma-vertrieb',
      projektart: Projektart.maschine,
      titel: 'Vertrieb & Abnahme',
      kurzname: 'Showroom',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung: 'Werkabnahme, Kundenpräsentationen und Auslieferung zum '
          'höheren Stückerlös (1,9×).',
      ankerU: 0.53,
      ankerV: 0.74,
      zielArt: CampusZielArt.firmaZiele,
      zielLabel: 'Zu den Zielen',
      symbolKey: 'groups',
    ),
    CampusGewerk(
      id: 'ma-esg',
      projektart: Projektart.maschine,
      titel: 'Metall-Recycling',
      kurzname: 'Recycling',
      kategorie: GewerkKategorie.nachhaltigkeit,
      beschreibung: 'Späne-Kreislauf, Silos und Abwärmenutzung senken laufende '
          'Werkskosten dauerhaft.',
      ankerU: 0.18,
      ankerV: 0.41,
      istEsgInvestition: true,
      zielArt: CampusZielArt.finanzInvestitionen,
      zielLabel: 'Zu Investitionen',
      symbolKey: 'recycling',
    ),
  ];

  static const List<CampusLieferPfad> _maschinePfade = [
    CampusLieferPfad(
      id: 'ma-pfad-lager',
      punkte: [
        CampusPunkt(0.73, 0.33),
        CampusPunkt(0.60, 0.41),
        CampusPunkt(0.49, 0.48),
      ],
      beschreibung: 'Baugruppen-Fluss ins Montagewerk',
    ),
    CampusLieferPfad(
      id: 'ma-pfad-abnahme',
      punkte: [
        CampusPunkt(0.49, 0.56),
        CampusPunkt(0.53, 0.71),
      ],
      beschreibung: 'Maschinen-Übergabe zur Abnahme',
    ),
  ];

  // -------------------------------------------------------------------------
  // 3. Anlagenbau-Prozesstechnikum
  // -------------------------------------------------------------------------
  static const List<CampusGewerk> _anlageGewerke = [
    CampusGewerk(
      id: 'an-verfahren',
      projektart: Projektart.anlage,
      titel: 'Verfahrenstechnik',
      kurzname: 'Verfahren',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Prozessbehälter, Rohrbrücken, Elektrik und Antriebs-/Sensorik-'
          'Aufbau der Gesamtanlage.',
      ankerU: 0.35,
      ankerV: 0.47,
      fundamentStoryIds: [
        'chassis-anlage',
        'elektronik-anlage',
        'aktorik-anlage',
      ],
      spezialistenIds: ['verfahrenstechniker'],
      zielArt: CampusZielArt.planungSprint,
      zielLabel: 'Zum Sprint-Planning',
      symbolKey: 'factory',
    ),
    CampusGewerk(
      id: 'an-leitstand',
      projektart: Projektart.anlage,
      titel: 'Inbetriebnahme-Leitstand',
      kurzname: 'Leitstand',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Digital-Twin-Leitstand für Automatisierung und Inbetriebnahme — '
          'die Eintrittskarte für Bestandserlöse.',
      ankerU: 0.50,
      ankerV: 0.36,
      fundamentStoryIds: ['steuerung-anlage', 'inbetriebnahme'],
      spezialistenIds: ['inbetriebnehmer', 'senior'],
      zielArt: CampusZielArt.entwicklungReview,
      zielLabel: 'Zur Inbetriebnahme',
      symbolKey: 'analytics',
    ),
    CampusGewerk(
      id: 'an-hr',
      projektart: Projektart.anlage,
      titel: 'HR & Sicherheits-Akademie',
      kurzname: 'HR / Safety',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Ausbildung für Baustellen-Sicherheit, Verfahrenstechnik und '
          'Service-Inbetriebnahme.',
      ankerU: 0.32,
      ankerV: 0.22,
      spezialistenIds: ['verfahrenstechniker', 'inbetriebnehmer'],
      zielArt: CampusZielArt.teamBesetzung,
      zielLabel: 'Zur Besetzung',
      symbolKey: 'school',
    ),
    CampusGewerk(
      id: 'an-pmo',
      projektart: Projektart.anlage,
      titel: 'Einkauf & PMO',
      kurzname: 'Einkauf / PMO',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung: 'Projektsteuerung, Verträge, Finanzierung und langfristige '
          'Lebenszyklus-Rechnung.',
      ankerU: 0.73,
      ankerV: 0.24,
      zielArt: CampusZielArt.firmaAnalyse,
      zielLabel: 'Zur Analyse',
      symbolKey: 'inventory',
    ),
    CampusGewerk(
      id: 'an-schwerlast',
      projektart: Projektart.anlage,
      titel: 'Schwerlast-Logistik',
      kurzname: 'Schwerlast',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung: 'Gleisanschluss, Portalkran und Großmodul-Transport zur '
          'Kundenbaustelle.',
      ankerU: 0.25,
      ankerV: 0.69,
      zielArt: CampusZielArt.integrationVersionen,
      zielLabel: 'Zu den Auslieferungen',
      symbolKey: 'local_shipping',
    ),
    CampusGewerk(
      id: 'an-service',
      projektart: Projektart.anlage,
      titel: 'Ersatzteillager & Service',
      kurzname: 'Service-Flotte',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Laufender Service, Wartung und Verbrauchsmaterial tragen den '
          'monatlichen Bestandsertrag (4.200 €/Mon.).',
      ankerU: 0.76,
      ankerV: 0.67,
      zielArt: CampusZielArt.finanzGeldfluss,
      zielLabel: 'Zum Geldfluss',
      symbolKey: 'support',
    ),
    CampusGewerk(
      id: 'an-esg',
      projektart: Projektart.anlage,
      titel: 'Wasserkreislauf',
      kurzname: 'Wasser',
      kategorie: GewerkKategorie.nachhaltigkeit,
      beschreibung:
          'Geschlossene Aufbereitungsbecken und Wärmerückgewinnung senken '
          'laufende Anlagenkosten.',
      ankerU: 0.62,
      ankerV: 0.53,
      istEsgInvestition: true,
      zielArt: CampusZielArt.finanzInvestitionen,
      zielLabel: 'Zu Investitionen',
      symbolKey: 'water',
    ),
  ];

  static const List<CampusLieferPfad> _anlagePfade = [
    CampusLieferPfad(
      id: 'an-pfad-schwerlast',
      punkte: [
        CampusPunkt(0.27, 0.66),
        CampusPunkt(0.38, 0.54),
        CampusPunkt(0.49, 0.42),
      ],
      beschreibung: 'Schwerlast- & Modultransport',
    ),
    CampusLieferPfad(
      id: 'an-pfad-service',
      punkte: [
        CampusPunkt(0.50, 0.61),
        CampusPunkt(0.64, 0.68),
        CampusPunkt(0.74, 0.67),
      ],
      beschreibung: 'Service-Van- & Ersatzteil-Takt',
    ),
  ];

  // -------------------------------------------------------------------------
  // 4. Medizintechnik-Reinraumcampus
  // -------------------------------------------------------------------------
  static const List<CampusGewerk> _medizinGewerke = [
    CampusGewerk(
      id: 'md-reinraum',
      projektart: Projektart.medizinprodukt,
      titel: 'ISO-Reinraum',
      kurzname: 'Reinraum',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Reinraumfertigung mit orangefarbenen Schleusen für sichere '
          'Elektronik und präzise Aktorik/Sensorik.',
      ankerU: 0.37,
      ankerV: 0.46,
      fundamentStoryIds: ['chassis-medizin', 'elektronik-medizin'],
      spezialistenIds: ['qm'],
      zielArt: CampusZielArt.planungSprint,
      zielLabel: 'Zum Sprint-Planning',
      symbolKey: 'medical',
    ),
    CampusGewerk(
      id: 'md-montage',
      projektart: Projektart.medizinprodukt,
      titel: 'Endmontage',
      kurzname: 'Endmontage',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Validierbare Steuerung und validierte Inbetriebnahme vor dem '
          'regulatorischen Prüfverfahren.',
      ankerU: 0.50,
      ankerV: 0.58,
      fundamentStoryIds: [
        'aktorik-medizin',
        'steuerung-medizin',
        'inbetriebnahme-medizin',
      ],
      spezialistenIds: ['senior', 'qm'],
      zielArt: CampusZielArt.entwicklungReview,
      zielLabel: 'Zur Validierung',
      symbolKey: 'precision',
    ),
    CampusGewerk(
      id: 'md-zulassung',
      projektart: Projektart.medizinprodukt,
      titel: 'Behörden-Zulassung',
      kurzname: 'Zulassung',
      kategorie: GewerkKategorie.kern,
      beschreibung:
          'Audit-Saal für CE-/FDA-Freigabe — ohne behördliche Zulassung '
          'darf kein Betriebsertrag starten.',
      ankerU: 0.59,
      ankerV: 0.39,
      fundamentStoryIds: ['zulassung'],
      spezialistenIds: ['regulatory', 'klinisch'],
      zielArt: CampusZielArt.integrationVersionen,
      zielLabel: 'Zum Revisionsbaum',
      symbolKey: 'verified',
    ),
    CampusGewerk(
      id: 'md-wareneingang',
      projektart: Projektart.medizinprodukt,
      titel: 'Wareneingang & QM',
      kurzname: 'QM-Eingang',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung:
          'Lückenlose Chargenprüfung, Serialisierung und dokumentierter '
          'Wareneingang.',
      ankerU: 0.20,
      ankerV: 0.39,
      spezialistenIds: ['qm'],
      zielArt: CampusZielArt.teamKalender,
      zielLabel: 'Zu den Audits',
      symbolKey: 'inventory',
    ),
    CampusGewerk(
      id: 'md-kuehllogistik',
      projektart: Projektart.medizinprodukt,
      titel: 'Steril- & Kühllogistik',
      kurzname: 'Steril-Logistik',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung: 'Validierte Kühlkette und Auslieferung sterilen '
          'Verbrauchsmaterials (5.200 €/Mon. nach Zulassung).',
      ankerU: 0.35,
      ankerV: 0.22,
      zielArt: CampusZielArt.finanzGeldfluss,
      zielLabel: 'Zum Geldfluss',
      symbolKey: 'local_shipping',
    ),
    CampusGewerk(
      id: 'md-hr',
      projektart: Projektart.medizinprodukt,
      titel: 'HR & Compliance-Akademie',
      kurzname: 'Compliance',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung: 'Regulatory-, QM- und Klinik-Kompetenz aufbauen und durch '
          'Training aktuell halten.',
      ankerU: 0.77,
      ankerV: 0.28,
      spezialistenIds: ['regulatory', 'klinisch', 'qm'],
      zielArt: CampusZielArt.teamBesetzung,
      zielLabel: 'Zur Besetzung',
      symbolKey: 'school',
    ),
    CampusGewerk(
      id: 'md-showroom',
      projektart: Projektart.medizinprodukt,
      titel: 'Klinik-Showroom & Vertrieb',
      kurzname: 'Klinik-Arena',
      kategorie: GewerkKategorie.rueckgrat,
      beschreibung: 'Klinische Demonstrationen, Anwenderschulungen und '
          'Krankenhaus-Abnahmen nach Freigabe.',
      ankerU: 0.71,
      ankerV: 0.68,
      zielArt: CampusZielArt.firmaZiele,
      zielLabel: 'Zu den Zielen',
      symbolKey: 'groups',
    ),
    CampusGewerk(
      id: 'md-esg',
      projektart: Projektart.medizinprodukt,
      titel: 'Refurbishment & Service',
      kurzname: 'Refurbishment',
      kategorie: GewerkKategorie.nachhaltigkeit,
      beschreibung:
          'Aufbereitung gebrauchter Einheiten, validierter Service-Kreislauf '
          'und nachhaltige Kostenstruktur.',
      ankerU: 0.28,
      ankerV: 0.68,
      istEsgInvestition: true,
      zielArt: CampusZielArt.finanzInvestitionen,
      zielLabel: 'Zu Investitionen',
      symbolKey: 'recycling',
    ),
  ];

  static const List<CampusLieferPfad> _medizinPfade = [
    CampusLieferPfad(
      id: 'md-pfad-steril',
      punkte: [
        CampusPunkt(0.35, 0.25),
        CampusPunkt(0.23, 0.38),
        CampusPunkt(0.37, 0.46),
        CampusPunkt(0.50, 0.58),
      ],
      beschreibung: 'Steril- & Chargenfluss in den Reinraum',
    ),
    CampusLieferPfad(
      id: 'md-pfad-klinik',
      punkte: [
        CampusPunkt(0.55, 0.60),
        CampusPunkt(0.68, 0.67),
      ],
      beschreibung: 'Freigegebene Lieferung in den Klinik-Showroom',
    ),
  ];
}
