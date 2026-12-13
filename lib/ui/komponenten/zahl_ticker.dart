// ZahlTicker — der animierte Zahlenwechsel (AAA-VIS-08, AAA-MOT-04).
//
// WARUM ES DIESE DATEI GIBT
//   Wenn sich ein Geldbetrag aendert (Einnahme, Fixkosten), soll der Spieler
//   die BEWEGUNG sehen — nicht nur die neue Zahl. Der [ZahlTicker] zaehlt
//   von [von] auf [auf] hoch. Ein Bestands-Zaehler liegt in
//   lib/render/juice_skin.dart; dieses Kit liefert die TOKEN-treue Variante
//   ohne Literale.
//
// AAA-MOT-04: TABELLENZIFFERN GEGEN DAS SPRINGEN
//   Zaehlt eine Zahl hoch, springt sie bei proportionaler Schrift in der
//   Breite (die "1" ist schmaler als die "8"). Das ruckelt sichtbar. Der
//   Ticker setzt daher `FontFeature.tabularFigures()` — alle Ziffern sind
//   gleich breit, die Zahl steht ruhig. Fuer Geldbetraege ist das Pflicht.
//
// BEWEGUNG REDUZIEREN
//   Die Dauer laeuft durch [bewegungDauer] aus lib/core/barrierefreiheit.dart.
//   Ist der Schalter AN, wird auf hoechstens 150 ms gekappt — der Wechsel
//   ist dann sofort fertig. So greift der Schalter auch hier.
//
// KEINE LITERALE: Farbe/Typo aus Tokens; nur die Zahl selbst ist dynamisch.

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../tokens/tokens.dart';

/// Ein Zaehler, der von [von] auf [auf] hochzaehlt.
class ZahlTicker extends StatelessWidget {
  /// Der Startwert.
  final double von;

  /// Der Zielwert.
  final double auf;

  /// Die Wunschdauer der Animation (wird bei reduzierter Bewegung gekappt).
  final Duration dauer;

  /// Ein optionales Suffix (z. B. " EUR").
  final String suffix;

  /// Die Textfarbe (Rolle).
  final Color farbe;

  /// Die Typostufe (Default: Label).
  final TypoStufe stufe;

  /// Ob der Betrag als Geld mit Tabellenziffern gesetzt wird.
  final bool tabellenziffern;

  /// UX-19 / TXT-05: Optionaler Formatierer (z. B. `formatGeld`), der statt
  /// `toStringAsFixed(0)$suffix` verwendet wird.
  final String Function(double)? formatierer;

  const ZahlTicker({
    super.key,
    required this.von,
    required this.auf,
    this.dauer = BewegungsDauer.standard,
    this.suffix = '',
    this.farbe = Farben.textPrimaer,
    this.stufe = Typo.label,
    this.tabellenziffern = true,
    this.formatierer,
  });

  @override
  Widget build(BuildContext context) {
    final echteDauer = bewegungDauer(dauer);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: von, end: auf),
      duration: echteDauer,
      curve: BewegungsKurve.betontEin,
      builder: (context, wert, _) {
        final text = formatierer != null
            ? formatierer!(wert)
            : '${wert.toStringAsFixed(0)}$suffix';
        return Text(
          text,
          style: TextStyle(
            color: farbe,
            fontSize: stufe.groesse,
            fontWeight: FontWeight.w600,
            fontFeatures:
                tabellenziffern ? const [FontFeature.tabularFigures()] : null,
          ),
        );
      },
    );
  }
}
