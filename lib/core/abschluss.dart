// Abschluss-Report: Was ist gelaufen, und was davon hat Geld gekostet?
//
// LEITGEDANKE: Der Report ERZAEHLT NICHT, er RECHNET. Jede Zahl hier stammt
// aus dem Hauptbuch des Spiels (Firma.buchungen) oder aus den gebuchten
// Kennzahlen (Firma.huerden, verloreneTage, verzugTage ...). Damit kann der
// Report nicht luegen: er widerspricht sich nicht mit dem Spielstand, weil
// er aus demselben Spielstand gelesen wird.
//
// Der Report ist REINE AUSWERTUNG — kein Widget, kein Netzwerk. Die
// LLM-Anbindung (berater.dart) setzt darauf auf und bekommt nur die
// strukturierten Zahlen. Das Token des Spielers sieht diese Datei nie.
//
// WAS DER REPORT BEANTWORTET:
//   1. Was steht am Ende auf dem Konto? (Ergebnis)
//   2. Wohin ist das Geld geflossen? (Verlustposten, sortiert nach Betrag)
//   3. Was hat den groessten Einzelhebel gehabt? (teuerste Posten)
//   4. Was haette man besser machen koennen? (Gegenfaktisch, aus Zahlen)
//
// Punkt 4 ist der Kern der Anforderung: "analysieren, was man haette besser
// machen koennen". Deshalb ist er NICHT als Moral formuliert, sondern als
// Rechnung: "X kostete Y EUR; bei Z haetten es W EUR weniger sein koennen."

import 'format.dart';
import 'economy.dart';
import 'firmenakte.dart';
import 'lernziele.dart';
import 'sterne.dart';
import 'firmenfortsetzung.dart';
import 'firma.dart';
import 'monte_carlo.dart';
import 'situationen.dart';
import 'fehlvorstellung.dart';
import 'hilfestufe.dart';
import 'lerneffekt.dart';
import 'vorhersage.dart';
import 'wissenscheck.dart';

/// Eine Kostenstelle mit Betrag — die Bausteine des Reports.
///
/// [betrag] ist immer positiv (Kosten). Die Richtung (Einnahme/Ausgabe)
/// steckt im [art], nicht im Vorzeichen — sonst muesste die UI raten.
class Posten {
  final String titel;
  final String erklaerung;
  final double betrag;

  /// Woher die Zahl kommt — damit der Spieler sie im Hauptbuch findet.
  /// Leer, wenn die Zahl aus einer Kennzahl statt aus einer Buchung stammt.
  final String quelle;

  const Posten({
    required this.titel,
    required this.erklaerung,
    required this.betrag,
    this.quelle = '',
  });

  Map<String, Object?> toJson() => {
        'titel': titel,
        'erklaerung': erklaerung,
        'betrag': double.parse(betrag.toStringAsFixed(2)),
        'quelle': quelle,
      };
}

/// Ein Vorschlag: "DAS haette man besser machen koennen."
///
/// KEIN Vorwurf, sondern eine Rechnung mit Gegenprobe:
/// Was ist passiert, was hat es gekostet, was waere die Alternative gewesen,
/// und was haette sie gebracht. [ersparnis] ist der geschaetzte Unterschied
/// in EUR — die Zahl, an der man die Guete des Vorschlags messen kann.
class Lehre {
  final String titel;
  final String beobachtung;
  final String empfehlung;

  /// Geschaetzte Ersparnis in EUR. 0 = lehrreich, aber ohne Preis.
  final double ersparnis;

  /// Wie sicher ist die Zahl? 'gemessen' = direkt aus dem Hauptbuch,
  /// 'gerechnet' = aus Buchungen hochgerechnet, 'geschaetzt' = Faustregel.
  final String beleg;

  /// AN-05: Die GEGENPROBE als Satz — „Haettest du die Retros gehalten,
  /// laege das Kapital bei etwa X EUR".
  ///
  /// Sie wird aus einem ECHTEN Monte-Carlo-Lauf mit GEAENDERTER Policy
  /// gerechnet (siehe [Gegenprobe]) — keine erfundene Zahl. Ist fuer eine
  /// Lehre keine ehrliche Rechnung moeglich, bleibt das Feld null und wird
  /// NICHT angezeigt.
  final String? gegenprobe;

  /// AN-05: Das in der [gegenprobe] genannte Kapital (Median der Monte-Carlo-
  /// Laeufe). null = keine Gegenprobe. Eigener Zahlenwert, damit die UI ihn
  /// ohne Textparsing zeigen kann.
  final double? gegenprobeKapital;

  const Lehre({
    required this.titel,
    required this.beobachtung,
    required this.empfehlung,
    this.ersparnis = 0,
    this.beleg = 'gerechnet',
    this.gegenprobe,
    this.gegenprobeKapital,
  });

  /// AN-05: Gibt es eine berechnete Gegenprobe? Nur dann wird sie gezeigt.
  bool get hatGegenprobe => gegenprobe != null && gegenprobeKapital != null;

  /// Kopie mit gesetzter Gegenprobe (die Zahl kommt aus dem Monte-Carlo).
  Lehre mitGegenprobe(String text, double kapital) => Lehre(
        titel: titel,
        beobachtung: beobachtung,
        empfehlung: empfehlung,
        ersparnis: ersparnis,
        beleg: beleg,
        gegenprobe: text,
        gegenprobeKapital: kapital,
      );

  Map<String, Object?> toJson() => {
        'titel': titel,
        'beobachtung': beobachtung,
        'empfehlung': empfehlung,
        'ersparnis': double.parse(ersparnis.toStringAsFixed(2)),
        'beleg': beleg,
        if (gegenprobe != null) 'gegenprobe': gegenprobe,
        if (gegenprobeKapital != null)
          'gegenprobeKapital':
              double.parse(gegenprobeKapital!.toStringAsFixed(2)),
      };
}

/// AN-05: Die GEGENPROBE — „Haettest du die Retros gehalten, laege das
/// Kapital bei etwa X EUR".
///
/// WARUM ES DIESE KLASSE GIBT:
///   Eine Lehre behauptet, eine andere Haltung haette sich ausgezahlt. Diese
///   Behauptung darf keine Faustregel sein, sie muss RECHENBAR sein. Die
///   Schattenlinie (`SchattenLinie.ohneEntscheidungen`) zeigt nur den
///   geraden Weg OHNE Entscheidungsbuchungen — sie beantwortet NICHT „was
///   waere bei einer anderen POLICY gewesen".
///
///   Deshalb rechnet die Gegenprobe den ECHTEN Monte-Carlo-Kern mit einer
///   GEAENDERTEN Policy: derselbe Plan (Startkapital, Qualitaet, Schulden,
///   Projektzeit, Ereignis-Seeds) wird viele Male gespielt, aber die
///   Entscheidungen werden ANDERS beantwortet. Der Vergleich der Mediane
///   (p50) sagt, wohin das Kapital laeuft — nicht ein einzelner Lauf.
///
/// SIM-01 (Determinismus):
///   Das Szenario wird FEST aus der Firma gebaut, die Seeds sind fest
///   (MonteCarlo.seedSchritt). Kein ungeseedetes Random, kein DateTime.now.
///   Dieselbe Firma ergibt dieselbe Gegenprobe.
///
/// EHRLICHKEIT:
///   Die Zahl stammt IMMER aus dem Monte-Carlo — sie wird nirgends
///   erfunden. Ist keine ehrliche Rechnung moeglich (keine Kosten, leeres
///   Projekt, keine passende Policy), liefert [fuer] null und die Lehre
///   zeigt keine Gegenprobe.
class Gegenprobe {
  const Gegenprobe._();

