// Meter — der horizontale Fortschrittsbalken (AAA-VIS-08, AAA-HUD-03).
//
// WARUM ES DIESE DATEI GIBT
//   Fortschritt (Sprint-Ziel, Kapital, Moral) laeuft im Bestand ueber mal
//   `LinearProgressIndicator`, mal ueber ein handgebautes `Container`. Beide
//   sehen anders aus. Der [Meter] ist DIE Balken-Sprache des Spiels: ruhige
//   Sockelfarbe, runde Enden, Wert 0..1.
//
// AAA-HUD-03: GEISTERBALKEN-VORSCHAU
//   Manche Werte aendern sich in zwei Schritten: erst der "Vorschlag"
//   (Geist, gedaempft), dann der bestaetigte Wert (voll). Der optionale
//   [geistWert] zeichnet diesen Vorschlag HINTER dem echten Balken — so
//   sieht der Spieler, wohin es ginge, ohne dass die aktuelle Zahl verschwindet.
//
// KEINE LITERALE: Sockel-, Fuell- und Geisterfarbe kommen als Rollen aus
// [Farben], Hoehe/Radius aus den Tokens.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// Ein horizontaler Fortschrittsbalken mit Wert 0..1.
class Meter extends StatelessWidget {
  /// Der Wert (wird auf 0..1 begrenzt).
  final double wert;

  /// Die Fuellfarbe (Rolle).
  final Color farbe;

  /// Optionaler Geisterbalken-Vorschau-Wert (AAA-HUD-03), 0..1.
  final double? geistWert;

  /// Die Balkenhoehe (Default: ein Hauch ueber dem feinsten Raster).
  final double hoehe;

  /// Die Sockelfarbe (Default: dunkler Aktionssockel).
  final Color sockel;

  const Meter({
    super.key,
    required this.wert,
    this.farbe = Farben.akzent,
    this.geistWert,
    this.hoehe = 8,
    this.sockel = Farben.aktionsSockel,
  });

  @override
  Widget build(BuildContext context) {
    final w = wert.clamp(0.0, 1.0);
    final g = (geistWert ?? 0).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(hoehe / 2),
      child: SizedBox(
        height: hoehe,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final breite = constraints.maxWidth;
            return Stack(
              children: [
                Container(color: sockel),
                if (geistWert != null && g > w)
                  // Der Geist: der (hoehere) Vorschlag, gedaempft.
                  Container(
                    width: breite * g,
                    color: farbe.withValues(alpha: 0.25),
                  ),
                Container(
                  key: const ValueKey('meter-fuellung'),
                  width: breite * w,
                  color: farbe,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
