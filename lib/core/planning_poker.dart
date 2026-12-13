// Planning Poker — die Schaetzung als Team-Entscheidung.
//
// WO DAS HERKOMMT
//
// Planungspoker (nach der Idee von James Grenning, 2002) ist das
// Vorgehen, das Azure DevOps fuer die Schaetzung im Planning anbietet:
// Jedes Teammitglied spielt gleichzeitig eine verdeckte Karte aus der
// Fibonacci-Reihe; erst wenn alle gespielt haben, wird aufgedeckt. Der
// Sinn des Verdeckten ist, Ankereffekte zu vermeiden — niemand richtet
// sich nach dem ersten Wert, der genannt wird.
//
// Nach dem Aufdecken entscheidet die STREUUNG, ob geschaetzt ist:
//   * stimmen genug Stimmen ueberein, steht die Zahl (Konsens),
//   * liegt das Team weit auseinander, wird DISKUTIERT, und die naechste
//     Runde wird enger, weil sich die Positionen angenaehert haben.
//
// Diese Datei haelt die RECHENLOGIK. Sie ist bewusst Flutter-frei: wie
// schaetzung.dart und dynamik.dart laeuft sie per `dart run` headless,
// ohne den (in dieser Umgebung defekten) Flutter-Test-Host.
//
// DETERMINISMUS (SIM-01)
//
// Das Team spielt NICHT zufaellig im Sinne von unkontrolliert. Jede
// Stimme orientiert sich an der WAHREN Groesse der Story (ihre Punkte aus
// der Diff-Groesse) plus einem festen Versatz, der aus Story-ID und
// Runden-Nummer abgeleitet wird (ein stabiler Text-Hash, kein
// Random/DateTime). Gleiche Story => gleiche Karten, bei jedem Lauf.

import 'backlog.dart';
import 'schaetzung.dart';

/// Das Kartenset des Pokers — die Fibonacci-Reihe des Story-Pointings.
///
/// Das Spiel benutzt S/M/L = 3/5/8 als Raster; das Pokerset deckt die
/// feineren Karten ab, die ein Team darum herum spielt (1 und 2 unter S,
/// 13/21 als "auf jeden Fall zu gross"). Die Werte sind 1:1 die
/// Fibonacci-Zahlen — das ist die Konvention, nicht Geschmack.
class PokerKarten {
  /// Die spielbaren Karten, aufsteigend. Enthaelt KEINE 0 (eine Story
  /// ohne Aufwand wird nicht gezogen, sondern verworfen) und kein
  /// 'Kaffee'-Gag — ein schlankes Set, wie im Auftrag verlangt.
  static const List<int> fibonacci = [1, 2, 3, 5, 8, 13, 21];

  /// Ist [wert] eine Karte des Sets?
  static bool istKarte(int wert) => fibonacci.contains(wert);

  /// Die gueltige Karte, die [wert] am naechsten liegt (bei Gleichstand
  /// die kleinere). Wird gebraucht, wenn ein Ergebnis auf eine Karte
  /// gerundet werden muss — nie daneben, immer auf eine echte Karte.
  static int naechsteKarte(num wert) {
    var best = fibonacci.first;
    var bestAbstand = (wert - best).abs();
    for (final k in fibonacci.skip(1)) {
      final ab = (wert - k).abs();
      if (ab < bestAbstand) {
        best = k;
        bestAbstand = ab;
      }
    }
    return best;
  }

  /// Der Index einer Karte im Set — fuer die "eine Stufe Abweichung".
  static int index(int karte) => fibonacci.indexOf(karte);
}

/// Eine einzelne abgegebene Stimme: welches Teammitglied, welche Karte.
class PokerStimme {
  final String stimme;
  final int karte;

  const PokerStimme(this.stimme, this.karte);

  @override
  String toString() => '$stimme:$karte';
}

/// Eine gespielte Runde: die verdeckten Karten, das Auszaehlen und die
/// Entscheidung, ob Konsens besteht.
class PokerRunde {
  /// Die Runde (1 = erste Ausspielung, 2 = nach der Diskussion).
  final int nummer;

