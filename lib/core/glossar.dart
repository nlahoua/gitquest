// LRN-02 (Review 5): DAS GLOSSAR — die Erklärschicht des Modells.
//
// WARUM EIN EIGENES GLOSSAR:
//   Das Spiel benutzt Geld- und Buchhaltungsbegriffe, die im Alltag selten
//   erklaert werden (Rueckstellung, Deckungsbeitrag, Ueberschuldung ...).
//   Bisher standen nur fuenf Kennzahl-Erklaerungen im Werkzeugkasten. Dieses
//   Glossar sammelt die Begriffe an EINER Stelle: kurze, ehrliche Definition
//   plus — wo es eine gibt — die Formel, mit der das Spiel rechnet.
//
// ES RECHNET NICHTS. Es erklaert nur. Jede Aussage ist aus dem Modell
// abgeleitet (`docs/oekonomie/modell.md`) und nicht behauptet.
//
// Determinismus (SIM-01): feste Daten, kein Zufall.

/// Ein Begriff des Modells mit kurzer Erklaerung.
class GlossarEintrag {
  /// Der Begriff, wie er im Spiel vorkommt.
  final String begriff;

  /// Die Definition in ein bis zwei Saetzen.
  final String kurz;

  /// Die Formel oder Regel, mit der das Spiel rechnet — null, wenn es keine
  /// gibt (dann ist der Begriff rein sprachlich).
  final String? formel;

  const GlossarEintrag(this.begriff, this.kurz, {this.formel});

  /// Kurzbeschreibung fuer Werkzeugkasten und Tests.
  @override
  String toString() => formel == null ? begriff : '$begriff ($formel)';
}

