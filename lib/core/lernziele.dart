import 'huerden.dart';
import 'glossar.dart';
import 'vorhersage.dart';
// LRN-01: Der Lernziel-Katalog — was das Spiel lehren will.
//
// WARUM ein eigener Katalog in CODE und nicht nur eine Markdown-Datei:
// Die Anforderung LRN-01 verlangt, dass JEDES Lernziel mit einer Mechanik,
// einer Situation, einer Kennzahl und einer Prüffrage verknüpft ist. Eine
// reine Prosa-Datei kann man nicht testen. Hier steht das Modell, aus dem
// kampagnen-Stationen (MEC-04), Nachbesprechungen (LRN-04) und der
// Wissenscheck (LRN-05) ihre Ziele beziehen.
//
// Der zugehoerige Test (test/unit/lernziele_test.dart) erzwingt:
//   * jedes Lernziel hat mindestens eine Mechanik und eine Prueffrage,
//   * jede genannte Mechanik existiert wirklich im Spiel (kein Wunschdenken),
//   * die Kennzahl ist eine der erklaerten Kennzahlen.
//
// SIM-01: reine Konstanten, kein Random, kein DateTime.

/// Ein Lernziel aus Betriebswirtschaft oder agiler Projektarbeit.
class Lernziel {
  /// Stabile Kennung, z. B. `LZ-01`. Wird in Stationen und Berichten zitiert.
  final String id;

  /// Ein Satz, der das Ziel beschreibt, z. B. „unterscheidet Gewinn und
  /// Liquiditaet".
  final String titel;

  /// Die Mechanik(en) im Spiel, an denen das Ziel erfahrbar wird. Jeder
  /// Eintrag MUSS einer echten Mechanik entsprechen (siehe [Mechanik]).
  final List<Mechanik> mechaniken;

  /// Die Spielsituation, in der das Ziel auftaucht (fuer Stationen/MEC-04).
  final String situation;

  /// Die Kennzahl, an der der Lernende den Effekt abliest.
  final Kennzahl kennzahl;

  /// Die Prueffrage fuer den Wissenscheck (LRN-05). Immer eine Frage.
  final String prueffrage;

  const Lernziel({
    required this.id,
    required this.titel,
    required this.mechaniken,
    required this.situation,
    required this.kennzahl,
    required this.prueffrage,
  });
}

/// Die Mechaniken, die das Spiel heute (oder nach dem Review-5-Umbau) hat.
///
/// Bewusst eine geschlossene Aufzaehlung: der Test prueft, dass jedes
/// Lernziel sich auf eine dieser Mechaniken beruft. Erfindet jemand ein
/// Lernziel mit einer Mechanik, die es nicht gibt, wird der Test rot —
/// genau das ist der Sinn von LRN-01.
enum Mechanik {
  teamBesetzung, // Teamwahl bestimmt Personalkosten (OEK-02)
  kapazitaet, // Kapazitaet aus Team und Einarbeitung (MEC-05)
  sprintPlanung, // Planning-Poker, Story-Zuschnitt (MEC-01)
  lieferungAbnahme, // Sprint-Lieferung, Review mit dem Kunden (MEC-01)
  rechnungZahlung, // Forderung, Zahlungsziel, Zahlungseingang (OEK-03)
  angebotKalkulation, // Aufwand x Satz + Marge, Festpreisrisiko (OEK-07)
  vertragsart, // Festpreis / Aufwand / Mischung (OEK-07/OEK-08)
  technischeSchuld, // Tech-Debt kostet Geschwindigkeit, kein Zins (OEK-05)
  investition, // Anlagegut, Abschreibung, ROI (OEK-10)
  finanzierung, // Kredit, Darlehen, Investor (OEK-06)
  kostenrechnung, // Fix/variabel, Kosten je Punkt, Break-even (OEK-09)
  liquiditaet, // Kasse, Reichweite, Zahlungsfaehigkeit (OEK-04)
  qualitaet, // Qualitaet senkt Nacharbeit und Huerden (OEK-12)
  reputation, // Ruf bringt mehr und groessere Angebote (OEK-12)
  huerden, // unerwartete Stoerungen mit Lektion (LRN-08)
  reviewNachbereitung, // Nachbesprechung mit Ursachenkette (LRN-04)
}

