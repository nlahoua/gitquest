// Monte-Carlo-Simulation — SIM-MC-01.
//
// WARUM ES DIESEN MODUS GIBT
//   Ein einzelner Durchlauf sagt nichts. Wer einmal spielt und gewinnt,
//   weiss nicht, ob sein Plan trug oder sein Glück. Genau diese Frage
//   beantwortet die Monte-Carlo-Simulation: sie spielt denselben PLAN
//   viele Male mit anderem Zufall (anderem Seed) und zeigt die STREUUNG
//   der Ergebnisse. Erst die Streuung macht aus „ich habe gewonnen" ein
//   „mein Plan gewinnt zuverlaessig" oder ein „mein Plan war ein Wuerfel".
//
//   Damit die Aussage ehrlich ist, laeuft sie gegen die ECHTE Engine
//   ([EconomyEngine] + [Progression]) — dieselbe, die das Spiel spielt.
//   Es gibt KEINE zweite Wahrheit: die Simulation ist der Kern, nur ohne UI.
//
// WAS AUFGETRAGEN WIRD (die drei Aussagen des Graphen)
//   1. AUSGANG: Wie oft Sieg / Offen / Niederlage? Die Kernaussage.
//   2. ENDKAPITAL: Histogramm plus Perzentile (p10/p50/p90). Sagt „in 80 %
//      der Faelle lande ich zwischen X und Y" — nicht nur den Mittelwert,
//      der von einem Ausreisser verzerrt wird.
//   3. UEBERLEBEN: die Insolvenz-Wahrscheinlichkeit JE TAG. Sie sagt, WANN
//      es kippt (frueher Tod = unhaltbarer Start, spaeter Tod = Plan ohne
//      Polster).
//
// DETERMINISMUS (SIM-01): Die Seeds sind FEST (seed = k * FESTES_PRIM +
// Offset). Dieselbe Eingabe ergibt dieselbe Verteilung. Kein
// DateTime.now(), kein ungeseedetes Random.

import 'dart:math';

import 'economy.dart';
import 'entscheidung.dart';
import 'ki.dart';
import 'progression.dart';
import 'projektart.dart';
import 'vertrag.dart';

/// Ein Spielertyp als Entscheidungs-Policy — dieselben sechs wie im
/// Mess-Tool `tool/simulation_10000.dart`. Die Simulation nutzt bewusst
/// dieselbe Policy-Sprache, damit Messung und Spielmodus dasselbe meinen.
enum SimSpieler {
  rusher('Rusher', 'Drückt alles sofort durch: viel Geld, schlechte Qualität.'),
  perfektionist(
      'Perfektionist', 'Räumt auf und refaktort: gute Qualität, wenig Geld.'),
  pragmatiker('Pragmatiker', 'Reagiert auf Signale, mergt aggressiv.'),
  gierig('Gierig', 'Wählt immer den besten kurzfristigen Kapital-Effekt.'),
  zufall('Zufällig', 'Wählt ohne Plan — der unerfahrene Spieler.');

  const SimSpieler(this.bezeichnung, this.beschreibung);

  final String bezeichnung;
  final String beschreibung;
}

/// Ein Ausgangspunkt der Simulation — aus der echten Spielkonfiguration.
class SimSzenario {
  final String name;
  final double startKapital;
  final double startQualitaet;
  final double startReputation;
  final int startBugs;
  final double startDebt;
  final int projektTage;
  final int startTag;

  /// KI-03: Das KI-Abo dieses Plans. `null` = KEIN Abo.
  ///
  /// WARUM DAS ABO ZUM SZENARIO GEHOERT UND NICHT ZUM ZUFALL:
  ///   Die Simulation soll denselben PLAN viele Male spielen. Das Abo ist
  ///   Teil des Plans (wie Startkapital und Projektzeit) — es darf sich von
  ///   Lauf zu Lauf NICHT aendern, sonst misst man nicht mehr den Plan,
  ///   sondern ein Gemisch. Deshalb steht es hier, fest je Szenario, und
  ///   der Seed wuerfelt nur den Verlauf, nie die Ausrichtung.
  final KiAbo? ki;

  /// KI-03: Die Rollen des GEWAEHLTEN Teams — die Review-Kapazitaet.
  ///
  /// Ohne Rollen wirkt die Verstaerker-KI ehrlich gar nicht (kein Pruefer)
  /// und der Ersatz liefert seine feste Grundleistung. Das ist gewollt:
  /// die Simulation soll die KI nicht besser machen als das Spiel.
  /// Leer = wie bisher (kein Review).
  final List<Rolle> teamRollen;

  const SimSzenario(
    this.name, {
    this.startKapital = 10000,
    this.startQualitaet = 60,
    this.startReputation = 50,
    this.startBugs = 0,
    this.startDebt = 0,
    this.projektTage = 90,
    this.startTag = 0,
    this.ki,
    this.teamRollen = const [],
  });
}