  /// Wie viele Laeufe je Policy — klein genug fuer den Bericht, gross genug
  /// fuer stabile Mediane. Fest: die Zahl der Laeufe ist Teil der Rechnung.
  static const int laeufe = 120;

  /// Rechnet die Gegenprobe fuer eine [Firma] unter der alternativen
  /// [policy] (,,anders entschieden").
  ///
  /// [haltung] ist der lesbare Name der alternativen Haltung fuer den Satz
  /// (z. B. 'Zeremonien halten'). [wasWaere] beschreibt die Gegenprobe in
  /// Worten (z. B. 'Haettest du die Retros gehalten').
  ///
  /// Rueckgabe: der Text mit dem Median-Endkapital — oder null, wenn keine
  /// ehrliche Rechnung moeglich ist.
  static ({String text, double kapital})? fuer(
    Firma firma, {
    required SimSpieler policy,
    required String wasWaere,
  }) {
    // Ohne echten Projektverlauf gibt es nichts zu vergleichen.
    if (firma.projektTage < 1) return null;

    // EHRLICHKEITSREGEL: Der Monte-Carlo braucht einen LEBENSFAEHIGEN Start.
    // Waere das Projekt schon am ersten Tag insolvent (Schulden >= Kapital),
    // spielt jede Policy nur 0 Tage — die Zahl waere bedeutungslos (alle
    // Policen ergaeben denselben Startwert). Dann gibt es KEINE ehrliche
    // Gegenprobe: wir liefern null statt einer Scheinzahl.
    if (firma.schulden >= firma.startKapital) return null;

    // Das Szenario kommt aus der ECHTEN Lage der Firma — der Spieler startete
    // mit diesem Kapital/dieser Qualitaet und spielte so viele Tage.
    final szenario = SimSzenario(
      firma.name,
      startKapital: firma.startKapital,
      startQualitaet: firma.qualitaet,
      startReputation: firma.reputation,
      startBugs: firma.offeneBugs,
      startDebt: firma.schulden,
      projektTage: firma.projektTage,
    );

    final ergebnis = MonteCarlo.simuliere(
      szenario: szenario,
      spieler: policy,
      laeufe: laeufe,
    );
    if (ergebnis.anzahl == 0) return null;

    final kapital = ergebnis.kapitalPerzentil(0.5);
    final text = '$wasWaere, laege das Kapital bei etwa '
        '${formatGeld(kapital)} '
        '(${policy.bezeichnung}, Median aus $laeufe Laeufen).';
    return (text: text, kapital: kapital);
  }
}

/// SD-03: Eine einzelne Entscheidung als GESCHICHTE fuer den Abschluss.
///
/// Sie nennt die damalige Situation, die gewaehlte Haltung und — wenn die
/// Wahl eine Folge nach sich zog — den erzaehlten Ausgang. Der Bericht
/// listet die drei folgenreichsten; "folgenreich" heisst: die Wahl hatte
/// eine Folge (Kette) und bewegte am meisten Geld.
class EntscheidungsStory {
  /// Der Titel der damaligen Situation.
  final String titel;

  /// Der Options-Zweig der Wahl: 'schnell' | 'mitte' | 'gruendlich'.
  final String zweig;

  /// Der Kapital-Effekt der Wahl (kann negativ sein).
  final double kapitalEffekt;

  /// Zog die Wahl eine Folge-Situation nach sich? (SD-03-Ketten.)
  final bool mitFolge;

  /// Die erzaehlte Folge — null, wenn die Wahl keine Folge hatte.
  final String? folgeText;

  const EntscheidungsStory({
    required this.titel,
    required this.zweig,
    required this.kapitalEffekt,
    this.mitFolge = false,
    this.folgeText,
  });

  /// Die Haltung als lesbares Wort (fuer die Anzeige).
  String get zweigLabel => switch (zweig) {
        'schnell' => 'schneller Weg',
        'gruendlich' => 'gründlicher Weg',
        _ => 'Kompromiss',
      };

  /// Die Tragweite — sortierbar. Negative Effekte zaehlen mit ihrem Betrag.
  double get tragweite => kapitalEffekt.abs() + (mitFolge ? 500 : 0);
}

/// AN-04: Ein KAPITEL des Abschlussberichts als Erzaehlung.
///
/// WARUM EIGENE DATENSTRUKTUR:
///   Der Bericht war bisher eine Sammlung loser Kennzahlen („Ergebnis:
///   -3.200 EUR", „Huerden: 7"). Das beantwortet nicht die Frage, die ein
///   Spieler am Ende stellt: „Wie lief das Projekt eigentlich?" Diese Klasse
///   macht aus denselben Zahlen einen ROTEN FADEN — jedes Kapitel hat einen
///   Titel und einen erzaehlten Text in klaren deutschen Saetzen.
///
/// EHRLICHKEIT:
///   Der Text wird NICHT erfunden, sondern aus dem Report gerechnet. Jede
///   genannte Zahl stammt aus [AbschlussReport] und damit aus demselben
///   Spielstand wie das Hauptbuch. Dieselben Zahlen ergeben dieselbe
///   Erzaehlung (SIM-01: keine Zufallsanteile).
class BerichtKapitel {
  /// Der Kapitel-Titel, z. B. „Der Start" oder „Was geschah".
  final String titel;

  /// Der erzaehlte Text — ein zusammenhaengender Absatz mit den echten Zahlen.
  final String text;

  const BerichtKapitel({required this.titel, required this.text});

  Map<String, Object?> toJson() => {'titel': titel, 'text': text};
}

/// Der ganze Abschluss-Report. Unveraenderlich — einmal gebaut, dann
/// gelesen. Aus denselben Zahlen ergeben sich immer dieselben Werte
/// (SIM-01: keine Zufallsanteile in der Auswertung).
class AbschlussReport {
  final String firmenname;
  final String projektart;

  // --- Ergebnis -----------------------------------------------------------
  final double startKapital;
  final double endKapital;
  final double umsatz;
  final double aufwand;
  final double ergebnis;
  final double firmenwert;

  /// Der Deckungsgrad in Prozent. >100 = Gewinn, <100 = Verlust.
  double get deckung => aufwand <= 0 ? 100 : umsatz / aufwand * 100;
  bool get imPlus => ergebnis >= 0;

  /// GP-LOOP-09: Der Anteil des Umsatzes, der aus REPO-Aktivitaet stammt
  /// (gemergte Features/PRs und gelieferte Tickets). Das Spiel soll von
  /// der Repo-Aktivitaet getragen werden — der Zielwert ist >= 50 %.
  double get repoUmsatzAnteil {
    if (umsatz <= 0) return 0;
    final repo = einnahmen
        .where((p) =>
            p.titel == 'Merges' ||
            p.titel == 'Bug-Behebungen' ||
            p.titel == 'Releases')
        .fold(0.0, (s, p) => s + p.betrag);
    return repo / umsatz;
  }