/// Die Kennzahlen, die im Spiel erklaert sind (siehe kennzahl_info.dart).
/// Die Lernziel-Pruefung bindet nur an diese.
enum Kennzahl {
  kasse,
  forderungen,
  ergebnis,
  eigenkapital,
  deckungsbeitrag,
  kapazitaet,
  qualitaet,
  reputation,
  firmenwert,
  reichweiteTage;

  /// Lesbarer deutscher Anzeigename für UI-Karten (keine rohen camelCase-IDs).
  String get bezeichnung => switch (this) {
        Kennzahl.kasse => 'Kassenbestand',
        Kennzahl.forderungen => 'Offene Forderungen',
        Kennzahl.ergebnis => 'Projektergebnis',
        Kennzahl.eigenkapital => 'Eigenkapital',
        Kennzahl.deckungsbeitrag => 'Deckungsbeitrag',
        Kennzahl.kapazitaet => 'Sprint-Kapazität',
        Kennzahl.qualitaet => 'Produktqualität',
        Kennzahl.reputation => 'Reputation',
        Kennzahl.firmenwert => 'Firmenwert',
        Kennzahl.reichweiteTage => 'Liquiditäts-Reichweite (Tage)',
      };
}

/// Der vollstaendige Lernziel-Katalog (rund 14 Ziele, LRN-01).
class LernzielKatalog {
  static const List<Lernziel> alle = [
    Lernziel(
      id: 'LZ-01',
      titel: 'unterscheidet Gewinn und Liquiditaet',
      mechaniken: [Mechanik.liquiditaet, Mechanik.rechnungZahlung],
      situation: 'Ein profitabler Sprint, aber die Kasse ist leer.',
      kennzahl: Kennzahl.reichweiteTage,
      prueffrage: 'Warum kann ein Unternehmen mit Gewinn zahlungsunfaehig '
          'werden?',
    ),
    Lernziel(
      id: 'LZ-02',
      titel: 'kalkuliert ein Angebot mit Risikoaufschlag',
      mechaniken: [Mechanik.angebotKalkulation, Mechanik.vertragsart],
      situation: 'Vor dem Projektstart ein Angebot abgeben.',
      kennzahl: Kennzahl.deckungsbeitrag,
      prueffrage: 'Welche Bestandteile hat ein Angebotspreis?',
    ),
    Lernziel(
      id: 'LZ-03',
      titel: 'erklaert, warum Ueberstunden teuer sind',
      mechaniken: [Mechanik.kapazitaet, Mechanik.qualitaet],
      situation: 'Verzug droht, das Team koennte Ueberstunden machen.',
      kennzahl: Kennzahl.qualitaet,
      prueffrage: 'Was kostet eine Stunde Ueberstunde wirklich?',
    ),
    Lernziel(
      id: 'LZ-04',
      titel: 'versteht, warum billig einstellen teuer ist',
      mechaniken: [Mechanik.teamBesetzung, Mechanik.kapazitaet],
      situation: 'Senior gegen zwei Juniors tauschen.',
      kennzahl: Kennzahl.kapazitaet,
      prueffrage: 'Warum ist ein Junior nicht einfach ein billigerer Senior?',
    ),
    Lernziel(
      id: 'LZ-05',
      titel: 'trennt Aufwand und Auszahlung',
      mechaniken: [Mechanik.investition, Mechanik.kostenrechnung],
      situation: 'Ein CI-Server wird gekauft und ueber Jahre genutzt.',
      kennzahl: Kennzahl.ergebnis,
      prueffrage: 'Warum senkt ein Kauf nicht sofort das Monatsergebnis?',
    ),
    Lernziel(
      id: 'LZ-06',
      titel: 'unterscheidet Eigen- und Fremdkapital',
      mechaniken: [Mechanik.finanzierung],
      situation: 'Kredit, Darlehen oder Investor waehlen.',
      kennzahl: Kennzahl.eigenkapital,
      prueffrage: 'Was kostet Fremdkapital, was kostet Eigenkapital?',
    ),
    Lernziel(
      id: 'LZ-07',
      titel: 'erkennt das Festpreisrisiko',
      mechaniken: [
        Mechanik.vertragsart,
        Mechanik.angebotKalkulation,
        Mechanik.sprintPlanung,
      ],
      situation: 'Festpreis vereinbaren, dann aendert der Kunde.',
      kennzahl: Kennzahl.deckungsbeitrag,
      prueffrage: 'Wer traegt beim Festpreis das Risiko von Mehrarbeit?',
    ),
    Lernziel(
      id: 'LZ-08',
      titel: 'versteht technische Schuld als Geschwindigkeitsverlust',
      mechaniken: [Mechanik.technischeSchuld, Mechanik.qualitaet],
      situation: 'Unter Zeitdruck schnell und schmutzig bauen.',
      kennzahl: Kennzahl.kapazitaet,
      prueffrage: 'Warum ist technische Schuld keine finanzielle Schuld?',
    ),
    Lernziel(
      id: 'LZ-09',
      titel: 'rechnet den Break-even aus',
      mechaniken: [Mechanik.kostenrechnung, Mechanik.angebotKalkulation],
      situation: 'Ab welchem Tag deckt das Projekt seine Fixkosten?',
      kennzahl: Kennzahl.deckungsbeitrag,
      prueffrage: 'Was bedeutet Break-even in Tagen?',
    ),
    Lernziel(
      id: 'LZ-10',
      titel: 'plant die Liquiditaet voraus',
      mechaniken: [Mechanik.liquiditaet, Mechanik.rechnungZahlung],
      situation: 'Monatsende: Gehaelter und Miete sind faellig.',
      kennzahl: Kennzahl.reichweiteTage,
      prueffrage: 'Wie viele Tage reicht die Kasse noch?',
    ),
    Lernziel(
      id: 'LZ-11',
      titel: 'nutzt Qualitaet als Investition in die Zukunft',
      mechaniken: [Mechanik.qualitaet, Mechanik.huerden],
      situation: 'Refactoring statt neuer Features.',
      kennzahl: Kennzahl.qualitaet,
      prueffrage: 'Wie zahlt sich gepflegter Code spaeter aus?',
    ),
    Lernziel(
      id: 'LZ-12',
      titel: 'versteht den Wert von Reputation',
      mechaniken: [Mechanik.reputation, Mechanik.angebotKalkulation],
      situation: 'Ein Kunde vergibt den naechsten Auftrag.',
      kennzahl: Kennzahl.reputation,
      prueffrage: 'Was bringt ein guter Ruf konkret?',
    ),
    Lernziel(
      id: 'LZ-13',
      titel: 'lernt aus einer Huerde statt sie nur zu erleiden',
      mechaniken: [
        Mechanik.huerden,
        Mechanik.reviewNachbereitung,
        Mechanik.lieferungAbnahme,
      ],
      situation: 'Eine Anforderung aendert sich mitten im Sprint.',
      kennzahl: Kennzahl.deckungsbeitrag,
      prueffrage: 'Was haette die Huerde verhindert oder verkleinert?',
    ),
    Lernziel(
      id: 'LZ-14',
      titel: 'zieht Ursachen bis zur Buchung nach',
      mechaniken: [Mechanik.reviewNachbereitung, Mechanik.kostenrechnung],
      situation: 'Nachbesprechung am Sprintende.',
      kennzahl: Kennzahl.ergebnis,
      prueffrage: 'Welche Entscheidung hat dieses Ergebnis verursacht?',
    ),
  ];

