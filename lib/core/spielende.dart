// Spielende-Garantie — REINES Dart, KEINE Flutter-Abhaengigkeit.
//
// DAS PROBLEM
//   Eine Partie GitQuest konnte theoretisch unendlich laufen: Huerden
//   verlaengern das Release, Rettungen schieben das Projekt weiter, und die
//   Verlaengerung ist nur auf einen ANTEIL der geplanten Periode gedeckelt.
//   Ein Spieler, der nur noch Rettungen waehlt, umkreist das Ende, statt es
//   zu erreichen. Fuer ein Balancing-Gate (SE-07) ist das nicht pruefbar.
//
// DIE LOESUNG
//   Dieses Modul zieht die eine, harte OBERGRENZE, ab der eine Partie
//   garantiert endet: die GEPLANTE Periode mal [spanneFaktor] plus hoechstens
//   [maxRettungen] Rettungen. Danach kommt IMMER der Abschluss — Sieg oder
//   Niederlage, nie ein stilles Weiterlaufen.
//
//   [EndeStatus] trennt dabei zwei Dinge, die vorher verschwammen:
//     * [EndeStatus.rettung] — die Partie HAENGT, braucht eine Entscheidung;
//     * [EndeStatus.abschluss] — die Partie ist VORBEI.
//
// Ehrlich gerechnet: eine Rettung, die die Periode verlaengert, verlaengert
// AUCH die Obergrenze (sonst koennte die Rettung selbst das Ende erzwingen,
// obwohl noch Zeit ist). Die Obergrenze waechst also mit, aber nur bis
// [maxRettungen] — danach ist Schluss.

/// Wie weit (relativ zur geplanten Periode) das Projekt hoechstens laufen
/// darf, bevor zwingend der Abschluss kommt.
///
/// SE-01 nennt "geplante Tage × 1,5". Der Faktor ist bewusst GROESSER als der
/// Huerden-Verzugsdeckel (0,5, siehe `HuerdenDeckel`), damit die Rettungen
/// echten Spielraum haben und nicht jede Rettung sofort am harten Ende
/// stirbt.
const double spanneFaktor = 1.5;

/// Wie viele Rettungen eine Partie hoechstens bekommt (SE-02/SE-01).
///
/// Die erste Rettung darf retten; die zweite Insolvenz beendet die Partie.
const int maxRettungen = 1;

/// Das Ergebnis einer Endepruefung.
enum EndeStatus {
  /// Es laeuft normal weiter.
  weiter,

  /// Das Projekt ist ueber die harte Spanne hinausgegangen — der Abschluss
  /// wird jetzt gebaut (Sieg oder Niederlage, je nach Zahlen).
  abschluss,

  /// Eine Rettung ist faellig: die Firma ist insolvent, hat aber noch eine
  /// Rettung frei. Der Spieler entscheidet (Brueckenkredit/Scope/schliessen).
  rettung,
}

/// SE-01/SE-02: der reine Endezustand einer Partie.
///
/// Bewusst Flutter-frei und ohne Seiteneffekt: die Klasse ENTSCHEIDET nur,
/// was gelten soll. Das Ausfuehren (Abschluss bauen, Dialog zeigen) liegt in
/// der Shell.
class SpielEnde {
  /// Die GEPLANTE Projektperiode (nicht die gewachsene).
  final int geplanteTage;

  /// Der heute erreichte Spieltag.
  final int tag;

  /// Ist die Firma insolvent (Eigenkapital <= 0)?
  final bool insolvent;

  /// Wie viele Rettungen wurden in DIESER Partie schon gewaehrt?
  final int rettungenGehabt;

  /// Ist der Abschluss schon gebaut? Dann nie erneut ausloesen.
  final bool abschlussBereits;

  const SpielEnde({
    required this.geplanteTage,
    required this.tag,
    required this.insolvent,
    this.rettungenGehabt = 0,
    this.abschlussBereits = false,
  });

  /// Die harte Obergrenze in Tagen: geplante Periode × [spanneFaktor] plus
  /// ein Aufschlag je gewaehrter Rettung.
  ///
  /// Der Aufschlag ist [rettungsTage] — dieselbe Groessenordnung, die eine
  /// Scope-Kuerzung dem Projekt zuschlaegt. So bleibt die Obergrenze fair:
  /// wer rettet, bekommt die Zeit, die die Rettung ihm gibt, aber nur bis
  /// [maxRettungen].
  int get harteGrenze {
    final basis = (geplanteTage * spanneFaktor).ceil();
    final bonus = rettungenGehabt * rettungsTage;
    return basis + bonus;
  }

  /// Wie viele Tage eine gewaehrte Rettung dem Projekt zuschlaegt.
  static const int rettungsTage = 10;

  /// Ist noch eine Rettung frei?
  bool get rettungFrei => rettungenGehabt < maxRettungen;

  /// Die reine Entscheidung. Reihenfolge:
  ///   1. Abschluss schon da -> nie erneut.
  ///   2. Tag >= harte Grenze -> Abschluss (Garantie greift).
  ///   3. Insolvent + Rettung frei -> Rettung faellig.
  ///   4. Insolvent + keine Rettung mehr -> Abschluss (ehrliche Niederlage).
  ///   5. sonst weiter.
  EndeStatus get status {
    if (abschlussBereits) return EndeStatus.weiter;
    if (tag >= harteGrenze) return EndeStatus.abschluss;
    if (insolvent) {
      return rettungFrei ? EndeStatus.rettung : EndeStatus.abschluss;
    }
    return EndeStatus.weiter;
  }

  /// Nach EINER gewaehrten Rettung: der neue Zustand (Rettung verbraucht).
  SpielEnde nachRettung() => SpielEnde(
        geplanteTage: geplanteTage,
        tag: tag,
        insolvent: false, // die Rettung deckt die Luecke
        rettungenGehabt: rettungenGehabt + 1,
        abschlussBereits: abschlussBereits,
      );
}
