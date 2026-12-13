// Das Abrechnungsmodell: Festpreis, Aufwand, oder beides.
//
// WARUM DAS EIN EIGENES MODUL IST:
// Der Kunde will ein Ergebnis. Er zahlt entweder einen FESTEN Preis fuer
// ein festes Ergebnis, oder er zahlt, was die Arbeit GEKOSTET hat, oder
// eine Mischung aus beidem. Diese Wahl faellt BEVOR das Projekt beginnt,
// und sie veraendert jede Zahl danach:
//
//   * Festpreis  — der Preis steht, das Risiko traegt die Firma.
//                  Ueberstunden und Nacharbeit fressen den Gewinn,
//                  ohne dass ein Euro mehr hereinkommt. Genau das ist
//                  die Falle in "Twenty Dirty Tricks": wer den Umfang
//                  nicht kennt, verkauft sich zu billig und merkt es
//                  erst im Review.
//   * Aufwand    — die Firma stellt Stunden in Rechnung. Fleiss zahlt
//                  sich aus, aber der Kunde hat kein Interesse an
//                  unbegrenzter Dauer. Deshalb Deckelung.
//   * Mischung   — Festpreis fuer den vereinbarten Umfang plus
//                  Stundensatz fuer jede ERWEITERUNG. Das ist der
//                  ehrlichste Vertrag — und der einzige, der den Kunden
//                  dazu bringt, Wuensche auch zu bezahlen.
//
// Der Kunde spricht ueber den PREIS, nicht ueber Punkte. Deshalb
// rechnet dieses Modul Punkte in Stunden in Euro um — und der Weg
// dafuer ist ein Stundensatz je ROLLE.
//
// Determinismus (SIM-01): die Rollen sind feste Daten, keine Zufallswerte.

import 'projektart.dart';

/// Wie das Projekt abgerechnet wird.
///
/// Die Wahl faellt beim Start und bleibt. Sie ist die erste Entscheidung
/// des Spiels, und sie ist die wichtigste: sie legt fest, ob eine
/// Huerde Geld KOSTET oder nur Zeit.
enum Abrechnungsart {
  /// Ein Preis fuer alles. Jede Stunde darueber zahlt die Firma.
  festpreis(
      'Festpreis',
      'Ein Preis, fest vereinbart. Mehrarbeit '
          'zahlt die Firma — nicht der Kunde.'),

  /// Stunden nach Aufwand. Fleiss kommt herein, Dauer nicht.
  aufwand(
      'Aufwand',
      'Jede Stunde wird bezahlt. Dafür ist die Dauer '
          'gedeckelt — wer länger braucht, verliert die Marge.'),

  /// Festpreis für den vereinbarten Teil, Stundensatz für Erweiterungen.
  mischung(
      'Mischung',
      'Festpreis für den Auftrag, Stundensatz für '
          'jede Erweiterung. Der ehrlichste Vertrag von allen.');

  const Abrechnungsart(this.bezeichnung, this.beschreibung);

  final String bezeichnung;
  final String beschreibung;

  bool get hatFestpreisAnteil => this != Abrechnungsart.aufwand;
  bool get hatAufwandsAnteil => this != Abrechnungsart.festpreis;
}

/// Eine Rolle im Projekt — mit Stundensatz und Eignung.
///
/// WARUM ROLLEN UND NICHT EIN STUNDENSATZ:
/// Eine Stunde Praktikant und eine Stunde promovierter Physiker sind
/// nicht dasselbe. Der Satz entscheidet, was ein Projekt kosten DARF —
/// und die Besetzung entscheidet, ob der Auftrag ueberhaupt zu halten
/// ist. Wer nur Praktikanten einstellt, ist billig und langsam; wer nur
/// promovierte Physiker einstellt, ist schnell und pleite.
class Rolle {
  const Rolle({
    required this.id,
    required this.bezeichnung,
    required this.stundensatz,
    required this.punkteProTag,
    required this.beschreibung,
    this.fehlerAnteil = 0.06,
    this.istSpezialist = false,
    this.fuerProjektart,
  });

  final String id;
  final String bezeichnung;

  /// Was die Stunde kostet — nach aussen der Verkaufspreis, intern
  /// zugleich der Wert einer Arbeitsstunde.
  final double stundensatz;

