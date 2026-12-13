// Kapazitaet — die eine Zahl, die den Druck erzeugt.
//
// WARUM DIESES MODUL EXISTIERT
//
// Vorher stand die Kapazitaet hart im Code: 3.2 P pro Arbeitstag, also
// 32 P je 10-Tage-Sprint. Das war keine Entscheidung, sondern ein
// Rest. GEMESSEN (2026-09-27) ergab sie einen Backlog von 95 P gegen
// 288 P Kapazitaet in 90 Tagen — der Backlog war nach drei von neun
// Sprints leer. Danach passierte nichts mehr: keine Arbeit, kein
// Termin, der reissen konnte, kein Druck. Und der Kunde verlangte
// 47 P von 95 P — die andere Haelfte war fuer die Termine folgenlos.
//
// Die Grundsituation eines echten Projekts ist das Gegenteil: es ist
// MEHR zu tun, als in die Zeit passt. Der Spieler muss entscheiden,
// was liegenbleibt — und diese Entscheidung muss ihn etwas kosten.
//
// DESHALB: Die Kapazitaet wird nicht gesetzt, sondern ABGELEITET. Sie
// ist der Quotient aus dem Auftrag und der Zeit, die der Kunde gibt.
// Damit ist die Aussage "es passt nicht alles" nicht behauptet,
// sondern gerechnet.
//
// SIM-01: rein deterministisch, keine Zufallswerte.

import 'ki.dart';
import 'kunde.dart';
import 'maschinen_backlog.dart';
import 'projektart.dart';
import 'team.dart';
import 'vertrag.dart';

/// TW-BRUECKE: die TAGESKAPAZITAET aus einer GEWAEHLTEN Besetzung ableiten.
///
/// WARUM DIESE FUNKTION EXISTIERT
///   Bis hierher war die Sprint-Kapazitaet eine feste Zahl
///   ([SprintPlan.kapazitaetProTag] = 3.2 P/Tag) und damit unabhaengig
///   davon, WER im Team sitzt. Die Teamwahl war reine Anzeige — ein
///   versteckter Schwierigkeitsregler, der nichts bewirkte. Genau die
///   Kernlektion des Spiels („billig ist teuer") fiel damit aus: eine
///   billige Besetzung kostete Geld, aber sie lieferte genauso viel.
///
///   Diese Funktion schliesst die Luecke: sie leitet aus der Rollenliste
///   eine ehrliche TAGESLEISTUNG (Punkte/Tag) ab — und zwar ueber [Team],
///   [Mitglied] und [Einarbeitung]. Ein Neueinsteiger bringt anfangs nur
///   seinen [Einarbeitung.leistungsAnteil], wer geht, leistet danach
///   nichts mehr. Die Aufwaermphase wird also mitgerechnet, nicht
///   behauptet.
///
/// DETERMINISMUS (SIM-01): kein Wuerfel, keine Zeitabhaengigkeit. Dieselbe
/// Rollenliste ergibt immer dieselbe Zahl — reine Ableitung.
///
/// [rollen] sind die gewaehlten Rollen (flach, mit Wiederholungen).
/// [projektTage] ist die geplante Projektzeit (bestimmt Verweildauer).
/// [abTag] ist der Tag, AB dem gemittelt wird — Standard 0 (Projektstart).
///   Wer die Aufwaermphase ausklammern will, mittelt ab dem Ende der
///   laengsten Einarbeitung.
///
/// Rueckgabe ist die durchschnittliche echte Tagesleistung in Punkten.
/// Eine leere Besetzung leistet 0 — das ist ehrlich, nicht ein Fehler.
double teamKapazitaetProTag(
  List<Rolle> rollen, {
  int projektTage = 90,
  int abTag = 0,
}) {
  if (rollen.isEmpty) return 0;
  final team = Team(
    mitglieder: [
      for (final r in rollen) Teamkatalog.besetzung(r, projektTage),
    ],
    projektTage: projektTage,
  );
  // Der Mittelungszeitraum beginnt am Tag [abTag] und laeuft bis zum
  // Projektende. Wir summieren die echte Tagesleistung ueber ALLE Tage
  // des Zeitraums — so wirkt die Einarbeitung als echter Abzug, statt
  // sich in einem Punktwert aufzuheben.
  final von = abTag.clamp(0, projektTage);
  final bis = projektTage;
  final tageImFenster = bis - von;
  if (tageImFenster <= 0) return team.nennLeistung / projektTage;
  var summe = 0.0;
  for (var t = von; t < bis; t++) {
    summe += team.leistungAmTag(t);
  }
  return summe / tageImFenster;
}