  /// GP-LOOP-09: Traegt die Repo-Aktivitaet den Umsatz (>= 50 %)?
  bool get repoTraegt => repoUmsatzAnteil >= 0.5;

  /// GP-RET-01: Ein Satz, was die Firma UEBER das Projekt hinaus mitnimmt.
  /// Bleibend sind Ruf, Kapital und die daraus folgende Buero-/Team-Stufe —
  /// die Firma stirbt nicht mit dem Release. Leer nur ohne Firma.
  String uebergabeSatz() => Firmenfortsetzung(
        stand: EngineState(
          capital: endKapital,
          reputation: endReputation,
          quality: endQualitaet,
          openBugs: offeneBugs,
        ),
      ).uebergabeText();

  // --- Verlauf ------------------------------------------------------------
  final int geplanteTage;
  final int tatsaechlicheTage;

  /// UX-19: Tatsächlich gespielte Tage bei vorzeitigem Spielende (z. B. Insolvenz
  /// oder Abbruch wegen Verzug > 50 %). Ist null oder gleich [tatsaechlicheTage],
  /// wenn das Projekt bis zum geplanten/verschobenen Ende durchlief.
  final int? gespielteTage;
  final int huerden;
  final int verloreneTage;
  final double endQualitaet;
  final double endReputation;
  final int offeneBugs;
  final int merges;
  final int zeremonienGehalten;
  final int zeremonienUebersprungen;

  // --- Auswertung ---------------------------------------------------------
  /// Alle Kostenposten, absteigend nach Betrag. Der erste Posten ist der
  /// groesste Hebel — deshalb steht er oben.
  final List<Posten> kosten;

  /// Alle Einnahmeposten.
  final List<Posten> einnahmen;

  /// Was man besser machen koennen — sortiert nach Ersparnis.
  final List<Lehre> lehren;

  /// SD-03: Die GESCHICHTE der folgenreichsten Entscheidungen — bis zu drei,
  /// nach Tragweite sortiert. Jeder Eintrag nennt den Titel der Situation
  /// und (wenn sie eine Folge nach sich zog) den erzaehlten Ausgang.
  final List<EntscheidungsStory> entscheidungsGeschichte;

  /// AN-04: Der Bericht als zusammenhaengende ERZAEHLUNG — geordnete Kapitel
  /// (Start, Verlauf, Entscheidungen, Ausgang, Lehren) mit Titel und Text.
  /// Additiv: die Kennzahlen oben bleiben unveraendert, die Kapitel setzen
  /// sie in einen roten Faden.
  final List<BerichtKapitel> kapitel;

  /// DAR-02 (Review 5): Die FIRMENAKTE — Kostenrechnung, GuV, Bilanz und
  /// Kapitalfluss aus demselben Hauptbuch. Null, wenn der Report nicht aus
  /// einer Firma entstand (Tests).
  final Firmenakte? firmenakte;

  /// MEC-03 (Review 5): Endete die Partie insolvent? Der Abschluss braucht das
  /// fuer die wirtschaftlichen Siegbedingungen (ohne Lieferung kein Sieg).
  final bool insolvent;

  const AbschlussReport({
    required this.firmenname,
    required this.projektart,
    required this.startKapital,
    required this.endKapital,
    required this.umsatz,
    required this.aufwand,
    required this.ergebnis,
    required this.firmenwert,
    required this.geplanteTage,
    required this.tatsaechlicheTage,
    this.gespielteTage,
    required this.huerden,
    required this.verloreneTage,
    required this.endQualitaet,
    required this.endReputation,
    required this.offeneBugs,
    required this.merges,
    required this.zeremonienGehalten,
    required this.zeremonienUebersprungen,
    required this.kosten,
    required this.einnahmen,
    required this.lehren,
    this.entscheidungsGeschichte = const [],
    this.kapitel = const [],
    this.firmenakte,
    this.insolvent = false,
  });

  int get verzugTage => tatsaechlicheTage - geplanteTage;

  /// UX-19: Prüft, ob der Verzug über der 50-%-Abbruchschwelle liegt.
  bool get istVerzugNiederlage =>
      geplanteTage > 0 && verzugTage > (geplanteTage * 0.5).floor();

  /// UX-19: Prüft, ob die Partie vorzeitig (vor Erreichen der Prognose) endete.
  bool istVorzeitigBeendet({bool? insolventOverride}) {
    final istInsolvent = insolventOverride ?? insolvent;
    if (istInsolvent || istVerzugNiederlage) return true;
    return gespielteTage != null && gespielteTage! < tatsaechlicheTage;
  }

  /// UX-19: Nennt den Ausgang und seinen Grund in einem klaren Satz.
  String ausgangGrundSatz({bool? insolventOverride}) {
    final istInsolvent = insolventOverride ?? insolvent;
    final endTag = gespielteTage ?? tatsaechlicheTage;
    if (istInsolvent) {
      return 'Niederlage: Insolvenz an Tag $endTag — Kapital und Kreditrahmen sind erschöpft.';
    }
    if (istVerzugNiederlage) {
      return 'Niederlage: Verzug über 50 % ($verzugTage Tage Verzug bei $geplanteTage geplanten Tagen).';
    }
    final verzugOk =
        geplanteTage <= 0 || verzugTage <= (geplanteTage * 0.20).floor();
    if (imPlus && endQualitaet >= 58 && offeneBugs <= 4 && verzugOk) {
      return 'Sieg: Projekt erfolgreich abgeschlossen und alle Kernziele erreicht.';
    }
    return 'Ziele verfehlt: Das Projekt wurde abgeschlossen, verfehlte aber die Zielvorgaben.';
  }

  /// Der groesste einzelne Kostenposten — die „eine Sache".
  Posten? get groessterPosten => kosten.isEmpty ? null : kosten.first;

  /// LRN-05: Der Wissenscheck aus DIESEM Spielverlauf.
  ///
  /// Die Fragen entstehen aus den Zahlen dieses Reports (und, wenn
  /// vorhanden, aus der Firmenakte) — kein zweiter Fragenkatalog, keine
  /// erfundene Wahrheit. Ohne Firmenakte faellt die Bilanz-Frage weg.
  List<WissensFrage> get wissenscheck => WissenscheckKatalog.aus(
        umsatz: umsatz,
        aufwand: aufwand,
        ergebnis: ergebnis,
        firmenwert: firmenwert,
        geplanteTage: geplanteTage,
        tatsaechlicheTage: tatsaechlicheTage,
        huerden: huerden,
        verloreneTage: verloreneTage,
        eigenkapital: firmenakte?.eigenkapital,
        schulden: firmenakte?.schulden,
        rueckstellungen: firmenakte?.rueckstellungen,
        kasse: firmenakte?.kasse,
      );

  /// LRN-06: die gezielten Korrekturen zu einem Wissenscheck-Ergebnis.
  ///
  /// Der Report kennt die Fragen DIESER Partie, der Spieler liefert die
  /// Antworten — beides zusammen ergibt je Fehlvorstellung die Korrektur.
  /// Nichts wird dazuerfunden (`loeseFehlvorstellungenAuf`); wer richtig
  /// getippt hat, bekommt keinen Befund.
  List<FehlvorstellungsBefund> lernkorrekturen(WissenscheckErgebnis ergebnis) =>
      loeseFehlvorstellungenAuf(wissenscheck, ergebnis);