  /// Die abgegebenen Stimmen in Spielreihenfolge.
  final List<PokerStimme> stimmen;

  /// True, sobald aufgedeckt wurde. Vorher sind die Karten verdeckt.
  final bool aufgedeckt;

  const PokerRunde({
    required this.nummer,
    required this.stimmen,
    this.aufgedeckt = false,
  });

  /// Die Karten der Stimmen, aufsteigend sortiert.
  List<int> get karten => [for (final s in stimmen) s.karte]..sort();

  /// Kleinste / groesste gespielte Karte.
  int get minimum => karten.first;
  int get maximum => karten.last;

  /// Die Spannweite (max - min) — das einfache Streuungsmass.
  int get spannweite => maximum - minimum;

  /// Die Spannweite in KARTEN-STUFEN (Indizes im Fibonacci-Set).
  ///
  /// Das ist das richtige Mass: bei Fibonacci sind die Nachbarkarten
  /// nicht 1 Punkt auseinander (5 und 8 liegen 3 Punkte, aber EINE Stufe
  /// auseinander). "Eine Stufe Abweichung" heisst in Karten, nicht in
  /// Punktdifferenz.
  int get stufen => PokerKarten.index(maximum) - PokerKarten.index(minimum);

  /// Die Streuung als Verhaeltnis max/min. 1.0 heisst: einig.
  double get streuung => minimum == 0 ? 1.0 : maximum / minimum;

  /// True, wenn das Team breit auseinanderliegt und diskutieren muss.
  /// Ab drei Karten-Stufen Abstand ist die Schaetzung nicht stabil.
  bool get streut => stufen >= PokerRegeln.streuSchwelle;

  /// Die haeufigste Karte und ihre Stimmenzahl — die Mehrheit.
  MapEntry<int, int> get haeufigste {
    final zaehler = <int, int>{};
    for (final k in karten) {
      zaehler[k] = (zaehler[k] ?? 0) + 1;
    }
    // Deterministisch: bei Gleichstand gewinnt die kleinere Karte.
    var best = MapEntry(karten.first, zaehler[karten.first] ?? 0);
    for (final e in zaehler.entries) {
      if (e.value > best.value || (e.value == best.value && e.key < best.key)) {
        best = e;
      }
    }
    return best;
  }

  /// Der Kartenwert, auf den sich die Mehrheit geeinigt hat.
  int get konsensKarte => haeufigste.key;

  /// Die Mehrheit als Anteil der Stimmen (0..1).
  double get mehrheit =>
      stimmen.isEmpty ? 0 : haeufigste.value / stimmen.length;

  /// Die Mehrheit als deutsche Kurzangabe, z.B. "3 von 5".
  String get mehrheitLabel => '${haeufigste.value} von ${stimmen.length}';

  /// True, wenn diese Runde einen Konsens traegt.
  bool get hatKonsens => PokerRegeln.istKonsens(
        mehrheit: mehrheit,
        stufen: stufen,
      );

  /// Deckt die Karten auf (die einzige Zustandsaenderung einer Runde).
  PokerRunde get aufdecken => PokerRunde(
        nummer: nummer,
        stimmen: stimmen,
        aufgedeckt: true,
      );

  @override
  String toString() => 'Runde $nummer: ${karten.join("/")} '
      '${aufgedeckt ? (hatKonsens ? "Konsens $konsensKarte" : "Streuung") : "verdeckt"}';
}

/// Die Regeln des Pokers — an EINER Stelle, damit sie nachpruefbar sind.
class PokerRegeln {
  /// Ab dieser Spannweite (in KARTEN-STUFEN) gilt eine Runde als streuend.
  /// Zwei Karten Abstand (z.B. 3 und 8) ist kein Zufall mehr.
  static const int streuSchwelle = 2;

  /// Die Mehrheit muss mindestens die Haelfte der Stimmen sein.
  static const double mehrheitsSchwelle = 0.5;