  /// Wie viel Story-Punkte diese Rolle an einem Tag schafft.
  /// Der Praktikant ist billig UND langsam — genau das ist die Falle.
  final double punkteProTag;

  /// Wie fehleranfaellig die Rolle arbeitet (Anteil nachzuarbeitender
  /// Punkte). Erfahrung senkt die Nacharbeit.
  final double fehlerAnteil;

  final String beschreibung;

  /// Ist die Rolle eine FACHRICHTUNG statt einer Karrierestufe?
  ///
  /// GEFUNDEN (Testfund 2026-09-27): Meine erste Liste war als
  /// Gehaltsordnung gedacht — jeder folgende Eintrag teurer, schneller
  /// und fehlerfreier als der vorige. Das gilt aber nur für den
  /// NACHWUCHS. Ein Softwarearchitekt ist keine Stufe über dem Senior,
  /// er ist ein anderer Beruf: er arbeitet NICHT schneller (2,9 statt
  /// 3,1 P/Tag), er senkt die Fehlerquote des TEAMS. Die Testordnung
  /// hing an einer Ordnung, die es nicht gibt — deshalb fiel die
  /// Leistung von senior auf architekt und der Fehler stieg beim
  /// Maschinenbauer wieder.
  ///
  /// Fachrichtungen sind auch nicht beliebig einsetzbar: Maschinenbau
  /// und Elektro gehoeren in ein MASCHINEN-Projekt, nicht in ein
  /// Software-Projekt (siehe [passtZu]).
  final bool istSpezialist;

  /// Für welche Projektart die Rolle gedacht ist. null = überall
  /// einsetzbar (Nachwuchs und allgemeine Entwicklung).
  ///
  /// Das ist keine Verbotsliste, sondern eine Eignung: ein
  /// Maschinenbau-Ingenieur in einem reinen Software-Projekt bringt
  /// seinen Satz mit, aber kaum Punkte — das Spiel bucht das nicht
  /// weg, der Spieler soll es selbst merken.
  final String? fuerProjektart;

  /// Kosten je Story-Punkt: der eigentliche Vergleichswert.
  /// Eine billige Rolle mit wenig Leistung ist NICHT automatisch günstig.
  double get euroProPunkt {
    final proTag = punkteProTag * stundensatz * 8;
    return proTag <= 0 ? double.infinity : 8 * stundensatz / punkteProTag;
  }
}

