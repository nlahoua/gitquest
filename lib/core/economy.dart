// Commit & Co. — Wirtschafts-Engine (Core-Layer)
// SIM-01 (deterministisch), SIM-02 (Hauptbuch), SIM-03 (Anti-Gaming), SIM-05 (Ereignisse)
// Keine UI-Abhaengigkeit. Reiner Dart.

import 'dart:collection';
import 'dart:math';

import 'code_raetsel_katalog.dart';
import 'code_review.dart';
import 'entscheidung.dart';
import 'geldfolgen.dart';
import 'git_flow.dart';
import 'ki.dart';
import 'projektart.dart';
import 'vertrag.dart';

part 'economy_teil_engine.dart';

enum EventType {
  featureMerged,
  bugFixed,
  bugAged,
  reviewDone,
  reverted,
  ciRed,
  release,
  techDebt,
  securityAlarm,
  bigOrder,
  refactoring, // SIM-03: tilgt Tech-Debt (Gegenmittel zum Schuldenaufbau)
}

class SimEvent {
  final int day;
  final EventType type;
  final String title;
  final int size;
  const SimEvent(this.day, this.type, this.title, this.size);
}

/// #121: Die Kategorie einer Buchung — die STABILE Kennung einer Buchungsart.
///
/// Vorher wurde die Art einer Buchung aus dem Anzeigetext abgeleitet
/// (`cause.startsWith('Huerde: ')`, `cause.contains('Fixkosten')`). Das war
/// anfaellig: wer den Anzeigetext einer Huerde aendert, aendert ploetzlich
/// die Kennzahl. Die Kategorie trennt beides: [LedgerEntry.cause] bleibt
/// reiner ANZEIGETEXT, die Kategorie traegt die Bedeutung.
///
/// Die Aufzaehlung deckt ALLE Faelle ab, die die Engine heute bucht. Sie ist
/// der einzige Ort, an dem die Bedeutung einer Buchung steht.
enum LedgerArt {
  merge, // geleistete Arbeit: KEIN Geld mehr, nur Fortschritt (OEK-01)
  abnahme, // OEK-01: EINNAHME — Kunde nimmt Meilenstein/Release ab
  huerde, // unerwartete Stoerung (Ray Dawson)
  zeremonie, // gehaltene Scrum-Zeremonie (Kosten Teamzeit)
  zeremonieAusgelassen, // ausgelassene Zeremonie (Feuerloeschen)
  personal, // OEK-02: taegliche Personalkosten aus der BESETZUNG
  miete, // OEK-02: taeglicher Mietblock (unabhaengig von der Besetzung)
  fixkosten, // Altbestand: pauschaler Miete+Gehaelter-Block (vor OEK-02)
  kiBetrieb, // KI-01: taegliche Kosten des KI-Abos (eigene Zeile)
  zins, // Tech-Debt-Zins
  bugBehoben, // Bug geschlossen (Aufwand ohne Einnahme, OEK-01/OEK-12)
  altBug, // gealterter Bug (Rueckstellung: Aufwand ohne Geldabfluss)
  altBugZahlung, // spaeter Fix der Rueckstellung (Geld ohne Erloes)
  gewaehrleistung, // OEK-11: Fehler nach der Abnahme (Aufwand MIT Geld, ohne Einnahme)
  review, // Review-Aufwand (Arbeit ohne Grundlage/Ueberstunden/Ballast)
  reviewSchaetzung, // Preis der ungenauen Schaetzung im Review
  planning, // Planning-Aufwand
  rueckruf, // Revert/Rueckruf
  ciRot, // CI-Ausfall
  release, // Release-Bonus
  techDebt, // Aufnahme von Tech-Debt (kein Geldfluss)
  refactoring, // Tilgung von Tech-Debt (kein Geldfluss)
  security, // Security-Alarm / Pflicht-Audit
  grossauftrag, // Sondereinnahme
  verzug, // Release-Verschiebung (kein Geldfluss)
  entscheidung, // Spielerwahl mit Trade-off (Spaß-Strategie 1)
  teamRegel, // SD-01: taegliche Wirkung der Team-Regeln (Merge/Bug/Review)
  // OEK-06 (Review 5): Finanzierung — eigene Arten, damit ein Darlehen NICHT
  // als Gewinn und eine Tilgung NICHT als Aufwand zaehlt (Geld ohne Erfolg).
  kredit, // Darlehensaufnahme: Geld in die Kasse, Verbindlichkeit auf
  tilgung, // Darlehenstilgung: Geld aus der Kasse, Verbindlichkeit ab
  // OEK-10 (Review 5): AKTIVIERUNG und ABSCHREIBUNG einer Investition.
  aktivierung, // Anschaffung eines Anlageguts: Geld aus der Kasse, aber
  //              KEIN Aufwand — das Gut steht als Anlagevermoegen in der
  //              Bilanz und belastet das Ergebnis erst ueber die Nutzung.
  abschreibung, // Der Nutzungsanteil des Anlageguts: Aufwand OHNE Geldabfluss
  //               (der Aufwand verteilt sich ueber die Nutzungsdauer).
  // OEK-15 (Review 5): KUNDE und WETTBEWERB mit GELDFOLGEN. Vier eigene
  // Arten, weil beide Richtungen etwas anderes bedeuten und in der GuV
  // getrennt erscheinen sollen — wie kredit/tilgung (OEK-06).
  kundenbonus, // der Kunde zahlt MEHR (Anerkennung): Ertrag MIT Geld
  einbehalt, // der Kunde behaelt ein (Laune): Ertragsminderung MIT Geld
  marktbonus, // zuerst am Markt: Ertrag MIT Geld
  preisdruck, // der Rivale war zuerst: Ertragsminderung MIT Geld
  reviewBonus, // CR-05: Code-Raetsel richtig geloest (Ertrag, Geldzufluss)
}

/// SD-01: Die TAGESWIRKUNG der Team-Regeln — was die geltende Haltung des
/// Teams an EINEM Tag bewegt.
///
/// Bewusst ein eigener, kleiner Typ in der Engine-Schicht statt des vollen
/// [TeamRegelsatz]: er entkoppelt die Buchhaltung von der Regel-Domaene
/// (kein Import-Zyklus) und traegt genau die Felder, die `_book` braucht —
/// plus eine fertige Formelzeile fuer das Hauptbuch.
class TeamTagesWirkung {
  final double kapital;
  final double qualitaet;
  final double reputation;
  final int bugs;

  /// OEK-05 (Review 5): Die Wirkung auf die TECHNISCHE Schuld (Kennzahl) —
  /// nicht auf die Finanzschuld.
  final double techDebt;

  /// Die Erklaerformel fuer das Hauptbuch — nennt die wirkenden Regeln.
  final String formel;

  const TeamTagesWirkung({
    this.kapital = 0,
    this.qualitaet = 0,
    this.reputation = 0,
    this.bugs = 0,
    this.techDebt = 0,
    this.formel = '',
  });

  /// Wirkt die Regel an diesem Tag ueberhaupt? (Alle Deltas 0 = Nein.)
  bool get hatWirkung =>
      kapital != 0 ||
      qualitaet != 0 ||
      reputation != 0 ||
      bugs != 0 ||
      techDebt != 0;
}

class LedgerEntry {
  final int day;
  final String cause;
  final String formula;
  final double amount;
  final double capitalAfter;

  /// #121: Die Kategorie — die BELASTBARE Kennung der Buchungsart. Sie ist
  /// die einzige Quelle fuer Auswertungen; [cause] dient nur der Anzeige.
  final LedgerArt art;

