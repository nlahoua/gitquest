// Tiefe — fuenf Ebenen mit Schatten (AAA-VIS-04).
//
// WARUM ES DIESE DATEI GIBT
//   "Tiefe" entsteht heute zufaellig: mal liegt ein BoxShadow mit
//   offset(0,2) und blur 8 im Code, mal gar keiner, mal ein anderer. So
//   schwebt eine Karte, die eigentlich auf dem Grund sitzt, und eine
//   Overlay-Karte wirkt flach. Diese Datei ordnet jeder Ebene EINEN
//   Schatten zu — Schluessel ist die ROLLE, nicht der Zufall.
//
// WARUM FUENF EBENEN
//   Hintergrund (0) > Karte (1) > schwebend (2) > Overlay (3) > Moment (4).
//   Jede Stufe liegt sichtbar ueber der vorigen; der Schatten waechst mit
//   der Hoehe. Mehr Ebenen kann das Auge nicht unterscheiden.
//
// WARUM HIER NUR SCHATTEN-PARAMETER STEHEN
//   Die FLaeCHE je Ebene kommt aus [Farben] (flaeche0..flaeche4). Tiefe
//   beschreibt NUR, wie stark etwas abhebt — so bleiben Farbe und Schatten
//   unabhaengig aenderbar.
//
// WARUM [moment] DIE GROESSTE TIEFE HAT
//   Der "Moment" (Feier, Insolvenz-Banner) ist der eine Augenblick, der
//   alles ueberlagert. Er muss sich am deutlichsten abheben — daher der
//   groesste Schatten.

import 'package:flutter/material.dart';

/// Eine Tiefen-Ebene: Schattenparameter fuer eine Rolle.
class TiefeEbene {
  /// Der Schatten (Offset, Blur, Spread, Farbe).
  final BoxShadow schatten;

  const TiefeEbene({required this.schatten});

  /// Bequemer Zugriff auf Farbe+Offset fuer BoxDecoration.
  List<BoxShadow> get schattenListe => [schatten];
}

/// Die fuenf Tiefen-Ebenen.
abstract final class Tiefe {
  /// Ebene 0 — Hintergrund: kein Schatten (er IST der Grund).
  static const TiefeEbene hintergrund = TiefeEbene(
    schatten: BoxShadow(
      color: Colors.transparent,
      offset: Offset.zero,
      blurRadius: 0,
      spreadRadius: 0,
    ),
  );

  /// Ebene 1 — Karte: sanft, sitzt auf dem Grund.
  static const TiefeEbene karte = TiefeEbene(
    schatten: BoxShadow(
      color: Color(0x3D000000),
      offset: Offset(0, 3),
      blurRadius: 8,
      spreadRadius: 0,
    ),
  );

  /// Ebene 2 — schwebend: deutlicher (FAB, angehobene Karte).
  static const TiefeEbene schwebend = TiefeEbene(
    schatten: BoxShadow(
      color: Color(0x4D000000),
      offset: Offset(0, 6),
      blurRadius: 16,
      spreadRadius: 0,
    ),
  );

  /// Ebene 3 — Overlay: gross (Dialog, Menue, Sheet).
  static const TiefeEbene overlay = TiefeEbene(
    schatten: BoxShadow(
      color: Color(0x66000000),
      offset: Offset(0, 10),
      blurRadius: 28,
      spreadRadius: 2,
    ),
  );

  /// Ebene 4 — Moment: groesster Schatten (Feier, Insolvenz-Banner).
  static const TiefeEbene moment = TiefeEbene(
    schatten: BoxShadow(
      color: Color(0x80000000),
      offset: Offset(0, 14),
      blurRadius: 40,
      spreadRadius: 4,
    ),
  );

  /// Alle fuenf Ebenen von hinten nach vorn (testbar).
  static const List<TiefeEbene> ebenen = [
    hintergrund,
    karte,
    schwebend,
    overlay,
    moment,
  ];
}