  /// Alle Lernziele einer Kennzahl (fuer den Wissenscheck je Kennzahl).
  static List<Lernziel> fuerKennzahl(Kennzahl k) =>
      alle.where((l) => l.kennzahl == k).toList();

  /// Alle Lernziele, die an einer Mechanik haengen (fuer MEC-04-Stationen).
  static List<Lernziel> fuerMechanik(Mechanik m) =>
      alle.where((l) => l.mechaniken.contains(m)).toList();

  /// Nachschlagen ueber die Kennung.
  static Lernziel? nachId(String id) {
    for (final l in alle) {
      if (l.id == id) return l;
    }
    return null;
  }
}

/// LRN-02 (Review 5): Die ERKLAERSCHICHT des Modells — das Glossar.
///
/// Die Lernziele sagen, WAS man lernen soll; das Glossar sagt, WAS die
/// Begriffe bedeuten. Beides gehoert zusammen und liegt deshalb hier.
List<GlossarEintrag> get glossar => Glossar.alle;

/// LRN-04 (Review 5): Die MECHANIK hinter einer Kosten-Gruppe des Reports.
///
/// Die Nachbesprechung soll nicht nur sagen, WAS teuer war, sondern WARUM.
/// Dazu gehoert die Mechanik, die den Posten erklaert — und damit die
/// Lernziele, aus denen der Spieler die Lektion zieht.
const Map<String, Mechanik> gruppenMechanik = {
  'Hürden': Mechanik.huerden,
  'Scrum-Zeremonien': Mechanik.sprintPlanung,
  'Übersprungene Zeremonien': Mechanik.sprintPlanung,
  'Planning-Aufwand': Mechanik.sprintPlanung,
  'Fixkosten': Mechanik.kostenrechnung,
  'Personalkosten': Mechanik.teamBesetzung,
  'Miete': Mechanik.kostenrechnung,
  'KI-Abo': Mechanik.kostenrechnung,
  'Zinsen': Mechanik.finanzierung,
  'Finanzierung': Mechanik.finanzierung,
  'Review-Aufwand': Mechanik.qualitaet,
  'Rückrufe': Mechanik.qualitaet,
  'CI-Ausfälle': Mechanik.qualitaet,
  'Security': Mechanik.qualitaet,
  'Bug-Behebungen': Mechanik.qualitaet,
  'Alt-Bugs': Mechanik.qualitaet,
  'Tech-Debt': Mechanik.technischeSchuld,
  'Refactoring': Mechanik.technischeSchuld,
  'Team-Regeln': Mechanik.teamBesetzung,
  'Merges': Mechanik.lieferungAbnahme,
  'Auftragseingänge': Mechanik.lieferungAbnahme,
  'Großaufträge': Mechanik.reputation,
  'Verzug': Mechanik.huerden,
};