  /// LRN-07: Der Hilfe-Stand zu den Antworten DIESER Partie.
  ///
  /// Der Report kennt den Verlauf, der Spieler liefert seine Antworten —
  /// die Vorhersagen (LRN-03) und/oder den Wissenscheck (LRN-05). Zusammen
  /// ergibt das die [Hilfestufe]: wie viel Hilfe das Spiel diesem Spieler
  /// noch vorfuehrt. Die Rampe selbst steht in `lib/core/hilfestufe.dart`;
  /// der Report reicht sie nur durch, damit die Ansicht EINE Quelle hat.
  Hilfestufe hilfestufe({
    VorhersageBilanz? vorhersage,
    WissenscheckErgebnis? wissenscheckErgebnis,
  }) =>
      HilfeRegler.stufeFuer(Koennen.ausQuellen(
        vorhersage: vorhersage,
        wissenscheck: wissenscheckErgebnis,
      ));

  /// Der Satz zum Hilfe-Stand (siehe [hilfestufe]) — er nennt dem Spieler
  /// immer die Messung, damit die Hilfe nicht kommentarlos verschwindet.
  String hilfeHinweis({
    VorhersageBilanz? vorhersage,
    WissenscheckErgebnis? wissenscheckErgebnis,
  }) =>
      HilfeRegler.hinweisFuer(Koennen.ausQuellen(
        vorhersage: vorhersage,
        wissenscheck: wissenscheckErgebnis,
      ));

  /// LRN-12: Der Lerneffekt dieser Partie — Vorwissen gegen Wissen nach dem
  /// Spiel.
  ///
  /// Der Report kennt den Verlauf und damit die Prüffragen dieses Laufs
  /// (`wissenscheck`); die lernende Person liefert ihre Antworten im Vor- und
  /// Nachtests. Beides zusammen ergibt den Zuwachs je Lernziel. Die Messung
  /// selbst steht in `lib/core/lerneffekt.dart` — der Report reicht sie nur
  /// durch, damit es EINE Quelle gibt.
  Lerneffekt lerneffekt({
    required WissenscheckErgebnis vorher,
    required WissenscheckErgebnis nachher,
    String? lernende,
  }) =>
      Lerneffekt.aus(
        lernende: lernende ?? firmenname,
        vorher: vorher,
        nachher: nachher,
      );

  /// Die wirksamste Lehre (groesste Ersparnis). null, wenn keine mit Preis.
  Lehre? get wirksamsteLehre {
    final mitPreis = lehren.where((l) => l.ersparnis > 0).toList()
      ..sort((a, b) => b.ersparnis.compareTo(a.ersparnis));
    return mitPreis.isEmpty ? null : mitPreis.first;
  }

  /// Geschaetzte Gesamtersparnis, wenn alle Lehren umgesetzt worden waeren.
  /// BEWUSST die Summe der Einzelposten und KEIN „so haette es laufen
  /// muessen"-Versprechen: die Lehren ueberschneiden sich teils, deshalb
  /// ist das eine Obergrenze, kein Ergebnis.
  double get ersparnisObergrenze => lehren.fold(0.0, (s, l) => s + l.ersparnis);

  Map<String, Object?> toJson() => {
        'firmenname': firmenname,
        'projektart': projektart,
        'ergebnis': {
          'startKapital': _r(startKapital),
          'endKapital': _r(endKapital),
          'umsatz': _r(umsatz),
          'aufwand': _r(aufwand),
          'ergebnis': _r(ergebnis),
          'firmenwert': _r(firmenwert),
          'deckungProzent': _r(deckung),
          'imPlus': imPlus,
        },
        'verlauf': {
          'geplanteTage': geplanteTage,
          'tatsaechlicheTage': tatsaechlicheTage,
          'verzugTage': verzugTage,
          'huerden': huerden,
          'verloreneTage': verloreneTage,
          'qualitaet': _r(endQualitaet),
          'reputation': _r(endReputation),
          'offeneBugs': offeneBugs,
          'merges': merges,
          'zeremonienGehalten': zeremonienGehalten,
          'zeremonienUebersprungen': zeremonienUebersprungen,
        },
        'kosten': [for (final p in kosten) p.toJson()],
        'einnahmen': [for (final p in einnahmen) p.toJson()],
        'lehren': [for (final l in lehren) l.toJson()],
        'kapitel': [for (final k in kapitel) k.toJson()],
      };

  static double _r(double v) => double.parse(v.toStringAsFixed(2));

  // ------------------------------------------------------------------------
  // BUCHHALTUNG — der Report entsteht hier, aus dem Spielstand.
  // ------------------------------------------------------------------------

  /// Baut den Report aus einer Firma. Dies ist der EINZIGE Konstruktor,
  /// den die UI braucht.
  ///
  /// Gelesen wird ausschliesslich ueber die lesbaren Sichten der Firma
  /// (#102) — kein Direktzugriff auf engine.s oder engine.ledger.
  factory AbschlussReport.aus(Firma firma, {int? gespielteTage}) {
    final buchungen = firma.buchungen;

    // --- Einnahmen und Ausgaben aus dem Hauptbuch trennen ---------------
    // Die Buchungen tragen cause/formula/amount. Einnahmen sind positive
    // Betraege, Ausgaben negative — die Vorzeichensetzung stammt aus der
    // Engine und wird hier NICHT neu interpretiert.
    // OEK-03/OEK-06 (Review 5): Umsatz und Aufwand zaehlen NUR, wenn die
    // Buchung ERFOLGSWIRKSAM ist. Vorher entschied allein das Vorzeichen —
    // ein Darlehen (Geld ohne Erfolg) erschien damit als UMSATZ, und eine
    // Rueckstellungs-Zahlung als zweiter Aufwand.
    double summe(bool positiv) => buchungen
        .where((b) => wirkungVon(b.art).erfolg)
        .where((b) => positiv ? b.amount > 0 : b.amount < 0)
        .fold(0.0, (s, b) => s + b.amount.abs());

    final umsatz = summe(true);
    final aufwand = summe(false);

    // --- Kosten nach Ursache gruppieren ---------------------------------
    // Der Report soll sagen "DAS hat am meisten gekostet". Also werden
    // die Buchungen nach ihrer Ursache zusammengefasst — nicht einzeln
    // aufgelistet, sonst stehen 90 Zeilen "Fixkosten" da.
    final proUrsache = <String, double>{};
    final erklaerung = <String, String>{};
    for (final b in buchungen) {
      if (b.amount >= 0) continue; // nur Kosten
      if (!wirkungVon(b.art).erfolg) continue; // keine Tilgung/Finanzierung
      final gruppe = _gruppe(b.art);
      proUrsache[gruppe] = (proUrsache[gruppe] ?? 0) + b.amount.abs();
      // Die erste gefundene Formel ist die Erklaerung der Gruppe.
      erklaerung.putIfAbsent(gruppe, () => b.formula);
    }

    final kosten = [
      for (final e in proUrsache.entries)
        Posten(
          titel: e.key,
          erklaerung: erklaerung[e.key] ?? '',
          betrag: e.value,
          quelle: 'Hauptbuch',
        ),
    ]..sort((a, b) => b.betrag.compareTo(a.betrag));

    // --- Einnahmen nach Ursache -----------------------------------------
    final einProUrsache = <String, double>{};
    for (final b in buchungen) {
      if (b.amount <= 0) continue;
      if (!wirkungVon(b.art).erfolg) continue; // keine Finanzierung
      final gruppe = _gruppe(b.art);
      einProUrsache[gruppe] = (einProUrsache[gruppe] ?? 0) + b.amount;
    }
    final einnahmen = [
      for (final e in einProUrsache.entries)
        Posten(
          titel: e.key,
          erklaerung: '',
          betrag: e.value,
          quelle: 'Hauptbuch',
        ),
    ]..sort((a, b) => b.betrag.compareTo(a.betrag));

    final report = AbschlussReport(
      firmenname: firma.name,
      projektart: firma.projektartBezeichnung,
      startKapital: firma.startKapital,
      endKapital: firma.kapital,
      umsatz: umsatz,
      aufwand: aufwand,
      ergebnis: umsatz - aufwand,
      firmenwert: firma.firmenwert,
      geplanteTage: firma.geplanteTage,
      tatsaechlicheTage: firma.projektTage,
      gespielteTage: gespielteTage ?? firma.tag,
      huerden: firma.huerden,
      verloreneTage: firma.verloreneTage,
      endQualitaet: firma.qualitaet,
      endReputation: firma.reputation,
      offeneBugs: firma.offeneBugs,
      merges: firma.merges,
      zeremonienGehalten: firma.zeremonienGehalten,
      zeremonienUebersprungen: firma.zeremonienUebersprungen,
      kosten: kosten,
      einnahmen: einnahmen,
      lehren: const [], // wird gleich gefuellt
      // DAR-02: Die Firmenakte kommt aus DEMSELBEN Hauptbuch.
      firmenakte: Firmenakte.aus(
        buchungen: buchungen,
        kasse: firma.kapital,
        ergebnis: umsatz - aufwand,
        startKapital: firma.startKapital,
        schulden: firma.schulden,
      ),
      insolvent: firma.insolvent,
    );

    return report
        .mitLehren(_lehrenAus(report, firma))
        .mitGeschichte(_geschichteAus(firma))
        .mitKapiteln();
  }

