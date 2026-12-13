// Firma = Spielzustand fuer die Ansicht. BER-01.
import 'dart:collection';

import 'dynamik.dart';
import 'economy.dart';
import 'gegenspieler.dart';
import 'geldfolgen.dart';
import 'git_flow.dart';
import 'projektart.dart';
import 'scrum.dart';
import 'team.dart';
import 'team_regeln.dart';
import 'vertrag.dart';

class Firma {
  final String name;
  final EconomyEngine engine;
  final int dayOf90;

  /// Die Projektart. Der Report braucht sie, um die Analyse einzuordnen —
  /// sie kommt nicht aus der Engine, weil sie eine Entscheidung des Spielers
  /// ist, kein Spielzustand.
  final Projektart projektart;

  /// Das Startkapital, mit dem das Projekt begann. Der Report rechnet den
  /// Unterschied zum Endkapital — ohne diesen Wert gaebe es keinen Bezug.
  /// Der Engine kennt nur den AKTUELLEN Stand.
  final double startKapital;

  /// Der Scrum-Plan des Projekts. Wird im Konstruktor gebaut oder fertig
  /// uebergeben, damit alle Ansichten denselben Kalender sehen (keine
  /// zweite Wahrheit). [scrum] traegt die GEPLANTE und die TATSAECHLICHE
  /// Periode — die Verlaengerung durch Huerden waechst dort hinein.
  ScrumPlan scrum;

  /// SP-01: Die Team-Regeln — die dauerhafte Haltung des Teams zu Merge,
  /// Bug und Review. EINMAL gesetzt, gilt sie jeden Tag, bis der Spieler
  /// sie aendert. Sie ersetzt die vielen kleinen Tagesfragen durch wenige,
  /// grosse Weichenstellungen.
  TeamRegelsatz teamRegeln;

  /// SP-01/SP-02: Der Entscheidungs-BUDGET des Sprints. Hoechstens zwei
  /// grosse Situations-Entscheidungen je Sprint — die pruefbare Grenze
  /// gegen das Klick-Spiel.
  SprintEntscheidungsBudget entscheidungsBudget;

  /// VK-06: Begrenzung der Momente — Kaffeepause max 1/Tag, Hackathon max 1/Sprint,
  /// Ueberraschung max 1/Tag.
  int? letzterKaffeepauseTag;
  int? letzterHackathonSprint;
  int? letzterUeberraschungTag;

  /// BAL-10: Bucht eine Kaffeepause (max. 1 pro Tag) und erhöht den Ruf um [rufBonus] Punkte.
  bool bucheKaffeepause(int tag, int rufBonus) {
    if (letzterKaffeepauseTag == tag) return false;
    letzterKaffeepauseTag = tag;
    engine.s.setzeFuerEngine(
      reputation: (engine.s.reputation + rufBonus).clamp(0, 100).toDouble(),
    );
    return true;
  }

  /// BAL-10: Bucht eine Überraschung / Büropflanze (max. 1 pro Tag) und erhöht den Ruf um [rufBonus] Punkte.
  bool bucheUeberraschung(int tag, int rufBonus) {
    if (letzterUeberraschungTag == tag) return false;
    letzterUeberraschungTag = tag;
    engine.s.setzeFuerEngine(
      reputation: (engine.s.reputation + rufBonus).clamp(0, 100).toDouble(),
    );
    return true;
  }

  Firma(
    this.name,
    this.engine, {
    this.dayOf90 = 0,
    this.projektart = Projektart.software,
    this.startKapital = 10000,
    ScrumPlan? scrum,
    TeamRegelsatz? teamRegeln,
    SprintEntscheidungsBudget? entscheidungsBudget,
    this.letzterKaffeepauseTag,
    this.letzterHackathonSprint,
    this.letzterUeberraschungTag,
  })  : scrum = scrum ?? ScrumPlan.fuer(90, sprintTage: 10),
        teamRegeln = teamRegeln ?? TeamRegelsatz.standard(),
        entscheidungsBudget =
            entscheidungsBudget ?? SprintEntscheidungsBudget.leer();