/// Das Ergebnis EINES Durchlaufs — nur die Felder, die der Graph braucht.
class SimLauf {
  final double kapital;
  final double firmenwert;
  final double qualitaet;
  final int bugs;
  final int tag;
  final bool insolvent;
  final SpielAusgang ausgang;
  final int insolvenzTag; // -1 = nie insolvent

  /// KI-03: Die von der KI ueber den Lauf GELIEFERTEN Punkte.
  ///
  /// Das ist das Mass der KI-Wirkung: 0 ohne Abo oder wenn der Verstaerker
  /// niemanden zum Pruefen hatte. Der Graph zeigt daraus, was die KI
  /// wirklich beigetragen hat — nicht, was sie kosten sollte.
  final double kiGeliefert;

  /// KI-03: Die ueber den Lauf aufgelaufenen KI-Kosten in EUR.
  final double kiKosten;

  /// KI-03: Der REIFEGRAD der KI am Ende des Laufs (0..1).
  ///
  /// Er waechst ueber gelieferte Punkte, nicht ueber Zeit — deshalb ist er
  /// erst am Ende aussagekraeftig und wird hier als Endwert gefuehrt.
  final double kiReifegrad;

  /// MEC-06 (Review 5): Der TIEFSTE Kassenstand im Lauf und sein Tag.
  ///
  /// WARUM NEBEN DEM ENDSTAND:
  ///   Ein Plan kann am Ende gut dastehen und TROTZDEM in Woche 3
  ///   zahlungsunfaehig gewesen sein — der Endstand zeigt das nie. Erst der
  ///   tiefste Stand macht die Liquiditaet UNTERWEGS sichtbar, und genau
  ///   danach fragt die Beratung.
  final double minKapital;
  final int minTag;

  const SimLauf({
    required this.kapital,
    required this.firmenwert,
    required this.qualitaet,
    required this.bugs,
    required this.tag,
    required this.insolvent,
    required this.ausgang,
    required this.insolvenzTag,
    this.kiGeliefert = 0,
    this.kiKosten = 0,
    this.kiReifegrad = 0,
    this.minKapital = 0,
    this.minTag = 0,
  });
}

/// Ein Balken des Histogramms.
class HistoBalken {
  final double von; // untere Grenze (einschliesslich)
  final double bis; // obere Grenze (ausschliesslich)
  final int anzahl;

  const HistoBalken(this.von, this.bis, this.anzahl);

  /// Die Mitte des Balkens — fuer die Achsenbeschriftung.
  double get mitte => (von + bis) / 2;
}

/// LAUFENDE Kennzahlen waehrend der Rechnung (SIM-MC-02).
///
/// WARUM ES DAS GIBT: 100.000 Laeufe dauern ~7 Sekunden. Statt so lange ein
/// totes Rad zu zeigen, meldet jede Blockgrenze den Zwischenstand — der
/// Graph fuellt sich sichtbar, und man sieht, wie p50 und der Sieg-Anteil
/// einschwingen. Genau das ist die Aussage: der Wert ZITTERt am Anfang und
/// steht am Ende still. Wer das sieht, glaubt der Zahl mehr.
///
/// Es ist dasselbe [SimErgebnis] wie am Ende — kein zweites Datenmodell.
/// Was hier steht, ist die ehrliche Verteilung ueber die BISHER fertigen
/// Laeufe, keine Hochrechnung.
class SimZwischenstand {
  final int fertig;
  final int gesamt;
  final SimErgebnis ergebnis;

  const SimZwischenstand({
    required this.fertig,
    required this.gesamt,
    required this.ergebnis,
  });

  double get anteil => gesamt == 0 ? 0 : fertig / gesamt;
}

/// Das Gesamtergebnis einer Monte-Carlo-Simulation.
///
/// Es ist BEWUSST ein reines Datenobjekt: die UI zeichnet daraus, sie
/// rechnet nicht nach. Eine Zahl, die hier nicht steht, gibt es im Graphen
/// nicht — so koennen Kern und Darstellung nicht auseinanderlaufen.
class SimErgebnis {
  final SimSzenario szenario;
  final SimSpieler spieler;
  final List<SimLauf> laeufe;

  // Hinweis (SIM-MC-04): Nicht mehr `const`, weil die gecachten, sortierten
  // Ableitungen als veraenderliche Cache-Felder gefuehrt werden (Dart erlaubt
  // kein const zusammen mit einem lazy Cache). Der Konstruktor bleibt billig:
  // er weist nur die Felder zu — sortiert wird lazy beim ersten Zugriff.
  SimErgebnis({
    required this.szenario,
    required this.spieler,
    required this.laeufe,
  });