  /// DAR-04 (Review 5): Die bekannten ZWISCHENSCHRITTE der Herkunft — die
  /// Glieder der Ursachenkette ZWISCHEN Ausloeser ([cause]) und Rechnung
  /// ([formula]). Sie werden nicht erfunden: der Buchende traegt hier nur ein,
  /// was das Modell wirklich weiss (z. B. den Qualitaets-Daempfer einer
  /// Huerde). Bleibt die Liste leer, faellt die Kette auf Ausloeser/Formel/
  /// Betrag zurueck (`BuchungsKette.aus`).
  final List<String> kette;

  const LedgerEntry(
    this.day,
    this.cause,
    this.formula,
    this.amount,
    this.capitalAfter, {
    this.art = LedgerArt.merge,
    this.kette = const [],
  });

  Map<String, Object?> toJson() => {
        'day': day,
        'cause': cause,
        'formula': formula,
        'amount': amount,
        'capitalAfter': capitalAfter,
        'art': art.name,
        if (kette.isNotEmpty) 'kette': kette,
      };

  static LedgerEntry? fromJson(Map<String, Object?> json) {
    final day = json['day'] is num ? (json['day'] as num).toInt() : null;
    final amount =
        json['amount'] is num ? (json['amount'] as num).toDouble() : null;
    final capitalAfter = json['capitalAfter'] is num
        ? (json['capitalAfter'] as num).toDouble()
        : null;
    if (day == null || amount == null || capitalAfter == null) return null;
    final artName = json['art']?.toString();
    final art = LedgerArt.values.firstWhere(
      (a) => a.name == artName,
      orElse: () => LedgerArt.merge,
    );
    final ketteRoh = json['kette'];
    final kette =
        ketteRoh is List ? [for (final k in ketteRoh) '$k'] : const <String>[];
    return LedgerEntry(
      day,
      json['cause']?.toString() ?? '',
      json['formula']?.toString() ?? '',
      amount,
      capitalAfter,
      art: art,
      kette: kette,
    );
  }
}

/// OEK-03 (Review 5): Die WIRKUNG EINER BUCHUNGSART auf KASSE und ERGEBNIS.
///
/// DAS PROBLEM
///   Bis hierher gab es EINEN Topf: `capital`. Er war gleichzeitig die Kasse
///   (Geld, das wirklich da ist) UND das Ergebnis (Erfolg der Periode). Eine
///   Bank-Einzahlung, ein Kredit oder eine Rueckstellung verfaelschten damit
///   den Erfolg — obwohl sie kein Geschaeftsergebnis sind.
///
/// DIE LOESUNG
///   Jede Buchungsart traegt zwei Schalter: [kasse] (bewegt sie echtes Geld?)
///   und [erfolg] (zaehlt sie im Ergebnis?). Beide sind GETRENNT und
///   ausdruecklich — eine Buchung kann Geld bewegen, ohne Erfolg zu sein
///   (Kreditaufnahme), oder Erfolg sein, ohne Geld zu bewegen (Rueckstellung,
///   Abschreibung).
///
/// WARUM ALS DATEN UND NICHT ALS `switch` IM CODE
///   So ist die Zuordnung EINE Tabelle, die man lesen, testen und im
///   Modell-Dokument (`docs/oekonomie/modell.md`) widerspiegeln kann. Ein
///   Wechsel der Bilanzpolitik ist eine Zeile hier, kein Suchen im Rechenwerk.
class Buchungswirkung {
  /// Bewegt diese Buchungsart echtes Geld (Kasse)?
  final bool kasse;

  /// Zaehlt diese Buchungsart im ERGEBNIS (Erfolgsrechnung)?
  final bool erfolg;

  const Buchungswirkung({this.kasse = true, this.erfolg = true});

  /// Reine Erfolgsbuchung: Erfolg ja, Kasse nein (z. B. Rueckstellung).
  const Buchungswirkung.erfolgOhneKasse()
      : kasse = false,
        erfolg = true;

  /// Reine Geldbewegung: Kasse ja, Erfolg nein (z. B. Kredit, Tilgung).
  const Buchungswirkung.geldOhneErfolg()
      : kasse = true,
        erfolg = false;

  /// Weder Geld noch Erfolg (rein informative/abgeleitete Buchung).
  const Buchungswirkung.nurHinweis()
      : kasse = false,
        erfolg = false;
}

