// SpielChip — die eigene kleine Etikette (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel markiert Zustaende (Bug/Story/aktiv/inaktiv) heute mit
//   Material-`Chip`. Der traegt Googles Ripple, Hoehe und Radien — nicht
//   unsere. Dieser Chip ist die ruhige Spiel-Variante: getoente Flaeche,
//   feiner Rahmen, dichter Text, KEIN eigenes Ripple (die Farbe sagt
//   genug).
//
// WARUM FARBE ALS ROLLE UND NICHT ALS HEX
//   Ein Chip traegt eine Bedeutung (Gefahr, Erfolg, Hinweis). Er bekommt
//   deshalb eine [farbe] als Rollen-Wert uebergeben, nicht ein Literal —
//   die Aufrufer waehlen aus [Farben].
//
// KEINE LITERALE: Abstand, Radius, Typo und Farbe kommen aus den Tokens.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Eine kleine Etikette.
///
/// ZWEI FORMEN (Welle 9, additiv):
///   * [SpielChip]        — die ruhige Anzeige-Etikette (wie bisher).
///   * [SpielChip.auswahl] — eine WAEHLBARE Etikette mit sichtbarem
///     Auswahlzustand (ersetzt Material-`ChoiceChip`).
class SpielChip extends StatelessWidget {
  /// Der Text des Chips.
  final String beschriftung;

  /// Die Rollllenfarbe (Flaeche wird gedaempft daraus abgeleitet).
  final Color farbe;

  /// Ein optionales Icon links.
  final IconData? icon;

  /// Optionaler Tap (null = reine Anzeige).
  final VoidCallback? onTap;

  /// Wahr, wenn der Chip AUSGEWAEHLT ist. Nur die Auswahl-Form setzt das;
  /// die Anzeige-Form bleibt bei false (kein Auswahlzustand).
  final bool ausgewaehlt;

  /// Wahr, wenn dieser Chip ueberhaupt waehlbar ist (Auswahl-Form). Nur
  /// dann wird der Auswahlzustand sichtbar unterschieden.
  final bool waehlbar;

  const SpielChip({
    super.key,
    required this.beschriftung,
    this.farbe = Farben.akzent,
    this.icon,
    this.onTap,
  })  : ausgewaehlt = false,
        waehlbar = false;

  /// Die AUSWAHL-Form — eine waehlbare Etikette mit sichtbarem Zustand.
  ///
  /// WARUM ES DIESE FORM GIBT (Welle 9)
  ///   Die Rang-Auswahl brauchte bisher `ChoiceChip` aus Material: ein Chip,
  ///   der AUSGEWAEHLT anders aussieht als nicht ausgewaehlt. Diese Form
  ///   traegt genau das — und unterscheidet die zwei Zustaende SICHTBAR
  ///   (gefuellte Flaeche + kraeftiger Rahmen + Haekchen, wenn gewaehlt),
  ///   nicht nur ueber eine fuer das Auge kaum greifbare Helligkeit.
  const SpielChip.auswahl({
    super.key,
    required this.beschriftung,
    required this.ausgewaehlt,
    required this.onTap,
    this.farbe = Farben.akzent,
    this.icon,
  }) : waehlbar = true;

  @override
  Widget build(BuildContext context) {
    // WARUM DIE ANZEIGE-FORM UNVERAENDERT BLEIBT: Bestehende Aufrufe duerfen
    // nicht brechen. Nur die Auswahl-Form leitet Fuellung/Rahmen/Haekchen
    // aus [ausgewaehlt] ab — die Anzeige-Form sieht genau wie vorher aus.
    final alphaFlaeche = waehlbar && ausgewaehlt ? 0.34 : 0.18;
    final alphaRahmen = waehlbar && ausgewaehlt ? 1.0 : 0.5;

    final chip = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.s,
        vertical: Abstaende.xs,
      ),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: alphaFlaeche),
        borderRadius: BorderRadius.circular(KitRadien.kreis),
        border: Border.all(
          color: farbe.withValues(alpha: alphaRahmen),
          // Ausgewaehlt = kraeftigerer Rahmen — ein zweites, sofort lesbares
          // Signal neben der Fuellung.
          width: waehlbar && ausgewaehlt ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ausgewaehlt zeigt ein Haekchen VOR dem Icon/Text: das ist das
          // eindeutigste, auch farbenblind lesbare Auswahl-Signal.
          if (waehlbar && ausgewaehlt) ...[
            Icon(Icons.check, size: Typo.mikro.groesse, color: farbe),
            const SizedBox(width: Abstaende.xs),
          ],
          if (icon != null) ...[
            Icon(icon, size: Typo.mikro.groesse, color: farbe),
            const SizedBox(width: Abstaende.xs),
          ],
          // Welle 5 (Kit-Migration, AAA-VIS-08): Flexible + Ellipse.
          // WARUM: In engen Behaeltern (AlertDialog-actions, schmale Spalten)
          // kann eine Beschriftung breiter sein als der Platz. Ohne Flexible
          // laeuft die Chip-Row dann ueber (gemessen: 49 px bei 120 dp Breite).
          // Der Chip KUERZT daher statt zu ueberlaufen — im weiten Behaelter
          // bleibt er unveraendert (mainAxisSize.min, kein Zwang zur Breite).
          Flexible(
            child: Text(
              beschriftung,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(
                color: farbe,
                fontSize: Typo.mikro.groesse,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    // Semantik: der Screenreader nennt Beschriftung UND Auswahlzustand
    // (AAA-QA-01) — nicht nur den Text.
    if (!waehlbar) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: chip,
      );
    }
    return Semantics(
      button: true,
      selected: ausgewaehlt,
      label: beschriftung,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: chip,
      ),
    );
  }
}