/// LRN-02: Das Glossar — mindestens 40 Begriffe des Wirtschaftsmodells.
abstract final class Glossar {
  /// Alle Begriffe, alphabetisch nach Begriff.
  static const List<GlossarEintrag> alle = [
    GlossarEintrag('Abnahme',
        'Die vom Kunden angenommene Lieferung. Erst sie macht aus Arbeit Geld.',
        formel: 'Merge → Abnahme → Kasse'),
    GlossarEintrag('Abschluss',
        'Das Projektende: der Bericht aus Hauptbuch, GuV und Bilanz.'),
    GlossarEintrag('Abschreibung',
        'Verteilung einer langfristigen Ausgabe über ihre Nutzungsdauer.'),
    GlossarEintrag(
        'Aktiva', 'Die Vermögensseite der Bilanz — was die Firma besitzt.',
        formel: 'Aktiva = Kasse (+ Anlagevermögen)'),
    GlossarEintrag(
        'Angebot', 'Der vom Kunden angenommene Preis für den Auftrag.',
        formel: 'Preis = Kosten x (1 + Marge)'),
    GlossarEintrag(
        'Aufwand', 'Erfolgswirksame Ausgabe, unabhängig davon, ob Geld floss.'),
    GlossarEintrag('Bilanz',
        'Gegenüberstellung von Vermögen und Kapital an einem Stichtag.',
        formel: 'Aktiva = Passiva'),
    GlossarEintrag(
        'Deckungsbeitrag', 'Was vom Preis nach den Kosten übrig bleibt.',
        formel: 'DB = Preis − Kosten'),
    GlossarEintrag(
        'Eigenkapital', 'Das, was der Firma nach allen Schulden selbst gehört.',
        formel: 'Eigenkapital = Vermögen − Verbindlichkeiten'),
    GlossarEintrag(
        'Ergebnis', 'Der Erfolg der Periode: Erträge minus Aufwendungen.',
        formel: 'Ergebnis = Erträge − Aufwendungen'),
    GlossarEintrag('Erfolgswirksam',
        'Eine Buchung, die ins Ergebnis zählt — nicht jede Geldbewegung tut das.'),
    GlossarEintrag('Festpreis',
        'Ein Preis für ein festes Ergebnis: Mehrarbeit zahlt die Firma.'),
    GlossarEintrag('Finanzschuld',
        'Geliehenes Geld mit Zins und Rückzahlung — eine Verbindlichkeit.'),
    GlossarEintrag('Fixkosten',
        'Kosten, die unabhängig von der Auslastung weiterlaufen (Miete, Team).'),
    GlossarEintrag('Firmenwert',
        'Gesundheitssignal der Firma aus Eigenkapital, Ruf und Qualität.'),
    GlossarEintrag('Formel',
        'Die Rechnung, die im Hauptbuch neben der Buchung steht — nachprüfbar.'),
    GlossarEintrag('Gewährleistung',
        'Nachbesserung für bereits Geliefertes: Aufwand ohne neue Einnahme.'),
    GlossarEintrag(
        'GuV', 'Gewinn-und-Verlust-Rechnung: Erträge gegen Aufwendungen.'),
    GlossarEintrag('Hauptbuch',
        'Die lückenlose Liste aller Buchungen — die eine Quelle der Zahlen.'),
    GlossarEintrag('Hürde', 'Unerwartete Störung, die Zeit und Geld kostet.'),
    GlossarEintrag('Insolvenz',
        'Zahlungsunfähigkeit oder Überschuldung — das Ende der Firma.',
        formel: '§ 17 ODER § 19'),
    GlossarEintrag(
        'Kasse', 'Das tatsächlich verfügbare Geld — jede Ein- und Auszahlung.',
        formel: 'Kasse = Σ kassenwirksame Buchungen'),
    GlossarEintrag('Kosten',
        'Der Verbrauch an Werten für die Leistung (Team, Miete, Werkzeug).'),
    GlossarEintrag(
        'Marge', 'Der Zuschlag auf die Kosten für Risiko und Gewinn.',
        formel: 'Marge = Deckung / Kosten'),
    GlossarEintrag('Meilenstein',
        'Ein zugesagter Liefertermin (Demo, Beta, Release) mit Abnahme.'),
    GlossarEintrag('Merge',
        'Eine in den Hauptzweig aufgenommene Änderung — gelieferte Arbeit.'),
    GlossarEintrag(
        'Miete', 'Der besetzungsunabhängige Betriebsblock (Büros, Werkzeug).'),
    GlossarEintrag('Nacharbeit',
        'Gelieferte Arbeit, die wegen Fehlern wiederholt werden muss.'),
    GlossarEintrag(
        'Passiva', 'Die Kapitalseite der Bilanz — woher das Vermögen stammt.',
        formel: 'Passiva = Eigenkapital + Verbindlichkeiten'),
    GlossarEintrag('Personalkosten', 'Die Gehälter der gewählten Besetzung.',
        formel: 'Rollen x 8h x Stundensatz'),
    GlossarEintrag('Planning',
        'Die Sprint-Planung: welche Arbeit kommt in den nächsten Sprint?'),
    GlossarEintrag('Qualität',
        'Wie gut die Arbeit ist — sie senkt Nacharbeit und hebt den Ertrag.'),
    GlossarEintrag('Refactoring',
        'Aufräumen des Codes: senkt die technische Schuld, bringt kein Geld.'),
    GlossarEintrag('Release',
        'Die ausgelieferte Version — ein Ereignis, kein Geldzufluss.'),
    GlossarEintrag(
        'Hotfix',
        'Ein Notfall-Fix, der vom letzten Stand auf main abzweigt und '
            'danach nach main UND develop zurückfließen muss.'),
    GlossarEintrag(
        'Feature-Freeze',
        'Ab dem Release-Branch kommen keine neuen Features mehr ins '
            'Release — nur noch Fehler werden behoben.'),
    GlossarEintrag(
        'Git Flow',
        'Ein Verzweigungsmodell mit fünf Bahnen: main, develop, feature, '
            'release und hotfix. Features erreichen main nie direkt.'),
    GlossarEintrag('Reputation',
        'Der Ruf der Firma — er bringt bessere Aufträge und Rabatte.'),
    GlossarEintrag(
        'Review', 'Die Durchsicht der Arbeit: kostet Zeit, hebt die Qualität.'),
    GlossarEintrag('Rückstellung',
        'Aufwand jetzt, Zahlung später (gealterter Bug) — Erfolg ohne Kasse.'),
    GlossarEintrag('Sprint',
        'Ein fester Arbeitsabschnitt mit Planung, Arbeit und Review.'),
    GlossarEintrag('Story-Punkt',
        'Das Maß für den Umfang einer Anforderung — nicht für die Dauer.'),
    GlossarEintrag(
        'Teamleistung', 'Wie viele Punkte das Team an einem Tag schafft.',
        formel: 'Leistung = Σ Punkte/Tag der Rollen'),
    GlossarEintrag('Tech-Debt',
        'Technische Schuld: kostet Geschwindigkeit — aber keinen Zins.'),
    GlossarEintrag(
        'Überschuldung', 'Die Schulden übersteigen das Vermögen (§ 19 InsO).',
        formel: 'Eigenkapital ≤ 0'),
    GlossarEintrag(
        'Verbindlichkeit', 'Eine Schuld der Firma (Kredit, Rückstellung).'),
    GlossarEintrag('Verzug', 'Tage, um die Hürden das Release verschieben.'),
    GlossarEintrag('Zahlungsunfähigkeit',
        'Die Kasse ist leer — fällige Rechnungen können nicht bezahlt werden.',
        formel: 'Kasse ≤ 0'),
    GlossarEintrag('Zinsen', 'Der Preis für geliehenes Geld.',
        formel: 'Schuld x Zinssatz / 365'),
  ];