  int get anzahl => laeufe.length;

  // ---- Gecachte, sortierte Ableitungen (SIM-MC-04) ----
  //
  // WARUM ES DIESE FELDER GIBT: Ein Zwischenstand liefert ein vollstaendiges
  // [SimErgebnis]. Zeichnet die UI daraus ihre sechs Graphen, braucht sie
  // dieselbe sortierte Kapital- bzw. Qualitaetsliste MEHRFACH (Histogramm +
  // p10/p50/p90 + Verlauf). Vorher sortierte JEDE Kennzahl die volle Liste
  // neu — bei 100.000 Laeufen sind das fuenf volle Sortierungen pro
  // Zwischenstand, also 50 * 5 = 250 Sortierungen pro Lauf. Das war das
  // Ruckeln.
  //
  // Deshalb wird JEDE sortierte Liste genau EINMAL je Ergebnis gebaut und
  // dann wiederverwendet. Wir cachen bewusst in nullable Feldern statt in
  // [late final]: so bleibt der `const`-Konstruktor erhalten (eine const
  // Instanz hat keine Cache-Felder gesetzt, was hier gerade richtig ist —
  // auch bei einem leeren, const Ergebnis werden die Caches erst beim ersten
  // Zugriff gefuellt). Die Listen sind unveraenderlich: sie werden nur
  // gelesen, nie mutiert. Der Kern bleibt Flutter-frei.
  List<double>? _kapitaeleCache;
  List<double>? _qualitaetenCache;
  List<double>? _tageCache;

  List<double> get _kapitaeleSortiert =>
      _kapitaeleCache ??= [for (final l in laeufe) l.kapital]..sort();

  List<double> get _qualitaetenSortiert =>
      _qualitaetenCache ??= [for (final l in laeufe) l.qualitaet]..sort();

  List<double> get _tageSortiert =>
      _tageCache ??= [for (final l in laeufe) l.tag.toDouble()]..sort();

  // ---- 1. Ausgang ----
  int get siege => laeufe.where((l) => l.ausgang == SpielAusgang.sieg).length;
  int get offen => laeufe.where((l) => l.ausgang == SpielAusgang.offen).length;
  int get niederlagen => laeufe.where((l) => l.insolvent).length;

  double get siegAnteil => anzahl == 0 ? 0 : siege / anzahl;
  double get offenAnteil => anzahl == 0 ? 0 : offen / anzahl;
  double get niederlageAnteil => anzahl == 0 ? 0 : niederlagen / anzahl;

  /// Das Kurzurteil — die eine Aussage, die der Spieler mitnehmen soll.
  ///
  /// Die Schwellen sind bewusst grob und in Worten: es geht nicht um
  /// Nachkommastellen, sondern um „traegt mein Plan?".
  String get urteil {
    final s = siegAnteil;
    if (s >= 0.8) return 'Robust: Der Plan gewinnt fast immer.';
    if (s >= 0.5) return 'Solide: Der Plan gewinnt in der Mehrheit der Fälle.';
    if (s >= 0.25) return 'Glückssache: Es hängt vom Verlauf ab.';
    if (s >= 0.05) return 'Riskant: Der Plan geht meistens schief.';
    return 'Unhaltbar: Dieser Plan gewinnt praktisch nie.';
  }

  // ---- 2. Endkapital ----
  // Nutzt die EINMAL sortierte Liste (siehe oben) statt bei jedem Aufruf
  // neu zu sortieren.

  /// Das p-Quantil des Endkapitals. [q] in [0,1].
  double kapitalPerzentil(double q) {
    final v = _kapitaeleSortiert;
    if (v.isEmpty) return 0;
    final i = ((v.length - 1) * q).round().clamp(0, v.length - 1);
    return v[i];
  }

  /// MEC-06 (Review 5): Das p-Quantil des TIEFSTEN Kassenstands je Lauf.
  ///
  /// Das ist die Liquiditaets-Aussage der Simulation: „in [q] der Faelle ging
  /// es unterwegs bis hierhin herunter". Ein negativer Wert heisst: der Plan
  /// war in diesen Faellen zwischendurch zahlungsunfaehig — auch wenn er am
  /// Ende wieder positiv dasteht.
  double engsteKassePerzentil(double q) {
    if (laeufe.isEmpty) return 0;
    final v = [for (final l in laeufe) l.minKapital]..sort();
    final i = ((v.length - 1) * q).round().clamp(0, v.length - 1);
    return v[i];
  }

  /// MEC-06: Der Tag, an dem es im Mittel am engsten wird (0 = kein Lauf).
  int get mittlererEngsterTag {
    if (laeufe.isEmpty) return 0;
    final summe = laeufe.fold<int>(0, (s, l) => s + l.minTag);
    return (summe / laeufe.length).round();
  }

