// Prozessphasen und Tool-Familien — Anforderung: hoher Wiedererkennungswert
// zu Industriewerkzeugen (Jira, Azure DevOps, GitHub, Slack, CI-Dashboards).
// Die Tools sind SICHTBARKEIT ueber demselben Kern, kein zweites Modell.

import 'perspektive.dart';
import 'projektart.dart';

enum ProzessPhase {
  planung, // Jira / Azure Boards: Backlog, Sprint, Board
  entwicklung, // IDE / GitHub: Pull Requests, Reviews
  integration, // CI/CD: Pipelines, Builds, Deployments
  betrieb, // Monitoring: Dashboards, Incidents, SLOs
  kommunikation, // Chat: Kanaele, Standups, Retro
  finanz, // ERP / Controlling: Buchhaltung, Bilanz
}

/// Welche "Marke" der Nutzer fuer eine Phase waehlt.
/// Die Namen sind bewusst generisch beschrieben (kein Markenmissbrauch),
/// aber die ANMUTUNG ist die bekannte.
enum ToolStil {
  klassisch, // "Ticket-Board"      (Jira-Anmutung: Backlog-Spalten, Story Points)
  boardOps, // "Boards & Pipelines" (Azure-DevOps-Anmutung: Sprints + Pipelines)
  repoNative, // "Repo-nativ"         (GitHub-Anmutung: PR-Liste, Checks, Issues)
}

class ProzessTool {
  final ProzessPhase phase;
  final String titel;
  final String untertitel;
  final List<String> bausteine; // was der Nutzer in dieser Ansicht sieht
  const ProzessTool(this.phase, this.titel, this.untertitel, this.bausteine);
}

/// Die sechs Werkzeuge des Software-Prozesses.
const List<ProzessTool> prozessTools = [
  ProzessTool(ProzessPhase.planung, 'Planung', 'Backlog, Sprints und Tickets', [
    'Backlog',
    'Sprint-Board',
    'Story Points',
    'Epics',
    'Burndown',
  ]),
  ProzessTool(
    ProzessPhase.entwicklung,
    'Entwicklung',
    'Pull Requests und Reviews',
    ['PR-Liste', 'Diff', 'Review-Kommentare', 'Branches', 'Merge-Konflikte'],
  ),
  ProzessTool(
    ProzessPhase.integration,
    'Integration',
    'Pipelines und Deployments',
    ['Pipeline-Runs', 'Build-Log', 'Artefakte', 'Umgebungen', 'Freigaben'],
  ),
  ProzessTool(ProzessPhase.betrieb, 'Betrieb', 'Monitoring und Incidents', [
    'Dashboards',
    'Alarme',
    'Incidents',
    'SLO/SLA',
    'Postmortems',
  ]),
  ProzessTool(
    ProzessPhase.kommunikation,
    'Kommunikation',
    'Kanäle, Standups und Retros',
    ['Kanäle', 'Threads', 'Daily-Standup', 'Retro-Board', 'Entscheidungen'],
  ),
  ProzessTool(ProzessPhase.finanz, 'Finanzen', 'Buchhaltung und Bilanz', [
    'Hauptbuch',
    'Bilanz',
    'Cashflow',
    'Rückstellungen',
    'Quartalsbericht',
  ]),
];

/// Startkonfiguration — die Wahl des Nutzers beim App-Start.
class SpielKonfiguration {
  final String firmenname;
  final ToolStil stil;
  final Set<ProzessPhase> aktivePhasen;
  final int startKapital;
  final bool turboModus; // weniger Klicks (Default fuer Schnellspieler)

  /// Was gebaut wird: Software, Maschine, Anlage oder Medizinprodukt.
  /// Bestimmt Backlog, Rollen, Projektzeit, Huerden-Kosten und Ertrag.
  /// Kein Schwierigkeitsregler, sondern eine andere Zusammensetzung der
  /// Arbeit — bis hin zur Frage, ob der Kunde oder die Zulassung entscheidet.
  final Projektart projektart;

  /// Die GEPLANTE Projektperiode in Tagen — beim Start gewaehlt.
  /// Huerden koennen sie nach hinten schieben; das Spiel laeuft dann
  /// weiter, bis das Release steht. Die Verlaengerung ist das Ergebnis.
  final int projektTage;

  /// Scrum: Laenge eines Sprints in Tagen. 10 Tage = zwei Arbeitswochen.
  final int sprintTage;

  /// Sollen Dailies im Kalender stehen? Standard aus — die Liste waere
  /// sonst laenger als das uebrige Board.
  final bool mitDailies;

