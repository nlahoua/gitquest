// Schaetzung — das Konfidenzintervall der Story-Point-Schaetzung.
//
// WO DAS HERKOMMT
//
// Die Folie "Schaetzgenauigkeit: Konfidenzintervall" (Fachgebiet Software
// Engineering, A. Zuendorf, Kassel) beschreibt die Regression eines
// Zusammenhaengs (x = Umfang, y = Aufwand) und die Frage, wie genau eine
// Schaetzung an einer NEUEN Stelle x_k ist:
//
//   Restvarianz  s^2 = 1/(n-2) * SUM (y_i - b0 - b1*x_i)^2
//   Vorhersage   Range = t(alpha/2, n-2) * s * WURZEL(1 + 1/n + (x_k - x)^2 / Sxx)
//   Intervall    [ x_k - Range, x_k + Range ]
//
// WARUM DAS INS SPIEL GEHOERT
//
// Das Spiel schaetzt Story Points aus der Diff-Groesse (sizeFromDiff:
// S=3, M=5, L=8). Diese Punkte sind Punktwerte — sie behaupten eine
// Genauigkeit, die eine Schaetzung aus drei Groessenklassen nicht hat.
// Die Folie sagt genau, warum: je weiter eine neue Story von den schon
// geschaetzten entfernt liegt (x_k - x)^2, desto breiter wird das
// Intervall; und je weniger Geschichten man als Grundlage hat (n),
// desto breiter ebenfalls.
//
// Deshalb ist die Schaetzung hier ein INTERVALL, kein Punkt. Und weil
// das Spiel deterministisch sein muss (SIM-01), wird der t-Wert nicht
// aus einer Tabelle geschaetzt, sondern aus einer festen, nachpruefbaren
// Naherung gerechnet.
//
// BEZUG ZUR SPIELMECHANIK
//
// Die Breite des Intervalls ist der Grund fuer "Arbeit ohne Grundlage"
// aus dem Review: wer eine L-Story zieht, ohne dass es schon
// Vergleichswerte gibt, schaetzt mit breitem Intervall — und bezahlt die
// Unsicherheit im Review. Das ist keine erfundene Regel, sondern die
// Rechnung der Folie.

import 'dart:math' as math;

/// Ein Erfahrungswert: Umfang x und die dafuer gebrauchten Punkte y.
///
/// Er ist FLUTTER-FREI und liegt deshalb hier (nicht im Renderer): der
/// Planungs-Zyklus braucht die Erfahrungswerte und ist per `dart run`
/// pruefbar. Der Schaetzgraph re-exportiert den Typ nur noch.
class SchaetzPunkt {
  final double x;
  final double y;
  final String label;
  const SchaetzPunkt(this.x, this.y, {this.label = ''});
}

/// Ein Schatzwert MIT Genauigkeit — das Ergebnis der Regression.
class Schaetzung {
  /// Der Punktwert, den das Spiel bisher verwendet (S=3, M=5, L=8).
  final double punkte;

  /// Die halbe Breite des Konfidenzintervalls in Punkten.
  /// 0 heisst: es gibt keine Grundlage, das Intervall ist nicht berechenbar.
  final double range;

  /// Untere und obere Grenze. Immer [punkte - range, punkte + range].
  double get unten => punkte - range;
  double get oben => punkte + range;

  /// Die Breite des Intervalls relativ zum Punktwert (0.5 = +-50 %).
  double get streuung => punkte <= 0 ? 0 : range / punkte;

  /// Wie gut die Schaetzung belegt ist.
  final Beleg beleg;

  /// Die Anzahl der Vergleichswerte, auf denen sie beruht.
  final int stichproben;

  /// Die Abweichung der angefragten Groesse vom Mittel der Stichproben,
  /// als Anteil der Streuung der Stichproben. Das ist der Hebel
  /// (x_k - x)^2 / Sxx aus der Folie.
  final double abstand;

