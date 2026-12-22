// Projektart — Software, physisches Produkt, Anlage oder Medizinprodukt.
//
// Beim Start wird entschieden, WAS gebaut wird. Das ist keine Schwierig-
// keitsstufe, sondern eine andere ZUSAMMENSETZUNG der Arbeit:
//
//   * REINE SOFTWARE kennt ein Fundament — die Architektur. Danach kommen
//     Funktionen. Wenig aufzusetzen, schnell eingerichtet.
//
//   * MASCHINENBAU kennt DREI Fundamente, die NEBENEINANDER stehen:
//     Chassis, Elektronik, Aktorik/Sensorik. Kein Teil allein ergibt ein
//     Geraet — erst das Zusammenspiel ist das Produkt. Ein Roboter ohne
//     Aktorik ist ein Gehaeuse, eine Aktorik ohne Elektronik ist Metall.
//     Deshalb gibt es hier auch eine STIMMIGKEIT: Software, die auf einer
//     Mechanik aufsetzt, die es nicht gibt, ist Leerlauf — dieselbe Lehre
//     wie die Architektur-Abhaengigkeit, nur breiter.
//
// Der Ertrag folgt dem Risiko, nicht der Muehe: der Maschinenbau hat
// hoehere Stueckkosten und ein hoeheres Marktpreisniveau, weil ein
// physisches Produkt einen anderen Wert darstellt als eine App. Die
// Bausteine selbst kommen aus dem Backlog — die Projektart entscheidet,
// WELCHE Bausteine es gibt und wie sie zusammenspielen.

/// Die Art des Projekts — die erste Entscheidung beim Start.
///
/// Es gibt vier Arten, und sie unterscheiden sich darin, WER das Fertigsein
/// entscheiden darf. Bei Software, Maschine und Anlage entscheidet der Kunde:
/// er nimmt ab, kauft oder betreibt. Beim Medizinprodukt entscheidet das
/// Pruefverfahren. Der Kunde darf gar nicht abnehmen, solange die Zulassung
/// fehlt.
///
///   * SOFTWARE — das Geld kommt mit dem Release. Danach ist es vorbei,
///     es sei denn jemand kauft Lizenzen. Der Ertrag endet mit der Arbeit.
///
///   * MASCHINENBAU — das Geld kommt mit dem Verkauf des Geraets. Ein
///     physisches Produkt bringt mehr je Stueck, kostet aber auch mehr.
///
///   * ANLAGEBAU — das Geraet wird nicht verkauft, es wird AUFGESTELLT.
///     Der grosse Teil des Geldes kommt NACH dem Aufbau, aus dem Betrieb:
///     Verbrauchsmaterial, Zubehoer, Wartung. Wer nur bis zum Aufbau
///     rechnet, sieht die Haelfte des Geschaefts nicht. Wer den Bestand
///     gross macht, kann beim Aufbau aggressiv rechnen — und muss es
///     beim Verbrauchsmaterial nachhalten.
///
/// Die Vorbilder sind reale Firmenmuster: eine Anlage, die aufgestellt
/// wird und danach je Nutzung verdient (Intuitive Surgical beschreibt
/// genau diese Rechnung in einem Business-Case: 3 Mio. fuer das System,
/// aber der Umsatz mit Instrumenten uebersteigt inzwischen den mit den
/// Systemen).
enum Projektart {
  /// Reines Software-Projekt: ein Fundament (Architektur), dann Funktionen.
  software(
    'Software-Projekt',
    'Nur Code. Schnell aufgesetzt, ein Fundament.',
  ),

  /// Maschinenbau: Chassis, Elektronik, Aktorik/Sensorik plus Software.
  maschine(
    'Maschinenbau',
    'Chassis, Elektronik und Aktorik/Sensorik plus Software. '
        'Aufwändiger — aber ein physisches Produkt.',
  ),

  /// Anlagenbau: aufstellen und BETREIBEN statt verkaufen.
  anlage(
    'Anlagenbau',
    'Aufbau, Inbetriebnahme, liefern. Das Geld kommt danach aus dem '
        'Betrieb — jeder Kunde traegt Folgeumsatz.',
  ),