  /// Kopie mit gesetzten Lehren — weil die Lehren den Report selbst lesen.
  /// SD-03: uebernimmt auch die Entscheidungs-Geschichte.
  AbschlussReport mitLehren(List<Lehre> neue) => AbschlussReport(
        firmenname: firmenname,
        projektart: projektart,
        startKapital: startKapital,
        endKapital: endKapital,
        umsatz: umsatz,
        aufwand: aufwand,
        ergebnis: ergebnis,
        firmenwert: firmenwert,
        geplanteTage: geplanteTage,
        tatsaechlicheTage: tatsaechlicheTage,
        gespielteTage: gespielteTage,
        huerden: huerden,
        verloreneTage: verloreneTage,
        endQualitaet: endQualitaet,
        endReputation: endReputation,
        offeneBugs: offeneBugs,
        merges: merges,
        zeremonienGehalten: zeremonienGehalten,
        zeremonienUebersprungen: zeremonienUebersprungen,
        kosten: kosten,
        einnahmen: einnahmen,
        lehren: neue,
        entscheidungsGeschichte: entscheidungsGeschichte,
        kapitel: kapitel,
        firmenakte: firmenakte,
        insolvent: insolvent,
      );

  /// SD-03: Kopie mit gesetzter Entscheidungs-Geschichte.
  AbschlussReport mitGeschichte(List<EntscheidungsStory> neue) =>
      AbschlussReport(
        firmenname: firmenname,
        projektart: projektart,
        startKapital: startKapital,
        endKapital: endKapital,
        umsatz: umsatz,
        aufwand: aufwand,
        ergebnis: ergebnis,
        firmenwert: firmenwert,
        geplanteTage: geplanteTage,
        tatsaechlicheTage: tatsaechlicheTage,
        gespielteTage: gespielteTage,
        huerden: huerden,
        verloreneTage: verloreneTage,
        endQualitaet: endQualitaet,
        endReputation: endReputation,
        offeneBugs: offeneBugs,
        merges: merges,
        zeremonienGehalten: zeremonienGehalten,
        zeremonienUebersprungen: zeremonienUebersprungen,
        kosten: kosten,
        einnahmen: einnahmen,
        lehren: lehren,
        entscheidungsGeschichte: neue,
        kapitel: kapitel,
        firmenakte: firmenakte,
        insolvent: insolvent,
      );

  /// AN-04: Kopie mit gesetzten Kapiteln.
  AbschlussReport mitKapiteln() => AbschlussReport(
        firmenname: firmenname,
        projektart: projektart,
        startKapital: startKapital,
        endKapital: endKapital,
        umsatz: umsatz,
        aufwand: aufwand,
        ergebnis: ergebnis,
        firmenwert: firmenwert,
        geplanteTage: geplanteTage,
        tatsaechlicheTage: tatsaechlicheTage,
        gespielteTage: gespielteTage,
        huerden: huerden,
        verloreneTage: verloreneTage,
        endQualitaet: endQualitaet,
        endReputation: endReputation,
        offeneBugs: offeneBugs,
        merges: merges,
        zeremonienGehalten: zeremonienGehalten,
        zeremonienUebersprungen: zeremonienUebersprungen,
        kosten: kosten,
        einnahmen: einnahmen,
        lehren: lehren,
        entscheidungsGeschichte: entscheidungsGeschichte,
        kapitel: _kapitelAus(this),
        firmenakte: firmenakte,
        insolvent: insolvent,
      );

  /// AN-04: Der rote Faden „So lief das Projekt" — als geordnete Kapitel.
  ///
  /// Jedes Kapitel wird aus den ECHTEN Zahlen dieses Reports erzaehlt; es
  /// gibt keine erfundenen Werte. Reihenfolge = Chronologie: Start -> Verlauf
  /// -> Entscheidungen -> Ausgang -> Lehren.
  static List<BerichtKapitel> _kapitelAus(AbschlussReport r) => [
        BerichtKapitel(
          titel: 'Der Start',
          text: '${r.firmenname} startete als '
              '${r.projektart.toLowerCase().contains('projekt') ? r.projektart : '${r.projektart}-Projekt'} '
              'mit ${_eur0(r.startKapital)} Kapital '
              'und einer geplanten Laufzeit von ${r.geplanteTage} Tagen. '
              'Das Ziel war klar: das Projekt bis zum Release bringen — und '
              'dabei im Plus bleiben.',
        ),
        BerichtKapitel(
          titel: 'Der Verlauf',
          text: r._verlaufText(),
        ),
        if (r.entscheidungsGeschichte.isNotEmpty)
          BerichtKapitel(
            titel: 'Die Entscheidungen',
            text: r._entscheidungenText(),
          ),
        BerichtKapitel(
          titel: 'Der Ausgang',
          text: r._ausgangText(),
        ),
        // MEC-03 (Review 5): Die wirtschaftlichen Siegbedingungen.
        BerichtKapitel(
          titel: 'Die Siegbedingungen',
          text: r._siegbedingungenText(),
        ),
        // LRN-04 (Review 5): Die Ursachenkette — warum es so kam.
        if (r.kosten.isNotEmpty)
          BerichtKapitel(
            titel: 'Die Ursachenkette',
            text: r._ursachenketteText(),
          ),
        if (r.lehren.isNotEmpty)
          BerichtKapitel(
            titel: 'Was bleibt',
            text: r._lehrenText(),
          ),
        // DAR-02 (Review 5): Die Firmenakte — Kosten, Bilanz, Kapitalfluss.
        if (r.firmenakte != null)
          BerichtKapitel(
            titel: 'Die Firmenakte',
            text: r._firmenakteText(r.firmenakte!),
          ),
      ];