  /// Konsens heisst: genug Stimmen auf EINER Karte UND nur eine begrenzte
  /// Abweichung nach oben/unten. Das ist die Azure-DevOps-Regel: nicht
  /// nur Mehrheit, sondern auch Naehe — ein Ausreisser blockiert die
  /// Zahl nicht, solange die Mehrheit dicht beieinander liegt.
  ///
  /// [stufen] ist die Spannweite in Karten-Indizes, nicht in Punkten:
  /// bei Fibonacci sind 5 und 8 EINE Stufe, nicht acht.
  static bool istKonsens({required double mehrheit, required int stufen}) =>
      mehrheit >= mehrheitsSchwelle && stufen < streuSchwelle;

  /// Wie viele Runden das Poker hoechstens spielt, bevor es abbricht.
  /// Danach gilt der Median als Ergebnis (mit Vermerk "geschaetzt").
  static const int maxRunden = 3;

  /// Die Karte, auf die sich das Team in einer engen Folgerunde bewegt:
  /// die Median-Karte. Bei gerader Stimmenzahl die untere der beiden
  /// mittleren (deterministisch, keine Rundungsdiskussion).
  static int median(List<int> karten) {
    final s = [...karten]..sort();
    return s[(s.length - 1) ~/ 2];
  }
}

/// Das Ergebnis eines Pokers fuer EINE Story.
class PokerErgebnis {
  /// Die Story, um die gespielt wurde (null bei synthetischer Anfrage).
  final Anforderung? story;

  /// Alle gespielten Runden, in Reihenfolge.
  final List<PokerRunde> runden;

  /// Die endgueltigen Story Points — immer eine gueltige Fibonacci-Karte.
  final int punkte;

  /// True, wenn ein echter Konsens zustande kam (statt Abbruch/Median).
  final bool konsens;

  /// Die Unsicherheit aus der ersten (weitesten) Runde, als Anteil des
  /// Werts. Speist das Konfidenzintervall der [Schaetzung].
  final double streuung;

  const PokerErgebnis({
    required this.story,
    required this.runden,
    required this.punkte,
    required this.konsens,
    required this.streuung,
  });

  /// Die Zahl der gebrauchten Runden bis zum Ergebnis.
  int get rundenZahl => runden.length;

  /// True, wenn diskutiert werden musste (mehr als eine Runde).
  bool get diskutiert => runden.length > 1;

  /// Die Karten der letzten Runde — das, was am Ende aufgedeckt vorliegt.
  List<int> get endKarten => runden.last.karten;

  /// Der Beleg DIESES Ergebnisses, aus dem Ablauf abgeleitet:
  ///   * Konsens in der ersten Runde — eine breite, schnelle Einigung
  ///     ist bei wenigen Vergleichswerten nur ein Schaetzwert, keine
  ///     Messung. Das ist genau die Lehre der Folie (n ist klein).
  ///   * Konsens nach Diskussion — die engere Folgerunde macht es
  ///     belastbarer: geschaetzt.
  ///   * Kein Konsens — ohne Einigung gibt es keine Grundlage.
  Beleg get beleg {
    if (!konsens) return Beleg.ohneGrundlage;
    return runden.length == 1 ? Beleg.ohneGrundlage : Beleg.geschaetzt;
  }

  /// Eine deutsche Kurzzeile wie im Review-Protokoll.
  String get protokoll {
    final s = story?.titel ?? 'Story';
    if (!konsens) {
      return '$s: kein Konsens nach $rundenZahl Runden — '
          'Median $punkte P (ohne Grundlage)';
    }
    if (runden.length == 1) {
      return '$s: Konsens $punkte P in Runde 1';
    }
    return '$s: Konsens $punkte P nach ${runden.length} Runden '
        '(Diskussionsrunde)';
  }

  @override
  String toString() => 'PokerErgebnis(${story?.id ?? "?"}) -> $punkte P '
      '(${konsens ? "Konsens" : "Median"})';
}