/// OEK-03/OEK-05/OEK-11 (Review 5): Die Wirkung JEDER Buchungsart.
///
/// EINE Tabelle als einzige Wahrheit. Die Begruendung je Zeile steht im
/// Modell-Dokument (`docs/oekonomie/modell.md`, Abschnitt 2). Kurz:
///   * Erloese/Aufwaende des Betriebs: bewegen Geld UND zaehlen im Erfolg.
///   * Kreditaufnahme/Tilgung: bewegen Geld, sind aber KEIN Erfolg
///     (OEK-05 — technische Schuld ist keine Finanzschuld mehr).
///   * Rueckstellungen (altBug): Erfolg (Aufwand), aber (noch) kein
///     Geldabfluss (OEK-11).
const Map<LedgerArt, Buchungswirkung> buchungswirkung = {
  // OEK-01 (Review 5): Die EINZIGE regulaere Betriebseinnahme. Ein Merge ist
  // die gelieferte UND vom Kunden abgenommene Leistung — genau das, was der
  // Vertrag bezahlt. Der fruehere Kalender-Erloes (Launch-Bonus beim Release)
  // zahlte dagegen fuer den Wochenrhythmus, nicht fuer Arbeit; er ist raus.
  LedgerArt.merge: Buchungswirkung(),
  // OEK-01: Eine EIGENE Abnahme-Buchung (Meilenstein/Beta/Demo). Sie ist die
  // zweite, ereignisgebundene Einnahmequelle — ohne Kalender-Bezug.
  LedgerArt.abnahme: Buchungswirkung(),
  LedgerArt.huerde: Buchungswirkung(), // unerwarteter Aufwand
  LedgerArt.zeremonie: Buchungswirkung(), // Teamzeit-Aufwand
  LedgerArt.zeremonieAusgelassen: Buchungswirkung(), // entgangene Ersparnis
  // OEK-02: Die taeglichen Personalkosten kommen aus der BESETZUNG
  // (Rollen x Anwesenheit) — nicht mehr aus einem Pauschalblock.
  LedgerArt.personal: Buchungswirkung(),
  // OEK-02: Der Mietblock ist besetzungsunabhaengig (Bueros, Werkzeug).
  LedgerArt.miete: Buchungswirkung(),
  LedgerArt.fixkosten: Buchungswirkung(), // Altbestand (vor OEK-02)
  LedgerArt.kiBetrieb: Buchungswirkung(), // KI-Abo-Kosten
  LedgerArt.zins: Buchungswirkung(), // Zinsaufwand
  // OEK-01/OEK-12: Ein Bugfix ist GEWAEHRLEISTUNG — Aufwand ohne Einnahme.
  LedgerArt.bugBehoben: Buchungswirkung.nurHinweis(),
  // OEK-11: Ein gealterter Bug ist eine RUECKSTELLUNG — Aufwand im Erfolg,
  // aber noch kein Geldabfluss. Deshalb ausdruecklich OHNE Kassenwirkung.
  LedgerArt.altBug: Buchungswirkung.erfolgOhneKasse(),
  // OEK-11: Der SPAETE Fix der Rueckstellung — jetzt verlaesst das Geld die
  // Kasse, aber der Aufwand wurde bereits gebucht. Deshalb Geld OHNE Erfolg.
  LedgerArt.altBugZahlung: Buchungswirkung.geldOhneErfolg(),
  // OEK-11: Ein Fehler NACH der Abnahme ist GEWAEHRLEISTUNG — ein echter
  // Aufwand (Erfolg) UND ein echter Geldabfluss. Nur so bleibt die Bilanz
  // ausgeglichen, wenn ein SPAETER Fix mehr kostet als die gebildete
  // Rueckstellung: den Aufpreis traegt der Erfolg, nicht die Rueckstellung.
  LedgerArt.gewaehrleistung: Buchungswirkung(),
  LedgerArt.review: Buchungswirkung(), // Arbeitsaufwand
  LedgerArt.reviewSchaetzung: Buchungswirkung(), // Aufwand ungenauer Schaetzung
  LedgerArt.planning: Buchungswirkung(), // Planungsaufwand
  LedgerArt.rueckruf: Buchungswirkung(), // Revert kostet Geld und Erfolg
  LedgerArt.ciRot: Buchungswirkung(), // Ausfall kostet Geld und Erfolg
  // OEK-01/OEK-12: Das Release ist ein EREIGNIS (Szene/Ticker), keine
  // Geldbuchung. Der fruehere Launch-Bonus war der Kalender-Hebel.
  LedgerArt.release: Buchungswirkung.nurHinweis(),
  // OEK-05: Tech-Debt ist KEINE Finanzschuld — die Aufnahme bewegt kein
  // Geld und ist kein Erfolg; sie ist reine Kennzahl-Fortschreibung.
  LedgerArt.techDebt: Buchungswirkung.nurHinweis(),
  // Refactoring tilgt die Kennzahl (kein Geld) und ist kein Erfolg.
  LedgerArt.refactoring: Buchungswirkung.nurHinweis(),
  LedgerArt.security: Buchungswirkung(), // Pflicht-Audit kostet
  LedgerArt.grossauftrag: Buchungswirkung(), // Sondereinnahme
  LedgerArt.verzug: Buchungswirkung.nurHinweis(), // kein Geldfluss
  LedgerArt.entscheidung: Buchungswirkung(), // Spielerwahl mit Trade-off
  LedgerArt.teamRegel: Buchungswirkung(), // Tageswirkung der Team-Regeln
  // OEK-06: Finanzierung bewegt GELD, ist aber KEIN Erfolg — ein Darlehen
  // ist kein Gewinn, eine Tilgung kein Aufwand. Genau darum ist die Bilanz
  // mit einer Aufnahme ausgeglichen (Aktiva wie Passiva wachsen).
  LedgerArt.kredit: Buchungswirkung.geldOhneErfolg(),
  LedgerArt.tilgung: Buchungswirkung.geldOhneErfolg(),
  // OEK-10: Eine Investition wird AKTIVIERT — das Geld verlaesst die Kasse,
  // aber der Betrag ist KEIN Aufwand: er steht als Anlagevermoegen in der
  // Bilanz und wird erst ueber die Nutzungsdauer abgeschrieben.
  LedgerArt.aktivierung: Buchungswirkung.geldOhneErfolg(),
  // OEK-10: Die Abschreibung ist der Aufwand OHNE Geldabfluss — der Anteil
  // des Anlageguts, der in dieser Periode verbraucht ist.
  LedgerArt.abschreibung: Buchungswirkung.erfolgOhneKasse(),
  // OEK-15: Kunde und Wettbewerb bewegen ECHTES Geld und zaehlen im Erfolg.
  // Ein Kundenbonus/Markt-Bonus ist ein Erloes, ein Einbehalt/Preis-Druck
  // eine Erloesminderung — in beiden Faellen dieselbe Buchungsmechanik
  // (Kasse + Erfolg), nur das Vorzeichen unterscheidet.
  LedgerArt.kundenbonus: Buchungswirkung(),
  LedgerArt.einbehalt: Buchungswirkung(),
  LedgerArt.marktbonus: Buchungswirkung(),
  LedgerArt.preisdruck: Buchungswirkung(),
  // CR-05: Ein geloestes Code-Raetsel bringt einen Bonus — echtes Geld UND
  // Ertrag (wie ein kleiner Auftrag, nur aus Lernen statt aus Lieferung).
  LedgerArt.reviewBonus: Buchungswirkung(),
};

/// Die Wirkung einer Buchungsart — [Buchungswirkung] aus der Tabelle, mit
/// sicherem Rueckfall (unbekannte Art = voll wirksam), damit eine neue
/// Aufzaehlung nie still zu einer Nullbuchung wird.
Buchungswirkung wirkungVon(LedgerArt art) =>
    buchungswirkung[art] ?? const Buchungswirkung();

/// OEK-10 (Review 5): Die NUTZUNGSDAUER einer Investition in Tagen.
///
/// Ein Anlagegut verteilt seinen Aufwand ueber diese Zeit — statt sofort das
/// Ergebnis zu belasten. Eine Stelle, ein Wert (SIM-01): dieselbe Dauer fuer
/// alle Arten, damit Kosten und Wirkung nachrechenbar bleiben.
const int abschreibungNutzungsdauerTage = 30;

/// OEK-10: Die bis [tag] FAELLIGE Abschreibung aller aktivierten
/// Investitionen — rein aus dem Hauptbuch abgeleitet.
///
/// WARUM OHNE EIGENE ZUSTANDSLISTE:
///   Anschaffungstag und Anschaffungswert stehen als [LedgerArt.aktivierung]
///   ohnehin im Hauptbuch. Eine zweite Liste im Speicher koennte nach einem
///   Neustart veralten; die Ableitung aus denselben Buchungen kann das nicht.
///   Linear: pro Tag faellt `Kosten / Nutzungsdauer` an, hoechstens die Kosten.
double abschreibungFaellig(
  List<LedgerEntry> buchungen,
  int tag, {
  int nutzungsdauerTage = abschreibungNutzungsdauerTage,
}) {
  if (nutzungsdauerTage <= 0) return 0;
  var faellig = 0.0;
  for (final b in buchungen) {
    if (b.art != LedgerArt.aktivierung) continue;
    final anschaffung = -b.amount; // Ausgabe ist negativ — Wert positiv.
    if (anschaffung <= 0) continue;
    final tagessatz = anschaffung / nutzungsdauerTage;
    final verstrichen = (tag - b.day).clamp(0, nutzungsdauerTage);
    faellig += (tagessatz * verstrichen).clamp(0.0, anschaffung);
  }
  return faellig;
}

/// OEK-10: Die bereits GEBUCHTE Abschreibung (Summe der Abschreibungen,
/// positiv gedreht) — der Gegenpart zu [abschreibungFaellig].
double abschreibungGebucht(List<LedgerEntry> buchungen) => -buchungen
    .where((b) => b.art == LedgerArt.abschreibung)
    .fold<double>(0, (a, b) => a + b.amount);

/// OEK-10: Das AKTIVIERTE Anlagevermoegen aus dem Hauptbuch — die
/// Anschaffungen ([LedgerArt.aktivierung]) minus ihre bereits gebuchte
/// Abschreibung. Genau der Wert, der in der Bilanz auf der Aktivseite steht.
double anlagevermoegenAus(List<LedgerEntry> buchungen) {
  var anschaffung = 0.0;
  for (final b in buchungen) {
    if (b.art == LedgerArt.aktivierung) anschaffung += -b.amount;
  }
  return anschaffung - abschreibungGebucht(buchungen);
}

