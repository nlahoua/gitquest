// Kennzahl — Label plus Wert (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel zeigt Dutzende Kennzahlen (Umsatz, Moral, Debt, Sprint-Ziel).
//   Sie stehen heute als lose "Label: 1234"-Zeilen ueber die Ansichten
//   verstreut — mal gross, mal klein, mal fett, mal nicht. Die [Kennzahl]
//   gibt dem Zahlenpaar EINE Form: kleines Label oben, grosser Wert unten.
//
// AAA-MOT-04: TABELLENZIFFERN FUER ZAHLEN
//   Wie beim [ZahlTicker] ist eine Zahl, die sich aendert, nur mit
//   gleichbreiten Ziffern ruhig. Die [Kennzahl] setzt ihren Wert daher in
//   Tabellenziffern.
//
// KEINE LITERALE: Farben/Masse/Typo aus den Tokens.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'zahl_ticker.dart';

/// Ein Label mit einem Wert darunter.
class Kennzahl extends StatelessWidget {
  /// Das Label (klein, gedaempft).
  final String label;

  /// Der Wert (gross). Entweder als Text oder ueber einen [ZahlTicker].
  final String wert;

  /// Die Wertfarbe (Rolle).
  final Color farbe;

  /// Die Typostufe des Wertes.
  final TypoStufe wertStufe;

  /// Ein optionaler Startwert fuer einen animierten Zahlenwechsel (AAA-MOT-04).
  /// Ist er gesetzt, tickt der Wert von [von] auf den Zahlenwert von [wert].
  final double? von;

  /// Der Zahlen-Zielwert fuer den Ticker (nur mit [von] noetig).
  final double? aufZahl;

  /// Ein optionales Suffix (z. B. " EUR").
  final String suffix;

  const Kennzahl({
    super.key,
    required this.label,
    required this.wert,
    this.farbe = Farben.textPrimaer,
    this.wertStufe = Typo.ueberschrift,
    this.von,
    this.aufZahl,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Farben.textGedaempft,
            fontSize: Typo.mikro.groesse,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: Abstaende.xs),
        if (von != null && aufZahl != null)
          ZahlTicker(
            von: von!,
            auf: aufZahl!,
            farbe: farbe,
            stufe: wertStufe,
            suffix: suffix,
          )
        else
          Text(
            wert,
            style: TextStyle(
              color: farbe,
              fontSize: wertStufe.groesse,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}
