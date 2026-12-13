// ROL-01 / ROL-04 / DSH-07 / DSH-08: Headless Rollen- und Perspektivenkatalog im Kern.
//
// Definiert alle 14 Rollen über drei Ebenen (Führung, Leitung, Umsetzung):
//   * Name, Kürzel, Ebene und Kernfrage,
//   * 3–6 Kennzahlen mit Priorität (alle aus KennzahlKatalog, DSH-01),
//   * zuständige Aufgabenarten (OffeneArt) und bevorzugte Bereiche/Phasen,
//   * zugeordnete Lernziele und die erklärende Rollenkarte (ROL-04).
//
// Reines Dart ohne Flutter-Abhängigkeit (ARC-02).

import 'heute.dart';
import 'projektart.dart';
import 'prozess.dart';

/// Die drei Hierarchieebenen im Rollenmodell (ROL-01 / AFG-04).
enum RollenEbene {
  fuehrung('Führung', 2),
  leitung('Leitung', 1),
  umsetzung('Umsetzung', 0);

  final String bezeichnung;
  final int rang;
  const RollenEbene(this.bezeichnung, this.rang);
}

/// Alle wählbaren Rollen-Perspektiven im Spiel (ROL-01).
enum SpielerRolle {
  // --- Führung (C-Level) ---
  ceo,
  cfo,
  coo,
  cto,
  cmo,
  people,

  // --- Leitung ---
  feLeitung,
  productOwner,
  scrumMaster,
  qaLeitung,
  devopsLead,

  // --- Umsetzung ---
  architekt,
  entwickler,
  junior,
}

/// ROL-04: Kurze erklärende Rollenkarte je Perspektive.
class RollenKarte {
  final String verantwortung;
  final String kernfrage;
  final List<String> woraufSieAchtet;
  final List<String> typischeEntscheidungen;

  const RollenKarte({
    required this.verantwortung,
    required this.kernfrage,
    required this.woraufSieAchtet,
    required this.typischeEntscheidungen,
  });
}

/// Vollständige Spezifikation einer Rollen-Perspektive (ROL-01).
class RollenPerspektive {
  final SpielerRolle rolle;
  final String name;
  final String kuerzel;
  final RollenEbene ebene;

  /// Gehört die Rolle zu den 6 primären V1-Kernrollen (CEO, CFO, COO, CTO, PO, Dev)?
  final bool istV1;

  /// Die zentrale Leitfrage im Lagebild dieser Rolle (DSH-02).
  final String kernfrage;

  /// 3–6 Kennzahl-IDs aus [KennzahlKatalog] in Prioritätsreihenfolge (DSH-05).
  final List<String> kennzahlIds;

  /// Zuständige Kern-Aufgabenarten (AFG-01).
  final List<OffeneArt> aufgabenArten;

  /// Bevorzugte Bereiche in der Navigation (ROL-01).
  final List<HeuteBereich> bevorzugteBereiche;

  /// Reihenfolge der Prozessphasen in den Werkzeugen für diese Rolle (DSH-07).
  final List<ProzessPhase> bevorzugtePhasen;

  /// Bevorzugter erster Untertab je Phase (DSH-07).
  final Map<ProzessPhase, String> ersterUntertabJePhase;

  /// Zugeordnete Lernziel-IDs aus [LernzielKatalog] (ROL-04).
  final List<String> lernzielIds;

  /// Primäre Analyse-Diagramm-Schlüssel für diese Rolle (DSH-08).
  final List<String> analyseDiagrammIds;

  /// Die Rollenkarte für Erklärung und Lehre (ROL-04).
  final RollenKarte rollenKarte;

  const RollenPerspektive({
    required this.rolle,
    required this.name,
    required this.kuerzel,
    required this.ebene,
    required this.istV1,
    required this.kernfrage,
    required this.kennzahlIds,
    required this.aufgabenArten,
    required this.bevorzugteBereiche,
    required this.bevorzugtePhasen,
    this.ersterUntertabJePhase = const {},
    required this.lernzielIds,
    required this.analyseDiagrammIds,
    required this.rollenKarte,
  });

