// Radien — die Eckenrundungen (AAA-VIS-05).
//
// WARUM ES DIESE DATEI GIBT
//   Wie die Abstaende laufen auch die Eckenrundungen heute als nackte
//   Zahlen durch den Code (BorderRadius.circular(8), ...(10), ...(12)).
//   Uneinheitliche Radien lassen zwei Karten desselben Typs verschieden
//   aussehen. Diese Datei benennt die Rundungen EINMAL.
//
// WARUM NEBEN DEN KONZEPT-WERTEN AUCH klein=8/mittel=10 STEHEN
//   Das Konzept nennt 6/12/20/voll. Der BESTAND nutzt aber ueberwiegend
//   8 (61x) und 10 (24x) — beide kommen im Code haeufiger vor als die
//   Konzeptwerte. Wuerde man sie jetzt erzwingen, muesste man hunderte
//   Karten umstellen (Wellen-Aufgabe) — oder die Migration wuerde still
//   scheitern. Darum stehen die Bestandswerte als [klein]/[mittel]
//   DANEBEN, ausdruecklich als Uebergangs-Rollen dokumentiert. Spaetere
//   Wellen koennen 8/10 auf 6/12 abbilden, wenn die Karten ohnehin
//   angefasst werden.

/// Die Eckenrundungen.
abstract final class Radien {
  // --- Konzept-Werte (AAA-VIS-05) ---------------------------------------

  /// 6 dp — kleine Kanten (Chips, Badges).
  static const double klein_ = 6;

  /// 12 dp — Standard-Karten.
  static const double mittel_ = 12;

  /// 20 dp — grosse Flaechen/Overlays.
  static const double gross = 20;

  /// "voll" — die halbe Kantenlaenge; ein sentinelhaft grosser Wert, der
  /// jede rechteckige Flaeche rundet. Bewusst kein echtes Mass: die
  /// konkrete Kante kennt nur das Widget.
  static const double voll = 999;

  // --- Bestands-Rollen (Uebergang, siehe WARUM oben) ---------------------

  /// 8 dp — im Bestand 61x genutzt (kleine Karten, Felder).
  static const double klein = 8;

  /// 10 dp — im Bestand 24x genutzt (Karten, Hinweiskaesten).
  static const double mittel = 10;

  /// Alle Konzept-Radien in aufsteigender Reihenfolge (testbar).
  static const List<double> konzept = [klein_, mittel_, gross, voll];
}