  /// Medizinprodukt: Software und Anlage, aber die Behörde entscheidet.
  medizinprodukt(
    'Medizintechnik',
    'Software und Anlage zusammen, aber unterliegt Regulatorien — der '
        'Kunde kann nicht abnehmen, die Behörde entscheidet.',
  );

  const Projektart(this.bezeichnung, this.beschreibung);

  final String bezeichnung;
  final String beschreibung;

  /// Ist das ein physisches Projekt mit mehreren Domaenen?
  bool get istMaschine =>
      this == Projektart.maschine ||
      this == Projektart.anlage ||
      this == Projektart.medizinprodukt;

  /// Ist der Ertrag an den Bestand gebunden?
  ///
  /// Das ist die Unterscheidung, die zaehlt: bei Software und Maschinenbau
  /// ist das Geschaeft mit dem Release vorbei. Bei einer Anlage faengt es
  /// dort erst an. Wer das verwechselt, rechnet den Auftrag zu billig.
  bool get lebtVomBestand =>
      this == Projektart.anlage || this == Projektart.medizinprodukt;

  /// Faellt die Art unter ein externes Pruefverfahren?
  ///
  /// Das ist die vierte Achse: nicht der Kunde entscheidet "fertig",
  /// sondern Zulassung/CE/FDA. Ohne Freigabe ist Betrieb verboten, selbst
  /// wenn die Anlage technisch laeuft.
  bool get unterliegtRegulatorien => this == Projektart.medizinprodukt;

  /// Wartezeit-Faktor fuer die Zulassung.
  ///
  /// Die Wartezeit ist keine Teamkapazitaet. Mehr Leute koennen Dokumente
  /// vorbereiten, aber nicht die Behoerde beschleunigen. Der Faktor macht
  /// diese externe Zeit sichtbar und bleibt fuer nicht regulierte Arten 0.
  double get zulassungsWartezeitFaktor => switch (this) {
        Projektart.software => 0.0,
        Projektart.maschine => 0.0,
        Projektart.anlage => 0.0,
        Projektart.medizinprodukt => 1.6,
      };

  /// Wie viele Fundamente das Projekt hat. Die Zahl ist die eigentliche
  /// Aussage: Software steht auf einem, eine Maschine auf dreien, eine
  /// Anlage auf dreien plus der Inbetriebnahme.
  int get fundamentAnzahl => switch (this) {
        Projektart.software => 1, // Architektur
        Projektart.maschine => 4, // Chassis, Elektronik, Aktorik, Software
        Projektart.anlage => 5, // + Inbetriebnahme
        Projektart.medizinprodukt => 6, // + Zulassung
      };

  /// Aufschlag auf die Zeremonien-Dauer: eine Maschine braucht laengere
  /// Abstimmung (Domaenen muessen sich verstaendigen). Manche Termine
  /// verdoppeln sich faktisch. Bewusst als Faktor UND nicht als feste
  /// Zusatzminuten: er waechst mit der Zeremonie, wie in der Realitaet.
  double get zeremonienFaktor => switch (this) {
        Projektart.software => 1.0,
        Projektart.maschine => 1.35,
        Projektart.anlage => 1.5,
        Projektart.medizinprodukt => 1.8,
      };

  /// Aufschlag auf die Huerden-Kosten: ein physischer Defekt ist teurer
  /// zu beheben als ein Codefehler — Material, Nacharbeit, Ausschuss.
  ///
  /// Bei einer Anlage kommt der Ausfall hinzu: wenn die Anlage beim
  /// Kunden steht und stoert, kostet das nicht nur die Reparatur, sondern
  /// den Stillstand, den der Kunde beziffert.
  double get huerdenFaktor => switch (this) {
        Projektart.software => 1.0,
        Projektart.maschine => 1.6,
        Projektart.anlage => 1.9,
        Projektart.medizinprodukt => 2.4,
      };