  const Schaetzung({
    required this.punkte,
    required this.range,
    required this.beleg,
    required this.stichproben,
    required this.abstand,
  });

  /// Ist der Schaetzwert ueberhaupt belastbar? Ab 20 % Streuung nicht mehr.
  bool get belastbar => streuung <= 0.20;

  /// Gibt es ueberhaupt eine Grundlage?
  bool get hatGrundlage => beleg != Beleg.ohneGrundlage;

  /// Die Punkte, mit denen das Review weiterrechnet — der vorsichtige
  /// Wert. Wer eine unsichere Schaetzung zieht, plant nicht mit dem
  /// Optimalfall, sondern mit der Obergrenze.
  double get obergrenzePunkte => oben;

  /// Kurztext fuer die Anzeige.
  String get text =>
      '${punkte.toStringAsFixed(0)} P \u00b1 ${range.toStringAsFixed(1)} P';

  @override
  String toString() => '$text (${beleg.bezeichnung})';
}

/// Wie gut eine Schaetzung belegt ist.
///
/// Die Abstufung ist die eigentliche Lehre: der Unterschied zwischen
/// "gemessen" und "geraten" ist nicht Geschmack, sondern n (die Zahl der
/// Vergleichswerte) und der Abstand der Anfrage von ihnen.
enum Beleg {
  /// n >= 5 Vergleichswerte, Anfrage liegt im Bereich der Stichproben.
  /// Die Schaetzung ist geprueft: das Intervall ist eng.
  gemessen('gemessen'),

  /// Es gibt Vergleichswerte, aber wenige oder weit entfernte.
  /// Die Schaetzung ist plausibel, aber nicht geprueft.
  geschaetzt('geschaetzt'),

  /// Es gibt KEINE Vergleichswerte: die Schaetzung stammt aus einer
  /// Faustregel. Das Intervall ist nicht berechenbar, und das soll die
  /// Spielmechanik auch so buchen.
  ohneGrundlage('ohne Grundlage');

  const Beleg(this.bezeichnung);
  final String bezeichnung;
}

/// Die Regressions-Schaetzung — die Rechnung der Folie, im Spiel.
class Schaetzgenauigkeit {
  /// Die t-Verteilung ist tabelliert, nicht geschlossen. Fuer das Spiel
  /// genuegt eine feste, MONOTON fallende Naherung bei alpha = 0,05
  /// (zweiseitig, 95 %): bei n=3 ist t ~= 3,2; bei n=20 ~= 2,1; ab ~30
  /// naehert sie sich 2,0. Das ist eine nachpruefbare Faustformel, kein
  /// Zufall — Determinismus (SIM-01) verlangt genau das.
  static double tWert(int n) {
    final freiheit = math.max(1, n - 2);
    if (freiheit >= 30) return 2.02;
    if (freiheit >= 20) return 2.09;
    if (freiheit >= 12) return 2.18;
    if (freiheit >= 8) return 2.31;
    if (freiheit >= 6) return 2.45;
    if (freiheit >= 5) return 2.57;
    if (freiheit >= 4) return 2.78;
    if (freiheit >= 3) return 3.18;
    if (freiheit >= 2) return 4.30;
    return 6.31; // n = 3: sehr wenig Grundlage, sehr breites Intervall
  }

  /// Die mittlere Groesse der Stichprobe (x-quer in der Folie).
  static double _mittel(List<double> xs) =>
      xs.isEmpty ? 0 : xs.reduce((a, b) => a + b) / xs.length;

  /// Sxx = SUM (x_i - x-quer)^2 — die Streuung der Stichproben.
  static double _sxx(List<double> xs) {
    if (xs.length < 2) return 0;
    final m = _mittel(xs);
    return xs.fold(0.0, (s, x) => s + math.pow(x - m, 2).toDouble());
  }