  double get kapitalMittel =>
      anzahl == 0 ? 0 : laeufe.fold(0.0, (s, l) => s + l.kapital) / anzahl;

  /// Ein Histogramm des Endkapitals mit [balken] gleich breiten Klassen.
  ///
  /// Die Klassengrenzen laufen vom Minimum bis zum Maximum. Bei nur einem
  /// Wert (alle gleich) entfaellt die Division durch null: wir setzen eine
  /// einzige Klasse um den Wert.
  List<HistoBalken> histogramm({int balken = 12}) {
    final v = _kapitaeleSortiert;
    if (v.isEmpty) return const [];
    final minV = v.first;
    final maxV = v.last;
    if (maxV - minV < 1e-9) {
      return [HistoBalken(minV, maxV, v.length)];
    }
    final breite = (maxV - minV) / balken;
    final zaehler = List<int>.filled(balken, 0);
    for (final x in v) {
      final idx = ((x - minV) / breite).floor().clamp(0, balken - 1);
      zaehler[idx]++;
    }
    return [
      for (var i = 0; i < balken; i++)
        HistoBalken(minV + i * breite, minV + (i + 1) * breite, zaehler[i]),
    ];
  }

  // ---- 3. Ueberleben ----
  /// Die Insolvenz-Wahrscheinlichkeit je Tag, kumuliert.
  ///
  /// Index = Tag (1-basiert; Index 0 bleibt 0). `[t]` ist der Anteil der
  /// Laeufe, die am ODER VOR Tag [t] insolvent wurden.
  List<double> ueberlebensKurve() {
    final maxTag = laeufe.isEmpty
        ? 0
        : laeufe.map((l) => l.tag).reduce((a, b) => a > b ? a : b);
    if (maxTag <= 0 || anzahl == 0) return const [0];
    final proTag = List<int>.filled(maxTag + 1, 0);
    for (final l in laeufe) {
      if (l.insolvenzTag > 0 && l.insolvenzTag <= maxTag) {
        proTag[l.insolvenzTag]++;
      }
    }
    final kurve = <double>[0];
    var kumuliert = 0;
    for (var t = 1; t <= maxTag; t++) {
      kumuliert += proTag[t];
      kurve.add(kumuliert / anzahl);
    }
    return kurve;
  }

  /// Die durchschnittliche Projektlaufzeit in Tagen — ein Verzoegerungs-Mass.
  double get mittlereTage =>
      anzahl == 0 ? 0 : laeufe.fold(0, (s, l) => s + l.tag) / anzahl;

  // ---- 4. Kapitalverlauf (neu, SIM-MC-02) ----
  /// Der Verlauf des MITTLEREN Kapitals ueber die Projektzeit, plus das
  /// Band p10..p90. Anders als das Endkapital-Histogramm sagt er, WANN die
  /// Kasse eng wird: man sieht die Delle vor Tag X.
  ///
  /// Rueckgabe: Listen der Laenge [maxTag]+1 (Index 0 = Tag 0). Laeufe, die
  /// frueher enden (Insolvenz), laufen mit ihrem Endstand weiter — so bleibt
  /// das Band ehrlich (ein toter Plan schleppt kein Scheinkapital mit).
  Kapitalverlauf kapitalVerlauf() {
    // EINMAL je Ergebnis cachen (SIM-MC-04): der Verlauf ist teuer (er
    // sortiert die volle Kapitalreihe je Tag) und wird pro Frame mehrfach
    // gebraucht. Ohne Cache war DAS der groesste Einzelposten.
    final gespeichert = _verlaufCache;
    if (gespeichert != null) return gespeichert;
    final gebaut = _kapitalVerlaufBauen();
    _verlaufCache = gebaut;
    return gebaut;
  }

  Kapitalverlauf _kapitalVerlaufBauen() {
    if (laeufe.isEmpty) {
      return const Kapitalverlauf([], [], [], 0);
    }
    final maxTag = laeufe.map((l) => l.tag).reduce((a, b) => a > b ? a : b);
    if (maxTag <= 0) return const Kapitalverlauf([], [], [], 0);

    // WICHTIG: Fuer jeden Tag t traegt JEDER Lauf genau seinen EINEN
    // Endstand ein (der Code setzt `abEnde` unabhaengig von t). Die Menge
    // der Werte ist damit an JEDEM Tag dieselbe: alle Endkontaende. Es
    // genuegt also, EINMAL zu sortieren und Mittel/p10/p90 daraus fuer
    // jeden Tag zu setzen — statt 91-mal dieselbe 100.000er-Liste zu
    // sortieren. Das liefert exakt dasselbe Resultat (identische Multiset),
    // nur ohne die Wiederholung.
    final sortiert = _kapitaeleSortiert;
    final mittel = List<double>.filled(maxTag + 1, 0);
    final p10 = List<double>.filled(maxTag + 1, 0);
    final p90 = List<double>.filled(maxTag + 1, 0);
    final summe = sortiert.fold(0.0, (s, x) => s + x);
    final m = sortiert.isEmpty ? 0.0 : summe / sortiert.length;
    final q10 = _quantil(sortiert, 0.1);
    final q90 = _quantil(sortiert, 0.9);
    for (var t = 0; t <= maxTag; t++) {
      mittel[t] = m;
      p10[t] = q10;
      p90[t] = q90;
    }
    return Kapitalverlauf(mittel, p10, p90, maxTag);
  }