  /// Liefert die 3–6 Kennzahl-IDs der Rolle unter Berücksichtigung von
  /// Projektart-Varianten (z. B. Hardware-Meilensteine oder Zulassung bei F&E-Leitung).
  List<String> kennzahlenFuerProjektart(Projektart art) {
    if (rolle != SpielerRolle.feLeitung) return kennzahlIds;
    return switch (art) {
      Projektart.maschine || Projektart.anlage => const [
          'roadmap_fundament',
          'hardware_meilensteine',
          'qualitaet',
          'tech_debt',
          'weiterbildung',
        ],
      Projektart.medizinprodukt => const [
          'roadmap_fundament',
          'zulassung_stand',
          'qualitaet',
          'tech_debt',
          'weiterbildung',
        ],
      Projektart.software => kennzahlIds,
    };
  }
}

/// Der vollständige Katalog aller 14 Rollen-Perspektiven (ROL-01).
abstract final class PerspektivenKatalog {
  static const List<RollenPerspektive> alle = [
    // 1. CEO / Geschäftsführung (V1)
    RollenPerspektive(
      rolle: SpielerRolle.ceo,
      name: 'CEO / Geschäftsführung',
      kuerzel: 'CEO',
      ebene: RollenEbene.fuehrung,
      istV1: true,
      kernfrage: 'Gewinnen wir das Projekt?',
      kennzahlIds: [
        'sterne_ziele',
        'kapital',
        'firmenwert',
        'verzug',
        'kundenlaune',
        'marktrennen',
      ],
      aufgabenArten: [
        OffeneArt.entscheidung,
        OffeneArt.reichweite,
        OffeneArt.sprint,
      ],
      bevorzugteBereiche: [
        HeuteBereich.buero,
        HeuteBereich.firma,
        HeuteBereich.finanzen,
      ],
      bevorzugtePhasen: [
        ProzessPhase.planung,
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.planung: 'backlog',
        ProzessPhase.finanz: 'uebersicht',
        ProzessPhase.kommunikation: 'kunde',
      },
      lernzielIds: ['LZ-02', 'LZ-07', 'LZ-14'],
      analyseDiagrammIds: ['ziele', 'dashboard', 'tradeoff', 'timeline'],
      rollenKarte: RollenKarte(
        verantwortung: 'Gesamterfolg der Firma, Strategie, Zielerreichung und '
            'Schutz vor Insolvenz oder Abbruch.',
        kernfrage: 'Gewinnen wir das Projekt?',
        woraufSieAchtet: [
          'Quartalsziele & Sterne (Kapital, Qualität, Termin)',
          'Firmenwert und Abstand zum Wettbewerber im Marktrennen',
          'Kundenlaune und strategische Situations-Entscheidungen',
        ],
        typischeEntscheidungen: [
          'Große Situations-Entscheidungen zwischen Risiko und Gründlichkeit',
          'Gegenmaßnahmen bei Markt-Rückstand oder drohendem Verzug',
          'Priorisierung zwischen Wachstum, Qualität und Liquidität',
        ],
      ),
    ),

    // 2. CFO (V1)
    RollenPerspektive(
      rolle: SpielerRolle.cfo,
      name: 'CFO / Finanzen',
      kuerzel: 'CFO',
      ebene: RollenEbene.fuehrung,
      istV1: true,
      kernfrage: 'Reicht das Geld?',
      kennzahlIds: [
        'kapital',
        'reichweite',
        'ergebnis',
        'forderungen',
        'schulden',
        'kosten_je_punkt',
      ],
      aufgabenArten: [
        OffeneArt.reichweite,
        OffeneArt.entscheidung,
      ],
      bevorzugteBereiche: [
        HeuteBereich.finanzen,
        HeuteBereich.buero,
        HeuteBereich.firma,
      ],
      bevorzugtePhasen: [
        ProzessPhase.finanz,
        ProzessPhase.planung,
        ProzessPhase.kommunikation,
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.finanz: 'uebersicht',
        ProzessPhase.planung: 'schaetzung',
      },
      lernzielIds: ['LZ-01', 'LZ-08', 'LZ-09', 'LZ-10', 'LZ-11'],
      analyseDiagrammIds: [
        'dashboard',
        'burnrate',
        'ereignis-kapital',
        'heatmap'
      ],
      rollenKarte: RollenKarte(
        verantwortung: 'Zahlungsfähigkeit (Liquidität), Wirtschaftlichkeit je '
            'Story Point, Schuldenabbau und Investitionen.',
        kernfrage: 'Reicht das Geld?',
        woraufSieAchtet: [
          'Kassenbestand und tägliche Reichweite in Tagen (Burn-Rate)',
          'Offene Forderungen vs. laufende Fixkosten',
          'Herstellungskosten je Story Point im Vergleich zum Erlös',
        ],
        typischeEntscheidungen: [
          'Finanzen prüfen und Kostenstruktur anpassen bei knapper Reichweite',
          'Gezielte Investitionen zur Fixkostensenkung',
          'Abnahmen und offene Rechnungen rechtzeitig einfordern',
        ],
      ),
    ),

    // 3. COO (V1)
    RollenPerspektive(
      rolle: SpielerRolle.coo,
      name: 'COO / Betrieb & Lieferung',
      kuerzel: 'COO',
      ebene: RollenEbene.fuehrung,
      istV1: true,
      kernfrage: 'Liefern wir pünktlich?',
      kennzahlIds: [
        'sprint_punkte',
        'auslastung',
        'verzug',
        'release_termin',
        'huerden',
        'teamleistung',
      ],
      aufgabenArten: [
        OffeneArt.sprint,
        OffeneArt.release,
        OffeneArt.entscheidung,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.team,
        HeuteBereich.buero,
      ],
      bevorzugtePhasen: [
        ProzessPhase.planung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.entwicklung,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.planung: 'sprint',
        ProzessPhase.integration: 'branches',
      },
      lernzielIds: ['LZ-03', 'LZ-05', 'LZ-13'],
      analyseDiagrammIds: ['burndown', 'ziele', 'ki', 'momentum'],
      rollenKarte: RollenKarte(
        verantwortung: 'Pünktliche Lieferung, realistische Sprint-Auslastung '
            'und reibungsloser Ablauf über alle Teams.',
        kernfrage: 'Liefern wir pünktlich?',
        woraufSieAchtet: [
          'Sprint-Punkte und Team-Auslastung (75–95 % statt Überbuchung)',
          'Verzugstage und prognostizierter Release-Termin',
          'Eingetretene Hürden und effektive Teamleistung (P/Tag)',
        ],
        typischeEntscheidungen: [
          'Sprint-Umfang passend zur Kapazität planen',
          'Releases rechtzeitig schneiden und abschließen',
          'Bei Überlastung Umfang kürzen oder Engpässe beseitigen',
        ],
      ),
    ),

    // 4. CTO (V1)
    RollenPerspektive(
      rolle: SpielerRolle.cto,
      name: 'CTO / Technik',
      kuerzel: 'CTO',
      ebene: RollenEbene.fuehrung,
      istV1: true,
      kernfrage: 'Ist das Produkt technisch gesund?',
      kennzahlIds: [
        'qualitaet',
        'tech_debt',
        'offene_bugs',
        'ci_status',
        'reverts',
        'review_quote',
      ],
      aufgabenArten: [
        OffeneArt.pipeline,
        OffeneArt.hotfix,
        OffeneArt.raetsel,
        OffeneArt.entscheidung,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
        HeuteBereich.team,
      ],
      bevorzugtePhasen: [
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.planung,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.entwicklung: 'codeReview',
        ProzessPhase.integration: 'pipeline',
        ProzessPhase.betrieb: 'status',
      },
      lernzielIds: ['LZ-06', 'LZ-12'],
      analyseDiagrammIds: ['tradeoff', 'raetsel', 'vor-nach', 'ki'],
      rollenKarte: RollenKarte(
        verantwortung: 'Technische Produktqualität, Begrenzung der technischen '
            'Schuld (Tech-Debt) und stabile CI/CD-Pipelines.',
        kernfrage: 'Ist das Produkt technisch gesund?',
        woraufSieAchtet: [
          'Produktqualität (Mindestziel ≥ 58/100) und offene Bugs (≤ 4)',
          'Tech-Debt in Euro und Auswirkungen auf die Geschwindigkeit',
          'CI-Status, Reverts und Review-Abdeckung',
        ],
        typischeEntscheidungen: [
          'Refactoring und technische Pflege rechtzeitig einplanen',
          'Rote Pipelines und Reverts sofort per Hotfix beheben',
          'Team-Regeln für Code-Reviews und Merge-Schutz aktivieren',
        ],
      ),
    ),

    // 5. CMO / Kunde & Markt
    RollenPerspektive(
      rolle: SpielerRolle.cmo,
      name: 'CMO / Kunde & Markt',
      kuerzel: 'CMO',
      ebene: RollenEbene.fuehrung,
      istV1: false,
      kernfrage: 'Bleibt der Kunde, und liegen wir vorn?',
      kennzahlIds: [
        'reputation',
        'kundenlaune',
        'meilensteine',
        'marktrennen',
        'kundenforderungen',
      ],
      aufgabenArten: [
        OffeneArt.entscheidung,
        OffeneArt.release,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.firma,
        HeuteBereich.buero,
      ],
      bevorzugtePhasen: [
        ProzessPhase.kommunikation,
        ProzessPhase.planung,
        ProzessPhase.integration,
        ProzessPhase.finanz,
        ProzessPhase.entwicklung,
        ProzessPhase.betrieb,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.kommunikation: 'kunde',
        ProzessPhase.planung: 'roadmap',
      },
      lernzielIds: ['LZ-12', 'LZ-07'],
      analyseDiagrammIds: ['ziele', 'timeline', 'momentum'],
      rollenKarte: RollenKarte(
        verantwortung: 'Reputation am Markt, Kundenzufriedenheit, erfolgreiche '
            'Abnahmen und Positionierung gegenüber dem Rivalen.',
        kernfrage: 'Bleibt der Kunde, und liegen wir vorn?',
        woraufSieAchtet: [
          'Reputation (Ruf) und aktuelle Kundenlaune',
          'Meilenstein-Abnahmen und offene Kundenforderungen',
          'Vorsprung oder Rückstand im Marktrennen',
        ],
        typischeEntscheidungen: [
          'Kundengespräche und Sprint-Reviews sorgfältig vorbereiten',
          'Bei sinkender Kundenlaune sichtbare Mehrwerte liefern',
          'Ruf-schädigende Ausfälle und Reverts vermeiden',
        ],
      ),
    ),

    // 6. People / Personal
    RollenPerspektive(
      rolle: SpielerRolle.people,
      name: 'People / Personal',
      kuerzel: 'People',
      ebene: RollenEbene.fuehrung,
      istV1: false,
      kernfrage: 'Hält das Team durch?',
      kennzahlIds: [
        'besetzung',
        'stimmung',
        'einarbeitung',
        'team_aenderungen',
        'weiterbildung',
        'akademie_stand',
      ],
      aufgabenArten: [
        OffeneArt.entscheidung,
        OffeneArt.sprint,
      ],
      bevorzugteBereiche: [
        HeuteBereich.team,
        HeuteBereich.buero,
        HeuteBereich.firma,
      ],
      bevorzugtePhasen: [
        ProzessPhase.kommunikation,
        ProzessPhase.planung,
        ProzessPhase.entwicklung,
        ProzessPhase.finanz,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.kommunikation: 'team',
        ProzessPhase.entwicklung: 'codeReview',
      },
      lernzielIds: ['LZ-03', 'LZ-04'],
      analyseDiagrammIds: ['burndown', 'ki', 'raetsel'],
      rollenKarte: RollenKarte(
        verantwortung: 'Teamgröße, nachhaltige Arbeitslast, Einarbeitung neuer '
            'Kräfte und kontinuierliche Weiterbildung.',
        kernfrage: 'Hält das Team durch?',
        woraufSieAchtet: [
          'Passende Besetzung und laufende Einarbeitungen (Onboarding)',
          'Team-Stimmung und Schutz vor Dauer-Überlastung',
          'Weiterbildungsstand und Akademie-Fortschritt',
        ],
        typischeEntscheidungen: [
          'Rechtzeitig aufstocken, bevor der Endspurt beginnt',
          'Mentoring während der Einarbeitungsphase sichern',
          'In Weiterbildung und Retrospektiven investieren',
        ],
      ),
    ),

    // 7. F&E-Leitung
    RollenPerspektive(
      rolle: SpielerRolle.feLeitung,
      name: 'F&E-Leitung',
      kuerzel: 'F&E',
      ebene: RollenEbene.leitung,
      istV1: false,
      kernfrage: 'Bauen wir das Richtige auf solidem Fundament?',
      kennzahlIds: [
        'roadmap_fundament',
        'qualitaet',
        'tech_debt',
        'weiterbildung',
        'teamleistung',
      ],
      aufgabenArten: [
        OffeneArt.sprint,
        OffeneArt.entscheidung,
        OffeneArt.raetsel,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.team,
        HeuteBereich.buero,
      ],
      bevorzugtePhasen: [
        ProzessPhase.planung,
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.planung: 'roadmap',
        ProzessPhase.entwicklung: 'techDebt',
      },
      lernzielIds: ['LZ-05', 'LZ-06', 'LZ-12'],
      analyseDiagrammIds: ['tradeoff', 'burndown', 'ki'],
      rollenKarte: RollenKarte(
        verantwortung: 'Technische Roadmap, saubere Reihenfolge (Fundament vor '
            'Funktion) sowie Domänen-Nachweise in Hardware und Medizintechnik.',
        kernfrage: 'Bauen wir das Richtige auf solidem Fundament?',
        woraufSieAchtet: [
          'Fundament-Bausteine vor abhängigen Fachfunktionen',
          'Balance zwischen Liefergeschwindigkeit und Produktqualität',
          'Hardware-Muster bzw. regulatorische Zulassungsnachweise',
        ],
        typischeEntscheidungen: [
          'Architektur-Grundlagen im Backlog nach vorn priorisieren',
          'Zulassungs- und Qualitätsnachweise vor dem Release sichern',
          'Technische Risiken früh im Sprint entschärfen',
        ],
      ),
    ),

    // 8. Product Owner (V1)
    RollenPerspektive(
      rolle: SpielerRolle.productOwner,
      name: 'Product Owner',
      kuerzel: 'PO',
      ebene: RollenEbene.leitung,
      istV1: true,
      kernfrage: 'Was ist als Nächstes am wertvollsten?',
      kennzahlIds: [
        'backlog_muss',
        'sprintziel',
        'schaetzgenauigkeit',
        'kundenforderungen',
      ],
      aufgabenArten: [
        OffeneArt.sprint,
        OffeneArt.release,
        OffeneArt.entscheidung,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
        HeuteBereich.firma,
      ],
      bevorzugtePhasen: [
        ProzessPhase.planung,
        ProzessPhase.kommunikation,
        ProzessPhase.integration,
        ProzessPhase.entwicklung,
        ProzessPhase.finanz,
        ProzessPhase.betrieb,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.planung: 'backlog',
        ProzessPhase.kommunikation: 'kunde',
      },
      lernzielIds: ['LZ-05', 'LZ-07'],
      analyseDiagrammIds: ['burndown', 'ziele', 'timeline'],
      rollenKarte: RollenKarte(
        verantwortung: 'Priorisierung des Product Backlogs, klare Sprintziele '
            'und maximaler Kundennutzen je Sprint.',
        kernfrage: 'Was ist als Nächstes am wertvollsten?',
        woraufSieAchtet: [
          'Offene Muss-Anforderungen und Fundament-Abhängigkeiten im Backlog',
          'Erreichung des aktuellen Sprintziels',
          'Schätzgenauigkeit (Planning Poker) und Kundenfeedback',
        ],
        typischeEntscheidungen: [
          'Product Backlog ordnen und wichtigste Stories in den Sprint ziehen',
          'Im Planning Poker realistische Story Points schätzen',
          'Bei Verzug Kann-/Später-Stories streichen statt Qualität zu opfern',
        ],
      ),
    ),

    // 9. Scrum Master / Teamleitung
    RollenPerspektive(
      rolle: SpielerRolle.scrumMaster,
      name: 'Scrum Master / Teamleitung',
      kuerzel: 'SM',
      ebene: RollenEbene.leitung,
      istV1: false,
      kernfrage: 'Was hält das Team auf?',
      kennzahlIds: [
        'huerden',
        'zeremonien_heute',
        'team_regeln',
        'verzug',
        'auslastung',
      ],
      aufgabenArten: [
        OffeneArt.sprint,
        OffeneArt.entscheidung,
      ],
      bevorzugteBereiche: [
        HeuteBereich.team,
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
      ],
      bevorzugtePhasen: [
        ProzessPhase.planung,
        ProzessPhase.kommunikation,
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.planung: 'sprint',
        ProzessPhase.kommunikation: 'team',
      },
      lernzielIds: ['LZ-03', 'LZ-13', 'LZ-14'],
      analyseDiagrammIds: ['burndown', 'vor-nach', 'tradeoff'],
      rollenKarte: RollenKarte(
        verantwortung: 'Hindernisse (Impediments) aus dem Weg räumen, Scrum-'
            'Zeremonien schützen und wirksame Team-Regeln verankern.',
        kernfrage: 'Was hält das Team auf?',
        woraufSieAchtet: [
          'Aktive Hürden und verlorene Arbeitstage',
          'Anstehende Zeremonien (Planning, Review, Retrospektive)',
          'Eingestellte Team-Regeln und gesunde Sprint-Auslastung',
        ],
        typischeEntscheidungen: [
          'Retrospektiven konsequent durchführen statt überspringen',
          'Team-Regeln an die aktuelle Qualitäts- und Terminlage anpassen',
          'Überbuchte Sprints frühzeitig entlasten',
        ],
      ),
    ),

    // 10. QA-/Testleitung
    RollenPerspektive(
      rolle: SpielerRolle.qaLeitung,
      name: 'QA-/Testleitung',
      kuerzel: 'QA',
      ebene: RollenEbene.leitung,
      istV1: false,
      kernfrage: 'Wie viele Fehler gehen raus?',
      kennzahlIds: [
        'offene_bugs',
        'bug_alter',
        'review_quote',
        'qualitaet',
      ],
      aufgabenArten: [
        OffeneArt.raetsel,
        OffeneArt.pipeline,
        OffeneArt.hotfix,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
        HeuteBereich.team,
      ],
      bevorzugtePhasen: [
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.planung,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.entwicklung: 'codeReview',
        ProzessPhase.integration: 'pipeline',
      },
      lernzielIds: ['LZ-12', 'LZ-06'],
      analyseDiagrammIds: ['raetsel', 'tradeoff', 'burndown'],
      rollenKarte: RollenKarte(
        verantwortung: 'Fehlerfreiheit der Auslieferung, schnelle Bug-Behebung '
            'und hohe Prüfquote in Reviews und Tests.',
        kernfrage: 'Wie viele Fehler gehen raus?',
        woraufSieAchtet: [
          'Anzahl und Alter offener Bugs im Bestand',
          'Review-Quote und Ergebnisse der Code-Prüfungen',
          'Gesamtqualität des Produkts vor jedem Release',
        ],
        typischeEntscheidungen: [
          'Offene Code-Review-Anfragen prüfen, bevor Bugs entstehen',
          'Bug-Jagd starten, sobald sich Fehler ansammeln',
          'Strenge Bug- und Review-Regeln im Team aktivieren',
        ],
      ),
    ),

    // 11. DevOps-/Release-Lead
    RollenPerspektive(
      rolle: SpielerRolle.devopsLead,
      name: 'DevOps-/Release-Lead',
      kuerzel: 'DevOps',
      ebene: RollenEbene.leitung,
      istV1: false,
      kernfrage: 'Läuft die Auslieferung?',
      kennzahlIds: [
        'ci_status',
        'pipelines',
        'releases',
        'hotfix',
        'incidents',
      ],
      aufgabenArten: [
        OffeneArt.pipeline,
        OffeneArt.release,
        OffeneArt.hotfix,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
        HeuteBereich.team,
      ],
      bevorzugtePhasen: [
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.entwicklung,
        ProzessPhase.planung,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.integration: 'pipeline',
        ProzessPhase.betrieb: 'deployments',
      },
      lernzielIds: ['LZ-06', 'LZ-12'],
      analyseDiagrammIds: ['burndown', 'tradeoff', 'ki'],
      rollenKarte: RollenKarte(
        verantwortung: 'Grüne CI/CD-Pipelines, saubere Release-Branches, '
            'schnelle Hotfixes und stabiler Betrieb.',
        kernfrage: 'Läuft die Auslieferung?',
        woraufSieAchtet: [
          'CI-Status und Stabilität der Build-Pipelines',
          'Offene Release-Zweige und anstehende Auslieferungen',
          'Notwendige Hotfixes nach Reverts sowie Betriebsstörungen',
        ],
        typischeEntscheidungen: [
          'Rote Pipelines priorisiert reparieren',
          'Fertige Release-Zweige kontrolliert zusammenführen',
          'Bei Reverts sofort einen Hotfix-Zweig starten und abschließen',
        ],
      ),
    ),

    // 12. Softwarearchitekt/in
    RollenPerspektive(
      rolle: SpielerRolle.architekt,
      name: 'Softwarearchitekt/in',
      kuerzel: 'Arch.',
      ebene: RollenEbene.umsetzung,
      istV1: false,
      kernfrage: 'Hält die Struktur?',
      kennzahlIds: [
        'tech_debt',
        'roadmap_fundament',
        'reverts',
        'architektur_raetsel',
      ],
      aufgabenArten: [
        OffeneArt.raetsel,
        OffeneArt.entscheidung,
        OffeneArt.hotfix,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
        HeuteBereich.team,
      ],
      bevorzugtePhasen: [
        ProzessPhase.entwicklung,
        ProzessPhase.planung,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.entwicklung: 'techDebt',
        ProzessPhase.planung: 'backlog',
      },
      lernzielIds: ['LZ-06', 'LZ-05'],
      analyseDiagrammIds: ['tradeoff', 'raetsel', 'vor-nach'],
      rollenKarte: RollenKarte(
        verantwortung: 'Tragfähige Systemarchitektur, Abbau technischer Schuld '
            'und saubere Schnittstellen zwischen Komponenten.',
        kernfrage: 'Hält die Struktur?',
        woraufSieAchtet: [
          'Höhe der technischen Schuld (Tech-Debt)',
          'Erledigte Fundament-Stories vor Fachfunktionen',
          'Vermeidung von Reverts durch gründliche Architektur-Reviews',
        ],
        typischeEntscheidungen: [
          'Fundament-Anforderungen im Backlog vorziehen',
          'Code- und Architektur-Reviews gründlich beantworten',
          'Bei wachsender Tech-Debt Refactoring-Maßnahmen anstoßen',
        ],
      ),
    ),

    // 13. Entwickler/in (Senior, Mid) (V1)
    RollenPerspektive(
      rolle: SpielerRolle.entwickler,
      name: 'Software-Entwickler/in',
      kuerzel: 'Dev',
      ebene: RollenEbene.umsetzung,
      istV1: true,
      kernfrage: 'Was mache ich heute?',
      kennzahlIds: [
        'board_karten',
        'merge_requests',
        'review_anfragen',
        'offene_bugs',
        'aufgabe_des_tages',
      ],
      aufgabenArten: [
        OffeneArt.raetsel,
        OffeneArt.hotfix,
        OffeneArt.pipeline,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
        HeuteBereich.team,
      ],
      bevorzugtePhasen: [
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.planung,
        ProzessPhase.betrieb,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.entwicklung: 'codeReview',
        ProzessPhase.integration: 'branches',
        ProzessPhase.planung: 'sprint',
      },
      lernzielIds: ['LZ-06', 'LZ-12'],
      analyseDiagrammIds: ['raetsel', 'burndown', 'ki'],
      rollenKarte: RollenKarte(
        verantwortung: 'Sauberen Code liefern, Code-Reviews durchführen, '
            'Bugs beheben und Features stabil mergen.',
        kernfrage: 'Was mache ich heute?',
        woraufSieAchtet: [
          'Aktive Karten im Sprint-Board und zusammengeführte Merge Requests',
          'Offene Code-Review-Anfragen (verhindern Bugs vor dem Release)',
          'Offene Bugs, Pipeline-Status und die Aufgabe des Tages',
        ],
        typischeEntscheidungen: [
          'Code-Review-Rätsel lösen, um Fehler frühzeitig abzufangen',
          'Bei Reverts oder roter Pipeline sofort Hotfix bzw. Bugfix starten',
          'Tagesaufgabe in der Akademie für zusätzliche Routine lösen',
        ],
      ),
    ),

    // 14. Junior / Lernende
    RollenPerspektive(
      rolle: SpielerRolle.junior,
      name: 'Junior / Lernende',
      kuerzel: 'Junior',
      ebene: RollenEbene.umsetzung,
      istV1: false,
      kernfrage: 'Was lerne ich gerade?',
      kennzahlIds: [
        'lernpfad',
        'aufgabe_des_tages',
        'wiederholungsstapel',
        'review_anfragen',
      ],
      aufgabenArten: [
        OffeneArt.raetsel,
        OffeneArt.sprint,
      ],
      bevorzugteBereiche: [
        HeuteBereich.werkzeuge,
        HeuteBereich.buero,
        HeuteBereich.team,
      ],
      bevorzugtePhasen: [
        ProzessPhase.entwicklung,
        ProzessPhase.planung,
        ProzessPhase.kommunikation,
        ProzessPhase.integration,
        ProzessPhase.betrieb,
        ProzessPhase.finanz,
      ],
      ersterUntertabJePhase: {
        ProzessPhase.entwicklung: 'codeReview',
        ProzessPhase.planung: 'sprint',
      },
      lernzielIds: ['LZ-01', 'LZ-05', 'LZ-06'],
      analyseDiagrammIds: ['raetsel', 'burndown', 'ziele'],
      rollenKarte: RollenKarte(
        verantwortung: 'Grundlagen sicher beherrschen, tägliche Lernkarten '
            'lösen und durch Code-Reviews im Team wachsen.',
        kernfrage: 'Was lerne ich gerade?',
        woraufSieAchtet: [
          'Aktuelle Stufe im Lernpfad der Akademie',
          'Aufgabe des Tages und offene Karten im Wiederholungsstapel',
          'Einsteigerfreundliche Code-Review-Anfragen im Sprint',
        ],
        typischeEntscheidungen: [
          'Täglich die Aufgabe des Tages in der Akademie bearbeiten',
          'Fehlversuche im Wiederholungsstapel gezielt nachholen',
          'Schritt für Schritt höhere Schwierigkeitsgrade freischalten',
        ],
      ),
    ),
  ];