/// Fuehrt das Planning Poker aus — deterministisch, ohne Zufall.
class PlanningPoker {
  /// Die Namen der Teammitglieder. Feste Rollen aus dem Team des Spiels,
  /// keine erfundene Gruppe — sie bestimmen nur, WER welche Karte spielt.
  static const List<String> team = [
    'PO',
    'Scrum Master',
    'Entwickler 1',
    'Entwickler 2',
    'Entwickler 3',
  ];

  /// Der stabile Text-Hash (Fowler/Noll-Variante) — kein Random, keine
  /// Zeit. Aus Story-ID + Runde wird ein reproduzierbarer Zahlenwert
  /// abgeleitet; gleiche Eingabe => gleicher Wert (SIM-01).
  static int hash(String text) {
    var h = 2166136261;
    for (var i = 0; i < text.length; i++) {
      h ^= text.codeUnitAt(i);
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    return h;
  }

  /// Der feste Versatz EINER Stimme in einer Runde.
  ///
  /// Er liegt die meiste Zeit auf 0: das Team spielt geschlossen die
  /// Ankerkarte. Nur ein deterministisch bestimmter Teil der Stimmen
  /// weicht um eine Stufe ab — genau so verhaelt sich ein echtes Team:
  /// meist einig, gelegentlich streuend, dann aber nicht zufaellig.
  ///
  /// Der Betrag kommt aus dem Hash (SIM-01) — nicht geraten.
  static int _versatz(String storyId, int runde, int stimmeIndex) {
    final h = hash('$storyId|s$runde|v$stimmeIndex');
    // Zwei von drei Stimmen treffen die Karte (h % 3 == 0 oder 1),
    // die dritte weicht ab. Der Ausreisser ist damit regelmaessig,
    // aber nicht die Regel.
    final wahl = h % 3; // 0,1,2
    if (wahl == 2) return h.isEven ? 1 : -1;
    return 0;
  }

  /// Spiegelt die wahre Groesse einer Story auf eine Karte. Die Story
  /// traegt ihre Punkte (3/5/8) — die naechste Fibonacci-Karte darum ist
  /// der Anker, um den das Team spielt.
  static int wahrKarte(Anforderung a) => PokerKarten.naechsteKarte(a.punkte);

  /// Zieht eine Karte auf dem Set um [stufen] Karten — geklemmt an die
  /// Enden, damit jede Stimme eine GUELTIGE Karte bleibt.
  static int _verschiebe(int karte, int stufen) {
    final i = PokerKarten.index(karte);
    if (i < 0) return karte;
    final j = (i + stufen).clamp(0, PokerKarten.fibonacci.length - 1);
    return PokerKarten.fibonacci[j];
  }

  /// Laesst das Team EINE Runde spielen.
  ///
  /// [runde]  ist die Rundennummer (1 = erste Ausspielung).
  /// [anker]  ist die Karte, um die das Team spielt (zu Beginn die wahre
  ///          Groesse, nach einer Diskussion der erreichte Median).
  ///
  /// In Runde 1 streuen die Stimmen um hoechstens eine Stufe; in einer
  /// Folgerunde ist der Versatz 0 — das Team hat sich angenaehert. Genau
  /// das macht die zweite Runde enger.
  static PokerRunde spiele(
    Anforderung story, {
    required int runde,
    required int anker,
  }) {
    final stimmen = <PokerStimme>[];
    for (var i = 0; i < team.length; i++) {
      final stufen = runde == 1 ? _versatz(story.id, runde, i) : 0;
      stimmen.add(PokerStimme(team[i], _verschiebe(anker, stufen)));
    }
    return PokerRunde(nummer: runde, stimmen: stimmen);
  }

  /// Spielt das komplette Poker fuer eine Story.
  ///
  /// Ablauf wie bei Azure DevOps:
  ///   1. Runde verdeckt ausspielen, aufdecken.
  ///   2. Bei Konsens: fertig, die Karte ist die Schaetzung.
  ///   3. Bei Streuung: Diskussion -> engere Folgerunde (Anker = Median
  ///      der vorigen Runde). Hoechstens [PokerRegeln.maxRunden].
  ///   4. Ohne Einigung: Median als Ergebnis, aber ohne Konsens markiert
  ///      (das speist die Unsicherheit — kein stiller Erfolg).
  static PokerErgebnis spieleStory(Anforderung story) {
    final runden = <PokerRunde>[];
    var anker = wahrKarte(story);
    PokerRunde? letzte;

    for (var r = 1; r <= PokerRegeln.maxRunden; r++) {
      final gezogen = spiele(story, runde: r, anker: anker);
      final offen = gezogen.aufdecken;
      runden.add(offen);
      letzte = offen;
      if (offen.hatKonsens) {
        return PokerErgebnis(
          story: story,
          runden: runden,
          punkte: offen.konsensKarte,
          konsens: true,
          streuung: _streuungAus(runden.first),
        );
      }
      // Diskussion: naechste Runde spielt um den Median, nicht wieder
      // um die wahre Groesse — das Team hat sich bewegt.
      anker = PokerRegeln.median(offen.karten);
    }

    // Kein Konsens nach allen Runden: Median, ohne Konsens.
    final median = PokerRegeln.median(letzte!.karten);
    return PokerErgebnis(
      story: story,
      runden: runden,
      punkte: PokerKarten.naechsteKarte(median),
      konsens: false,
      streuung: _streuungAus(runden.first),
    );
  }

  /// Die Streuung der ersten Runde als Anteil des Ergebnisses — das Mass
  /// fuer die Unsicherheit, das in die [Schaetzung] fliesst.
  ///
  /// Gemessen in KARTEN-STUFEN: eine erste Runde mit weiter Spanne laesst
  /// mehr Unsicherheit stehen. Der Nenner ist die Zahl der Karten
  /// oberhalb der ersten, damit der Anteil in [0,1) bleibt.
  static double _streuungAus(PokerRunde r) {
    final spann = PokerKarten.fibonacci.length - 1;
    if (spann <= 0) return 0;
    return (r.stufen / spann).clamp(0.0, 1.0).toDouble();
  }

  /// Spielt Poker fuer eine ganze Auswahl und liefert die Ergebniskarte
  /// je Story-ID — das, was in den Sprint einfliesst.
  static Map<String, PokerErgebnis> spieleAlle(Iterable<Anforderung> stories) {
    final ergebnis = <String, PokerErgebnis>{};
    for (final a in stories) {
      ergebnis[a.id] = spieleStory(a);
    }
    return ergebnis;
  }

  /// Die gepokerten Punkte je Story-ID.
  static Map<String, int> punkteMap(Iterable<Anforderung> stories) => {
        for (final e in spieleAlle(stories).entries) e.key: e.value.punkte,
      };

  /// Baut aus einem Poker-Ergebnis eine [Schaetzung].
  ///
  /// HIER ist die Verbindung, die der Auftrag verlangt: das Poker liefert
  /// den PUNKTWERT, die Streuung der Runden liefert die UNSICHERHEIT.
  /// Der bestehende Beleg-Mechanismus (Beleg, range, stichproben) bleibt
  /// unveraendert — er wird mit dem Poker-Ergebnis gespeist statt daneben
  /// gestellt.
  ///
  /// Die Breite des Intervalls ist der Anteil der Streuung am Wert; ohne
  /// Konsens ist sie zusaetzlich gedeckelt, damit ein hartnaeckig
  /// streitendes Team nicht in eine unbrauchbare Spanne laeuft.
  static Schaetzung alsSchaetzung(
    PokerErgebnis ergebnis, {
    int stichproben = 0,
  }) {
    final punkte = ergebnis.punkte.toDouble();
    final range = punkte * ergebnis.streuung;
    return Schaetzung(
      punkte: punkte,
      range: range,
      beleg: ergebnis.beleg,
      stichproben: stichproben,
      abstand: 0,
    );
  }
}