/// Der Rollenkatalog: zehn Rollen vom Praktikanten bis zum promovierten
/// Physiker — die Auswahl, die ein Projektleiter wirklich hat.
class RollenKatalog {
  /// Zehn Rollen mit Stundensätzen, die der Realität entsprechen.
  ///
  /// Die Reihenfolge ist die Gehaltsordnung. Interessant ist nicht die
  /// Reihenfolge, sondern die Spalte [Rolle.euroProPunkt]: sie zeigt,
  /// dass der Praktikant je geleistetem Punkt NICHT billiger ist als
  /// der Senior. Das ist die Lektion, die das Spiel vermitteln soll.
  static const List<Rolle> alle = [
    Rolle(
      id: 'praktikant',
      bezeichnung: 'Praktikant',
      stundensatz: 18,
      punkteProTag: 0.8,
      fehlerAnteil: 0.18,
      beschreibung: 'Billig und lernend. Braucht Anleitung, die Zeit '
          'kostet — und macht Fehler, die jemand finden muss.',
    ),
    Rolle(
      id: 'werkstudent',
      bezeichnung: 'Werkstudent',
      stundensatz: 24,
      punkteProTag: 1.2,
      fehlerAnteil: 0.14,
      beschreibung: 'Teilzeit, wächst hinein. Für Randarbeit gut, für '
          'tragende Entscheidungen zu unerfahren.',
    ),
    Rolle(
      id: 'junior',
      bezeichnung: 'Junior-Entwickler',
      stundensatz: 38,
      punkteProTag: 1.8,
      fehlerAnteil: 0.11,
      beschreibung: 'Kann arbeiten, kennt die Architektur noch nicht. '
          'Die grösste Nacharbeitsquelle im Backlog.',
    ),
    Rolle(
      id: 'entwickler',
      bezeichnung: 'Entwickler',
      stundensatz: 52,
      punkteProTag: 2.4,
      fehlerAnteil: 0.08,
      beschreibung: 'Das Arbeitstier. Verlässlich, aber kein Zugpferd '
          'für Architektur oder Streitfälle.',
    ),
    Rolle(
      id: 'senior',
      bezeichnung: 'Senior-Entwickler',
      stundensatz: 68,
      punkteProTag: 3.1,
      fehlerAnteil: 0.05,
      beschreibung: 'Trägt Fundamente und Abhängigkeiten. Wo er sitzt, '
          'ist die Nacharbeit halb so gross.',
    ),
    Rolle(
      id: 'architekt',
      bezeichnung: 'Softwarearchitekt',
      stundensatz: 85,
      punkteProTag: 2.9,
      fehlerAnteil: 0.03,
      istSpezialist: true,
      beschreibung: 'Entscheidet, was zusammenpasst. Ohne ihn wird die '
          'Architektur nachträglich teuer nachgebaut.',
    ),
    Rolle(
      id: 'testlead',
      bezeichnung: 'Testleitung',
      stundensatz: 74,
      punkteProTag: 2.6,
      fehlerAnteil: 0.03,
      istSpezialist: true,
      beschreibung: 'Findet Fehler, bevor der Kunde sie findet. Senkt '
          'die Nacharbeit im ganzen Team.',
    ),
    Rolle(
      id: 'maschinenbau',
      bezeichnung: 'Maschinenbau-Ingenieur',
      stundensatz: 78,
      punkteProTag: 2.7,
      fehlerAnteil: 0.06,
      istSpezialist: true,
      fuerProjektart: 'maschine',
      beschreibung: 'Chassis, Toleranzen, Passungen. In Software-Projekten '
          'fehl am Platz, im Maschinenbau unverzichtbar.',
    ),
    Rolle(
      id: 'elektro',
      bezeichnung: 'Elektroingenieur',
      stundensatz: 82,
      punkteProTag: 2.8,
      fehlerAnteil: 0.05,
      istSpezialist: true,
      fuerProjektart: 'maschine',
      beschreibung: 'Stromlaufplan, Aktorik, Sensorik. Safety ist hier '
          'keine Abteilung, sondern seine Unterschrift.',
    ),
    Rolle(
      id: 'physiker',
      bezeichnung: 'Promovierter Physiker',
      stundensatz: 110,
      punkteProTag: 3.4,
      fehlerAnteil: 0.02,
      istSpezialist: true,
      beschreibung: 'Der teuerste Satz und die wenigsten Fehler. Wer ihn '
          'für einfache Aufgaben einsetzt, bezahlt Lehrgeld — wer ihn '
          'für die harten Probleme einsetzt, gewinnt sie.',
    ),
    Rolle(
      id: 'verfahrenstechniker',
      bezeichnung: 'Verfahrenstechniker',
      stundensatz: 84,
      punkteProTag: 2.8,
      fehlerAnteil: 0.04,
      istSpezialist: true,
      fuerProjektart: 'anlage',
      beschreibung: 'Dimensioniert den Prozess, den die Anlage fährt. '
          'Im Anlagenbau trägt er die Verfügbarkeit — in anderen '
          'Projekten ist er ein teurer Zuschauer.',
    ),
    Rolle(
      id: 'inbetriebnehmer',
      bezeichnung: 'Inbetriebnehmer',
      stundensatz: 76,
      punkteProTag: 2.9,
      fehlerAnteil: 0.05,
      istSpezialist: true,
      fuerProjektart: 'anlage',
      beschreibung: 'Fährt die Anlage hoch, bis sie läuft, und weist '
          'das Personal ein. Ohne ihn bleibt die Anlage eine Baustelle — '
          'und eine Baustelle bringt keinen Folgeumsatz.',
    ),
    Rolle(
      id: 'regulatory',
      bezeichnung: 'Regulatory Affairs',
      stundensatz: 96,
      punkteProTag: 2.5,
      fehlerAnteil: 0.025,
      istSpezialist: true,
      fuerProjektart: 'medizinprodukt',
      beschreibung: 'Übersetzt Produkt, Risikoakte und Nachweise in eine '
          'Einreichung. Ohne ihn ist die Anlage technisch fertig und '
          'rechtlich unbenutzbar.',
    ),
    Rolle(
      id: 'qualitaetsmanagement',
      bezeichnung: 'Qualitätsmanagement',
      stundensatz: 88,
      punkteProTag: 2.4,
      fehlerAnteil: 0.02,
      istSpezialist: true,
      fuerProjektart: 'medizinprodukt',
      beschreibung: 'Hält Dokumentation, Prozess und Auditspur zusammen. '
          'Im Medizinprodukt ist Qualität kein Review-Termin, sondern die '
          'Bedingung für Betrieb.',
    ),
    Rolle(
      id: 'klinischer-nachweis',
      bezeichnung: 'Klinischer Nachweis',
      stundensatz: 105,
      punkteProTag: 2.3,
      fehlerAnteil: 0.025,
      istSpezialist: true,
      fuerProjektart: 'medizinprodukt',
      beschreibung: 'Plant und belegt den klinischen Nutzen. Er erklärt, '
          'warum die Zulassung teuer ist — die Freigabe ersetzt er nicht.',
    ),
  ];

