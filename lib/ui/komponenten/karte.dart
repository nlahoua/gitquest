// SpielKarte — die eigene Kartenflaeche (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Karten sind die Grundflaeche des Spiels: Menue-Kacheln, Tickets,
//   Hauptbuch-Zeilen. Heute baut jede Ansicht ihr eigenes `Container` mit
//   `BoxDecoration` — mal mit Schatten, mal ohne, mal Radius 8, mal 10.
//   Eine Karte, die wie eine Karte aussehen SOLL, soll nicht jedes Mal neu
//   erfunden werden.
//
// WARUM DIE TIEFE AUS tiefe.dart KOMMT
//   "Schwebt das oder sitzt es?" ist eine ROLLE, kein Zufallswert. Diese
//   Karte nimmt ihren Schatten aus [Tiefe] (Default: [Tiefe.karte]) und
//   ihre Flaeche aus [Farben] — so bleibt eine Karte auf jeder Seite gleich
//   tief.
//
// KEINE LITERALE
//   Flaeche, Schatten, Radius, Innenabstand und Rahmen aus den Tokens.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Eine Kartenflaeche des Spiels.
///
/// [tiefe] steuert den Schatten, [randLinks] einen farbigen linken Balken
/// (wie ihn Sprint-/Huerden-Karten im Bestand tragen).
class SpielKarte extends StatelessWidget {
  /// Der Inhalt.
  final Widget child;

  /// Die Tiefen-Ebene (Default: Karte).
  final TiefeEbene tiefe;

  /// Die Flaechenfarbe (Default: Karte/Flaeche 1).
  final Color flaeche;

  /// Optionaler farbiger linker Rand (z. B. Akzent- oder Gefahrbalken).
  final Color? randLinks;

  /// Der Innenabstand (Default: Standard-Innenabstand).
  final EdgeInsetsGeometry innenabstand;

  /// Der Radius (Default: [KitRadien.karte] — die Standard-Kartenrundung).
  final double radius;

  /// Optionaler Tap-Ausloeser, macht die ganze Karte antippbar.
  final VoidCallback? onTap;

  const SpielKarte({
    super.key,
    required this.child,
    this.tiefe = Tiefe.karte,
    this.flaeche = Farben.flaeche1,
    this.randLinks,
    this.innenabstand = const EdgeInsets.all(Abstaende.l),
    this.radius = KitRadien.karte,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final inhalt = randLinks == null
        ? Padding(padding: innenabstand, child: child)
        : DecoratedBox(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: randLinks!, width: 3)),
            ),
            child: Padding(padding: innenabstand, child: child),
          );
    final karte = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              Farben.textPrimaer.withValues(alpha: 0.03),
              flaeche,
            ),
            flaeche,
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Farben.rahmenKarte.withValues(alpha: 0.72),
        ),
        boxShadow: tiefe.schattenListe,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: inhalt,
      ),
    );
    if (onTap == null) return karte;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: karte,
    );
  }
}