  // Cache fuer den teuren Verlauf (nullable, damit der Konstruktor billig
  // bleibt — siehe Kommentar bei den uebrigen Caches).
  Kapitalverlauf? _verlaufCache;

  static double _quantil(List<double> sortiert, double q) {
    if (sortiert.isEmpty) return 0;
    final i = ((sortiert.length - 1) * q).round().clamp(0, sortiert.length - 1);
    return sortiert[i];
  }

  // ---- 5. Qualitaet/Bugs (neu, SIM-MC-02) ----
  /// Der Anteil der Laeufe, die mit mindestens einem offenen Bug enden —
  /// ein Mass fuer "technische Schulden beim Ausliefern".
  double get bugQuote =>
      anzahl == 0 ? 0 : laeufe.where((l) => l.bugs > 0).length / anzahl;

  /// Die durchschnittliche Endqualitaet (0..100).
  double get mittlereQualitaet =>
      anzahl == 0 ? 0 : laeufe.fold(0.0, (s, l) => s + l.qualitaet) / anzahl;

  /// Die Streuung der Endqualitaet: p10 .. p90. Zeigt, wie unsicher das
  /// Endergebnis ist — ein Plan mit kleiner Spanne ist planbarer.
  double qualitaetPerzentil(double q) {
    final v = _qualitaetenSortiert;
    if (v.isEmpty) return 0;
    return _quantil(v, q);
  }

  /// Der durchschnittliche Firmenwert am Ende — die zweite Waehrung neben
  /// dem Kapital. Ein Plan mit wenig Kasse, aber hohem Wert ist nicht tot.
  double get mittlererFirmenwert =>
      anzahl == 0 ? 0 : laeufe.fold(0.0, (s, l) => s + l.firmenwert) / anzahl;

  /// Ein Histogramm der Projektlaufzeit in Tagen — zeigt, ob ein Plan
  /// zuverlaessig in der Zeit bleibt oder oft ueberzieht.
  List<HistoBalken> tagesHistogramm({int balken = 10}) {
    final v = _tageSortiert;
    if (v.isEmpty) return const [];
    final minV = v.first;
    final maxV = v.last;
    if (maxV - minV < 1e-9) {
      return [HistoBalken(minV, maxV, v.length)];
    }
    final breite = (maxV - minV) / balken;
    final zaehler = List<int>.filled(balken, 0);
    for (final x in v) {
      final idx = ((x - minV) / breite).floor().clamp(0, balken - 1);
      zaehler[idx]++;
    }
    return [
      for (var i = 0; i < balken; i++)
        HistoBalken(minV + i * breite, minV + (i + 1) * breite, zaehler[i]),
    ];
  }

  /// Der Anteil der Laeufe, die den Zieltag [ziel] erreichen ohne insolvent
  /// zu werden — die "Projekt fertiggestellt"-Quote.
  double fertigQuote(int ziel) =>
      anzahl == 0 ? 0 : laeufe.where((l) => l.tag >= ziel).length / anzahl;

  // ---- 6. Rendite (Wirtschaftliche Kennzahl) ----
  //
  // WAS IST DIE RENDITE?
  //   Rendite = (Endkapital - Einsatz) / Einsatz   — als Anteil (0.25 = 25 %).
  //   Sie sagt, wie viel aus dem eingesetzten Kapital geworden ist. Erst
  //   damit sind Projekte VERGLEICHBAR: 40.000 EUR Endkapital sind bei
  //   10.000 EUR Einsatz stark und bei 60.000 EUR Einsatz ein Verlust.
  //   Das Vorzeichen bleibt: negativ = Verlust, 0 = Kapital genau erhalten.
  //
  // WAS IST DER "EINSATZ"? (dokumentierte Wahl)
  //   Einsatz = Szenario-Startkapital ([SimSzenario.startKapital]).
  //   Begruendung:
  //     1. Es ist das Kapital, das der Spieler tatsaechlich EINSETZT, um
  //        das Projekt zu starten — der saubere Bezugspunkt.
  //     2. Die Simulation traegt pro Lauf nur den ENDSTAND ([SimLauf.kapital]).
  //        Zusaetzliche Kapitalzufluesse (Nachschuesse/Investitionen) kommen
  //        hier nicht vor; es gibt also genau EINEN Einsatz je Projekt.
  //     3. Der Endstand ENTHAELT bereits alle Kosten (Personalkosten laufen
  //        als taegliche Fixkosten ins Kapital) und alle Erloese — der
  //        Gewinn steckt also schon in (Endkapital - Einsatz). Ein zweiter
  //        Kostenabzug (z. B. Personalkosten separat) wuerde doppelt zaehlen.
  //   Sonderfall Startkapital <= 0: dann gibt es keinen sinnvollen Bezug;
  //   die Rendite ist 0 (kein Absturz, keine Division durch null).
  //
  // DETERMINISMUS (SIM-01): reine Ableitung aus vorhandenen Zahlen, kein
  // Zufall, kein neuer Spielzustand. Einmal gecacht, NICHT je Aufruf neu
  // sortiert (siehe SIM-MC-04) — sonst waere der Cache-Bug wieder da.