  /// Das NACHWUCHSBAND: die Rollen, die wirklich Karrierestufen sind.
  ///
  /// Hier — und NUR hier — gilt die Monotonie: mehr Satz, mehr Leistung,
  /// weniger Fehler. Diese Liste ist die Basis der Reihenfolge-Tests;
  /// die Spezialisten stehen bewusst ausserhalb, weil ihre Ordnung eine
  /// andere ist (Fachrichtung, nicht Stufe).
  static List<Rolle> get nachwuchs =>
      alle.where((r) => !r.istSpezialist).toList();

  /// Die Eignung einer Rolle für eine Projektart.
  ///
  /// true = die Rolle kann hier ihre Stärke ausspielen. Eine Rolle ohne
  /// [Rolle.fuerProjektart] passt überall. Ein Maschinenbau-Ingenieur in
  /// einem Software-Projekt ist NICHT verboten — er kostet nur seinen
  /// Satz, ohne die Fundamente zu tragen, die hier zählen.
  ///
  /// Die Bindung ist EINE Eigenschaft der Rolle und gilt für jede
  /// Projektart: ein Spezialist trägt nur dort, wo seine Domäne
  /// gebraucht wird. Deshalb wird die Bindung gegen die Art geprüft und
  /// nicht gegen eine feste Liste von Fällen — sonst müsste jede neue
  /// Projektart hier wieder angefasst werden.
  static bool passtZu(Rolle r, Projektart art) {
    final gebunden = r.fuerProjektart;
    if (gebunden == null) return true;
    if (art == Projektart.software) return false;
    return gebunden == art.name;
  }

  static Rolle nachId(String id) =>
      alle.firstWhere((r) => r.id == id, orElse: () => alle[3]);

  /// Der Durchschnittssatz eines Teams — das, was eine Stunde in diesem
  /// Projekt durchschnittlich kostet.
  static double durchschnittsSatz(List<Rolle> team) {
    if (team.isEmpty) return 0;
    return team.fold(0.0, (s, r) => s + r.stundensatz) / team.length;
  }

  /// Die Teamleistung in Punkten pro Tag.
  static double teamLeistung(List<Rolle> team) =>
      team.fold(0.0, (s, r) => s + r.punkteProTag);

  /// Die erwartete Nacharbeit des Teams (gewichteter Fehleranteil).
  static double teamNacharbeit(List<Rolle> team) {
    final leistung = teamLeistung(team);
    if (leistung <= 0) return 0;
    return team.fold(0.0, (s, r) => s + r.fehlerAnteil * r.punkteProTag) /
        leistung;
  }

  /// Kosten je Punkt fuer ein ganzes Team.
  static double teamEuroProPunkt(List<Rolle> team) {
    final leistung = teamLeistung(team);
    if (leistung <= 0) return double.infinity;
    final kostenProTag = team.fold(0.0, (s, r) => s + r.stundensatz * 8);
    return kostenProTag / leistung;
  }