  /// DAR-02: Kostenrechnung, Bilanz und Kapitalfluss in zwei Saetzen.
  ///
  /// Alle Zahlen kommen aus [Firmenakte] — derselbe Rechenweg wie im Test,
  /// kein zweites Wissen in der Anzeige.
  String _firmenakteText(Firmenakte a) {
    final saetze = <String>[];
    saetze.add('Die Kosten lagen bei ${_eur0(a.kostenGesamt)} — davon '
        '${(a.fixkostenAnteil * 100).toStringAsFixed(0)} % fix (Miete, Team, '
        'Zinsen) und der Rest variabel');
    if (a.punkte > 0) {
      saetze.add('je geliefertem Punkt waren das ${_eur0(a.kostenProPunkt)}');
    }
    saetze.add('Die Bilanz steht bei Aktiva ${_eur0(a.aktiva)} und Passiva '
        '${_eur0(a.passiva)} — '
        '${a.bilanzAusgeglichen ? 'ausgeglichen' : 'NICHT ausgeglichen'}');
    if (a.schulden != 0 || a.rueckstellungen != 0) {
      saetze.add('darin Verbindlichkeiten: ${_eur0(a.schulden)} Kredit und '
          '${_eur0(a.rueckstellungen)} Rueckstellungen');
    }
    return '${saetze.join('. ')}.';
  }

  /// MEC-03 (Review 5): Die wirtschaftlichen SIEGBEDINGUNGEN — benannt und
  /// begruendet. Keine erfundenen Kriterien: alles aus den Kennzahlen des
  /// Abschlusses.
  String _siegbedingungenText() {
    final s = Siegbedingungen.ausReport(
      imPlus: imPlus,
      insolvent: insolvent,
      ohneVerzug: verzugTage <= 0,
      qualitaet: endQualitaet,
      endKapital: endKapital,
    );
    final teile = [
      for (final b in s.liste)
        '${b.name} (${b.erfuellt ? 'erfüllt' : 'offen'})',
    ];
    final offen = s.offene;
    final schluss = offen.isEmpty
        ? 'Alle Bedingungen erfüllt — ein sauberer Sieg.'
        : 'Offen: ${offen.map((b) => b.name).join(', ')}.';
    return 'Erfüllt: ${s.anzahlErfuellt} von ${s.liste.length} '
        '(${teile.join(' · ')}). $schluss';
  }

  /// LRN-04 (Review 5): Die URSSACHENKETTE — warum es so kam.
  ///
  /// Sie fuehrt vom groessten Kostenblock ueber seine Ursache (die Mechanik
  /// und die Lernziele, die sie erklaeren) zur wirksamsten Lehre. Keine
  /// erfundene Kausalitaet: die Posten kommen aus dem Hauptbuch, die Ziele aus
  /// dem Lernziel-Katalog (`fuerKostenGruppe`).
  String _ursachenketteText() {
    final groesster = groessterPosten;
    if (groesster == null) {
      return 'Es gab keine Kosten zu erklären — das Projekt lief ohne Aufwand.';
    }
    final teile = <String>[];
    teile.add('Am teuersten war "${groesster.titel}" mit '
        '${_eur0(groesster.betrag)}');
    if (groesster.erklaerung.isNotEmpty) {
      teile.add('Regel je Buchung: ${groesster.erklaerung}');
    }
    final ziele = fuerKostenGruppe(groesster.titel);
    if (ziele.isNotEmpty) {
      teile.add('Lektion dahinter: ${ziele.first.titel}');
    }
    final lehre = wirksamsteLehre;
    if (lehre != null && lehre.ersparnis > 0) {
      teile.add('wirksamste Gegenmaßnahme: ${lehre.titel} — bis zu '
          '${_eur0(lehre.ersparnis)}');
    }
    return '${teile.join(' — ')}.';
  }

  /// AN-04: Kapitel „Der Verlauf" — Huerden, Verzug und Arbeit in Saetzen.
  String _verlaufText() {
    final teile = <String>[];
    teile.add('Es wurden $merges Merges gelandet');
    if (zeremonienUebersprungen > 0) {
      teile.add('$zeremonienGehalten Zeremonien gehalten und '
          '$zeremonienUebersprungen ausgelassen');
    } else {
      teile.add('$zeremonienGehalten Zeremonien gehalten');
    }
    var satz1 = '${teile.join(', ')}.';

    final satz2 = huerden == 0
        ? 'Es blieb ohne größere Hürden — ein ruhiger Verlauf.'
        : 'Dazwischen schlugen $huerden Hürden zu und kosteten '
            '$verloreneTage ${verloreneTage == 1 ? 'Arbeitstag' : 'Arbeitstage'}. ';

    final satz3 = istVorzeitigBeendet()
        ? 'Die Prognose lag um $verzugTage Tage über den geplanten '
            '$geplanteTage Tagen — Ende an Tag ${gespielteTage ?? tatsaechlicheTage} · '
            'Prognose $tatsaechlicheTage Tage.'
        : verzugTage > 0
            ? 'Das schob das Release um $verzugTage Tage über die geplanten '
                '$geplanteTage Tage hinaus — gebraucht wurden $tatsaechlicheTage.'
            : verzugTage == 0
                ? 'Das Release fiel genau auf den geplanten Termin ($geplanteTage '
                    'Tage) — kein Verzug.'
                : 'Das Projekt blieb um ${-verzugTage} Tage unter der geplanten '
                    'Laufzeit.';

    // Der Verlaufssatz bezieht die Huerden nur ein, wenn es welche gab.
    if (huerden > 0) {
      satz1 = '$satz1 $satz2$satz3';
    } else {
      satz1 = '$satz1 $satz2 $satz3';
    }
    return satz1;
  }

  /// AN-04: Kapitel „Die Entscheidungen" — die folgenreichsten Wahlen.
  String _entscheidungenText() {
    final saetze = <String>[];
    for (final s in entscheidungsGeschichte) {
      final vorzeichen = s.kapitalEffekt > 0 ? '+' : '';
      var satz = 'Bei „${s.titel}" wurde der ${s.zweigLabel} gewählt '
          '($vorzeichen${formatGeld(s.kapitalEffekt)}).';
      if (s.folgeText != null) {
        satz = '$satz Und sie zog eine Folge nach sich: ${s.folgeText}';
      }
      saetze.add(satz);
    }
    return saetze.join(' ');
  }

