// Der Tutorial-Inhalt — EINE Stelle fuer alle Erklaertexte.
//
// Warum zentral? Das Tutorial ist eine eigene Startoption, die MIT DER
// ENTWICKLUNG MITWACHSEN soll. Kommt ein neues Element ins Spiel (eine
// neue Ansicht, ein neuer Graph, eine neue Zeremonie), wird es HIER
// ergaenzt — nicht ueber die Renderer verstreut. Der Renderer liest nur
// noch diesen Katalog; er kennt keine Texte.
//
// AUFBAU: Der Katalog ist eine geordnete Liste von [TutorialKapitel].
// Jedes Kapitel hat
//   * eine [id] (stabil, fuer Tests und tiefe Links),
//   * einen [titel],
//   * eine [zusammenfassung] (ein Satz, was das Element ist),
//   * die [schritte] (was der Spieler dort tut),
//   * die [elemente] (welche Dinge man dort sieht).
//
// >>> NEUE SPIEL-ELEMENTE HIER ERGAENZEN <<<
// Wer dem Spiel ein Element hinzufuegt (z.B. einen neuen Graphen oder eine
// neue Zeremonie), traegt es in das passende Kapitel ein. Solange ein
// Element hier fehlt, kennt das Tutorial es nicht — das ist die einzige
// Stelle, an der es auftauchen muss.
//
// Flutter-frei: Der Katalog ist reine Daten. Der Renderer baut daraus die
// Ansicht; die Texte bleiben hier pruefbar und wiederverwendbar.

import '../core/perspektive.dart';

/// Ein Element innerhalb eines Kapitels: was es ist und wofuer es gut ist.
class TutorialElement {
  /// Der Name, wie er im Spiel heisst (identisch zur Oberflaeche).
  final String name;

  /// Ein Satz: was das Element tut oder zeigt.
  final String erklaerung;

  const TutorialElement(this.name, this.erklaerung);
}

/// Ein Kapitel des Tutorials — ein Bereich des Spiels.
class TutorialKapitel {
  /// Stabiler Schluessel, z.B. 'kalender'.
  final String id;

  /// Die Ueberschrift.
  final String titel;

  /// Ein Satz: worum es in diesem Kapitel geht.
  final String zusammenfassung;

  /// Was der Spieler hier nacheinander tut.
  final List<String> schritte;

  /// Die Elemente, die man hier sieht.
  final List<TutorialElement> elemente;

  const TutorialKapitel({
    required this.id,
    required this.titel,
    required this.zusammenfassung,
    required this.schritte,
    required this.elemente,
  });
}