  List<double>? _renditeCache;

  /// Die Rendite EINES Laufs: (Endkapital - Einsatz) / Einsatz.
  ///
  /// [einsatz] ist das eingesetzte Kapital (hier das Startkapital). Ist es
  /// null oder negativ, gibt es keinen sinnvollen Bezug — dann 0.
  static double renditeEinesLaufs(double endKapital, double einsatz) =>
      einsatz > 0 ? (endKapital - einsatz) / einsatz : 0;

  /// Die Rendite aller Laeufe, einmal sortiert und gecacht (SIM-MC-04).
  List<double> get _renditenSortiert => _renditeCache ??= [
        for (final l in laeufe)
          renditeEinesLaufs(l.kapital, szenario.startKapital)
      ]..sort();

  /// Die mittlere Rendite (Mittelwert der Einzelrenditen).
  double get renditeMittel {
    if (anzahl == 0) return 0;
    return _renditenSortiert.fold(0.0, (s, x) => s + x) / anzahl;
  }

  /// Die Median-Rendite (p50) — robuster gegen Ausreisser als der Mittelwert.
  /// Das ist DIE Kennzahl, die in der UI steht.
  double get rendite => renditePerzentil(0.5);

  /// Das p-Quantil der Rendite. [q] in [0,1].
  double renditePerzentil(double q) {
    final v = _renditenSortiert;
    if (v.isEmpty) return 0;
    final i = ((v.length - 1) * q).round().clamp(0, v.length - 1);
    return v[i];
  }

  /// Der Anteil der Laeufe mit negativer Rendite — die Verlust-Wahrscheinlichkeit.
  double get verlustAnteil =>
      anzahl == 0 ? 0 : _renditenSortiert.where((r) => r < 0).length / anzahl;
}

/// Der Kapitalverlauf ueber die Projektzeit (SIM-MC-02).
class Kapitalverlauf {
  final List<double> mittel;
  final List<double> p10;
  final List<double> p90;
  final int maxTag;

  const Kapitalverlauf(this.mittel, this.p10, this.p90, this.maxTag);

  bool get leer => mittel.isEmpty;
}

/// Die Simulations-Engine. Reine Funktionen, kein Zustand (SIM-01).
class MonteCarlo {
  const MonteCarlo._();

  /// Der feste Prim-Abstand zwischen den Seeds. Kein Zufall in der WAHL der
  /// Seeds — dadurch ist die ganze Verteilung reproduzierbar.
  static const int seedSchritt = 7919;

  /// Die oeffentliche Ein-Lauf-Schnittstelle (SIM-MC-03).
  ///
  /// WARUM oeffentlich: Der Rechen-Isolate (lib/render/simulation_skin.dart)
  /// treibt die Schleife selbst und braucht den Einzellauf als Baustein.
  /// Der Isolate MUSS top-level rechnen — eine [MonteCarlo]-Instanz lebt im
  /// UI-Thread und darf nicht mitwandern. So teilt sich beide Wege denselben
  /// _einLauf und bleiben garantiert identisch (SIM-01).
  static SimLauf laufOeffentlich(
          SimSzenario szenario, SimSpieler spieler, int seed) =>
      _einLauf(szenario, spieler, seed);

  /// Spielt [laeufe] Durchlaeufe des [szenario] mit der Policy [spieler].
  ///
  /// [fortschritt] wird nach jedem Lauf mit (fertig, gesamt) gerufen, damit
  /// die UI ohne Blockade mitlaufen kann. Er darf null sein.
  static SimErgebnis simuliere({
    required SimSzenario szenario,
    required SimSpieler spieler,
    int laeufe = 500,
    void Function(int fertig, int gesamt)? fortschritt,
  }) {
    final ergebnisse = <SimLauf>[];
    for (var k = 0; k < laeufe; k++) {
      final seed = k * seedSchritt + spieler.index * 31 + szenario.name.length;
      ergebnisse.add(_einLauf(szenario, spieler, seed));
      fortschritt?.call(k + 1, laeufe);
    }
    return SimErgebnis(
      szenario: szenario,
      spieler: spieler,
      laeufe: ergebnisse,
    );
  }