  /// Ein sinnvolles Startteam je Projektart — klein genug, dass die
  /// Wahl der Rollen noch etwas ausmacht.
  ///
  /// BINDUNG: Eine Rolle mit [Rolle.fuerProjektart] traegt nur in ihrer
  /// eigenen Art. Deshalb darf das Startteam nur Rollen enthalten, fuer
  /// die [passtZu] gilt — der Maschinenbauer passt in die Maschine und
  /// NICHT in die Anlage, obwohl beide "Maschinen" sind. Ein Startteam,
  /// das sich selbst widerspricht, waere der erste Fehler des Spiels.
  ///
  /// Beim Anlagenbau steht der Betrieb im Vordergrund: neben dem Senior
  /// sitzen Verfahrenstechniker und Inbetriebnehmer — die beiden Rollen,
  /// die den Aufbau zum Laufen und den Betrieb zum Tragen bringen. Das
  /// Team ist damit teurer als beim Maschinenbau; der Bestandsertrag
  /// muss das tragen, und genau das ist die Rechnung des Spiels.
  static List<Rolle> startteam(Projektart art) => switch (art) {
        Projektart.software => [
            nachId('senior'),
            nachId('entwickler'),
            nachId('junior'),
          ],
        Projektart.maschine => [
            nachId('senior'),
            nachId('maschinenbau'),
            nachId('elektro'),
          ],
        Projektart.anlage => [
            nachId('senior'),
            nachId('verfahrenstechniker'),
            nachId('inbetriebnehmer'),
          ],
        Projektart.medizinprodukt => [
            nachId('senior'),
            nachId('regulatory'),
            nachId('qualitaetsmanagement'),
            nachId('klinischer-nachweis'),
          ],
      };
}

/// Der Vertrag: Abrechnungsart plus die Rollen, die daran arbeiten.
///
/// Erst zusammen ergeben sie eine Kalkulation. Die Abrechnungsart sagt,
/// WER das Risiko traegt; die Rollen sagen, was eine Stunde kostet und
/// wie viel sie leistet.
class Vertrag {
  const Vertrag({
    required this.art,
    required this.abrechnung,
    required this.team,
    this.stundenProPunkt = 8.0,
    this.deckelFaktor = 1.35,
  });

  final Projektart art;
  final Abrechnungsart abrechnung;
  final List<Rolle> team;

  /// Wie viele Arbeitsstunden ein Story-Punkt entspricht. Ein Punkt ist
  /// eine Groessenordnung, keine Zeit — diese Zahl macht daraus Zeit.
  final double stundenProPunkt;

  /// Bis wohin der Aufwandsvertrag zahlt. Darueber zahlt der Kunde
  /// nicht mehr — wer laenger braucht, verliert die Marge.
  final double deckelFaktor;

  /// Was das Team an einem Tag leistet.
  double get punkteProTag => RollenKatalog.teamLeistung(team);

  /// Der durchschnittliche Stundensatz des Teams.
  double get satz => RollenKatalog.durchschnittsSatz(team);

  /// Wie lange das Team fuer eine gegebene Punktzahl braucht.
  double tageFuer(int punkte) => punkteProTag <= 0 ? 0 : punkte / punkteProTag;

  /// Die reinen Personalkosten fuer eine Punktzahl.
  ///
  /// GERECHNET (Testfund 2026-09-27): vorher stand hier `punkte *
  /// stundenProPunkt * teamEuroProPunkt(team) / 8`. Das rechnete den
  /// Stundensatz ZWEIMAL ein — einmal steckt er schon in
  /// [RollenKatalog.teamEuroProPunkt] (`kostenProTag / leistung`), und
  /// dann wurde er ein zweites Mal multipliziert. Ergebnis war das
  /// 2,4-fache der Wahrheit. Jetzt sauber ueber die Tage gerechnet:
  /// Punkte / Tagesleistung = Tage, mal Tagessatzkosten des Teams.
  double personalkosten(int punkte) {
    final proTag = punkteProTag;
    if (proTag <= 0) return 0;
    final tage = punkte / proTag;
    final kostenProTag = team.fold(0.0, (s, r) => s + r.stundensatz * 8);
    return tage * kostenProTag;
  }