/// KI-BRUECKE (KI-01): die TAGESKAPAZITAET MIT dem KI-Beitrag.
///
/// WARUM EINE EIGENE FUNKTION STATT EINES PARAMETERS
///   Die bestehende [teamKapazitaetProTag] bleibt unveraendert und liefert
///   weiter die reine TEAM-Leistung. Diese Funktion ergaenzt sie um die KI
///   — additiv, gedeckelt und deterministisch. So hat der Aufrufer die
///   Wahl, ob er die Menschen allein oder das Gespann rechnen will, ohne
///   dass alte Rechnungen sich still veraendern.
///
/// Der KI-Beitrag kommt aus [KiLeistung.leistungProTag] und ist dort bereits
/// auf die Obergrenze der Projektart gedeckelt. Ohne Abo (Stufe 0) ist er
/// exakt 0 — die Funktion liefert dann dieselbe Zahl wie
/// [teamKapazitaetProTag]. Kein Wuerfel, keine Zeit (SIM-01).
double kapazitaetMitKi(
  List<Rolle> rollen, {
  required KiAbo? ki,
  Projektart art = Projektart.software,
  int projektTage = 90,
  int abTag = 0,
  double geliefertePunkte = 0,
}) {
  final menschen = teamKapazitaetProTag(
    rollen,
    projektTage: projektTage,
    abTag: abTag,
  );
  if (ki == null || !ki.istAktiv) return menschen;
  final beitrag = KiLeistung.leistungProTag(
    ausrichtung: ki.ausrichtung,
    stufe: ki.stufe,
    rollen: rollen,
    geliefertePunkte: geliefertePunkte,
    art: art,
  );
  return menschen + beitrag;
}

/// Wie stark die Zeit ausgelastet sein soll.
///
/// Das ist der eigentliche Balance-Knopf — und er ist bewusst ein
/// VERHAELTNIS, keine Punktzahl. [zielAuslastung] = 0.85 heisst: der
/// Auftrag passt in die Zeit, aber nur mit 15 % Luft. Wer die Luft
/// verbraucht (weil er Umfang liegen laesst oder Huerden ihn treffen),
/// reisst den Termin.
enum Auslastung {
  /// Der Auftrag passt bequem. Kaum Druck — der Kunde ist zufrieden,
  /// aber es gibt nichts zu entscheiden.
  bequem(0.55),

  /// Der Auftrag passt mit Luft fuer Fehler. Spuerbar, aber haltbar.
  /// Das ist der Zielbereich: man kann es schaffen, wenn man plant.
  spuerbar(0.75),

  /// Es ist mehr zu tun, als in die Zeit passt. Der Spieler MUSS
  /// etwas liegen lassen — und muss es dem Kunden erklaeren.
  eng(0.95),

  /// Unmoeglich. Kein Spiel, sondern eine Rechnung.
  unmoeglich(1.15);

  const Auslastung(this.ziel);

  final double ziel;
}

/// Die Kapazitaets-Regel.
///
/// Sie beantwortet EINE Frage: wie viele Punkte darf ein Sprint kosten,
/// damit der Kunde mit den Terminen zufrieden wird — und zwar knapp,
/// nicht bequem?
class Kapazitaet {
  /// Punkte pro ARBEITSTAG. Der Grundwert des Spiels.
  ///
  /// GEMESSEN (2026-09-27): 3.2 P/Tag ergaben 32 P je Sprint und einen
  /// viermal zu kleinen Druck. Die Ableitung hier ersetzt den harten
  /// Wert: aus Auftrag und Zeit folgt, wie viel an einem Tag passen
  /// MUSS, damit es aufgeht.
  static const double punkteProTag = 3.2;

  /// Die Standard-Zielauslastung. Sie ist die Grundsituation, die der
  /// Auftrag herstellen soll: es passt — gerade so.
  static const Auslastung standard = Auslastung.eng;