  /// Wie [simuliere], aber in BLOCKEN (SIM-MC-02).
  ///
  /// Nach jedem Block wird [zwischenstand] mit dem BISHER gerechneten,
  /// vollstaendigen [SimErgebnis] gerufen. Damit kann die UI die Graphen
  /// nach und nach fuellen, ohne die Rechnung zu unterbrechen.
  ///
  /// [blockGroesse] steuert, wie oft gemeldet wird (Default: ~2 % der
  /// Gesamtzahl, mindestens 100 Laeufe — nicht bei jedem Lauf, sonst
  /// kostet das Neuzeichnen mehr als das Rechnen).
  static void simuliereSchrittweise({
    required SimSzenario szenario,
    required SimSpieler spieler,
    int laeufe = 100000,
    int? blockGroesse,
    required void Function(SimZwischenstand) zwischenstand,
  }) {
    final block = blockGroesse ?? (laeufe ~/ 50).clamp(100, 1000000);
    final ergebnisse = <SimLauf>[];
    for (var k = 0; k < laeufe; k++) {
      final seed = k * seedSchritt + spieler.index * 31 + szenario.name.length;
      ergebnisse.add(_einLauf(szenario, spieler, seed));
      final fertig = k + 1;
      if (fertig % block == 0 || fertig == laeufe) {
        zwischenstand(SimZwischenstand(
          fertig: fertig,
          gesamt: laeufe,
          ergebnis: SimErgebnis(
            szenario: szenario,
            spieler: spieler,
            laeufe: List<SimLauf>.of(ergebnisse),
          ),
        ));
      }
    }
  }

  /// Ein einzelner Durchlauf gegen die echte Engine.
  static SimLauf _einLauf(SimSzenario sz, SimSpieler sp, int seed) {
    final rnd = Random(seed ^ 0x9E3779B9);
    final engine = EconomyEngine(
      const Balancing(),
      sz.startKapital,
      sz.projektTage,
      // Feste Art: die Simulation spielt den Software-Plan. Braucht die
      // Engine fuer die KI-Tabelle (Obergrenze/Kosten haengen an der Art).
      Projektart.software,
    );
    engine.s.setzeFuerEngine(
      quality: sz.startQualitaet,
      reputation: sz.startReputation,
      openBugs: sz.startBugs,
      debt: sz.startDebt,
    );
    // KI-03: Das Abo des Plans und die Rollen des Teams in die Engine
    // reichen — erst dadurch schreibt closeDay die KI-Leistung fort und
    // reife(...) hat etwas zu rechnen. Ohne Abo bleibt alles wie bisher.
    engine.kiAbo = sz.ki;
    engine.teamRollenFuerKi = sz.teamRollen;

    final prog = Progression.fuerQuartal(
      sz.projektTage,
      startKapital: sz.startKapital,
    );
    final events = _signalFolge(seed, sz.projektTage);

    var tag = sz.startTag;
    var idx = 0;
    while (idx < events.length && events[idx].day <= tag) {
      idx++;
    }
    var insolvenzTag = engine.s.insolvent ? tag : -1;
    // MEC-06: den tiefsten Kassenstand des Laufs mitfuehren.
    var minKap = engine.s.capital;
    var minTag = tag;
    while (tag < sz.projektTage && !engine.s.insolvent) {
      tag++;
      while (idx < events.length && events[idx].day == tag) {
        engine.apply(events[idx]);
        idx++;
      }
      _entscheide(engine, sp, tag, rnd);
      engine.closeDay(tag);
      if (engine.s.capital < minKap) {
        minKap = engine.s.capital;
        minTag = tag;
      }
      if (engine.s.insolvent && insolvenzTag < 0) insolvenzTag = tag;
    }

    final s = engine.s;
    final abo = sz.ki;
    return SimLauf(
      kapital: s.capital,
      firmenwert: s.firmenwert,
      qualitaet: s.quality,
      bugs: s.openBugs,
      tag: tag,
      insolvent: s.insolvent,
      ausgang: prog.ausgang(s, tag),
      insolvenzTag: insolvenzTag,
      kiGeliefert: s.kiGeliefertePunkte,
      kiKosten: s.kiKostenGesamt,
      kiReifegrad: abo == null ? 0 : s.kiReifegrad(abo.stufeBegrenzt),
      minKapital: minKap,
      minTag: minTag,
    );
  }