  /// Sucht einen Begriff (ohne Beachtung der Groß-/Kleinschreibung).
  static GlossarEintrag? finde(String begriff) {
    final g = begriff.trim().toLowerCase();
    for (final e in alle) {
      if (e.begriff.toLowerCase() == g) return e;
    }
    return null;
  }
}

/// LRN-09 (Review 5): EINE Modellgrenze — wo das Spiel die Wirklichkeit
/// vereinfacht.
///
/// Ein Wirtschaftsspiel, das seine Vereinfachungen verschweigt, lehrt falsch.
/// Jede Grenze nennt deshalb BEIDES: was das Modell tut und was die
/// Wirklichkeit stattdessen tut.
class Modellgrenze {
  /// Kurzes Thema, z. B. „Zeit".
  final String thema;

  /// Wie das Modell es rechnet.
  final String modell;

  /// Was die Wirklichkeit stattdessen tut.
  final String realitaet;

  const Modellgrenze({
    required this.thema,
    required this.modell,
    required this.realitaet,
  });
}

/// LRN-09: Die offenen Modellgrenzen — dieselben wie in
/// `docs/oekonomie/modell.md` (Abschnitt 5).
const List<Modellgrenze> modellgrenzen = [
  Modellgrenze(
    thema: 'Zeit',
    modell: 'Der Kalender ist ein Tagesschritt.',
    realitaet: 'In der Wirklichkeit laufen Ereignisse gleichzeitig und '
        'unterbrechen einander.',
  ),
  Modellgrenze(
    thema: 'Steuern',
    modell: 'Es gibt keine Steuern und keine Sozialabgaben.',
    realitaet: 'Abgaben verändern jede Kalkulation und jeden Gewinn.',
  ),
  Modellgrenze(
    thema: 'Kunden',
    modell: 'Eine Partie hat genau einen Kunden.',
    realitaet: 'Firmen bedienen mehrere Kunden mit widersprechenden Wünschen.',
  ),
  Modellgrenze(
    thema: 'Preise',
    modell: 'Preise folgen festen Katalogen — kein Marktmechanismus.',
    realitaet: 'Preise entstehen aus Angebot, Nachfrage und Verhandlung.',
  ),
  Modellgrenze(
    thema: 'Abschreibung',
    modell: 'Investitionen werden über eine FESTE Nutzungsdauer '
        '(30 Tage) linear abgeschrieben — kein Anlagenverzeichnis, keine '
        'Veräußerung.',
    realitaet: 'Investitionen verteilen ihren Aufwand über ihre individuelle '
        'Nutzungsdauer und können vorzeitig ausgemustert werden.',
  ),
  Modellgrenze(
    thema: 'Zahlungsziel',
    modell:
        'Zahlungen sind sofort wirksam — es gibt keine offenen Forderungen.',
    realitaet: 'Kunden zahlen später; die Kasse kann trotz Auftrag leer sein.',
  ),
  Modellgrenze(
    thema: 'Team',
    modell: 'Rollen sind statisch — keine Fluktuation, kein Wachsen.',
    realitaet: 'Menschen kommen, gehen, lernen und kündigen.',
  ),
  Modellgrenze(
    thema: 'Zufall',
    modell: 'Alles ist deterministisch: dieselbe Partie ist wiederholbar.',
    realitaet: 'Echte Projekte sind nicht wiederholbar.',
  ),
  Modellgrenze(
    thema: 'Wettbewerb',
    modell: 'Kein Rivale bewirbt sich um denselben Auftrag.',
    realitaet: 'Wer zu teuer ist, bekommt den Auftrag nicht.',
  ),
  Modellgrenze(
    thema: 'Qualität',
    modell: 'Qualität ist EINE Kennzahl von 0 bis 100.',
    realitaet: 'Qualität hat viele, teils widersprechende Dimensionen.',
  ),
];