  /// AN-04: Kapitel „Der Ausgang" — das Ergebnis mit echten Zahlen.
  String _ausgangText() {
    final bilanz = imPlus
        ? 'Am Ende stand ein Plus von ${_eur0(ergebnis)}'
        : 'Am Ende stand ein Verlust von ${_eur0(-ergebnis)}';
    final deckungssatz = 'bei einer Deckung von '
        '${deckung.toStringAsFixed(0)} %';
    final qualitaet = 'Die Codebasis endete bei '
        '${endQualitaet.toStringAsFixed(0)} Qualität und '
        '${endReputation.toStringAsFixed(0)} Reputation.';
    final bugs = offeneBugs == 0
        ? 'Es blieben keine offenen Bugs.'
        : offeneBugs == 1
            ? 'Es blieb 1 offener Bug — bezahlt, aber nicht geliefert.'
            : 'Es blieben $offeneBugs offene Bugs — bezahlt, aber nicht '
                'geliefert.';
    return '$bilanz $deckungssatz (Umsatz ${_eur0(umsatz)} gegen Aufwand '
        '${_eur0(aufwand)}). $qualitaet $bugs';
  }

  /// AN-04: Kapitel „Was bleibt" — die wichtigste Lehre in einem Satz.
  String _lehrenText() {
    final erste = lehren.first;
    final preis = erste.ersparnis > 0
        ? ' Geschätzter Hebel: ${_eur0(erste.ersparnis)}.'
        : '';
    final weitere = lehren.length > 1
        ? ' Insgesamt nennt der Bericht ${lehren.length} Lehren.'
        : '';
    return '${erste.beobachtung} ${erste.empfehlung}$preis$weitere';
  }

  /// Formatierung ganzer Euro mit Tausenderpunkt — wie im uebrigen Bericht.
  static String _eur0(double v) => formatGeld(v);

  /// SD-03: Die GESCHICHTE der folgenreichsten Entscheidungen.
  ///
  /// Quelle sind die getroffenen Optionen (Options-IDs aus dem Katalog).
  /// Sie nennen die Herkunft der Situation im Namen (`sit-team-6-gruendlich`)
  /// — daraus leitet der Bericht Titel, Haltung und Folge ab, OHNE neue
  /// Datenhaltung. Sortiert nach Tragweite; hoechstens drei.
  static List<EntscheidungsStory> _geschichteAus(Firma firma) {
    final stories = <EntscheidungsStory>[];
    for (final optionsId in firma.getroffeneEntscheidungen) {
      final story = _storyAusOption(optionsId);
      if (story != null) stories.add(story);
    }
    stories.sort((a, b) => b.tragweite.compareTo(a.tragweite));
    return stories.take(3).toList();
  }

  /// SD-03: Baut die Geschichte zu EINER getroffenen Options-Id — oder null,
  /// wenn die Id nicht aus dem Situations-Katalog stammt (z. B. die alten
  /// Standard-Entscheidungen). Bewusst tolerant: kein Wurf bei fremden Ids.
  static EntscheidungsStory? _storyAusOption(String optionsId) {
    // Der Zweig ist das Suffix (`-schnell` | `-mitte` | `-gruendlich`).
    const zweige = ['schnell', 'mitte', 'gruendlich'];
    String? zweig;
    for (final z in zweige) {
      if (optionsId.endsWith('-$z')) zweig = z;
    }
    if (zweig == null) return null;
    // Die Grund-Id ist alles vor dem Zweig; ein eventueller Situations-Prefix
    // bleibt erhalten, damit [`SituationsKatalog.finde`] sie auflösen kann.
    final grundId = optionsId.substring(0, optionsId.length - zweig.length - 1);
    final situation = SituationsKatalog.finde(grundId);
    if (situation == null) return null;
    final option = situation.option(optionsId);
    if (option == null) return null;
    final zweigIdx = zweig == 'schnell' ? 0 : (zweig == 'mitte' ? 1 : 2);
    final folgeHat = situation.folgeSchluessel.length > zweigIdx;
    final folgeText = situation.folgeTexte.length > zweigIdx
        ? situation.folgeTexte[zweigIdx]
        : null;
    return EntscheidungsStory(
      titel: situation.titel,
      zweig: zweig,
      kapitalEffekt: option.wirkung.kapital,
      mitFolge: folgeHat,
      folgeText: folgeHat ? folgeText : null,
    );
  }

  /// #121: Fasst eine Buchung anhand ihrer KATEGORIE zu einer Report-Gruppe
  /// zusammen.
  ///
  /// Vorher wurde die Gruppe aus dem Anzeigetext abgeleitet
  /// `cause.startsWith('Hürde: ')` ...). Damit änderte ein geänderter
  /// Anzeigetext einer Hürde die Report-Gruppen. Jetzt entscheidet allein
  /// [LedgerArt]; [LedgerEntry.cause] ist reiner Anzeigetext.
  /// Einheitliche Gruppenzuordnung (Oekonomie): EINE Quelle in
  /// `firmenakte.dart` fuer Report, Kostenrechnung, GuV und Kapitalfluss.
  static String _gruppe(LedgerArt art) => gruppeVon(art);