  /// Die Spieler-Policy: an denselben Tagen wie im Mess-Tool werden dieselben
  /// drei Entscheidungs-Arten vorgelegt und nach dem Spielertyp beantwortet.
  static void _entscheide(
      EconomyEngine engine, SimSpieler sp, int tag, Random rnd) {
    if (tag % 7 == 0) {
      final e =
          EntscheidungsKatalog.featureOderRefactoring(tag, 'Feature-$tag');
      _waehle(engine, sp, e, rnd);
    }
    if (tag % 10 == 3) {
      _waehle(engine, sp,
          EntscheidungsKatalog.bugOderAussitzen(tag, 'Bug-$tag'), rnd);
    }
    if (tag % 5 == 2) {
      _waehle(engine, sp, EntscheidungsKatalog.reviewQualitaet(tag, 'PR-$tag'),
          rnd);
    }
  }

  static void _waehle(
      EconomyEngine engine, SimSpieler sp, Entscheidung e, Random rnd) {
    final id = _option(sp, e, rnd);
    if (id != null) engine.entscheide(e, id);
  }

  /// Waehlt eine Options-Id je Spielertyp. `null` = ignoriert (passiert hier
  /// nie, weil alle fuenf Typen waehlen).
  static String? _option(SimSpieler sp, Entscheidung e, Random rnd) {
    final o = e.optionen;
    switch (sp) {
      case SimSpieler.rusher:
        return _ohneZeitkosten(o);
      case SimSpieler.perfektionist:
        final s = [...o]
          ..sort((a, b) => b.wirkung.qualitaet.compareTo(a.wirkung.qualitaet));
        return s.first.id;
      case SimSpieler.pragmatiker:
        if (e.art == EntscheidungsArt.bugfix) {
          for (final x in o) {
            if (x.id.contains('fixen')) return x.id;
          }
        }
        return _ohneZeitkosten(o);
      case SimSpieler.gierig:
        final s = [...o]
          ..sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
        return s.first.id;
      case SimSpieler.zufall:
        return o[rnd.nextInt(o.length)].id;
    }
  }

  static String _ohneZeitkosten(List<EntscheidungsOption> o) {
    final ohneTag = o.where((x) => x.wirkung.tage == 0).toList();
    final pool = ohneTag.isEmpty ? [...o] : ohneTag;
    pool.sort((a, b) => b.wirkung.kapital.compareTo(a.wirkung.kapital));
    return pool.first.id;
  }
}

/// Baut eine deterministische Ereignis-Folge (GitHub-Signale) fuer ein
/// Projekt — dieselbe Form wie im Mess-Tool, damit Modus und Messung
/// vergleichbar bleiben.
List<SimEvent> _signalFolge(int seed, int projektTage) {
  final rnd = Random(seed);
  final events = <SimEvent>[];
  const namen = [
    'Login',
    'Suche',
    'Export',
    'Dashboard',
    'Onboarding',
    'Zahlung',
    'Profil',
    'Report',
  ];
  for (var tag = 1; tag <= projektTage; tag++) {
    final anzahlPrs = rnd.nextDouble() < 0.35 ? 2 : 1;
    for (var i = 0; i < anzahlPrs; i++) {
      final size = 1 + rnd.nextInt(3);
      events.add(SimEvent(tag, EventType.featureMerged,
          '${namen[rnd.nextInt(namen.length)]}-$tag', size));
    }
    if (rnd.nextDouble() < 0.7) {
      events.add(SimEvent(tag, EventType.reviewDone, 'Review-$tag', 1));
    }
    if (rnd.nextDouble() < 0.25) {
      events.add(
          SimEvent(tag, EventType.bugAged, 'Bug-$tag', 1 + rnd.nextInt(2)));
    }
    if (rnd.nextDouble() < 0.2) {
      events.add(SimEvent(tag, EventType.bugFixed, 'Fix-$tag', 1));
    }
    if (rnd.nextDouble() < 0.08) {
      events.add(SimEvent(tag, EventType.ciRed, 'CI-$tag', 1));
    }
    if (tag % 14 == 0) {
      events.add(SimEvent(tag, EventType.release, 'Release-$tag', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.techDebt, 'Debt-$tag', 1));
    }
    if (rnd.nextDouble() < 0.06) {
      events.add(SimEvent(tag, EventType.refactoring, 'Refactor-$tag', 1));
    }
    if (rnd.nextDouble() < 0.03) {
      events.add(SimEvent(tag, EventType.securityAlarm, 'Sec-$tag', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.bigOrder, 'Order-$tag', 1));
    }
    if (rnd.nextDouble() < 0.05) {
      events.add(SimEvent(tag, EventType.reverted, 'Revert-$tag', 1));
    }
  }
  return events;
}