  /// Soll das gefuehrte TUTORIAL laufen? Standard aus — das Tutorial ist
  /// eine EIGENE Startoption (`StartModus.tutorial`), kein Sonderfall im
  /// Normalspiel. Ohne Tutorial laufen alle Sprints gleich.
  final bool mitTutorial;

  /// GP-ONB-02: Der GEFUEHRTE erste Sprint. Ist er an, wird Sprint 1 zum
  /// gefuehrten 3–5-Minuten-Szenario: die Planung ist sinnvoll vorbelegt und
  /// das Review zelebriert ein positives Ergebnis, wenn der Anleitung
  /// gefolgt wurde. Standard aus — das ist der Free-Tier-Einstieg.
  final bool gefuehrterSprint;

  /// GP-LOOP-06: Der Seed der Partie. Bestimmt die Auswahl der Huerdenarten
  /// und die Streuung der Schwere — bei gleichem Seed laeuft die Partie
  /// identisch. Leer => Standardverhalten (Offset 0).
  final String seed;

  /// TW-01: Die GEWAEHLTEN Rollen-Ids der Startbesetzung (Teamwahl).
  ///
  /// null = heutiges Verhalten: die Engine baut das Startteam aus
  /// [RollenKatalog.startteam] je Projektart. Ist die Liste gesetzt, hat
  /// der Spieler die Besetzung im Start-Dialog gewaehlt — dieselben Ids,
  /// nur eben NICHT verordnet. Wir speichern bewusst nur die Ids (nicht
  /// die komplette Rolle): Rollen sind feste Katalogdaten, eine Kopie
  /// waere eine zweite Wahrheit, die auseinanderlaufen koennte.
  ///
  /// WICHTIG: Solange das Feld null ist, aendert sich NICHTS am Spiel.
  final List<String>? teamRollen;

  /// KI-01: Die GEWAEHLTE KI-Ausrichtung der Startbesetzung.
  ///
  /// null = KEIN KI-Abo (heutiges Verhalten). Ist sie gesetzt, traegt das
  /// Team ein Abo, das die Tageskapazitaet hebt und als eigene Kostenart
  /// gebucht wird. Gespeichert wird nur die ID (String), damit der Core
  /// keinen Render-/Enum-Import braucht und der Spielstand stabil bleibt;
  /// die UI uebersetzt sie in [KiAusrichtung].
  ///
  /// WICHTIG: Solange das Feld null ist, aendert sich NICHTS am Spiel.
  final String? kiAusrichtungId;

  /// KI-01: Die GEWAEHLTE KI-Stufe (0..3). 0 zaehlt als kein Abo.
  final int kiStufe;

  /// NAV-08: Schrittweise Freischaltung der Bereiche. Ist sie AN, sind in
  /// den ersten Spieltagen nur Buer+Werkzeuge sichtbar; Finanzen/Team/Firma
  /// erscheinen mit dem Tutorial-Schritt. Standard AUS — dann sind ab Tag 1
  /// alle fuenf Bereiche sichtbar (erfahrene Spieler).
  final bool schrittweiseFreischaltung;

  /// Anzahlung bei Vertragsabschluss / Projektstart.
  final double anzahlung;

  /// ROL-02: Die beim Spielstart gewählte Rollenperspektive (CEO, CFO, COO,
  /// CTO, Product Owner, Entwickler/in usw.). Bestimmt die Start-Ansicht des
  /// Lagebilds, ändert aber nicht die Simulations-Mathematik (ROL-03).
  final SpielerRolle perspektive;

  const SpielKonfiguration({
    this.firmenname = 'Unsere Firma',
    this.stil = ToolStil.boardOps,
    this.aktivePhasen = const {
      ProzessPhase.planung,
      ProzessPhase.entwicklung,
      ProzessPhase.integration,
      ProzessPhase.kommunikation,
      ProzessPhase.finanz,
    },
    this.startKapital = 10000,
    this.anzahlung = 8000,
    this.projektart = Projektart.software,
    this.projektTage = 90,
    this.turboModus = false,
    this.sprintTage = 10,
    this.mitDailies = false,
    this.mitTutorial = false,
    this.gefuehrterSprint = false,
    this.seed = '',
    this.teamRollen,
    this.kiAusrichtungId,
    this.kiStufe = 0,
    this.schrittweiseFreischaltung = false,
    this.perspektive = SpielerRolle.ceo,
  });