  /// Die Projektart als Text — fuer den Abschluss-Report.
  String get projektartBezeichnung => projektart.bezeichnung;

  /// Uebernimmt den tatsaechlichen Verzug aus der Engine in den Sprint-Plan.
  ///
  /// Wird nach jeder Verlaengerung gerufen: Sprints und Kalender wachsen
  /// mit dem Release mit — sonst waere der Kalender genau im Rueckstand
  /// leer (also dann, wenn er am meisten wert ist).
  ///
  /// Die bereits geplanten Zeremonien bleiben unangetastet; nur hinten
  /// kommen Sprints dazu. Ein zugesagtes Review verschiebt sich nicht,
  /// bloss weil danach ein neuer Sprint haengt.
  void synchronisiereVerzug() {
    final ziel = engine.s.projektTage;
    if (ziel > scrum.tatsaechlicheTage) {
      scrum = scrum.verlaengertUm(ziel - scrum.tatsaechlicheTage);
    }
  }

  double get kapital => engine.s.capital;
  double get reputation => engine.s.reputation;
  double get qualitaet => engine.s.quality;
  double get schulden => engine.s.debt;
  double get techDebt => engine.s.techDebt;
  double get firmenwert => engine.s.firmenwert;
  int get offeneBugs => engine.s.openBugs;
  int get merges => engine.s.merged;

  /// Offene Forderungen aus noch nicht abgerechneten Lieferungen (AFG-02 / DSH-05).
  double get offeneForderungen {
    final abnahmen = buchungen.where((b) => b.art == LedgerArt.abnahme).length;
    final unbezahlteMerges = (merges - abnahmen * 3).clamp(0, 999);
    return unbezahlteMerges * 350.0;
  }

  /// GF-02: Die Zahl der Rueckrufe (Produktionsvorfaelle) — noetig fuer die
  /// Freigabe der Hotfix-Aktion (VER-03).
  int get reverted => engine.s.reverted;

  /// GF-02: Das Git-Flow-Ereignisprotokoll — die Quelle fuer den
  /// Versionsgraphen (keine zweite Wahrheit aus Zaehlern).
  List<GitFlowEreignis> get repoVerlauf => engine.s.repoVerlauf;

  /// CR-08/CR-10: Die beantworteten Code-Raetsel (IDs).
  List<String> get beantworteteRaetsel => engine.beantworteteRaetsel;

  /// FIX-01: Die Tage der bereits beantworteten Review-Anfragen.
  List<int> get erledigteReviewTage => engine.erledigteReviewTage;

  /// CR-10: Die richtig geloesten Code-Raetsel (IDs).
  List<String> get geloesteRaetsel => engine.geloesteRaetsel;

  /// CR-07: Die aktuelle Schwierigkeits-Stufe der Code-Raetsel.
  int get raetselStufe => engine.raetselStufe;

  /// FIX-03: Der Sprint des letzten Stufenaufstiegs.
  int get raetselLetzterAufstiegSprint => engine.raetselLetzterAufstiegSprint;

  /// CR-06: Die Tages-Personalkosten — die Basis des Raetsel-Bonus.
  double get tagesPersonalkosten => engine.tagesPersonalkosten;

  /// Huerden: unerwartete Ereignisse und die dadurch verlorenen Arbeitstage.
  int get huerden => engine.s.huerden;
  int get verloreneTage => engine.s.verloreneTage;
  bool get blockiert => engine.s.blockiert;

  // #102: Die UI greift nicht mehr direkt auf engine.s / engine.ledger zu.
  bool get ciGruen => engine.s.ciGreen;
  bool get insolvent => engine.s.insolvent;

  /// OEK-04: Der Grund der Insolvenz (§ 17/§ 19) — null, solange gesund.
  String? get insolvenzgrund => engine.s.insolvenzgrund;
  double get eigenkapital => engine.s.eigenkapital;