  /// Die 6 primären V1-Rollen (CEO, CFO, COO, CTO, Product Owner, Entwickler/in).
  static List<RollenPerspektive> get v1Rollen =>
      alle.where((r) => r.istV1).toList(growable: false);

  /// Liefert die [RollenPerspektive] zu einer [SpielerRolle].
  static RollenPerspektive fuer(SpielerRolle rolle) =>
      alle.firstWhere((r) => r.rolle == rolle, orElse: () => alle.first);

  /// Liest eine [SpielerRolle] aus ihrem gespeicherten String-Namen (ROL-06).
  /// Unbekannte oder fehlende Werte fallen sicher auf [SpielerRolle.ceo] zurück.
  static SpielerRolle ausId(String? id) {
    if (id == null || id.isEmpty) return SpielerRolle.ceo;
    for (final r in SpielerRolle.values) {
      if (r.name == id) return r;
    }
    return SpielerRolle.ceo;
  }

  /// Liefert die nächsthöhere Leitungs-/Führungsrolle für die Eskalation (AFG-04).
  static SpielerRolle eskaliereRolle(SpielerRolle quelle) => switch (quelle) {
        SpielerRolle.junior => SpielerRolle.qaLeitung,
        SpielerRolle.entwickler => SpielerRolle.devopsLead,
        SpielerRolle.architekt => SpielerRolle.feLeitung,
        SpielerRolle.feLeitung => SpielerRolle.cto,
        SpielerRolle.productOwner => SpielerRolle.cmo,
        SpielerRolle.scrumMaster => SpielerRolle.coo,
        SpielerRolle.qaLeitung => SpielerRolle.cto,
        SpielerRolle.devopsLead => SpielerRolle.cto,
        SpielerRolle.cfo ||
        SpielerRolle.coo ||
        SpielerRolle.cto ||
        SpielerRolle.cmo ||
        SpielerRolle.people =>
          SpielerRolle.ceo,
        SpielerRolle.ceo => SpielerRolle.ceo,
      };

  /// Liefert die primäre Rolle, der ein Lernziel (`LZ-xx`) zugeordnet ist (ROL-04).
  static SpielerRolle rolleFuerLernziel(String lernzielId) {
    for (final p in alle) {
      if (p.lernzielIds.contains(lernzielId)) return p.rolle;
    }
    return SpielerRolle.ceo;
  }
}