/// GP-LOOP-11: Die drei Schwierigkeits-Stufen.
///
/// Sie sind keine Kosmetik: jede Stufe setzt Startkapital, Fixkosten/
/// Ertrag (ueber [Balancing]) und die Huerrendichte. Damit ist "leicht"
/// spuerbar grosszuegiger und "hart" spuerbar fordernder — messbar, nicht
/// nur behauptet.
enum Schwierigkeit {
  leicht(
      'Leicht',
      'Mehr Startkapital, niedrigere Fixkosten, mildere '
          'Hürden. Zum Kennenlernen und für den ersten Durchlauf.'),
  standard(
      'Standard',
      'Die abgestimmte Mitte: fordert, ohne zu '
          'überfordern. Der empfohlene Einstieg.'),
  hart(
      'Hart',
      'Wenig Startkapital, hohe Fixkosten, dichtere Hürden. '
          'Für erfahrene Spieler — Fehler tun hier wirklich weh.');

  const Schwierigkeit(this.bezeichnung, this.beschreibung);
  final String bezeichnung;
  final String beschreibung;
}

class Balancing {
  final double basisWert, qualitaetsGewicht, miniPrDeckel;

  /// #117: Tech-Debt-Zins als JAHRESZINS (Default 4 % p. a.). Die einzige
  /// Umrechnung auf einen Tagessatz steht in [EconomyEngine.closeDay]
  /// (Jahreszins / 365). Beim Entstehen der Schuld wird kein Zins vorab
  /// gebucht.
  final double techDebtZins;

  /// SIM-03: Nur Mini-PRs innerhalb dieses Zeitfensters (Tage) zaehlen als
  /// Serie. Ein Tag ohne Mini-Merge beendet die Serie. Damit ist die Serie
  /// zeitbasiert und nicht mehr durch Interleaving missbrauchbar.
  final int miniSerieFensterTage;

  /// SIM-01/05: Fixkosten je Tag (Miete, Gehaelter, Betrieb). Erzeugen das
  /// Insolvenzrisiko; ohne sie kann das Kapital nach dem letzten Event nie
  /// sinken.
  ///
  /// OEK-02 (Review 5): Das ist der ALTE Pauschalblock. Er gilt nur noch,
  /// wenn KEINE Besetzung gewaehlt ist (Rueckfall, siehe `closeDay`). Mit
  /// gewaehlter Besetzung kommen die Personalkosten aus den Rollen, und
  /// hier bleibt nur der MIETBLOCK ([mieteProTag]) uebrig.
  ///
  /// OEK-14/KALIBRIERUNG (Welle 39): Der Rueckfallblock war mit 460 EUR/Tag
  /// ZU NIEDRIG — gemessen mit `tool/messung_kalibrierung.dart` (dieselben
  /// 1008 Laeufe wie der B9-Guard): 460 -> **2,0 % Insolvenz** (das Spiel war
  /// spendabel, kein Ausgang war fordernd), 820 -> **16,3 %** (Zielband
  /// 15–25 %). Eine ECHTE Besetzung kostet 1254 EUR/Tag (Realistisch:
  /// Senior + 2 Junior = 1152 EUR Personal + 102 EUR Miete) und kaeme auf
  /// 58 % Insolvenz — der Rueckfall darf also nicht die volle Besetzung
  /// abbilden, aber auch nicht ein Drittel davon. 820 liegt in der Mitte und
  /// ist damit der ehrliche Tagessatz fuer den Pfad OHNE Teamwahl.
  final double tagesFixkosten;

  /// OEK-02 (Review 5): Der Mietblock je Tag — Bueros, Werkzeug, Betrieb.
  /// Besetzungs-UNABHAENGIG und damit die eine Fixkostengroesse, die auch
  /// bei leerem Team anfaellt. 120 EUR/Tag bei Ruf 50 (102 EUR nach dem
  /// Reputationsrabatt) — das ist der Betrieb, den jede Besetzung zahlt.
  final double mieteProTag;

  /// BALANCING-PASS 2026-10-02: Wie STARK die Reputation die Fixkosten
  /// senkt. Hohe Reputation = bessere Konditionen (Miete, Gehaelter,
  /// Einkauf), also niedrigere laufende Kosten. Faktor = 1 - reputationsErsparnis
  /// * (reputation/100). Bei 0.0 ist das Verhalten exakt wie vorher.
  /// "Qualitaet/Reputation muessen sich in Geld uebersetzen" (Ziel 2).
  final double fixkostenReputationsRabatt;

  /// BALANCING-PASS 2026-10-02: Zusaetzlicher Gewinn-Anteil, der an die
  /// Qualitaet gekoppelt ist. Der Merge-Ertrag waechst damit deutlich mit
  /// der Qualitaet, statt sie nur marginal zu belohnen. 0.0 = altes Verhalten.
  final double qualitaetsErtrag;

  /// BALANCING-PASS 2026-10-02: Multiplikator auf den Refactoring-Erloes.
  /// Refactoring tilgt Tech-Debt UND zahlt sich jetzt in Geld aus (Ziel 2),
  /// statt nur Schulden zu tilgen. 1.0 = altes Verhalten.
  final double refactoringErloes;

  /// BALANCING-PASS 2026-10-02: Reputations-Anteil auf den Grossauftrag.
  /// Die Sondereinnahme waechst mit dem Ruf — gute Arbeit bringt bessere
  /// Auftraege. 0.0 = altes Verhalten (nur Qualitaet zaehlte).
  final double grossauftragReputationsGewicht;

  /// BALANCING-PASS 2026-10-02: Wie stark eine hohe Codebasis den
  /// Qualitaetsverlust beim Mergen daempft. Eine gepflegte Codebasis nimmt
  /// Aenderungen besser auf; schlechter Code verrottet schneller. Der
  /// Merge-Qualitaetsaufbau wird mit dem Faktor
  /// (1 + qualitaetsErhalt * quality/100) verstärkt. Damit kann auch ein
  /// ausgewogener Spieler (Pragmatiker) eine mittlere Qualitaet HALTEN,
  /// statt nur "immer refactorn" als einzigen Ausweg zu haben (Ziel 2/3:
  /// gute Entscheidungen zahlen sich aus, ohne das Spiel zu entschaerfen).
  /// 0.0 = altes Verhalten.
  final double qualitaetsErhalt;

