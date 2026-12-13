// OEK-09 (Review 5) + DAR-02: Die FIRMENAKTE — Kostenrechnung, GuV, Bilanz
// und Kapitalfluss aus EINER Quelle (dem Hauptbuch).
//
// WARUM EIN EIGENES MODUL:
//   Der Abschluss-Report (abschluss.dart) gruppierte die Buchungen schon nach
//   ihrer Art — aber nur fuer die ANZEIGE, und die Zuordnung lag privat darin.
//   Fuer ein Wirtschaftsspiel fehlt die zweite Haelfte: die BUCHHALTUNG.
//     * die Kostenrechnung (Fixkosten vs. variable Kosten, Kosten je Punkt),
//     * die Gewinn-und-Verlust-Rechnung (Ertraege gegen Aufwendungen),
//     * der Kapitalfluss (welche Buchung hat wirklich Geld bewegt),
//     * die Bilanz (Aktiva = Passiva).
//
//   Alle vier lesen DIESELBEN Buchungen und DIESELBE Gruppenzuordnung. Es gibt
//   keinen zweiten Rechenweg — genau dafuer steht [gruppeVon] hier und nicht
//   mehr privat in abschluss.dart.
//
// DIE BILANZ UND IHRE EHRLICHE GRENZE (OEK-03):
//   Aktiva  = Kasse.
//   Passiva = Eigenkapital + Verbindlichkeiten (Schulden + Rueckstellungen).
//   Der Test prueft die Ausgeglichenheit. Sie haelt, solange die Schulden sich
//   nicht AUSSERHALB des Hauptbuchs aendern — eine Kreditaufnahme ist heute
//   kein Buchungssatz, sondern ein direktes Setzen (OEK-06 offen). Genau
//   deshalb sind feste Schulden hier ein Parameter mit Standard 0.
//
// Determinismus (SIM-01): reine Rechnung aus festen Buchungen, kein Zufall.

import 'economy.dart';

/// Die Anzeige-/Rechengruppe einer Buchungsart.
///
/// EINE Quelle: `abschluss.dart` (Report) und die Firmenakte lesen dieselbe
/// Zuordnung. Vorher lag sie privat im Report — und eine zweite Kopie haette
/// beim ersten neuen [LedgerArt] auseinanderlaufen koennen.
String gruppeVon(LedgerArt art) {
  switch (art) {
    case LedgerArt.huerde:
      return 'Hürden';
    case LedgerArt.zeremonie:
      return 'Scrum-Zeremonien';
    case LedgerArt.zeremonieAusgelassen:
      return 'Übersprungene Zeremonien';
    case LedgerArt.fixkosten:
      return 'Fixkosten';
    case LedgerArt.personal:
      return 'Personalkosten';
    case LedgerArt.miete:
      return 'Miete';
    case LedgerArt.kiBetrieb:
      return 'KI-Abo';
    case LedgerArt.zins:
      return 'Zinsen';
    case LedgerArt.planning:
      return 'Planning-Aufwand';
    case LedgerArt.review:
    case LedgerArt.reviewSchaetzung:
      return 'Review-Aufwand';
    case LedgerArt.merge:
      return 'Merges';
    case LedgerArt.abnahme:
      return 'Auftragseingänge';
    case LedgerArt.bugBehoben:
      return 'Bug-Behebungen';
    case LedgerArt.altBug:
    case LedgerArt.altBugZahlung:
      return 'Alt-Bugs';
    // OEK-11: Der Aufpreis eines SPAETEN Fixes ist Gewaehrleistung — ein
    // Fehler nach der Abnahme kostet, bringt aber keine neue Einnahme.
    case LedgerArt.gewaehrleistung:
      return 'Gewährleistung';
    case LedgerArt.rueckruf:
      return 'Rückrufe';
    case LedgerArt.ciRot:
      return 'CI-Ausfälle';
    case LedgerArt.release:
      return 'Releases';
    case LedgerArt.techDebt:
      return 'Tech-Debt';
    case LedgerArt.refactoring:
      return 'Refactoring';
    case LedgerArt.security:
      return 'Security';
    case LedgerArt.grossauftrag:
      return 'Großaufträge';
    case LedgerArt.entscheidung:
      return 'Entscheidungen';
    case LedgerArt.verzug:
      return 'Verzug';
    case LedgerArt.teamRegel:
      return 'Team-Regeln';
    // OEK-06: Finanzierung ist eine eigene Gruppe — ein Darlehen ist weder
    // Betriebseinnahme noch Betriebsaufwand.
    case LedgerArt.kredit:
    case LedgerArt.tilgung:
      return 'Finanzierung';
    // OEK-10: Eine Investition ist eine eigene Gruppe — sie ist weder
    // Betriebsaufwand (Aktivierung) noch eine Finanzierung.
    case LedgerArt.aktivierung:
      return 'Investitionen';
    case LedgerArt.abschreibung:
      return 'Abschreibung';
    // OEK-15: Kunde und Wettbewerb mit Geldfolgen. Vier eigene Gruppen, weil
    // beide Richtungen erklaeren, WOHER das Geld kommt oder wohin es geht:
    // der Kunde zahlt mehr/weniger, der Markt gibt/teilt.
    case LedgerArt.kundenbonus:
      return 'Kundenbonus';
    case LedgerArt.einbehalt:
      return 'Einbehalt';
    case LedgerArt.marktbonus:
      return 'Markt-Bonus';
    case LedgerArt.preisdruck:
      return 'Preis-Druck';
    case LedgerArt.reviewBonus:
      return 'Code-Review-Bonus';
  }
}