  /// #102: Nur lesbare Sicht auf das Hauptbuch.
  List<LedgerEntry> get buchungen => UnmodifiableListView(engine.ledger);

  /// #95: Nur lesbare Sicht auf die angewendeten Ereignisse.
  List<SimEvent> get ereignisse => UnmodifiableListView(engine.ereignisse);

  /// #95: Gemergte Features/PRs aus dem echten Spielverlauf.
  List<SimEvent> get gemergtePrs =>
      ereignisse.where((e) => e.type == EventType.featureMerged).toList();

  /// #95: Tickets aus Bug-Ereignissen (offen / behoben).
  List<SimEvent> get offeneTickets =>
      ereignisse.where((e) => e.type == EventType.bugAged).toList();
  List<SimEvent> get erledigteTickets =>
      ereignisse.where((e) => e.type == EventType.bugFixed).toList();

  /// SP-02: PRs, deren Bug durch ein richtiges Code-Review verhindert wurde.
  List<String> get verhindertePrBugs => engine.verhindertePrBugs;

  /// SP-02: PRs, bei denen ein Bug durch ein unvollständiges Review durchgerutscht ist.
  List<String> get durchgerutschtePrBugs => engine.durchgerutschtePrBugs;

  /// SP-03: Alle im Spielverlauf registrierten Review-Folgen.
  List<ReviewFolge> get reviewFolgen => engine.reviewFolgen;

  /// SP-03: Liefert Review-Hinweise für einen bestimmten Tag (Tagesrückblick).
  List<String> reviewHinweiseFuerTag(int tag) =>
      engine.reviewHinweiseFuerTag(tag);

  /// SP-03: Liefert Review-Hinweise für einen Tagesbereich (z. B. einen Sprint).
  List<String> reviewHinweiseFuerBereich(int startTag, int endTag) =>
      engine.reviewHinweiseFuerBereich(startTag, endTag);

  /// Stimmung der Belegschaft — abgeleitet, NICHT personenbezogen (DAT-05).
  String get stimmung {
    final q = qualitaet, r = reputation;
    if (q >= 75 && r >= 65) return 'Aufbruchstimmung';
    if (q >= 60 && r >= 50) return 'Stabil';
    if (q >= 40) return 'Angespannt';
    return 'Krise';
  }

  /// #121: Die Huerden-Titel des laufenden Spiels — als eigene Kennzahl
  /// der Engine gefuehrt, NICHT mehr aus dem Buchungstext gesucht. Ein
  /// geaenderter Anzeigetext (`cause`) aendert diese Liste damit nicht mehr.
  List<String> get huerdenTitel => engine.s.huerdenTitel;

  /// SD-03: Die IDs der getroffenen Situations-Entscheidungen, in
  /// Reihenfolge. Der Abschlussbericht liest sie als GESCHICHTE — welche
  /// drei Entscheidungen das Projekt am staerksten gepraegt haben.
  List<String> get getroffeneEntscheidungen => engine.getroffeneEntscheidungen;

  // ---- SD-05: Gegenspieler (Rivale und Kundenlaune) ---------------------
  //
  // WARUM DIE ABLEITUNG HIER STEHT (und nicht in der Ansicht):
  //   Die Kundenlaune und das Markt-Rennen sind SPIELZUSTAND, kein
  //   Anzeigedetail. Beide sind reine Funktionen der bereits vorhandenen
  //   Kennzahlen und Entscheidungen — sie gehoeren deshalb an EINE Stelle,
  //   damit Hauptbildschirm, Tests und Guard dieselbe Zahl sehen (SIM-02).
  //   Kein Wuerfel, kein DateTime: gleiche Lage => gleiche Laune (SIM-01).

  /// Die Options-IDs, die den Kunden ZUFRIEDEN stellen — gute Entscheidungen
  /// des Spielers, aus dem Entscheidungs-Katalog. Bewusst als feste Liste:
  /// wer die Texte aendert, aendert die Laune mit — an EINER Stelle.
  static const Set<String> _guteWahlen = {
    'fixen',
    'refactoring',
    'gruendlich',
  };