  /// BALANCING-PASS 2026-10-03: Wie stark SCHNELLES Mergen ("jetzt mergen",
  /// "ueberfliegen") die Codebasis VERROTTEN laesst.
  ///
  /// BEFUND (10.008 Simulationslaeufe, tool/simulation_10000.dart): Der
  /// geldorientierte Spieler (gierig) gewann 0,5 %, der Rusher 0,6 %, obwohl
  /// beide KAPITALMAXIMIEREND waehlen. Ursache war NICHT das Kapital, sondern
  /// die SIEG-BEDINGUNG: Sieg verlangt Kapital UND Qualitaet UND wenige Bugs
  /// UND genug Entscheidungen. Schnelles Mergen erfuellt Kapital/Entscheidungen
  /// (~98 %) und laesst Qualitaet UNTER dem Ziel 62 — nur die Bugs scheiterten
  /// fast immer (rusher 1 %). Der schnelle Weg war also eine Falle: er liefert
  /// kurzfristig Kapital, zerstoert aber die Basis (Bugs/Zuverlaessigkeit).
  ///
  /// KRITISCHE PRUEFUNG: `qualitaetsErhalt` (1.0) hebelte diesen Trade-off
  /// fast aus — bei hoher Qualitaet wuchs die Qualitaet trotz schnellem Mergen
  /// immer weiter (Rusher-Schnitt Q 90,5), die einzige verbleibende Bremse war
  /// der Bug-Fix (der Rusher sitzt aus, gierig meidet die -600 EUR-Option).
  /// Der Zug EINES Sprints ([entscheidung.dart]) hat auf die Engine keinen
  /// Einfluss — es gibt keine Tageskapazitaet, die Zeitkosten tun nichts.
  ///
  /// DESHALB ist der logisch richtige, kleine Hebel hier: ein KONSEQUENZ-Faktor
  /// auf den 1-Tages-Schnellzug "jetzt mergen". Er traegt zwei Risiken, die das
  /// Spiel ohnehin kennt (SIM-03 Tech-Debt, Revert):
  ///  - Tech-Debt: die Kosten der Nachtraeglichkeit (bugAged-Rueckstellung
  ///    size*180 und Alt-Bug-Eskalation size*360 sind bereits an `debt` der
  ///    Buchung gekoppelt, nicht an die Engine-Schuld) steigen.
  ///  - Reputation: der Ruf, der Fixkosten senkt, Grossauftraege und Merge
  ///    speist, waechst langsamer (der Ruf ist nachhaltiges Kapital).
  /// Damit ist der schnelle Weg eine ECHTE, aber RISKANTE Strategie: mehr
  /// Sofortgeld, aber duennere Marge in der Krise (jeder Bug kostet mehr, jeder
  /// Rufpunkt fehlt). 1.0 = kein zusaetzliches Risiko (altes Verhalten).
  final double schnellzugRisiko;

  /// Reputations-Gewinn des 1-Tages-Merges "jetzt mergen" (statt +4).
  final double schnellMergeReputation;

  /// Reputations-Verlust beim schnellen Review "ueberfliegen" (statt -1).
  final double schnellReviewReputation;

  /// SP-02: Qualitätsgewinn bei richtig gelöstem Code-Review.
  final double reviewQualitaetPlus;

  /// SP-02: Gibt an, ob Reviews einen direkten Bargeldbonus buchen.
  /// Standard: false (Wirkung im Projekt statt Bargeld).
  final bool reviewBargeldBonus;

  /// BALANCING-PASS 2026-10-02: Die FINALEN Defaults.
  ///
  /// Vorher: Fixkosten 220, keine Qualitaets-/Reputationskopplung, Ziele
  /// 50k/Q80/0 Bugs/12 Entscheidungen. Die Simulation zeigte damit:
  /// Insolvenz 50,5 %, Sieg 0,5 %, Perfektionist (56 %) schlechter als
  /// Rusher (48 %) — gutes Spiel wurde bestraft.
  ///
  /// Jetzt zahlen sich Qualitaet und Reputation spuerbar aus:
  ///  - [tagesFixkosten] 820 (das Spiel BLEIBT fordernd — hoehere Fixkosten,
  ///    nicht weichgezeichnet; die Insolvenzgrenze ist unveraendert),
  ///  - [fixkostenReputationsRabatt] 0.3 (guter Ruf senkt die Fixkosten bis 30 %),
  ///  - [qualitaetsErtrag] 2.5 (Merge-Ertrag waechst stark mit Qualitaet),
  ///  - [refactoringErloes] 1.0 (Refactoring zahlt sich in Geld aus),
  ///  - [grossauftragReputationsGewicht] 1.0 (gute Auftraege kommen mit dem Ruf),
  ///  - [qualitaetsErhalt] 1.0 (gepflegte Codebasis daempft Qualitaetsverlust).
  ///
  /// Belegt mit 1008 Laeufen (tool/simulation_1000.dart): Siegquote gutes
  /// Spiel 39,5 %, Insolvenz gesamt 15,3 %.
  ///
  /// KALIBRIERUNG 2026-10-15 (Welle 39, OEK-14): Nach dem Pass fiel die
  /// Insolvenzquote auf **2,0 %** — das Spiel war spendabel geworden (jede
  /// Lage war zu gewinnen), weil sich die taegliche Kostenbasis des
  /// Guard-Pfads nicht mitbewegt hat. Gemessen mit
  /// `tool/messung_kalibrierung.dart`: [tagesFixkosten] 820 stellt die
  /// 16,3 % Insolvenz bei 38,5 % Siegquote (gutes Spiel) wieder her — b10
  /// bleibt mit 48,9 % in seiner 50-%-Spanne, b12 ist unberuehrt (Team/KI).
  ///
  /// Der alte Zustand bleibt als `Balancing.alt()` reproduzierbar (Tests).
  ///
  /// BALANCING-PASS 2026-10-03 (Befund oben): Der 1-Tages-Schnellzug "jetzt
  /// mergen" ist jetzt RISKANT — er bringt weniger RUFPOLSTER
  /// ([schnellMergeReputation] 2 statt 4), verliert beim schnellen Review mehr
  /// Ruf ([schnellReviewReputation] -2 statt -1) und hinterlaesst einen
  /// Tech-Debt ([schnellzugRisiko] 4.5), der die Nacharbeit verteuert. Die
  /// Qualitaetsstrategen sind davon NICHT betroffen. Damit bleibt der schnelle
  /// Weg eine echte, aber riskante Strategie; ihr Erwartungswert wird bei
  /// mittlerem Ruf negativ (siehe tool/simulation_10000.dart, Instrumentierung
  /// `entscheidungGew`). Zielband: Siegquote gierig/rusher je 15-25 %.
  const Balancing({
    this.basisWert = 1000,
    this.qualitaetsGewicht = 0.4,
    this.miniPrDeckel = 0.35,
    this.techDebtZins = 0.04,
    this.miniSerieFensterTage = 3,
    this.tagesFixkosten = 820,
    this.mieteProTag = 120,
    this.fixkostenReputationsRabatt = 0.3,
    this.qualitaetsErtrag = 2.5,
    this.refactoringErloes = 1.0,
    this.grossauftragReputationsGewicht = 1.0,
    this.qualitaetsErhalt = 1.0,
    this.schnellzugRisiko = 4.5,
    this.schnellMergeReputation = 2,
    this.schnellReviewReputation = -2,
    this.reviewQualitaetPlus = 0.35,
    this.reviewBargeldBonus = false,
  });

  /// GP-LOOP-11: Drei Schwierigkeits-Stufen als fertige Presets.
  ///
  /// Sie unterscheiden sich in Genau DEN drei Hebeln, die das Review nennt:
  /// Startkapital, Fixkosten und Huerrendichte. Die Huerrendichte wird
  /// nicht hier, sondern ueber die Konfiguration der Huerden gesetzt —
  /// dieses Preset liefert nur das Balancing (Ertrag/Kosten/Zins).
  ///
  /// Die Fixkosten folgen demselben Verhaeltnis wie die Huerrendichte
  /// (0,7 / 1,0 / 1,4) um den abgestimmten Standardwert 820 EUR/Tag
  /// (KALIBRIERUNG 2026-10-15, OEK-14).
  ///
  /// `leicht` gibt mehr Luft (niedrigere Fixkosten, mehr Ertrag, milder
  /// Zins). `standard` ist die abgestimmte Mitte. `hart` ist fordernd:
  /// hoehere Fixkosten, weniger Ertrag, teurer Zins.
  const Balancing.leicht({
    this.basisWert = 1000,
    this.qualitaetsGewicht = 0.4,
    this.miniPrDeckel = 0.35,
    this.techDebtZins = 0.02,
    this.miniSerieFensterTage = 3,
    this.tagesFixkosten = 575,
    this.mieteProTag = 90,
    this.fixkostenReputationsRabatt = 0.35,
    this.qualitaetsErtrag = 3.2,
    this.refactoringErloes = 1.2,
    this.grossauftragReputationsGewicht = 1.2,
    this.qualitaetsErhalt = 1.2,
    this.schnellzugRisiko = 4.5,
    this.schnellMergeReputation = 2,
    this.schnellReviewReputation = -1,
    this.reviewQualitaetPlus = 0.3,
    this.reviewBargeldBonus = false,
  });