  /// Anzahl der Sprints, die in die GEPLANTE Periode passen.
  int get sprintAnzahl => (projektTage / sprintTage).floor().clamp(1, 999);

  /// Resttage, die nach [sprintAnzahl] vollen Sprints uebrig bleiben.
  ///
  /// Ein Rest bedeutet: der letzte Sprint waere angeschnitten. Der Plan
  /// kuerzt dann lieber um diese Tage (siehe [ScrumPlan.fuer]) — ein
  /// Restsprint haette Review ohne Retro. Sichtbar gemacht, damit der
  /// Nutzer die Periode passend zur Sprintlaenge waehlen kann.
  int get restTage => projektTage - sprintAnzahl * sprintTage;

  /// Grobe Planung: die Meilenstein-Aufteilung in Worten.
  ///
  /// Die erste grobe Uebersicht VOR der Detailplanung. Sie beantwortet die
  /// drei Fragen, die ein Planer zuerst stellt: wie viele Sprints, wann ist
  /// die Demo, wann die Beta, wann das Release. Bewusst eine reine
  /// Ableitung — kein zweiter Zustand, der auseinanderlaufen koennte.
  List<String> get grobePlanung {
    final n = sprintAnzahl;
    final s = sprintTage;
    if (n <= 0) return const [];
    final demo = (n * 0.5).ceil().clamp(1, n);
    final beta = (n * 0.8).ceil().clamp(demo, n);
    return [
      'Sprint 1 (Tag 1–$s): Fundament — Architektur und Gerüst.',
      if (demo > 1)
        'bis Sprint $demo (Tag ${demo * s}): erste Demo — etwas Sichtbares.',
      if (beta > demo)
        'bis Sprint $beta (Tag ${beta * s}): Beta — etwas Nutzbares.',
      'bis Sprint $n (Tag ${n * s}): Release — die Abnahme.',
    ];
  }

  /// Die waehlbaren Projektperioden — klein, Standard, gross.
  /// Eine freie Eingabe ergaenzt die Liste (30..250 Tage, Zehnerschritte).
  static const List<int> periodenPresets = [30, 60, 90, 120];

  /// Die waehlbaren Sprintlaengen in Tagen.
  ///
  /// Kurz = haeufige Reviews und Refinements (mehr Lernschritte, mehr
  /// Termine), lang = weniger Zeremonien, aber spaeteres Feedback. Die
  /// Kapazitaet eines Sprints waechst linear mit (3.2 P/Tag), deshalb ist
  /// die Wahl keine Schwierigkeitsstufe, sondern ein anderer Takt.
  static const List<int> sprintTagePresets = [5, 10, 15, 20];

  /// Grenzen der freien Sprintlaengen-Eingabe.
  static const int minSprintTage = 3;
  static const int maxSprintTage = 30;

  /// Rundet eine freie Sprintlaengen-Eingabe auf einen gueltigen Wert.
  static int rundeSprintTage(int tage) =>
      tage.clamp(minSprintTage, maxSprintTage);

  /// Grenzen der freien Eingabe.
  static const int minProjektTage = 30;
  static const int maxProjektTage = 250;

  /// Rundet eine freie Eingabe auf einen gueltigen Zehnerschritt.
  static int rundeProjektTage(int tage) =>
      (tage.clamp(minProjektTage, maxProjektTage) / 10).round() * 10;

  /// Grobe Vorab-Planung als Textzeilen — fuer den Start-Screen.
  ///
  /// Sie zeigt die drei Eckpunkte des Projekts (Demo, Beta, Release) und
  /// wie viele Sprints hineinpassen. Bewusst eine Methode auf [SpielKonfiguration],
  /// damit die Anzeige dieselbe Quelle nutzt wie der spaetere Spielplan.
  static List<String> grobePlanungFuer(int projektTage, int sprintTage) {
    final k =
        SpielKonfiguration(projektTage: projektTage, sprintTage: sprintTage);
    return k.grobePlanung;
  }

  /// Defaults fuer Schnellspieler: sofort startbar, nichts zu waehlen.
  static const SpielKonfiguration schnell = SpielKonfiguration();

  /// Erfahrene Teams: alle Phasen inkl. Betrieb.
  static const SpielKonfiguration vollstaendig = SpielKonfiguration(
    stil: ToolStil.repoNative,
    aktivePhasen: {
      ProzessPhase.planung,
      ProzessPhase.entwicklung,
      ProzessPhase.integration,
      ProzessPhase.betrieb,
      ProzessPhase.kommunikation,
      ProzessPhase.finanz,
    },
  );
}