  /// Die Options-IDs, die den Kunden verstimmen — schlechte Entscheidungen.
  static const Set<String> _schlechteWahlen = {
    'aussitzen',
    'ueberfliegen',
  };

  /// Die Zahl der als GUT gewerteten Entscheidungen im bisherigen Verlauf.
  int get guteEntscheidungen =>
      getroffeneEntscheidungen.where(_guteWahlen.contains).length;

  /// Die Zahl der als SCHLECHT gewerteten Entscheidungen im Verlauf.
  int get schlechteEntscheidungen =>
      getroffeneEntscheidungen.where(_schlechteWahlen.contains).length;

  /// Die Kundenlaune — deterministisch aus Lage und Entscheidungen.
  ///
  /// Der Verzug steuert milde gegen, Qualitaet und Entscheidungen sind die
  /// grossen Hebel. Beide sprechen auf das Handeln des Spielers an, damit
  /// „beide reagieren auf Entscheidungen" messbar stimmt.
  Kundenlaune get kundenlaune => Kundenlaune.ausLage(
        gerisseneZusagen: verzugTage > 0 ? 1 : 0,
        erfuellteZusagen: verzugTage <= 0 && tag > 0 ? merges ~/ 5 : 0,
        verzugTage: verzugTage.clamp(0, 9999),
        qualitaet: qualitaet,
        guteEntscheidungen: guteEntscheidungen,
        schlechteEntscheidungen: schlechteEntscheidungen,
      );

  /// Der aktuelle Tag als 0-basierter Projektfortschritt.
  int get tag => dayOf90;

  /// Das Markt-Rennen gegen den Rivalen. Der Rivale liefert an einem festen
  /// Tag — relativ zur geplanten Projektzeit, damit dasselbe Szenario immer
  /// denselben Gegner hat.
  MarktRennen get marktRennen =>
      MarktRennen.standard(releaseTag: (geplanteTage * 8 ~/ 9).clamp(10, 9999));

  /// Der Vorsprung des Spielers gegen den Rivalen an heute in EUR.
  double get rivalenVorsprung =>
      marktRennen.vorsprungEur(spieler: firmenwert, tag: tag);

  /// OEK-15: Die GELDFOLGE des Kunden — die Laune als Preis auf [auftragswert].
  ///
  /// Die Ansicht/Simulation reicht den Auftragswert herein (eine Wahrheit);
  /// die Ableitung selbst steht in `geldfolgen.dart` (headless testbar).
  Kundengeldfolge kundengeldfolge(double auftragswert) =>
      Kundengeldfolge.aus(kundenlaune, auftragswert);

  /// OEK-15: Die GELDFOLGE des Wettbewerbs an [spielerReleaseTag] — der
  /// Markt-Bonus fuer den Ersten, der Preis-Druck fuer den Spaeten.
  Wettbewerbsgeldfolge wettbewerbsgeldfolge(int spielerReleaseTag) =>
      Wettbewerbsgeldfolge.aus(marktRennen, spielerReleaseTag);

  // ---- Scrum -------------------------------------------------------------

  /// Der laufende Sprint (null nach dem letzten Sprintende).
  Sprint? sprint(int tag) => scrum.sprintFuer(tag);

  /// Die Zeremonien eines Tages.
  List<Zeremonie> termine(int tag) => scrum.zeremonienAm(tag);

  /// Der naechste anstehende Termin ab [tag].
  Zeremonie? naechsterTermin(int tag) => scrum.naechste(tag);

  /// #119: Teamzeit, die der Nutzer durch Ueberspringen von Zeremonien
  /// gespart hat. Jetzt aus einer eigenen Kennzahl der Engine gelesen —
  /// frueher wurde die Ersparnis als positiver Hauptbuchbetrag gefuehrt und
  /// erschien damit faelschlich als Einnahme.
  double get gesparteZeremonien => engine.s.zeremonienErsparnis;