  const Balancing.hart({
    this.basisWert = 1000,
    this.qualitaetsGewicht = 0.4,
    this.miniPrDeckel = 0.35,
    this.techDebtZins = 0.07,
    this.miniSerieFensterTage = 3,
    this.tagesFixkosten = 1150,
    this.mieteProTag = 160,
    this.fixkostenReputationsRabatt = 0.25,
    this.qualitaetsErtrag = 2.0,
    this.refactoringErloes = 0.9,
    this.grossauftragReputationsGewicht = 0.8,
    this.qualitaetsErhalt = 0.8,
    this.schnellzugRisiko = 5.5,
    this.schnellMergeReputation = 2,
    this.schnellReviewReputation = -3,
    this.reviewQualitaetPlus = 0.15,
    this.reviewBargeldBonus = false,
  });

  /// GP-LOOP-11: Die drei Stufen als Enum-artige Wahl fuer die UI.
  static const Balancing standard = Balancing();

  /// GP-LOOP-11: Das Startkapital je Stufe — der zweite Hebel.
  static double startKapitalFuer(Schwierigkeit stufe) => switch (stufe) {
        Schwierigkeit.leicht => 15000,
        Schwierigkeit.standard => 10000,
        Schwierigkeit.hart => 6000,
      };

  /// GP-LOOP-11: Die Huerrendichte je Stufe (Anteil der regulaeren
  /// Huerden-Tage, relativ zum Standard). >1 = haeufiger.
  static double huerdenDichteFuer(Schwierigkeit stufe) => switch (stufe) {
        Schwierigkeit.leicht => 0.7,
        Schwierigkeit.standard => 1.0,
        Schwierigkeit.hart => 1.4,
      };

  /// GP-LOOP-11: Das Balancing je Stufe.
  static Balancing fuer(Schwierigkeit stufe) => switch (stufe) {
        Schwierigkeit.leicht => const Balancing.leicht(),
        Schwierigkeit.standard => const Balancing(),
        Schwierigkeit.hart => const Balancing.hart(),
      };

  /// Das Balancing VOR dem Pass 2026-10-02. Nur fuer Tests/Vergleiche:
  /// macht den alten Zielwert (siehe simulation_1000_report.txt) wieder
  /// herstellbar, ohne die neuen Defaults zu veraendern.
  const Balancing.alt({
    this.basisWert = 1000,
    this.qualitaetsGewicht = 0.4,
    this.miniPrDeckel = 0.35,
    this.techDebtZins = 0.04,
    this.miniSerieFensterTage = 3,
    this.tagesFixkosten = 220,
    this.mieteProTag = 60,
    this.fixkostenReputationsRabatt = 0.0,
    this.qualitaetsErtrag = 0.0,
    this.refactoringErloes = 1.0,
    this.grossauftragReputationsGewicht = 0.0,
    this.qualitaetsErhalt = 0.0,
    this.schnellzugRisiko = 4.5,
    this.schnellMergeReputation = 4,
    this.schnellReviewReputation = -1,
    this.reviewQualitaetPlus = 0.0,
    this.reviewBargeldBonus = true,
  });

  /// Die Fixkosten eines Tages UNTER Beruecksichtigung der Reputation.
  /// Eine gut beleumundete Firma zahlt weniger (bessere Konditionen).
  double fixkostenBei(double reputation) =>
      tagesFixkosten * (1 - fixkostenReputationsRabatt * (reputation / 100));

  /// Qualitaets-Gewinn-Anteil fuer Merge-Erloese. Bei 0.0 unveraendert.
  double qualitaetsBonus(double quality) =>
      1 + qualitaetsErtrag * (quality / 100);

  /// Die Kosten der Nachtraeglichkeit, die der 1-Tages-Schnellzug "jetzt
  /// mergen" hinterlaesst: gealterte Bugs ([bugAged], size*180) und eskalierte
  /// Alt-Bugs (size*360) werden mit [schnellzugRisiko] teurer. Damit ist der
  /// schnelle Weg RISKANT, statt nur kurzfristig lukrativ. 1.0 = altes Verhalten.
  double schnellzugKosten(double basis) => basis * schnellzugRisiko;

  /// Qualitaets-Zuwachs eines Merges, verstaerkt durch eine gepflegte
  /// Codebasis ([qualitaetsErhalt]).
  double mergeQualitaetsZuwachs(double quality, bool isMini) {
    final basis = isMini ? 0.2 : 1.5;
    return basis * (1 + qualitaetsErhalt * (quality / 100));
  }
}

/// #102: Der Spielzustand ist nach aussen nur LESBAR. Veraendert wird er
/// ausschliesslich ueber `EconomyEngine.apply()` bzw. die expliziten
/// Test-Setter (`setzeFuerTest`), nicht durch direktes Feld-Schreiben.
class EngineState {
  // Private Felder + oeffentliche Getter: die UI kann den Spielstand nicht
  // mehr versehentlich manipulieren.
  double _capital, _reputation, _quality, _debt;

  /// OEK-05 (Review 5): Die TECHNISCHE SCHULD — bewusst getrennt von der
  /// FINANZSCHULD ([_debt]).
  ///
  /// WARUM GETRENNT:
  ///   Technische Schuld ist kein geliehener Euro. Sie kostet GESCHWINDIGKEIT
  ///   und Qualitaet, aber sie macht niemanden zahlungsunfaehig und traegt
  ///   keinen Zins. Vorher lief sie unter `_debt` — dadurch erschien sie als
  ///   Bankschuld, verzinste sich (4 % p. a.) und trieb das Unternehmen in die
  ///   Insolvenz. Das war oekonomisch falsch (OEK-05/OEK-12).
  ///
  ///   `_debt` bleibt die ECHTE Finanzschuld (Kredit mit Zins, wirkt auf
  ///   Eigenkapital und Insolvenz). `_techDebt` ist eine reine Kennzahl: sie
  ///   waechst durch schnelles Mergeverhalten, ausgelassene Retros und
  ///   Portierungen und sinkt nur durch Refactoring.
  double _techDebt = 0;
  int _openBugs, _merged, _reverted, _reviews;
  bool _ciGreen;

  /// Huerden: Zahl der unerwarteten Ereignisse und die dadurch verlorenen
  /// Arbeitstage. Sie sind der Gegenpol zur geplanten Geschwindigkeit.
  int _huerden = 0;
  int _verloreneTage = 0;
  bool _blockiert = false;

  /// Release-Verzug: die Summe aller Tage, um die Huerden das Release
  /// verschoben haben. [_projektTage] ist die tatsaechliche Periode
  /// (geplant + Verzug) — daran haengen Sprints und Kalender.
  int _releaseVerzug = 0;
  int _projektTage = 90;