/// Ist diese Buchungsart eine FIXE Kostenart?
///
/// Fix heisst: sie laeuft weiter, egal wie viel geliefert wird (Miete,
/// Gehaelter, KI-Abo, Zinsen). Variabel heisst: sie haengt an der Arbeit
/// (Huerden, Review, Rueckrufe, CI-Ausfaelle ...). Der Unterschied ist die
/// Kernlektion der Kostenrechnung: Fixkosten tragen nur bei Auslastung.
bool istFixkosten(LedgerArt art) => switch (art) {
      LedgerArt.fixkosten ||
      LedgerArt.personal ||
      LedgerArt.miete ||
      LedgerArt.kiBetrieb ||
      LedgerArt.zins ||
      // OEK-10: Die Abschreibung faellt unabhaengig von der Auslastung an —
      // das Anlagegut nutzt sich ab, egal wie viel geliefert wird.
      LedgerArt.abschreibung =>
        true,
      _ => false,
    };

/// Eine Zeile der Kostenrechnung/GuV/Kapitalfluss — nach Gruppe.
class FirmenPosten {
  final String gruppe;
  final double betrag; // immer POSITIV (die Richtung sagt die Liste)
  final bool fix;

  const FirmenPosten({
    required this.gruppe,
    required this.betrag,
    this.fix = false,
  });
}

/// Die Firmenakte — aus EINEM Hauptbuch abgeleitet.
class Firmenakte {
  /// Aufwendungen (erfolgswirksam, negativ) nach Gruppe, Betrag positiv.
  final List<FirmenPosten> aufwendungen;

  /// Erträge (erfolgswirksam, positiv) nach Gruppe, Betrag positiv.
  final List<FirmenPosten> ertraege;

  /// Einzahlungen (kassenwirksam, positiv) nach Gruppe.
  final List<FirmenPosten> einzahlungen;

  /// Auszahlungen (kassenwirksam, negativ) nach Gruppe, Betrag positiv.
  final List<FirmenPosten> auszahlungen;

  /// Das Ergebnis der Periode (Summe der erfolgswirksamen Betraege).
  final double ergebnis;

  /// Die Kasse (Summe der kassenwirksamen Betraege + Startkapital).
  final double kasse;

  /// Die Rueckstellungen (OEK-11): gebildete minus beglichene Alt-Bugs.
  final double rueckstellungen;

  /// Die Finanzschuld (Verbindlichkeit aus Kredit).
  final double schulden;

