// Bewegung — Dauern und Kurven (AAA-MOT-01).
//
// WARUM ES DIESE DATEI GIBT
//   Animationen stehen heute als nackte Werte im Code
//   (Duration(milliseconds: 300), Curves.easeInOut). Ohne gemeinsame
//   Sprache fuehlt sich jede Bewegung anders an — die App wirkt
//   zusammengewuerfelt statt gefuehrt. Fuenf Dauern und vier Kurven geben
//   ALLEN Bewegungen denselben Puls.
//
// WARUM FUENF DAUERN
//   Von der Quittung (90 ms, "sofort") bis zum bewussten Uebergang
//   (800 ms, "grosser Kontextwechsel") deckt die Leiter alles ab, was ein
//   UI an Bewegung braucht. Kuerzer als 90 ms sieht man nicht, laenger als
//   800 ms fuehlt sich zaeh an. Alles dazwischen ist eine dieser fuenf.
//
// WARUM VIER KURVEN
//   Standard (an und aus sanft) fuer Ortswechsel, betont-ein fuer
//   Erscheinen, betont-aus fuer Verschwinden, und eine Feder fuer
//   spielerische Rueckmeldung (Feier, Erfolg). Mehr Kurven verwischen den
//   Unterschied — diese vier sind unterscheidbar.
//
// BEZUG ZU "BEWEGUNG REDUZIEREN"
//   Wer Bewegung abschaltet, kappt diese Dauern (siehe
//   lib/core/barrierefreiheit.dart). Die Kurven bleiben — eine gekappte
//   Bewegung soll noch erkennbar sein, nur nicht mehr dauern.

import 'package:flutter/animation.dart';

/// Die Bewegungs-Dauern.
abstract final class BewegungsDauer {
  /// 90 ms — Quittung (ein Tap antwortet sofort).
  static const Duration quittung = Duration(milliseconds: 90);

  /// 160 ms — klein (Chip/Toggle wechselt).
  static const Duration klein = Duration(milliseconds: 160);

  /// 260 ms — Standard (Karte erscheint, Leiste schiebt).
  static const Duration standard = Duration(milliseconds: 260);

  /// 420 ms — betont (Dialog, Overlay tritt auf).
  static const Duration betont = Duration(milliseconds: 420);

  /// 800 ms — grosser Uebergang (Szenenwechsel, Feier).
  static const Duration gross = Duration(milliseconds: 800);

  /// Alle fuenf Dauern in aufsteigender Reihenfolge (testbar).
  static const List<Duration> alle = [quittung, klein, standard, betont, gross];
}

/// Die Bewegungs-Kurven.
abstract final class BewegungsKurve {
  /// Standard: sanft an und aus — fuer Ortswechsel.
  static const Curve standard = Curves.easeInOut;

  /// Betont ein: schnell los, weich ankommen — fuer Erscheinendes.
  static const Curve betontEin = Curves.easeOutCubic;

  /// Betont aus: weich los, schnell weg — fuer Verschwindendes.
  static const Curve betontAus = Curves.easeInCubic;

  /// Feder: ueberschwingt leicht — fuer Feier/Erfolg (spielerisch).
  static const Curve feder = Curves.elasticOut;

  /// Alle vier Kurven (testbar).
  static const List<Curve> alle = [standard, betontEin, betontAus, feder];
}