  /// Wie viele Zeremonien wurden gehalten bzw. uebersprungen?
  /// #121: nach Kategorie gefiltert, nicht nach Anzeigetext.
  int get zeremonienGehalten =>
      buchungen.where((b) => b.art == LedgerArt.zeremonie).length;

  int get zeremonienUebersprungen =>
      buchungen.where((b) => b.art == LedgerArt.zeremonieAusgelassen).length;

  /// Ab welchem Tag die Sprint-Laenge gilt (aus der Konfiguration).
  int get sprintLaenge => scrum.sprintTage;

  /// Anzahl der Sprints im Projekt (waechst mit dem Verzug).
  int get sprintAnzahl => scrum.sprintAnzahl;

  // ---- Projektperiode und Verzug -----------------------------------------

  /// Die GEPLANTE Projektperiode — das zugesagte Release-Datum.
  int get geplanteTage => scrum.quartalsTage;

  /// Die TATSAECHLICHE Periode: geplant plus Verzug durch Huerden.
  int get projektTage => scrum.tatsaechlicheTage;

  /// Der Verzug in Tagen — die Antwort auf „wie spaet sind wir?".
  int get verzugTage => projektTage - geplanteTage;

  /// KLAR-01: Die EINE Zeitangabe fuer alles — „Tag X von Y" plus
  /// Verzug-Hinweis. Y ist die tatsaechliche Periode (geplant + Verzug);
  /// bei Verzug folgt „+N Tage Verzug", damit der Spieler weiss, dass die
  /// Firma ueber dem zugesagten Release liegt. Headless testbar (SIM-01).
  static String zeitanzeige(int tag, int projektTage, int verzugTage) {
    final basis = 'Tag $tag von $projektTage';
    return verzugTage > 0
        ? '$basis · +$verzugTage ${verzugTage == 1 ? 'Tag' : 'Tage'} Verzug'
        : basis;
  }

  /// Ist das Projekt ueber der geplanten Periode? Dann laeuft es weiter,
  /// bis das Release steht — der Verzug ist das Ergebnis.
  bool imVerzug(int tag) => tag > geplanteTage;

  /// Wie weit ist das Release noch entfernt (0 = fertig).
  int tageBisReleaseVon(int tag) => (projektTage - tag).clamp(0, 9999);

  /// Verzug in Prozent der geplanten Periode — fuer die Anzeige.
  double get verzugProzent =>
      geplanteTage == 0 ? 0 : verzugTage / geplanteTage * 100;

  // ---- KI in der Analyse (KI-02) -----------------------------------------

  /// Die Rollen, die die KI traegt — aus der Engine (dort beim Start gesetzt).
  /// Ohne Startbesetzung ist die Liste leer; dann wirkt die Verstaerker-KI
  /// ehrlich gar nicht (kein Pruefer) und der Ersatz liefert fest.
  List<Rolle> get kiRollen => engine.teamRollenFuerKi;

  /// Die KI-WIRKUNG fuer die Analyse-Karte (Reifegrad, Tempo, Nacharbeit,
  /// Kosten). Ohne Abo ein klarer Nullzustand.
  KiWirkung get kiWirkung => KiWirkung.ausTeam(teamFuerAnalyse);

  /// Der Durchsatz-Verlauf (Menschen vs. KI) ueber die Projektzeit.
  List<KiDurchsatzPunkt> kiDurchsatz({int? bisTag}) =>
      KiDurchsatz.reihe(teamFuerAnalyse, bisTag: bisTag);

  /// Baut das [Team] aus den gewaehlten Rollen und dem KI-Abo der Engine —
  /// die gemeinsame Grundlage der KI-Analyse. Ohne Wahl ist die Besetzung
  /// leer, das Team rechnet dann nur die KI (bzw. nichts).
  Team get teamFuerAnalyse => Team(
        mitglieder: [
          for (final r in engine.teamRollenFuerKi)
            Mitglied(rolle: r, eintrittTag: 0),
        ],
        projektTage: projektTage,
        ki: engine.kiAbo,
        kiGeliefertePunkte: engine.s.kiGeliefertePunkte,
      );
}