  /// OEK-10: Das aktivierte Anlagevermoegen (Anschaffungen minus
  /// Abschreibung). Steht auf der AKTIVSEITE der Bilanz.
  final double anlagevermoegen;

  /// Das Eigenkapital: (Startkapital - Startsuld) + Ergebnis.
  final double eigenkapital;

  /// Gelieferte Story-Punkte — Grundlage der Kosten je Punkt.
  final int punkte;

  const Firmenakte({
    required this.aufwendungen,
    required this.ertraege,
    required this.einzahlungen,
    required this.auszahlungen,
    required this.ergebnis,
    required this.kasse,
    required this.rueckstellungen,
    required this.schulden,
    required this.eigenkapital,
    required this.punkte,
    this.anlagevermoegen = 0,
  });

  /// Die Gesamtaufwendungen (Kosten).
  double get kostenGesamt => aufwendungen.fold(0.0, (s, p) => s + p.betrag);

  /// Der Fixkostenanteil (laeuft unabhaengig von der Auslastung).
  double get fixkostenGesamt =>
      aufwendungen.where((p) => p.fix).fold(0.0, (s, p) => s + p.betrag);

  /// Der variable Kostenanteil (haengt an der Arbeit).
  double get variableKostenGesamt => kostenGesamt - fixkostenGesamt;

  /// Die Kosten je geliefertem Story-Punkt — der eigentliche Vergleichswert.
  double get kostenProPunkt => punkte <= 0 ? 0 : kostenGesamt / punkte;

  /// Der Fixkostenanteil an den Gesamtkosten (0..1).
  double get fixkostenAnteil =>
      kostenGesamt <= 0 ? 0 : fixkostenGesamt / kostenGesamt;

  /// Aktiva: das, was da ist — Kasse PLUS aktiviertes Anlagevermoegen
  /// (OEK-10). Offene Forderungen folgen mit der Doppelbuchung (OEK-03,
  /// Phase-1-Gate) — heute sind sie 0.
  double get aktiva => kasse + anlagevermoegen;

  /// Passiva: Eigenkapital + Verbindlichkeiten (Schulden + Rueckstellungen).
  double get verbindlichkeiten => schulden + rueckstellungen;
  double get passiva => eigenkapital + verbindlichkeiten;

  /// Ist die Bilanz ausgeglichen? (Aktiva = Passiva)
  bool get bilanzAusgeglichen => (aktiva - passiva).abs() < 0.01;