/// Der vollstaendige Tutorial-Katalog.
class TutorialInhalt {
  /// Die Kapitel in der Reihenfolge, in der das Spiel sie erklaert.
  ///
  /// Reihenfolge = der Weg des Spielers vom Kalender ueber das Planning
  /// bis zu den Graphen und Zeremonien. Genau die Reihenfolge, in der man
  /// die Elemente im Spiel trifft.
  static const List<TutorialKapitel> kapitel = [
    TutorialKapitel(
      id: 'ueberblick',
      titel: 'Das Spiel in einem Satz',
      zusammenfassung:
          'Euer Repo ist eine Firma. Ihr baut ein Produkt und müttert das '
          'Projekt durch Sprints bis zum Release.',
      schritte: [
        'Jeden Tag weiterklicken: der Tag bringt Signale aus dem Repo.',
        'Entscheidungen treffen, Zeremonien halten oder auslassen.',
        'Am Ende zählt das Ergebnis: im Plus oder im Minus.',
      ],
      elemente: [
        TutorialElement('Kopfzeile',
            'Firmenwert, Warnstufe und Hürden-Zähler — immer sichtbar.'),
        TutorialElement(
            'Fusszeile',
            'Der Nächste-Tag-Knopf und das Tempo (Turbo, +5 Tage, '
                'Bis Ereignis).'),
      ],
    ),
    TutorialKapitel(
      id: 'kalender',
      titel: 'Kalender & Sprints',
      zusammenfassung:
          'Die Projektperiode ist in gleich lange Sprints geteilt — der '
          'Takt, in dem geplant und geliefert wird.',
      schritte: [
        'Das Quartal im Gitter ansehen: eine Zeile je Sprint.',
        'Die Story-Punkte je Sprint ablesen (gezogen / Kapazität).',
        'Am Sprint-Starttag planen, am Review-Tag bewerten.',
      ],
      elemente: [
        TutorialElement('Sprint-Gitter',
            'Eine Zeile je Sprint: Termin-Punkte UND Story-Punkte.'),
        TutorialElement('Review-Tag',
            'Der vorletzte (endTag-1) Tag eines Sprints: hier wird bewertet.'),
        TutorialElement('Verzug',
            'Hürden verschieben das Release — der Kalender wächst mit.'),
      ],
    ),
    TutorialKapitel(
      id: 'planung',
      titel: 'Planning — pro Sprint',
      zusammenfassung:
          'Planning ist ein ZYKLUS: Jeder Sprint bekommt an seinem Starttag '
          'ein Planning. Nicht nur der erste.',
      schritte: [
        'Stories aus dem Product Backlog in den Sprint ziehen.',
        'Auf die Grundlage achten: eine Story ohne Voraussetzung kann '
            'nicht beginnen.',
        'Den Sprint starten — der Aufwand wird gebucht.',
      ],
      elemente: [
        TutorialElement('Kapazitätsbalken',
            'Gezogene Punkte gegen die Kapazität (3.2 P je Tag).'),
        TutorialElement(
            'Schätzgenauigkeit',
            'Das Konfidenzintervall: je weniger Vergleichswerte, desto '
                'breiter die Unsicherheit.'),
        TutorialElement('Erfahrungswerte',
            'Ab Sprint 2 fliessen die Ergebnisse des letzten Reviews ein.'),
      ],
    ),
    TutorialKapitel(
      id: 'review',
      titel: 'Review — das Gate',
      zusammenfassung:
          'Das Review ist ein Gate, keine Note: es entscheidet je Story, '
          'ob sie fertig ist oder nicht.',
      schritte: [
        'Je gezogener Story FERTIG oder NICHT FERTIG ansehen.',
        'Den Grund lesen: Kapazität, fehlende Grundlage oder offener Bug.',
        'Das Kundenfeedback lesen — in Geld und Zahlen, nicht in Jargon.',
      ],
      elemente: [
        TutorialElement(
            'Story-Urteil',
            'FERTIG / NICHT FERTIG mit Grund, aus Kapazität + Grundlage + '
                'Bugs.'),
        TutorialElement(
            'Kundenfeedback', 'Deterministisch: erst die Lücke, dann das Lob.'),
      ],
    ),
    TutorialKapitel(
      id: 'backlog',
      titel: 'Product Backlog',
      zusammenfassung:
          'Der Backlog ist der Vorrat an Arbeit — und er ist immer grösser '
          'als ein Sprint.',
      schritte: [
        'Priorisieren: Muss vor Soll vor Kann vor Später.',
        'Unfertige Stories wandern nach dem Review zurück ins Backlog.',
        'Fertig abgenommene Stories kommen nicht wieder.',
      ],
      elemente: [
        TutorialElement('Rangstufe',
            'Muss / Soll / Kann / Später — die Reihenfolge der Arbeit.'),
        TutorialElement(
            'Abhängigkeit', 'Erst die Architektur, dann UI, dann Funktionen.'),
        TutorialElement(
            'Ballast',
            'Einträge ohne Wert: ziehen kostet Kapazität, liegen lassen '
                'kostet nichts.'),
      ],
    ),
    TutorialKapitel(
      id: 'zeremonien',
      titel: 'Zeremonien',
      zusammenfassung:
          'Planning, Daily, Review, Retro, Refinement — die Termine des '
          'Scrum-Takts. Sie sind nicht folgenlos.',
      schritte: [
        'An ihrem Tag eine Zeremonie abhalten oder auslassen.',
        'Den Preis sehen: Abhalten kostet Zeit, Auslassen kostet Qualität.',
      ],
      elemente: [
        TutorialElement('Wirkung',
            'Was eine Zeremonie bringt: Qualität, Reputation, weniger Bugs.'),
        TutorialElement('Auslassen',
            'Kurzfristig gespart, mittelfristig teuer — die zentrale Lektion.'),
      ],
    ),
    TutorialKapitel(
      id: 'entscheidungen',
      titel: 'Entscheidungen',
      zusammenfassung:
          'Fast jeden Tag liegt eine Wahl an: Merge jetzt oder später, Bug '
          'beheben oder aussitzen.',
      schritte: [
        'Die Entscheidungskarte lesen: Optionen und ihre Folgen.',
        'Wählen — die Wahl wird im Hauptbuch gebucht.',
      ],
      elemente: [
        TutorialElement('Optionen',
            'Jede Option hat einen Kapital- und Kennzahlen-Effekt.'),
        TutorialElement('Hauptbuch',
            'Jede Buchung ist nachprüfbar — nichts ist Dekoration.'),
      ],
    ),
    TutorialKapitel(
      id: 'graphen',
      titel: 'Graphen',
      zusammenfassung:
          'Die Graphen zeigen, was die Zahlen bedeuten: Kapital, Bugs, '
          'Qualität, Kanäle.',
      schritte: [
        'Den passenden Graphen je Phase ansehen (Entwicklung, Betrieb, '
            'Kommunikation).',
        'Vorher/Nachher und Schattenlinie vergleichen: was hätte die '
            'Entscheidung gekostet?',
      ],
      elemente: [
        TutorialElement('Burndown', 'Verbleibende Arbeit über die Sprints.'),
        TutorialElement(
            'Heatmap', 'Das Kapital-Netto je Woche — wo lief es gut?'),
        TutorialElement('Schattenlinie',
            'Das Kapital OHNE die Entscheidungen — der Vergleich.'),
      ],
    ),
  ];

