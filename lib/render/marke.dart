// Marke — die zentralen Marken-Konstanten (PROF-01 / P3).
//
// WARUM DIESE DATEI:
//   Die Markenfarben liefen bisher als nackte `Color(0xFF…)`-Literale durch
//   den Code (verteilt auf zig Dateien). Das ist fehleranfällig: ein
//   Tippfehler in einem Hex-Wert fällt erst im UI auf, und ein Markenwechsel
//   müsste an Dutzenden Stellen passieren. Hier stehen die Werte EINMAL,
//   benannt und erklärt.
//
// REINE EXTRAKTION — KEIN REDESIGN:
//   Die hier definierten Hex-Werte sind EXAKT die, die schon im Code standen.
//   Es wurde nichts umgefärbt. Die Datei sammelt nur, was vorher verstreut war.
//
// WARUM ZWEI „KARTEN"-TÖNE (KartenFlaeche UND Rahmen):
//   `kartenFlaeche` und `rahmen` sind zwar beide Grautöne, haben aber
//   unterschiedliche BEDEUTUNG. Sie werden deshalb bewusst als ZWEI Konstanten
//   geführt — nicht zu einem Wert zusammengefasst.
//
// ERWEITERUNG (PROF-01 / Grunddarstellung heller):
//   Für die Spiel-Ansichten kamen die Zwischentöne `leiste`, `karteHoch`,
//   `kopfzeile`, `chip`, `rahmenKarte` und `rahmenHoch` hinzu. Sie sind die
//   bisher verstreuten, teils HELLEREN Grautöne der Spiel-Leisten/Karten,
//   jetzt benannt. Semantikfarben (Warnung/Fehler/Erfolg) bleiben unberührt.
//
// ANHEBUNG DER GRUNDPALETTE (PROF-01 / P6, Nutzer: „immer noch zu dunkel"):
//   Nach der Vereinheitlichung blieben die WERTE selbst fast schwarz
//   (hintergrund war 0xFF12141A). Vereinheitlichen allein macht nichts heller.
//   Deshalb wurden die GRUNDTÖNE (unten) um eine Stufe angehoben — helleres,
//   blaustichiges Grau. Die STUFUNG bleibt erhalten und wächst monoton:
//     hintergrund (0xFF1B1F2A) < kopfzeile (0xFF2A3040)/leiste (= kartenFlaeche)
//     < karteHoch (0xFF2F3542) < chip (0xFF3A4252) < rahmen (0xFF384052)
//     < rahmenKarte (0xFF454E62) < rahmenHoch (0xFF525C72).
//   Hinweis: rahmen (0xFF384052) sitzt etwas über chip/apart zwischen den
//   Flächen- und den Rahmen-Stufen — bewusst, damit Rahmen weiter sichtbar
//   abheben. AUSDRÜCKLICH NICHT geändert: die Marken-Akzente (blau, gruen)
//   und alle Semantikfarben (Rot/Amber/Grün-Erfolg/Blau-Aktion im Code);
//   ebenso KEIN Light-Mode — es bleibt ein dunkles Theme, nur heller.
//
// ERREICHBARKEIT (Architekturtest):
//   Diese Datei wird von main.dart importiert (über die Render-Schicht), damit
//   der Erreichbarkeits-Test (`test/unit/architektur_erreichbarkeit_test.dart`)
//   sie als eingebunden sieht. Aktuell importiert splash.dart sie.

import 'package:flutter/material.dart';

/// Die Markenfarben von „Commit & Co.".
///
/// Alle Werte sind die bestehenden Hex-Werte aus dem Code — nichts geändert.
abstract final class Marke {
  /// Dunkler Markenhintergrund (Splash, Hauptmenü, gespielte Screens).
  static const Color hintergrund = Color(0xFF1B1F2A);

  /// Marken-Akzent (Blau): die Hauptlinie des Motivs, Links, aktive Kanten.
  static const Color blau = Color(0xFF6FC3FF);

  /// Marken-Erfolgsgrün: der aufsteigende Balken (Wachstum), „frei"/positiv.
  static const Color gruen = Color(0xFF7EE787);

  /// Kartenfläche (Panels, Menü-Kacheln, AppBar-Hintergrund).
  /// Hebt sich DEUTLICH vom [hintergrund] ab (0xFF262B38 vs. 0xFF1B1F2A).
  static const Color kartenFlaeche = Color(0xFF262B38);

  /// Rahmen/Achsen/Trennlinien — eigener Ton, NICHT gleich der Kartenfläche.
  static const Color rahmen = Color(0xFF384052);

  /// Hinweis-/Warnakzent (Kalender-Punkt, Abschluss-Kachel).
  static const Color hinweis = Color(0xFFFFC857);

  /// Sekundärer Meta-Akzent (Freischaltungen).
  static const Color meta = Color(0xFFC792EA);

  // --- Zwischentöne für die Spiel-Ansichten (PROF-01 / Grunddarstellung) --
  //
  // WARUM DIESE ERWEITERUNG:
  //   Das Spiel wirkte zu dunkel, weil seine Leisten/Karten teils dunkler
  //   waren als das Menü (z.B. 0xFF15181F, ein dunkler-grauer Grund, und
  //   0xFF191C23 der Tab-Leiste). Der Nutzer wünscht dieselbe Palette wie im
  //   Menü. Die folgenden Töne sind die bisher im Spiel verstreuten, ETWAS
  //   HELLEREN Grautöne, hier benannt und EINMAL definiert — KEIN neues
  //   Design, nur die vorhandenen Toene an einer Stelle.
  //
  // WARUM EIGENE NAMEN (nicht alles = kartenFlaeche):
  //   kartenFlaeche/leiste/hintergrund/chip teilen sich zwar die Farbfamilie,
  //   tragen aber unterschiedliche ROLLEN. Sie bleiben bewusst getrennt.
  //   `karteHoch` und `kopfzeile` waren im Code bereits HELLER als
  //   kartenFlaeche (0xFF22262F bzw. 0xFF1E2129) — sie werden NICHT auf
  //   kartenFlaeche eingedampft, sonst verlöre das Spiel seine Schichtung.