  /// Leitet die Firmenakte aus dem Hauptbuch ab.
  ///
  /// [startKapital] und [startSchulden] sind der EROEFFNUNGSBESTAND: das
  /// Eigenkapital beginnt bei `startKapital - startSchulden`, weil die
  /// Schulden eine Verbindlichkeit sind und nicht dem Eigentuemer gehoeren.
  static Firmenakte aus({
    required List<LedgerEntry> buchungen,
    required double kasse,
    required double ergebnis,
    double startKapital = 10000,
    double startSchulden = 0,
    double schulden = 0,
    int punkte = 0,
  }) {
    final aufw = <String, double>{};
    final ertr = <String, double>{};
    final ein = <String, double>{};
    final aus = <String, double>{};

    var rueckstellungen = 0.0;
    for (final b in buchungen) {
      if (wirkungVon(b.art).kasse) {
        if (b.amount >= 0) {
          ein[gruppeVon(b.art)] = (ein[gruppeVon(b.art)] ?? 0) + b.amount;
        } else {
          aus[gruppeVon(b.art)] = (aus[gruppeVon(b.art)] ?? 0) + b.amount.abs();
        }
      }
      if (wirkungVon(b.art).erfolg) {
        if (b.amount >= 0) {
          ertr[gruppeVon(b.art)] = (ertr[gruppeVon(b.art)] ?? 0) + b.amount;
        } else {
          aufw[gruppeVon(b.art)] =
              (aufw[gruppeVon(b.art)] ?? 0) + b.amount.abs();
        }
      }
      // OEK-11: Die Rueckstellung entsteht mit dem Aufwand (altBug) und wird
      // mit der Zahlung (altBugZahlung) beglichen.
      if (b.art == LedgerArt.altBug) rueckstellungen += -b.amount;
      if (b.art == LedgerArt.altBugZahlung) rueckstellungen += b.amount;
    }

    List<FirmenPosten> alsListe(Map<String, double> m, {bool fix = false}) {
      final liste = [
        for (final e in m.entries)
          FirmenPosten(gruppe: e.key, betrag: e.value, fix: fix),
      ]..sort((a, b) => b.betrag.compareTo(a.betrag));
      return liste;
    }

    // Fix/Variabel je GRUPPE ableiten: eine Gruppe gilt als fix, wenn ihre
    // Buchungsarten fix sind. So braucht die Anzeige kein zweites Wissen.
    final fixGruppen = <String>{};
    for (final b in buchungen) {
      if (b.amount < 0 && istFixkosten(b.art)) fixGruppen.add(gruppeVon(b.art));
    }
    final aufwendungen = [
      for (final e in aufw.entries)
        FirmenPosten(
          gruppe: e.key,
          betrag: e.value,
          fix: fixGruppen.contains(e.key),
        ),
    ]..sort((a, b) => b.betrag.compareTo(a.betrag));

    return Firmenakte(
      aufwendungen: aufwendungen,
      ertraege: alsListe(ertr),
      einzahlungen: alsListe(ein),
      auszahlungen: alsListe(aus),
      ergebnis: ergebnis,
      kasse: kasse,
      rueckstellungen: rueckstellungen,
      schulden: schulden,
      eigenkapital: (startKapital - startSchulden) + ergebnis,
      punkte: punkte,
      // OEK-10: Das Anlagevermoegen kommt aus DEMSELBEN Hauptbuch wie alles
      // andere — Anschaffungen minus Abschreibung.
      anlagevermoegen: anlagevermoegenAus(buchungen),
    );
  }
}

/// OEK-18 (Review 5): EINE PERIODE — ein abgeschlossener Abschnitt des Projekts.
///
/// WARUM PERIODEN:
///   Ein Ergebnis ueber das GANZE Projekt sagt wenig darueber, WANN es
///   entstanden ist. Der Abschluss zerlegt den Verlauf deshalb in gleich
///   lange Perioden (Standard: 30 Tage) und weist je Periode Ertrag, Aufwand,
///   Ergebnis und den Kassenstand am Periodenende aus — die kleinste ehrliche
///   Rechnungseinheit.
class Periode {
  /// 1-basierte Nummer der Periode.
  final int nummer;

  /// Erster und letzter Tag der Periode (einschliesslich).
  final int vonTag;
  final int bisTag;

  /// Erfolgswirksame Ertraege der Periode (positiv).
  final double ertrag;

  /// Erfolgswirksame Aufwendungen der Periode (positiv).
  final double aufwand;

  /// Der Kassenstand am ENDE der Periode.
  final double kasseEnde;

  const Periode({
    required this.nummer,
    required this.vonTag,
    required this.bisTag,
    required this.ertrag,
    required this.aufwand,
    required this.kasseEnde,
  });

  /// Das Ergebnis der Periode (Ertrag minus Aufwand).
  double get ergebnis => ertrag - aufwand;

  /// Traegt die Periode sich selbst? (Ergebnis >= 0)
  bool get traegt => ergebnis >= 0;
}