  /// Die Restvarianz s^2 = 1/(n-2) * SUM (y_i - b0 - b1 x_i)^2.
  ///
  /// Hier ist y die GESCHAETZTE Punktzahl und x die Groessenklasse der
  /// Story. b0/b1 sind die Koeffizienten der Ausgleichsgeraden durch die
  /// bekannten Punkte. Weil das Spiel die Punkte aus drei Klassen zieht,
  /// ist die Gerade eine gute, aber nicht perfekte Beschreibung — genau
  /// das ist die Streuung, die das Intervall aufspannt.
  static double _restvarianz(List<double> xs, List<double> ys) {
    final n = xs.length;
    if (n < 3) return 0;
    final mx = _mittel(xs);
    final my = _mittel(ys);
    final sxx = _sxx(xs);
    if (sxx == 0) return 0;
    // Steigung und Achsenabschnitt der Ausgleichsgeraden.
    var sxy = 0.0;
    for (var i = 0; i < n; i++) {
      sxy += (xs[i] - mx) * (ys[i] - my);
    }
    final b1 = sxy / sxx;
    final b0 = my - b1 * mx;
    var summe = 0.0;
    for (var i = 0; i < n; i++) {
      final rest = ys[i] - (b0 + b1 * xs[i]);
      summe += rest * rest;
    }
    return summe / (n - 2);
  }

  /// Die Schaetzung fuer eine neue Story.
  ///
  /// [xNeu]  ist die Diff-Groesse (churn) der neuen Story — die Stelle
  ///         x_k, an der geschaetzt werden soll.
  /// [xs]/[ys] sind die bekannten Vergleichswerte: Diff-Groesse und die
  ///         dafuer tatsaechlich gebrauchte Punktzahl.
  ///
  /// Ohne mindestens zwei Vergleichswerte gibt es KEINE Regression. Dann
  /// liefert die Methode eine Schaetzung nach Faustregel ([Beleg.ohneGrundlage])
  /// — und genau das ist der Zustand, den das Review bestraft.
  static Schaetzung fuer({
    required double xNeu,
    required double fallbackPunkte,
    List<double> xs = const [],
    List<double> ys = const [],
  }) {
    final n = math.min(xs.length, ys.length);

    // 1. Keine oder zu wenig Grundlage: Faustregel, kein Intervall.
    if (n < 3) {
      return Schaetzung(
        punkte: fallbackPunkte,
        range: 0,
        beleg: Beleg.ohneGrundlage,
        stichproben: n,
        abstand: 0,
      );
    }

    final varianz = _restvarianz(xs, ys);
    if (varianz <= 0) {
      // Perfekte Anpassung: es gibt eine exakte Grundlage.
      return Schaetzung(
        punkte: fallbackPunkte,
        range: 0,
        beleg: Beleg.gemessen,
        stichproben: n,
        abstand: 0,
      );
    }

    final s = math.sqrt(varianz);
    final mx = _mittel(xs);
    final sxx = _sxx(xs);
    if (sxx <= 0) {
      return Schaetzung(
        punkte: fallbackPunkte,
        range: 0,
        beleg: Beleg.ohneGrundlage,
        stichproben: n,
        abstand: 0,
      );
    }

    final abstand = math.pow(xNeu - mx, 2).toDouble() / sxx;
    final t = tWert(n);
    // Die Formel der Folie, unveraendert:
    //   Range = t * s * WURZEL(1 + 1/n + (x_k - x)^2 / Sxx)
    final range = t * s * math.sqrt(1 + 1 / n + abstand);

    // 2. Beleg einordnen. Die Grenzen sind bewusst an der STREUUNG
    //    gemessen, nicht an n allein: wenige, aber sehr passende
    //    Vergleichswerte sind besser als viele unpassende.
    final streuung = fallbackPunkte <= 0 ? 1.0 : range / fallbackPunkte;
    final beleg =
        (n >= 5 && streuung <= 0.20) ? Beleg.gemessen : Beleg.geschaetzt;

    return Schaetzung(
      punkte: fallbackPunkte,
      range: range,
      beleg: beleg,
      stichproben: n,
      abstand: abstand,
    );
  }
}