  /// Umsatzfaktor je verkaufter Einheit — fuer den ERSTEN Verkauf.
  ///
  /// Beim Anlagenbau ist er bewusst NIEDRIG: das Geraet wird fast zum
  /// Selbstkostenpreis abgegeben, weil das Geld aus dem Betrieb kommt.
  /// Das ist der Kern der Anforderung — und wer trotzdem mit 1.9 rechnet,
  /// versteht das Geschaeft nicht.
  double get ertragsFaktor => switch (this) {
        Projektart.software => 1.0,
        Projektart.maschine => 1.9,
        Projektart.anlage => 0.6,
        Projektart.medizinprodukt => 1.4,
      };

  /// Umsatz je Betriebsmonat und aufgestellter Einheit.
  ///
  /// Fuer Software und Maschinenbau ist das 0: kein Bestand, kein
  /// Folgeumsatz. Fuer eine Anlage ist es der eigentliche Ertrag.
  double get bestandsErtragProMonat => switch (this) {
        Projektart.software => 0.0,
        Projektart.maschine => 0.0,
        Projektart.anlage => 4200.0,
        Projektart.medizinprodukt => 5200.0,
      };

  /// Aufschlag auf die laufenden Fixkosten (Werkstatt, Lager, Werkzeug).
  ///
  /// Beim Anlagenbau kommt der SERVICE hinzu: eine aufgestellte Anlage
  /// muss betreut werden. Das ist die Kehrseite des Bestandsertrags —
  /// wer am Betrieb verdient, traegt auch dessen Kosten.
  double get fixkostenFaktor => switch (this) {
        Projektart.software => 1.0,
        Projektart.maschine => 1.25,
        Projektart.anlage => 1.45,
        Projektart.medizinprodukt => 1.7,
      };

  /// Empfohlene Projektperiode in Tagen. Eine Anlage braucht am laengsten.
  int get empfohleneTage => switch (this) {
        Projektart.software => 90,
        Projektart.maschine => 120,
        Projektart.anlage => 150,
        Projektart.medizinprodukt => 180,
      };

  /// Empfohlenes Startkapital in EUR je Projektart (analog [SzenarioKatalog]).
  /// Software bleibt exakt bei 10.000 EUR; groessere Branchen tragen hoehere
  /// Anlauf-, Material- und Zulassungskosten.
  int get empfohlenesStartKapital => switch (this) {
        Projektart.software => 10000,
        Projektart.maschine => 25000,
        Projektart.anlage => 40000,
        Projektart.medizinprodukt => 60000,
      };
}

/// Statische Kennzahlen einer Projektart fuer Anzeige und Balancing.
/// Getrennt vom Enum, damit die Werte an EINEM Ort nachpruefbar sind.
class ProjektartWerte {
  /// Zeremonien-Dauer in Stunden, je Art und Grunddauer.
  static double zeremonienStunden(Projektart art, double grundStunden) =>
      grundStunden * art.zeremonienFaktor;

  /// Huerden-Kosten in EUR, je Art.
  static double huerdenKosten(Projektart art, double grundKosten) =>
      grundKosten * art.huerdenFaktor;

  /// Umsatz einer verkauften Einheit, je Art.
  static double ertrag(Projektart art, double grundErtrag) =>
      grundErtrag * art.ertragsFaktor;

  /// Tagesfixkosten, je Art.
  static double fixkosten(Projektart art, double grundFixkosten) =>
      grundFixkosten * art.fixkostenFaktor;

  /// Der Ertrag aus dem BESTAND bis zum Tag [tag].
  ///
  /// Das ist die Rechnung, die das Video verlangt: nicht "was bringt der
  /// Verkauf", sondern "was bringt derselbe Kunde nach 12, 24, 36
  /// Monaten". Fuer Software und Maschinenbau ist das 0 — dort ist das
  /// Geschaeft mit dem Release vorbei.
  ///
  /// [einheiten] ist die Zahl der aufgestellten Anlagen, [monat] der
  /// Betriebsmonat (1-basiert). Beide kommen von aussen: die Projektart
  /// kennt den Spielstand nicht, sie kennt nur den Satz.
  static double bestandsErtrag(Projektart art, int einheiten, int monat,
      {Iterable<String> erledigt = const []}) {
    if (einheiten <= 0 || monat <= 0) return 0;
    if (art.unterliegtRegulatorien && !erledigt.contains('zulassung')) {
      return 0;
    }
    return einheiten * art.bestandsErtragProMonat * monat;
  }
}