/// LRN-04: Die Lernziele zu einer Kosten-Gruppe des Reports.
///
/// Leer, wenn die Gruppe keiner Mechanik zugeordnet ist — dann wird auch
/// nichts behauptet.
List<Lernziel> fuerKostenGruppe(String gruppe) {
  final m = gruppenMechanik[gruppe];
  return m == null ? const [] : LernzielKatalog.fuerMechanik(m);
}

/// LRN-08 (Review 5): Die MECHANIK hinter einer Huerden-Art.
///
/// Eine Huerde soll nicht nur stoeren, sondern etwas LEHREN. Diese Zuordnung
/// verbindet die Huerde mit dem Lernziel, das sie erklaert — damit die
/// Lektion nicht im Text steht, sondern an der Lernschicht haengt.
const Map<HuerdenArt, Mechanik> huerdenMechanik = {
  HuerdenArt.unklareSpezifikation: Mechanik.sprintPlanung,
  HuerdenArt.wechselndeAnforderung: Mechanik.vertragsart,
  HuerdenArt.widerspruch: Mechanik.huerden,
  HuerdenArt.kundenGedaechtnis: Mechanik.vertragsart,
  HuerdenArt.umbau: Mechanik.teamBesetzung,
  HuerdenArt.plattformwechsel: Mechanik.technischeSchuld,
  HuerdenArt.hardwareAusfall: Mechanik.huerden,
  HuerdenArt.systemLangsam: Mechanik.technischeSchuld,
  HuerdenArt.datenverlust: Mechanik.qualitaet,
  HuerdenArt.qualitaetsAudit: Mechanik.qualitaet,
};

/// LRN-08: Die Lernziele zu einer Huerden-Art.
///
/// Leer, wenn die Art keiner Mechanik zugeordnet ist — dann wird auch nichts
/// behauptet.
List<Lernziel> fuerHuerde(HuerdenArt art) {
  final m = huerdenMechanik[art];
  return m == null ? const [] : LernzielKatalog.fuerMechanik(m);
}

/// LRN-03: Die Vorhersage-Frage zu einer Huerde — AN DER LERNSCHICHT.
///
/// Die Frage selbst kommt aus dem Modell ([VorhersageKatalog.fuerHuerde]);
/// hier bekommt sie die Lernziele, die sie prueft. Eine Vorhersage ohne
/// Lernziel waere eine Quizfrage ohne Lehre — deshalb wird sie gebunden,
/// nicht nur erzeugt. Die Bindung ist der Grund, warum dieses Modul das
/// Vorhersage-Modul importiert (wie beim Glossar).
Vorhersage vorhersageFuerHuerde(Huerde h) =>
    VorhersageKatalog.fuerHuerde(h).mitLernzielen(
      [for (final z in fuerHuerde(h.art)) z.id],
    );