  /// Das Kapitel zu einer [id] — oder null.
  static TutorialKapitel? finde(String id) {
    for (final k in kapitel) {
      if (k.id == id) return k;
    }
    return null;
  }

  /// Alle Kapitel-IDs in Reihenfolge — fuer Tests.
  static List<String> get ids => [for (final k in kapitel) k.id];

  /// ROL-05: Das rollenbezogene Einstiegskapitel „Dein erster Tag als …"
  /// mit genau drei Schritten (Lagebild lesen, erste Aufgabe lösen,
  /// Perspektive wechseln).
  static TutorialKapitel rollenKapitel(SpielerRolle rolle) {
    final p = PerspektivenKatalog.fuer(rolle);
    return TutorialKapitel(
      id: 'rolle-${rolle.name}',
      titel: 'Dein erster Tag als ${p.name}',
      zusammenfassung: 'Deine Kernfrage als ${p.kuerzel}: „${p.kernfrage}“ — '
          '${p.rollenKarte.verantwortung}',
      schritte: [
        'Lagebild lesen: Prüfe deine Kernfrage „${p.kernfrage}“ und deine '
            'wichtigsten Kennzahlen im Büro.',
        'Erste Aufgabe lösen: Tippe in der Heute-Karte auf die dringendste '
            'Aufgabe deiner Rolle.',
        'Perspektive wechseln: Tippe oben auf den Rollen-Chip (${p.kuerzel}), '
            'um jederzeit andere Rollen-Sichten im Team einzunehmen.',
      ],
      elemente: [
        TutorialElement(
          'Lagebild (${p.kuerzel})',
          p.rollenKarte.woraufSieAchtet.first,
        ),
        TutorialElement(
          'Rollen-Aufgaben',
          p.rollenKarte.typischeEntscheidungen.first,
        ),
        const TutorialElement(
          'Perspektiven-Umschalter',
          'Wechselt sofort zwischen allen 14 Rollen über Führung, Leitung und Umsetzung.',
        ),
      ],
    );
  }

  /// ROL-05: Liefert die Kapitel-Liste mit dem Kapitel der gewählten [rolle] zuerst.
  static List<TutorialKapitel> kapitelFuerRolle(SpielerRolle rolle) => [
        rollenKapitel(rolle),
        ...kapitel,
      ];
}