  /// Leisten-Grund (Werkzeug-/Tab-/Fußzeilen, Panels).
  ///
  /// Gleicher Ton wie [kartenFlaeche], trägt aber eine andere ROLLE
  /// (durchgehende Leiste statt einzeln gerahmter Karte). Deshalb ein eigener
  /// Name — so bleibt ein künftiger Markenwechsel je Rolle möglich.
  static const Color leiste = kartenFlaeche;

  /// Etwas hellere Karte (Ticket-, Story-, Reaktions-Karten).
  /// Neu konsistent heller als [kartenFlaeche] — eigener Ton statt = [chip].
  static const Color karteHoch = Color(0xFF2F3542);

  /// Kopfzeilen-Grund der Werkzeuge/Aktionsleisten.
  /// Neu HELLER als [hintergrund] (vorher war die Kopfzeile dunkler als die
  /// Kartenfläche — das machte die App flach und matschig).
  static const Color kopfzeile = Color(0xFF2A3040);

  /// Feld-/Chip-Grund (Badges, kleine Flächen).
  static const Color chip = Color(0xFF3A4252);

  /// Rahmen-Variante der Karten (etwas heller als [rahmen]).
  static const Color rahmenKarte = Color(0xFF454E62);

  /// Rahmen-Variante für Auswahl/Bereits-entschieden (noch heller).
  static const Color rahmenHoch = Color(0xFF525C72);

  // --- Markenmotiv (Git-Gabelung -> aufsteigender Balken) -----------------
  // Diese beiden Töne definieren das App-Icon und die In-App-Motivfarbe.

  /// Farbe der Git-Gabelung im Markenmotiv (= Akzent-Blau).
  static const Color motivGabelung = blau;

  /// Farbe des aufsteigenden Balkens im Markenmotiv (= Erfolgs-Grün).
  static const Color motivBalken = gruen;

  // --- HELLER MODUS (UI-10) ------------------------------------------------
  //
  // WARUM ES DIESE TOENE GIBT:
  //   Bis UI-10 schloss diese Datei einen hellen Modus ausdrücklich aus
  //   („KEIN Light-Mode — es bleibt ein dunkles Theme"). UI-10 verlangt
  //   einen hellen Modus NACH SYSTEMEINSTELLUNG. Damit die Markenfarben
  //   nicht zerstoert werden, bleiben die AKZENTE ([blau], [gruen],
  //   [hinweis], [meta]) unverändert — nur die FLÄCHEN und RAHMEN bekommen
  //   helle Gegenstücke. So bleibt „Commit & Co." auch hell erkennbar.
  //
  // WARUM HIER UND NICHT IM THEME:
  //   Keine neuen Hex-Literale außerhalb dieser Datei. Die hellen Werte
  //   stehen EINMAL hier, benannt und erklärt — genau wie die dunklen.
  //
  // DIE STUFUNG bleibt erhalten (hell):
  //   hintergrundHell < kartenFlaecheHell/leisteHell < karteHochHell
  //   < chipHell < rahmenHell/kopfzeileHell < rahmenKarteHell
  //   < rahmenHochHell.

  /// Heller Hintergrund (Splash, Hauptmenü, gespielte Screens).
  static const Color hintergrundHell = Color(0xFFF4F6FB);

  /// Helle Kartenfläche (Panels, Menü-Kacheln, AppBar-Hintergrund).
  static const Color kartenFlaecheHell = Color(0xFFFFFFFF);

  /// Heller Rahmen/Achsen/Trennlinien.
  static const Color rahmenHell = Color(0xFFD5DAE6);

  /// Helle Leiste (Werkzeug-/Tab-/Fußzeilen, Panels) — gleiche Rolle wie
  /// [leiste], nur hell.
  static const Color leisteHell = kartenFlaecheHell;

  /// Hellere Karte (Ticket-, Story-, Reaktions-Karten).
  static const Color karteHochHell = Color(0xFFEAEEF6);

  /// Helle Kopfzeile der Werkzeuge/Aktionsleisten.
  static const Color kopfzeileHell = Color(0xFFE4E9F3);

  /// Helles Feld/Chip (Badges, kleine Flächen).
  static const Color chipHell = Color(0xFFDFE4EE);

  /// Heller Kartenrahmen (etwas dunkler als [rahmenHell]).
  static const Color rahmenKarteHell = Color(0xFFC3CAD9);

  /// Heller Rahmen für Auswahl/Bereits-entschieden (noch dunkler).
  static const Color rahmenHochHell = Color(0xFFAAB3C6);

  /// Textfarbe auf hellen Flächen — das Gegenstück zu Weiß auf Dunkel.
  static const Color textHell = Color(0xFF1B1F2A);

  /// Gedämpfte Textfarbe auf hellen Flächen (Sekundärtext).
  static const Color textGedaempftHell = Color(0xFF5A6272);
}