  /// Die Lehren: "was haette man besser machen koennen".
  ///
  /// Jede Lehre wird aus einer Zahl abgeleitet, nicht behauptet. Wo eine
  /// Ersparnis berechnet wird, ist die Rechnung im [beobachtung] genannt —
  /// damit der Spieler sie nachvollziehen und bestreiten kann.
  static List<Lehre> _lehrenAus(AbschlussReport r, Firma firma) {
    final lehren = <Lehre>[];

    // --- 1. Huerden: der Verzug kostet Fixkosten ------------------------
    if (r.huerden > 0 && r.verzugTage > 0) {
      final fixProTag = r.tatsaechlicheTage > 0
          ? _gruppeBetrag(r.kosten, 'Fixkosten') / r.tatsaechlicheTage
          : 0.0;
      final kostenDesVerzugs = fixProTag * r.verzugTage;
      lehren.add(Lehre(
        titel: 'Verzug durch Hürden',
        beobachtung: '${r.huerden} Hürden kosteten ${r.verloreneTage} '
            'Arbeitstage und schoben das Release um ${r.verzugTage} Tage. '
            'Bei ${formatGeld(fixProTag)} Fixkosten je Tag sind '
            'das ${formatGeld(kostenDesVerzugs)} allein fürs '
            'Warten.',
        empfehlung: 'Qualität ist der Schild gegen Hürden. Wer früh in '
            'Tests und Architektur investiert, halbiert die Kosten einer '
            'Hürde — statt sie später zu bezahlen.',
        ersparnis: kostenDesVerzugs,
        beleg: 'gerechnet',
      ));
    }

    // --- 2. Uebersprungene Zeremonien: kurzfristig gespart, teuer ------
    if (r.zeremonienUebersprungen > 0) {
      // #119: Die Ersparnis ist eine eigene Kennzahl, KEINE Einnahme. Im
      // Hauptbuch steht nur das Feuerlöschen (Ausgabe).
      final gespart = firma.gesparteZeremonien;
      lehren.add(Lehre(
        titel: 'Zeremonien übersprungen',
        beobachtung: '${r.zeremonienUebersprungen} Zeremonien wurden '
            'ausgelassen und sparten ${formatGeld(gespart)} '
            'Aufwand. Bei ${r.endQualitaet.toStringAsFixed(0)} Qualität '
            'am Ende ist die Rechnung offen: die Fehler aus fehlender '
            'Abstimmung zahlen sich später aus.',
        empfehlung: 'Zeremonien sind keine Kostenstelle, sondern ein '
            'Frühwarnsystem. Wer sie auslässt, spart heute und zahlt '
            'morgen Nacharbeit.',
        ersparnis: 0,
        beleg: 'gemessen',
      ));
    }

    // --- 3. Qualitaet: der Hebel auf die Nacharbeit --------------------
    if (r.endQualitaet < 60) {
      final nacharbeit = _gruppeBetrag(r.kosten, 'Nacharbeit');
      lehren.add(Lehre(
        titel: 'Qualität unter 60',
        beobachtung:
            'Das Projekt endete bei ${r.endQualitaet.toStringAsFixed(0)} '
            'Qualität. Nacharbeit kostete ${formatGeld(nacharbeit)}. '
            'Unter 60 sinkt der Schild gegen Hürden — jede Störung '
            'schlägt voll durch.',
        empfehlung: 'Qualität ist keine Kosmetik, sondern eine '
            'Versicherung: sie halbiert die Hürden-Kosten ab 70.',
        ersparnis: nacharbeit * 0.5,
        beleg: 'gerechnet',
      ));
    }

    // --- 4. Offene Bugs am Ende: bezahlt und nicht geliefert -----------
    if (r.offeneBugs > 0) {
      lehren.add(Lehre(
        titel: '${r.offeneBugs} offene Bugs beim Release',
        beobachtung: 'Zum Release standen ${r.offeneBugs} Bug-Tickets offen. '
            'Sie wurden bezahlt (Personal lief) und nicht geliefert — der '
            'Kunde sieht sie als Mangel.',
        empfehlung: 'Bugs früh schliessen, solange sie billig sind. Ein '
            'Bug, der ein Quartal liegt, kostet ein Vielfaches.',
        ersparnis: 0,
        beleg: 'gemessen',
      ));
    }

    // --- 5. Ergebnis: der Haupthebel -----------------------------------
    if (!r.imPlus && r.aufwand > 0) {
      final fehl = r.aufwand - r.umsatz;
      lehren.add(Lehre(
        titel: 'Projekt im Verlust',
        beobachtung: 'Aufwand ${formatGeld(r.aufwand)} gegen '
            'Umsatz ${formatGeld(r.umsatz)} — es fehlen '
            '${formatGeld(fehl)} zur schwarzen Null '
            '(Deckung ${formatProzent(r.deckung)}).',
        empfehlung: 'Entweder den Auftrag besser schneiden (mehr '
            'Muss-Anforderungen, klarere Grenze) oder die Kapazität an '
            'den Auftrag anpassen — nicht mehr Leute als Arbeit.',
        ersparnis: fehl,
        beleg: 'gemessen',
      ));
    } else if (r.imPlus) {
      lehren.add(Lehre(
        titel: 'Projekt im Plus',
        beobachtung: 'Umsatz ${formatGeld(r.umsatz)} gegen '
            'Aufwand ${formatGeld(r.aufwand)} — Überschuss '
            '${formatGeld(r.ergebnis)} '
            '(Deckung ${formatProzent(r.deckung)}).',
        empfehlung: 'Der Hebel für noch mehr: früher auf den Auftrag '
            'zuschneiden und die Auslastung heben, statt mehr Leute '
            'einzustellen.',
        ersparnis: 0,
        beleg: 'gemessen',
      ));
    }

    lehren.sort((a, b) => b.ersparnis.compareTo(a.ersparnis));
    return _mitGegenproben(lehren, firma);
  }

  /// AN-05: Ergänzt die Lehren um berechnete GEGENPROBEN.
  ///
  /// Jede Lehre, fuer die eine EHRLICHE Rechnung mit geaenderter Policy
  /// moeglich ist, bekommt eine Schattenzahl aus dem Monte-Carlo-Kern.
  /// Wo keine ehrliche Rechnung moeglich ist, bleibt die Lehre OHNE
  /// Gegenprobe — es wird nichts erfunden.
  ///
  /// Warum je Lehre eine ANDERE Policy:
  ///   Die Lehre sagt, welche Haltung sich ausgezahlt haette. Der
  ///   Perfektionist refaktort und schuetzt die Qualitaet (Huerden/Qualitaet),
  ///   der Pragmatiker reagiert auf Signale und fixt Bugs (offene Bugs),
  ///   der Gierige nimmt den besten kurzfristigen Kapital-Effekt (Verlust /
  ///   im Plus). So spiegelt die Gegenprobe den RAT der Lehre.
  static List<Lehre> _mitGegenproben(List<Lehre> lehren, Firma firma) {
    // Die Zuordnung Lehre -> (Policy, Wortlaut). Nur diese Typen haben eine
    // ehrlich rechenbare Alternative; alle anderen bleiben ohne Gegenprobe.
    SimSpieler? policyFuer(String titel) {
      if (titel == 'Verzug durch Hürden') return SimSpieler.perfektionist;
      if (titel == 'Zeremonien übersprungen') return SimSpieler.perfektionist;
      if (titel == 'Qualität unter 60') return SimSpieler.perfektionist;
      if (titel.contains('offene Bugs')) return SimSpieler.pragmatiker;
      if (titel == 'Projekt im Verlust') return SimSpieler.gierig;
      if (titel == 'Projekt im Plus') return SimSpieler.gierig;
      return null;
    }

    String? wortFuer(String titel) {
      if (titel == 'Verzug durch Hürden') {
        return 'Hättest du von Anfang an auf Qualität gesetzt';
      }
      if (titel == 'Zeremonien übersprungen') {
        return 'Hättest du die Retros gehalten';
      }
      if (titel == 'Qualität unter 60') {
        return 'Hättest du stärker auf Qualität geachtet';
      }
      if (titel.contains('offene Bugs')) {
        return 'Hättest du die Bugs früh geschlossen';
      }
      if (titel == 'Projekt im Verlust' || titel == 'Projekt im Plus') {
        return 'Hättest du auf den höchsten Kapital-Effekt gesetzt';
      }
      return null;
    }

    return [
      for (final l in lehren)
        _mitGegenprobe(l, firma, policyFuer(l.titel), wortFuer(l.titel)),
    ];
  }

  /// AN-05: EINE Lehre mit Gegenprobe — oder unveraendert, wenn keine
  /// ehrliche Rechnung moeglich ist (dann bleibt das Feld null).
  static Lehre _mitGegenprobe(
    Lehre l,
    Firma firma,
    SimSpieler? policy,
    String? wort,
  ) {
    if (policy == null || wort == null) return l;
    final g = Gegenprobe.fuer(firma, policy: policy, wasWaere: wort);
    if (g == null) return l;
    // AN-05: Der Beleg wird 'gerechnet', weil der Wert aus dem Monte-Carlo
    // stammt — die Kennzeichnung soll die Herkunft ehrlich benennen.
    return Lehre(
      titel: l.titel,
      beobachtung: l.beobachtung,
      empfehlung: l.empfehlung,
      ersparnis: l.ersparnis,
      beleg: 'gerechnet',
      gegenprobe: g.text,
      gegenprobeKapital: g.kapital,
    );
  }

  static double _gruppeBetrag(List<Posten> kosten, String titel) =>
      kosten.where((p) => p.titel == titel).fold(0.0, (s, p) => s + p.betrag);
}