  /// Wie viele Punkte muss ein Sprint liefern, damit der [auftrag] bis
  /// zu seinem Endtermin in [projektTage] erfuellt ist?
  ///
  /// Das ist die Rueckwaertsrechnung, die den Druck erzeugt. Sie ist
  /// bewusst so gebaut, dass sie den GANZEN Auftrag auf die GANZE Zeit
  /// verteilt — nicht einen Teil.
  static double bedarfProTag(Auftrag auftrag, int projektTage) {
    if (projektTage <= 0) return 0;
    return auftrag.auftragsPunkte / projektTage;
  }

  /// Wie viele Punkte darf ein Tag leisten, um die Zielauslastung zu
  /// treffen? Das ist die Zahl, die den Schwierigkeitsgrad festlegt.
  static double sollProTag(
    Auftrag auftrag,
    int projektTage, {
    Auslastung auslastung = standard,
  }) {
    return bedarfProTag(auftrag, projektTage) / auslastung.ziel;
  }

  /// Erreicht der Spieler die Zielauslastung mit dem ueblichen Tagessoll
  /// ([punkteProTag])? Wenn nein, ist das Projekt mit diesem Auftrag
  /// nicht zu halten — und der Auftrag ist falsch, nicht der Spieler.
  static bool passt(
    Auftrag auftrag,
    int projektTage, {
    Auslastung auslastung = standard,
  }) {
    return sollProTag(auftrag, projektTage, auslastung: auslastung) >=
        punkteProTag;
  }

  /// Die erreichte Auslastung, wenn an jedem Tag [punkteProTag] geleistet
  /// wird. 1.0 = genau aufgegangen, > 1 = es reisst.
  static double erreichteAuslastung(Auftrag auftrag, int projektTage) {
    final bedarf = bedarfProTag(auftrag, projektTage);
    return bedarf / punkteProTag;
  }

  /// Die Empfehlung: welche Projektperiode ist fuer diesen Auftrag
  /// angemessen, wenn man [Auslastung.eng] anstrebt?
  ///
  /// Sie ist die Antwort auf die Frage "wie viel Zeit soll der Kunde
  /// geben?" — und sie macht die Perioden-Auswahl beim Start zu einer
  /// Entscheidung mit Konsequenz statt zu einer Geschmacksfrage.
  static int empfohleneTage(
    Auftrag auftrag, {
    Auslastung auslastung = standard,
  }) {
    final proTag = punkteProTag * auslastung.ziel;
    if (proTag <= 0) return Projektart.software.empfohleneTage;
    final tage = (auftrag.auftragsPunkte / proTag).round();
    return tage.clamp(30, 250);
  }

  /// Die Kapazitaet eines Sprints in Punkten. [sprintTage] ist die
  /// Laenge; die Punktzahl folgt aus dem Tagessoll.
  static double sprintKapazitaet(
    Auftrag auftrag,
    int projektTage, {
    int sprintTage = 10,
    Auslastung auslastung = standard,
  }) {
    return sollProTag(auftrag, projektTage, auslastung: auslastung) *
        sprintTage;
  }

  /// Ein Urteil in Worten — was der Spieler beim Start lesen soll.
  static String urteil(Auftrag auftrag, int projektTage) {
    final a = erreichteAuslastung(auftrag, projektTage);
    if (a <= Auslastung.bequem.ziel) {
      return 'Der Auftrag passt bequem in die Zeit. Zu bequem: '
          'es gibt kaum etwas zu entscheiden.';
    }
    if (a <= Auslastung.spuerbar.ziel) {
      return 'Der Auftrag passt spuerbar. Man muss planen, aber es '
          'ist zu schaffen.';
    }
    if (a <= Auslastung.eng.ziel) {
      return 'Es ist mehr zu tun, als in die Zeit passt. Ohne Streichen '
          'reisst ein Termin — der Kunde weiss das noch nicht.';
    }
    return 'Der Auftrag passt nicht in die Zeit. So kann er nicht '
        'zugesagt werden.';
  }

  /// Die Punkte, die der Auftrag insgesamt verlangt — als Vergleichswert
  /// zum Backlog. Wenn der Auftrag deutlich kleiner ist als der Backlog,
  /// kann der Spieler den Rest liegen lassen, ohne etwas zu riskieren.
  static double abdeckung(Auftrag auftrag, Projektart art) {
    final gesamt = BacklogQuelle.gesamtPunkte(art);
    if (gesamt == 0) return 1;
    return auftrag.auftragsPunkte / gesamt;
  }
}
