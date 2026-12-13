// OEK-07 (Review 5): Das ANGEBOT kalkulieren.
//
// WARUM DIESES MODUL:
//   Der Kernkreislauf der Wirtschaftssimulation beginnt mit einem Preis:
//     Angebot -> Vertrag -> Team -> Sprint -> Abnahme -> Rechnung -> Ergebnis.
//   Bis hierher gab es den Preis nur als FERTIGE Kundenzahl
//   ([Terminverhandlung.auftragsWert]) — die Firma konnte ihn nicht SELBST rechnen. Genau
//   das ist aber die unternehmerische Kernhandlung: Was kostet der Auftrag,
//   und was muss ich verlangen, damit er sich traegt?
//
// DIE RECHNUNG — drei ehrliche Groessen, keine geratene Zahl:
//   * AUFWAND = Punkte / Teamleistung  -> die Tage, die das Team braucht.
//   * KOSTEN  = Team (Rollen x 8h x Satz) + Fixkosten, je Tag auf die Tage.
//   * MARGE   = Zuschlag fuer Risiko und Gewinn.
//   Der Preis ist KOSTEN x (1 + Marge). Er ist nachrechenbar — dieselbe
//   Rechnung, die das Hauptbuch zeigt.
//
// OEK-14 (Groessenordnungen): Die Standard-Marge ist so gewaehlt, dass die
//   Rechnung fuer das SOFTWARE-Programm (die Basis der Simulation) den Preis
//   eines fairen Angebots trifft — siehe Test und `docs/oekonomie/modell.md`.
//
// Determinismus (SIM-01): reine Rechnung aus festen Rollendaten, kein Zufall.

import 'kunde.dart';
import 'projektart.dart';
import 'vertrag.dart';

/// Das Ergebnis EINER Angebots-Kalkulation — jede Groesse nachrechenbar.
class Angebot {
  /// Zu liefernde Story-Punkte (Aufwand).
  final int punkte;

  /// Teamleistung in Punkten je Tag.
  final double leistungProTag;

  /// Die Tage, die das Team fuer [punkte] braucht (Punkte / Leistung).
  /// Bewusst UNGEKAPPT: die Rechnung soll zeigen, wie lange es wirklich
  /// dauert — nicht, wie lange es dauern darf.
  final double tage;

  /// Die Teamkosten je Tag (Rollen x 8h x Stundensatz).
  final double teamKostenProTag;

  /// Die Fixkosten je Tag (Miete/Betrieb), bereits art-gewichtet.
  final double fixkostenProTag;

  /// Der Zuschlag auf die Kosten (0.35 = 35 % Marge).
  final double marge;

  const Angebot({
    required this.punkte,
    required this.leistungProTag,
    required this.tage,
    required this.teamKostenProTag,
    required this.fixkostenProTag,
    required this.marge,
  });

  /// Die Standard-Marge eines fairen Angebots.
  ///
  /// Sie ist kein Geschmackswert, sondern aus den Groessenordnungen
  /// zurueckgerechnet: beim Software-Team (Senior + Entwickler + Junior)
  /// und den Basis-Fixkosten deckt sie Aufwand UND einen angemessenen
  /// Risikoaufschlag — und trifft den Auftragswert des Kunden.
  static const double standardMarge = 0.35;

  /// Die Teamkosten ueber die ganze Laufzeit.
  double get teamKosten => teamKostenProTag * tage;

  /// Die Fixkosten ueber die ganze Laufzeit.
  double get fixkosten => fixkostenProTag * tage;

  /// Die Gesamtkosten (Team + Fixkosten).
  double get kosten => teamKosten + fixkosten;

  /// Der Angebotspreis: Kosten plus Marge.
  double get preis => kosten * (1 + marge);

  /// Der Deckungsbeitrag: was nach den Kosten vom Preis uebrig bleibt.
  double get deckung => preis - kosten;

  /// Die Marge, die dieser Preis auf den KUNDENWERT macht.
  ///
  /// Sie ist die ehrliche Kontrollzahl beim Verhandeln: `> 0` heisst, der
  /// Auftrag traegt sich; `< 0` heisst, die Firma zahlt drauf — egal wie
  /// gut der Preis klingt.
  double margeGegebenAuftragswert(double auftragswert) =>
      kosten <= 0 ? double.infinity : (auftragswert - kosten) / kosten;

  /// Rechnet ein Angebot aus Team, Punkten und Projektart.
  ///
  /// [tagesFixkosten] ist der Grundwert VOR der Art-Gewichtung (dieselbe
  /// Quelle wie `Balancing.tagesFixkosten`, damit es nur EINE Wahrheit gibt).
  static Angebot kalkuliere({
    required List<Rolle> team,
    required int punkte,
    required Projektart art,
    double marge = standardMarge,
    double tagesFixkosten = 460,
  }) {
    final leistung = RollenKatalog.teamLeistung(team);
    final teamProTag = team.fold<double>(0, (s, r) => s + r.stundensatz * 8);
    final fixProTag = ProjektartWerte.fixkosten(art, tagesFixkosten);
    // Ohne Leistung gibt es keine endliche Dauer — dann ist das Angebot
    // unbrauchbar (unendlich). Die Anzeige faengt das ab.
    final tage = leistung <= 0 ? double.infinity : punkte / leistung;
    return Angebot(
      punkte: punkte,
      leistungProTag: leistung,
      tage: tage,
      teamKostenProTag: teamProTag,
      fixkostenProTag: fixProTag,
      marge: marge,
    );
  }

  /// Rechnet das Angebot aus einem ECHTEN Kundenauftrag.
  ///
  /// Damit sind Auftrags-Punkte und Auftragswert an derselben Stelle wie die
  /// Kalkulation — es gibt keinen zweiten Weg, den Umfang zu bestimmen.
  static Angebot ausAuftrag({
    required Auftrag auftrag,
    required List<Rolle> team,
    required Projektart art,
    double marge = standardMarge,
    double tagesFixkosten = 460,
  }) =>
      kalkuliere(
        team: team,
        punkte: auftrag.auftragsPunkte,
        art: art,
        marge: marge,
        tagesFixkosten: tagesFixkosten,
      );

  /// DAR-05 (Review 5): Die KOSTEN JE STORY-PUNKT eines Teams.
  ///
  /// Sie ist die projektgroessen-UNABHAENGIGE Kennzahl der Kalkulation:
  /// (Teamkosten + Fixkosten je Tag) / Teamleistung. Damit laesst sich eine
  /// Besetzung BEURTEILEN, bevor der Umfang feststeht — genau die Frage an
  /// der Teamwahl.
  static double kostenJePunkt(
    List<Rolle> team,
    Projektart art, {
    double tagesFixkosten = 460,
  }) {
    final leistung = RollenKatalog.teamLeistung(team);
    if (leistung <= 0) return double.infinity;
    final teamProTag = team.fold<double>(0, (s, r) => s + r.stundensatz * 8);
    final fixProTag = ProjektartWerte.fixkosten(art, tagesFixkosten);
    return (teamProTag + fixProTag) / leistung;
  }

  /// DAR-05: Der FAIRE Angebotspreis je Punkt (Kosten + Standard-Marge).
  ///
  /// Das ist die Zahl, unter der ein Angebot nicht traegt — und die der
  /// Spieler beim Kalkulieren schlagen muss (OEK-07).
  static double preisJePunkt(
    List<Rolle> team,
    Projektart art, {
    double marge = standardMarge,
    double tagesFixkosten = 460,
  }) =>
      kostenJePunkt(team, art, tagesFixkosten: tagesFixkosten) * (1 + marge);
}