  /// Spaß-Strategie 1: Die getroffenen Entscheidungen (OptionsIds) in
  /// Reihenfolge. Sie sind kein Geldbetrag, gehoeren aber zum Spielstand —
  /// das Progression-Modul wertet sie aus.
  final List<String> _entscheidungen = [];

  /// KI-01: Die Summe der bisher gebuchten KI-Abo-Kosten. Eigene Kennzahl,
  /// kein reiner Hauptbuchbetrag — die einzelne Buchung laeuft ueber
  /// [LedgerArt.kiBetrieb].
  double _kiKostenGesamt = 0;

  /// KI-02: Die von der KI BISHER GELIEFERTEN Punkte — die Grundlage der
  /// KI-REIFUNG.
  ///
  /// WARUM DIESE KENNZAHL DIE ENTSCHEIDENDE LUECKE SCHLIESST:
  ///   [KiLeistung.reife] reift ueber GELIEFERTE PUNKTE, nicht ueber Zeit.
  ///   Bis hierher reichte die UI diesen Wert aber immer als 0 herein — die
  ///   KI blieb damit fuer immer "frisch", ihr Reifegrad stets 0. Sichtbar
  ///   war das an NICHTS, weil der Wert nirgends fortgeschrieben wurde.
  ///   Diese Kennzahl fuehrt den echten Punktestand der KI mit, sodass ein
  ///   spaeterer [KiLeistung.reife]-Aufruf einen ECHTEN Reifegrad ergibt.
  double _kiGeliefertePunkte = 0;

  /// KI-02: Die von der KI an EINEM Tag tatsaechlich gelieferten Punkte —
  /// die Tagesleistung, die in den Durchsatz eingeht.
  ///
  /// Sie ist bewusst eine TAGESGROESSE (nicht die Summe): so kann die
  /// Analyse den GESCHWINDIGKEITS-Beitrag der KI je Tag zeigen, ohne ihn
  /// aus dem kumulierten Stand zurueckrechnen zu muessen.
  double _kiLeistungProTag = 0;

  /// #119: Summe der durch ausgelassene Zeremonien gesparten Teamzeit.
  /// Bewusst KEIN Hauptbuchbetrag (sonst erschiene die Ersparnis als
  /// Einnahme), sondern eine eigene Kennzahl fuer die Anzeige.
  double _zeremonienErsparnis = 0;

  /// SD-08: Der DAUERHAFTE Fixkosten-Nachlass aus einer Scope-Kuerzung.
  ///
  /// WARUM DIESE KENNZAHL:
  ///   „Scope kuerzen" soll nicht nur ein paar Tage anhaengen, sondern den
  ///   Umfang WIRKLICH streichen — und damit die laufenden Fixkosten fuer
  ///   den REST des Projekts senken. Ohne ein Feld, das den Nachlass traegt,
  ///   verpuffte die Wirkung am Tag der Rettung: `closeDay` bucht die
  ///   Fixkosten jeden Tag neu aus [Balancing.tagesFixkosten] und wuesste von
  ///   der Kuerzung nichts. Der Nachlass ist ein JAHRES-/PROJEKT-DAUERWERT
  ///   (EUR/Tag) und wird jeden Tag vom Fixkostenblock abgezogen.
  double _fixkostenNachlass = 0;

  /// #121: Die Titel der eingetretenen Huerden — in Reihenfolge. Sie sind
  /// KEIN Geldbetrag und gehoeren deshalb nicht ins Hauptbuch; vorher wurden
  /// sie aus den Buchungstexten rekonstruiert (`cause.startsWith('Huerde: ')`),
  /// was den Anzeigetext zur Kennzahl machte.
  final List<String> _huerdenTitel = [];

  /// GF-02: Das Ereignisprotokoll — jedes verarbeitete Signal und jede
  /// Git-Flow-Aktion in Reihenfolge. `GitFlow.aus` baut daraus den Graphen;
  /// der Verlauf ist DIE Quelle fuer den Versionsverlauf (keine zweite
  /// Wahrheit aus Zaehlern).
  final List<GitFlowEreignis> _repoVerlauf = [];

  EngineState({
    double capital = 10000,
    double reputation = 50,
    double quality = 60,
    double debt = 0,
    int openBugs = 0,
    int merged = 0,
    int reverted = 0,
    int reviews = 0,
    bool ciGreen = true,
    int projektTage = 90,
    double zeremonienErsparnis = 0,
  })  : _capital = capital,
        _reputation = reputation,
        _quality = quality,
        _debt = debt,
        _openBugs = openBugs,
        _merged = merged,
        _reverted = reverted,
        _reviews = reviews,
        _ciGreen = ciGreen,
        _projektTage = projektTage,
        _zeremonienErsparnis = zeremonienErsparnis;

  /// SD-08: Der dauerhafte Fixkosten-Nachlass in EUR/Tag (nur lesbar).
  double get fixkostenNachlass => _fixkostenNachlass;

  /// #121: Titel der eingetretenen Huerden (nur lesbar).
  List<String> get huerdenTitel => UnmodifiableListView(_huerdenTitel);

  /// #121: Engine-internes Anhaengen eines Huerden-Titels.
  void ergaenzeHuerdenTitel(String titel) => _huerdenTitel.add(titel);

  /// GF-02: Das Ereignisprotokoll (nur lesbar).
  List<GitFlowEreignis> get repoVerlauf => UnmodifiableListView(_repoVerlauf);

  /// GF-02: Haengt ein verarbeitetes Signal oder eine Aktion an den Verlauf.
  void ergaenzeRepoVerlauf(GitFlowEreignis e) => _repoVerlauf.add(e);

  double get capital => _capital;
  double get reputation => _reputation;
  double get quality => _quality;
  double get debt => _debt;

  /// OEK-05: Die technische Schuld als reine Kennzahl (kein Zins, keine
  /// Insolvenzwirkung). Nur lesbar — veraendert wird sie ueber
  /// [setzeFuerEngine].
  double get techDebt => _techDebt;
  int get openBugs => _openBugs;
  int get merged => _merged;
  int get reverted => _reverted;
  int get reviews => _reviews;
  bool get ciGreen => _ciGreen;

  /// Zahl der bisher eingetretenen Huerden.
  int get huerden => _huerden;

  /// Arbeitstage, die durch Huerden verloren gingen.
  int get verloreneTage => _verloreneTage;

  /// True, wenn eine schwere Huerde den aktuellen Arbeitstag blockiert.
  bool get blockiert => _blockiert;

  /// Tage, um die Huerden das Release bisher verschoben haben.
  int get releaseVerzug => _releaseVerzug;

  /// Die tatsaechliche Projektperiode in Tagen (geplant + Verzug).
  int get projektTage => _projektTage;

  /// #119: Durch ausgelassene Zeremonien gesparte Teamzeit (Kennzahl).
  double get zeremonienErsparnis => _zeremonienErsparnis;

  /// SD-08: Setzt den dauerhaften Fixkosten-Nachlass (EUR/Tag). Nur die
  /// Engine/der Aufrufer der Rettung darf ihn erhoehen; ein negativer Wert
  /// wird abgewiesen (er wuerde die Fixkosten erhoehen).
  void setzeFixkostenNachlass(double wert) {
    if (wert < 0) return;
    _fixkostenNachlass = wert;
  }

