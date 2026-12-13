// Sheet — das aufschiebende Blatt (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Wenn das Spiel mehr zeigt, als in eine Zeile passt (Hauptbuch-Details,
//   Einstellungen, Auswahl), schiebt es ein Blatt von unten ein — heute als
//   Material-`BottomSheet` oder `showModalBottomSheet`. Diese tragen Googles
//   Griff, Radien und Schatten. Das [Sheet] ist das Spiel-Blatt: eigener
//   Griff, eigene Rundung ([KitRadien.sheet]), Tiefe aus [Tiefe.overlay].
//
// WARUM EIN EIGENER GRIFF
//   Ein Blatt ohne Griff sieht aus wie ein abgeschnittenes Panel. Der Griff
//   sagt: "das kann man ziehen/schliessen" — er ist Bedienhinweis, nicht Deko.
//
// KEINE LITERALE: Flaeche/Schatten/Radien/Abstaende aus den Tokens.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Ein von unten aufschiebendes Blatt.
class Sheet extends StatelessWidget {
  /// Der Inhalt unterhalb des Griffs.
  final Widget child;

  /// Eine optionale Ueberschrift.
  final String? titel;

  /// Der Innenabstand des Inhalts.
  final EdgeInsetsGeometry innenabstand;

  const Sheet({
    super.key,
    required this.child,
    this.titel,
    this.innenabstand = const EdgeInsets.all(Abstaende.l),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Farben.flaeche1,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(KitRadien.sheet),
          topRight: Radius.circular(KitRadien.sheet),
        ),
        boxShadow: Tiefe.overlay.schattenListe,
        border: const Border(top: BorderSide(color: Farben.rahmen)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Der Griff — Bedienhinweis, dass sich das Blatt schliessen laesst.
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: Abstaende.s),
              width: Abstaende.xxl,
              height: Abstaende.xs,
              decoration: BoxDecoration(
                color: Farben.rahmenHoch,
                borderRadius: BorderRadius.circular(Abstaende.xs),
              ),
            ),
          ),
          if (titel != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Abstaende.l,
                Abstaende.m,
                0,
                0,
              ),
              child: Text(
                titel!,
                style: TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: Typo.ueberschrift.groesse,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Padding(padding: innenabstand, child: child),
        ],
      ),
    );
  }
}
