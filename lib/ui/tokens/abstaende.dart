// Abstaende — das 4-dp-Raster (AAA-VIS-03).
//
// WARUM ES DIESE DATEI GIBT
//   Heute stehen Abstaende als nackte Zahlen in den Ansichten
//   (EdgeInsets.all(14), SizedBox(height: 6), ...). Ohne Raster wirkt jede
//   Karte ein wenig anders — das Auge liest das als Unruhe, nicht als
//   Absicht. Ein gemeinsames Raster macht aus Einzelabstaenden RHYTHMUS.
//
// WARUM 4 dp
//   Vier dp ist die kleinste auf gaengigen Displays sauber treffbare
//   Einheit und teilt die ueblichen Bildschirmbreiten ohne Bruch. Alles
//   baut auf ihr auf: 4, 8, 12, 16, 24, 32, 48.
//
// WARUM SIEBEN STUFEN UND NICHT MEHR
//   Zuviele Stufen laden zum Willkuerlich-Waehlen ein. Sieben decken vom
//   Hauch (4) bis zum Abschnittssprung (48) alles ab, was das Spiel
//   braucht — die Leiter ist monoton steigend, damit "groesser" immer
//   "weiter" heisst.

/// Die Abstandsstufen auf dem 4-dp-Raster.
abstract final class Abstaende {
  /// 4 dp — der feinste Abstand (Icon zu Label).
  static const double xs = 4;

  /// 8 dp — kleiner Abstand (Zeilen innerhalb eines Blocks).
  static const double s = 8;

  /// 12 dp — Basisabstand (zwischen Karten).
  static const double m = 12;

  /// 16 dp — Standard-Innenabstand von Karten und Seitenraendern.
  static const double l = 16;

  /// 24 dp — Abschnittsabstand (Gruppen voneinander).
  static const double xl = 24;

  /// 32 dp — grosser Abschnittssprung.
  static const double xxl = 32;

  /// 48 dp — Trennabstand (Hauptbereiche) und Mindest-Tippzielhoehe.
  static const double xxxl = 48;

  /// Alle Stufen in aufsteigender Reihenfolge — fuer Tests und Raster.
  static const List<double> alle = [xs, s, m, l, xl, xxl, xxxl];
}