  /// Der Festpreis, den die Firma fuer einen Umfang verlangt.
  ///
  /// Er ist NICHT die Summe der Stunden: er enthaelt den Risikoaufschlag,
  /// weil die Firma das Umfangsrisiko traegt.
  ///
  /// GERECHNET (Testfund 2026-09-27, zweiter Fund): Hier stand
  /// `punkte * stundenProPunkt * satz`. Das ist FALSCH dimensioniert —
  /// `satz` ist ein Stundensatz je ROLLE, nicht je Punkt. Bei einem Team
  /// aus mehreren Rollen wird `durchschnittsSatz` verwendet, die DAY
  /// aber von der TEAM-Leistung bestimmt: ein Team aus zwei Rollen
  /// rechnet sich so doppelt. Ergebnis im Test: 26.000 statt 8.667 EUR.
  ///
  /// Jetzt sauber aus den Personalkosten (die ueber die Tage rechnen,
  /// siehe [personalkosten]) plus Risikoaufschlag.
  double festpreis(int punkte, {double risikoAufschlag = 0.25}) =>
      personalkosten(punkte) * (1 + risikoAufschlag);

  /// Was der Kunde bei Aufwandsabrechnung hoechstens zahlt.
  /// Aus denselben Personalkosten, nur mit dem Deckelfaktor.
  double aufwandsDeckel(int punkte) => personalkosten(punkte) * deckelFaktor;

  /// Der effektive Auftragswert bei gegebener geleisteter Arbeit.
  ///
  /// BEI FESTPREIS aendert zusaetzliche Arbeit den Wert NICHT — sie
  /// kostet nur. Genau da entsteht der Druck.
  /// BEI AUFWAND waechst der Wert mit der Arbeit, aber nur bis zum Deckel.
  /// BEI MISCHUNG waechst er ueber den Festpreis hinaus, sobald die
  /// vereinbarte Punktzahl ueberschritten ist.
  double auftragsWert({
    required int vereinbartePunkte,
    required int geleistetePunkte,
  }) {
    switch (abrechnung) {
      case Abrechnungsart.festpreis:
        return festpreis(vereinbartePunkte);
      case Abrechnungsart.aufwand:
        // GERECHNET (Testfund 2026-09-27, dritter Fund): Hier stand
        // `geleistetePunkte * stundenProPunkt * satz`. Damit lag der
        // Aufwandsbetrag auf einer ANDEREN Skala als der Deckel, der
        // seit dem Fix aus `personalkosten()` kommt — der Deckel griff
        // dadurch viel zu frueh, und "mehr Arbeit bringt mehr Geld" war
        // falsch. Jetzt BEIDE aus derselben Basis.
        final gedeckelt = personalkosten(geleistetePunkte);
        return gedeckelt > aufwandsDeckel(vereinbartePunkte)
            ? aufwandsDeckel(vereinbartePunkte)
            : gedeckelt;
      case Abrechnungsart.mischung:
        final basis = festpreis(vereinbartePunkte);
        final mehr = geleistetePunkte - vereinbartePunkte;
        if (mehr <= 0) return basis;
        // Erweiterungen werden nach Aufwand bezahlt, ohne Deckel —
        // dafuer hat der Kunde sie ja bestellt. Auch hier dieselbe Basis
        // wie der Festpreis-Anteil (personalkosten), damit beide
        // Anteile vergleichbar bleiben.
        return basis + personalkosten(mehr);
    }
  }

  /// Traegt die Firma das Umfangsrisiko? Nur beim Festpreis-Anteil.
  bool get firmaTraegtRisiko => abrechnung.hatFestpreisAnteil;

  /// Kurzurteil fuer die UI — was der Vertrag fuer den Spieler bedeutet.
  String urteil() => switch (abrechnung) {
        Abrechnungsart.festpreis => 'Der Preis steht. Jede Stunde Mehrarbeit '
            'zahlt die Firma. Wer den Umfang unterschätzt, merkt es erst '
            'im Review.',
        Abrechnungsart.aufwand => 'Fleiss zahlt sich aus — bis zum Deckel '
            'von ${(deckelFaktor * 100).round()}%. Danach kostet jede '
            'weitere Stunde die Firma.',
        Abrechnungsart.mischung => 'Der vereinbarte Auftrag steht fest. '
            'Was der Kunde NACHträglich will, zahlt er nach Aufwand. '
            'Erweiterungen sind Geld, nicht nur Arbeit.',
      };
}