/// OEK-18: Zerlegt das Hauptbuch in Perioden und rechnet je Periode ab.
///
/// Dieselbe Wirkungstabelle wie die uebrige Buchhaltung: Ertrag und Aufwand
/// zaehlen nur, wenn die Buchung ERFOLGSWIRKSAM ist; die Kasse folgt aus den
/// kassenwirksamen Betraegen. Die letzte Periode endet daher genau auf dem
/// Kontostand der Engine.
List<Periode> periodenAus(
  List<LedgerEntry> buchungen, {
  required double startKapital,
  int periodenLaenge = 30,
}) {
  if (buchungen.isEmpty) return const [];
  final letzterTag =
      buchungen.map((b) => b.day).reduce((a, b) => a > b ? a : b);
  final anzahl = (letzterTag + periodenLaenge - 1) ~/ periodenLaenge;
  final perioden = <Periode>[];
  var kasse = startKapital;
  for (var i = 0; i < anzahl; i++) {
    final von = i * periodenLaenge + 1;
    final bis = (i + 1) * periodenLaenge;
    var ertrag = 0.0;
    var aufwand = 0.0;
    for (final b in buchungen) {
      if (b.day < von || b.day > bis) continue;
      if (wirkungVon(b.art).kasse) kasse += b.amount;
      if (wirkungVon(b.art).erfolg) {
        if (b.amount >= 0) {
          ertrag += b.amount;
        } else {
          aufwand += b.amount.abs();
        }
      }
    }
    perioden.add(Periode(
      nummer: i + 1,
      vonTag: von,
      bisTag: bis,
      ertrag: ertrag,
      aufwand: aufwand,
      kasseEnde: kasse,
    ));
  }
  return perioden;
}

/// OEK-13 (Review 5): Der NACHVOLLZIEHBARE Firmenwert.
///
/// WARUM NICHT EINE FORMEL AUS DEM BAUCHEGEFUEHL:
///   Der alte Wert war `Eigenkapital + Ruf x 400 + Qualitaet x 250` — eine
///   Zahl ohne Begruendung. Wer sie liest, kann nicht sagen, ob sie stimmt.
///   Hier stehen ZWEI Werte, jeder mit einer Rechnung:
///
///   * SUBSTANZWERT — was DA ist: das Eigenkapital.
///   * ERTRAGSWERT  — was die Firma ERWIRTSCHAFTET: das Ergebnis der letzten
///     Periode, auf ein Jahr hochgerechnet.
///
///   Der Firmenwert ist die SPANNE aus beidem. Eine Spanne ist ehrlicher als
///   ein Punkt — sie sagt, worauf die Zahl beruht.
class Firmenwert {
  /// Was da ist (Eigenkapital).
  final double substanzwert;

  /// Was die Firma erwirtschaftet (Ergebnis der Periode, auf ein Jahr hochgerechnet).
  final double ertragswert;

  /// Wie viele Tage der Ertragsrechnung zugrunde liegen.
  final int periodenTage;

  /// Das gemessene Ergebnis dieser Periode (unhochgerechnet).
  final double periodenErgebnis;

  const Firmenwert({
    required this.substanzwert,
    required this.ertragswert,
    this.periodenTage = 30,
    this.periodenErgebnis = 0,
  });

  /// Die untere Grenze der Spanne.
  double get unten => substanzwert < ertragswert ? substanzwert : ertragswert;

  /// Die obere Grenze der Spanne.
  double get oben => substanzwert > ertragswert ? substanzwert : ertragswert;

  /// Die Mitte — die eine Zahl, wenn man eine braucht.
  double get mitte => (substanzwert + ertragswert) / 2;

  /// Traegt der Ertrag die Substanz? (Sonst lebt die Firma von der Vergangenheit.)
  bool get ertragstraegt => ertragswert >= substanzwert;

  /// Aus dem Hauptbuch: die letzten [periodenTage] Tage ergeben den Ertrag.
  static Firmenwert aus({
    required List<LedgerEntry> buchungen,
    required double eigenkapital,
    int periodenTage = 30,
    int jahresTage = 360,
  }) {
    if (buchungen.isEmpty || periodenTage <= 0) {
      return Firmenwert(substanzwert: eigenkapital, ertragswert: 0);
    }
    final letzterTag =
        buchungen.map((b) => b.day).reduce((a, b) => a > b ? a : b);
    final von = letzterTag - periodenTage + 1;
    var ergebnis = 0.0;
    for (final b in buchungen) {
      if (b.day < von) continue;
      if (wirkungVon(b.art).erfolg) ergebnis += b.amount;
    }
    return Firmenwert(
      substanzwert: eigenkapital,
      ertragswert: ergebnis * (jahresTage / periodenTage),
      periodenTage: periodenTage,
      periodenErgebnis: ergebnis,
    );
  }
}