  /// KI-01: Die Summe der bisher gebuchten KI-Abo-Kosten (nur lesbar).
  double get kiKostenGesamt => _kiKostenGesamt;

  /// KI-02: Die von der KI bisher GELIEFERTEN Punkte (nur lesbar).
  ///
  /// Der Input fuer [KiLeistung.reife] — ohne ihn kann die KI nie reifen.
  double get kiGeliefertePunkte => _kiGeliefertePunkte;

  /// KI-02: Die KI-Tagesleistung des letzten Arbeitstags (nur lesbar).
  double get kiLeistungProTag => _kiLeistungProTag;

  /// KI-02: Der Reifegrad der KI (0..1) aus den bisher gelieferten Punkten.
  ///
  /// Reine Durchreiche auf [KiLeistung.reife] — eine Wahrheit, kein zweiter
  /// Rechenweg. Ohne Abo/ohne Punkte ist er 0.
  double kiReifegrad(int stufe) => KiLeistung.reife(_kiGeliefertePunkte, stufe);

  /// Spaß-Strategie 1: Die IDs der getroffenen Entscheidungen (nur lesbar).
  List<String> get entscheidungen => UnmodifiableListView(_entscheidungen);

  /// Engine-internes Anhaengen einer getroffenen Entscheidung.
  void ergaenzeEntscheidung(String optionsId) => _entscheidungen.add(optionsId);

  /// Zahl der getroffenen Entscheidungen — die Messzahl des Nordsterns
  /// ("mindestens eine Entscheidung pro Woche").
  int get entscheidungenAnzahl => _entscheidungen.length;

  /// Nur die Engine darf den Zustand veraendern (SIM-02, Kapselung, #102).
  void setzeFuerEngine({
    double? capital,
    double? reputation,
    double? quality,
    double? debt,
    double? techDebt,
    int? openBugs,
    int? merged,
    int? reverted,
    int? reviews,
    bool? ciGreen,
    int? huerden,
    int? verloreneTage,
    bool? blockiert,
    int? releaseVerzug,
    int? projektTage,
    double? zeremonienErsparnis,
    double? fixkostenNachlass,
    double? kiKostenGesamt,
    double? kiGeliefertePunkte,
    double? kiLeistungProTag,
    List<String>? huerdenTitel,
    List<GitFlowEreignis>? repoVerlauf,
  }) {
    if (huerdenTitel != null) {
      _huerdenTitel
        ..clear()
        ..addAll(huerdenTitel);
    }
    if (repoVerlauf != null) {
      _repoVerlauf
        ..clear()
        ..addAll(repoVerlauf);
    }
    if (capital != null) _capital = capital;
    if (reputation != null) _reputation = reputation;
    if (quality != null) _quality = quality;
    if (debt != null) _debt = debt;
    if (techDebt != null) _techDebt = techDebt;
    if (openBugs != null) _openBugs = openBugs;
    if (merged != null) _merged = merged;
    if (reverted != null) _reverted = reverted;
    if (reviews != null) _reviews = reviews;
    if (ciGreen != null) _ciGreen = ciGreen;
    if (huerden != null) _huerden = huerden;
    if (verloreneTage != null) _verloreneTage = verloreneTage;
    if (blockiert != null) _blockiert = blockiert;
    if (releaseVerzug != null) _releaseVerzug = releaseVerzug;
    if (projektTage != null) _projektTage = projektTage;
    if (zeremonienErsparnis != null) _zeremonienErsparnis = zeremonienErsparnis;
    if (fixkostenNachlass != null && fixkostenNachlass >= 0) {
      _fixkostenNachlass = fixkostenNachlass;
    }
    if (kiKostenGesamt != null) _kiKostenGesamt = kiKostenGesamt;
    if (kiGeliefertePunkte != null) _kiGeliefertePunkte = kiGeliefertePunkte;
    if (kiLeistungProTag != null) _kiLeistungProTag = kiLeistungProTag;
  }

  /// OEK-04 (Review 5): ZAHLUNGSUNFAEHIGKEIT (§ 17 InsO) — die KASSE ist
  /// leer: faellige Zahlungen koennen nicht mehr bedient werden.
  ///
  /// WARUM GETRENNT VON DER UEBERSCHULDUNG:
  ///   Ein Unternehmen kann zahlungsunfaehig sein, obwohl rechnerisch noch
  ///   Vermoegen da ist (das Geld steckt in offenen Forderungen) — und es kann
  ///   ueberschuldet sein, obwohl noch Geld in der Kasse liegt. Beides sind
  ///   EIGENSTAENDIGE Insolvenztatbestaende; sie duerfen nicht zu einer Zahl
  ///   verschmelzen.
  bool get zahlungsunfaehig => _capital <= 0;

  /// OEK-04: UEBERSCHULDUNG (§ 19 InsO) — das Vermoegen deckt die Schulden
  /// nicht mehr (Eigenkapital <= 0), auch wenn die Kasse noch gefuellt ist.
  bool get ueberschuldet => eigenkapital <= 0;

  /// Der Insolvenztatbestand: EINER der beiden Gruende genuegt (§ 17 ODER
  /// § 19). Die Wirkung ist bitgleich zum frueheren Einzelwert
  /// (`kapital - schulden <= 0`), damit alle bestehenden Gates gueltig bleiben.
  bool get insolvent => zahlungsunfaehig || ueberschuldet;

  /// OEK-04: Welcher Grund die Insolvenz ausloest — fuer die Anzeige.
  /// `null` heisst: nicht insolvent.
  String? get insolvenzgrund {
    if (zahlungsunfaehig && ueberschuldet) {
      return 'Zahlungsunfaehigkeit und Ueberschuldung';
    }
    if (zahlungsunfaehig) return 'Zahlungsunfaehigkeit (\u00a7 17 InsO)';
    if (ueberschuldet) return 'Ueberschuldung (\u00a7 19 InsO)';
    return null;
  }

  /// Eigenkapital. Bewusst NICHT auf 0 begrenzt: negatives Eigenkapital ist
  /// die entscheidende Warnung und darf nicht hinter der 0 verschwinden.
  double get eigenkapital => _capital - _debt;

  /// OEK-03 (Review 5): Das ERGEBNIS der Periode — der Erfolg, getrennt von
  /// der Kasse.
  ///
  /// WARUM NICHT EINFACH `capital`:
  ///   `capital` ist die KASSE: jedes Geld, das ein- oder ausgeht (auch ein
  ///   Kredit, auch eine Tilgung). Das Ergebnis dagegen zaehlt NUR
  ///   erfolgswirksame Buchungen. Eine Kreditaufnahme erhoeht die Kasse,
  ///   aber nicht das Ergebnis; eine Rueckstellung mindert das Ergebnis,
  ///   aber (noch) nicht die Kasse.
  ///
  /// Die Summe wird aus den Buchungswirkungen der [LedgerEntry]-Kategorien
  /// gebildet (siehe [buchungswirkung]) — eine Quelle, kein zweiter
  /// Rechenweg. Ohne Buchungen ist das Ergebnis 0.
  double ergebnisAus(List<LedgerEntry> ledger) => ledger
      .where((e) => wirkungVon(e.art).erfolg)
      .fold<double>(0, (a, e) => a + e.amount);

  /// Firmenwert als Gesundheitssignal. Ein negatives Eigenkapital schlaegt
  /// jetzt durch, statt bei 0 EUR zu verschwinden (#93).
  double get firmenwert => eigenkapital + _reputation * 400 + _quality * 250;
}
