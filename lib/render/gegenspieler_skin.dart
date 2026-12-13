// SD-05 — Rivale und Kundenlaune als SKIN (Review 3).
//
// WARUM DIESE DATEI:
//   Der Kern der Gegenspieler (Rivale mit Release-Datum und Markt-Bonus,
//   Kundenlaune mit Sprechblase) steht in [gegenspieler.dart] — Flutter-frei
//   und headless geprueft. Hier kommt NUR die Darstellung: ein RIVALEN-BALKEN
//   (Spieler gegen Rivale) und die KUNDENLAUNE mit SPRECHBLASE. Beide gehoeren
//   auf den Hauptbildschirm, damit der Spieler seine Gegenspieler SIEHT.
//
// MARKENFARBEN:
//   Ausschliesslich Toene aus [Marke] plus die Semantikfarben, die im Spiel
//   ohnehin verwendet werden (Erfolgs-Gruen, Warn-Amber, Problem-Rot). KEINE
//   neuen Hex-Literale, kein Diagramm-Paket, alles Material/CustomPaint.
//
// DETERMINISMUS (SIM-01):
//   Kein Random, kein DateTime. Die Balkenlaenge und die Sprechblasen-Wahl
//   sind reine Funktionen der uebergebenen Werte.

import 'package:flutter/material.dart';

import '../core/gegenspieler.dart';
import '../ui/format.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// Wie der Rivale relativ zum Spieler steht — fuer die Balkenfarbe.
Color rivalenFarbe(bool spielerVorn) =>
    spielerVorn ? Marke.gruen : Marke.hinweis;

/// SD-05: Der RIVALEN-BALKEN — Spieler und Rivale im direkten Vergleich.
///
/// Der Balken zeigt das Kapitalverhaeltnis als EINE Flaeche: der gruene
/// (bzw. amberfarbene) Anteil ist der Spieler, der Rest der Rivale. So ist
/// „vorne oder hinten" ohne Lesen erkennbar — nur an der Fuellung.
class RivalenBalken extends StatelessWidget {
  /// Die Kapitalkurve/Renn-Daten des Rivalen.
  final MarktRennen rennen;

  /// Kapital des Spielers am [tag].
  final double spieler;

  /// Der aktuelle Spieltag.
  final int tag;

  const RivalenBalken({
    super.key,
    required this.rennen,
    required this.spieler,
    required this.tag,
  });

  @override
  Widget build(BuildContext context) {
    final anteil = rennen.balkenAnteil(spieler: spieler, tag: tag);
    final vorn = rennen.vorsprungEur(spieler: spieler, tag: tag) >= 0;
    final farbe = rivalenFarbe(vorn);
    final rest = rennen.marktHinweis(tag);
    // AV-07: Der Balken beschreibt sein Ergebnis in Worten — die Laenge
    // allein ist fuer einen Screenreader stumm.
    return Semantics(
      container: true,
      label: 'Rivale ${rennen.rivale.name}. '
          '${vorn ? 'Ihr führt' : 'Der Rivale führt'} '
          'mit ${formatGeld(rennen.vorsprungEur(spieler: spieler, tag: tag).abs())}. '
          '$rest',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.mittel),
          border: Border.all(color: Marke.rahmenKarte),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, color: farbe, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Rivale: ${rennen.rivale.name}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  vorn ? 'Ihr führt' : 'Rivale führt',
                  style: TextStyle(
                    color: farbe,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Abstaende.s),
            // Der geteilte Balken: Spieler-Anteil in der Richtungsfarbe,
            // der Rest bleibt neutral (Rivale). KEIN neuer Hex-Wert.
            ClipRRect(
              borderRadius: BorderRadius.circular(Radien.klein_),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: [
                    Expanded(
                      flex: (anteil * 1000).round().clamp(1, 999),
                      child: Container(color: farbe),
                    ),
                    Expanded(
                      flex: ((1 - anteil) * 1000).round().clamp(1, 999),
                      child: Container(color: Marke.rahmen),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Spieler ${formatGeld(spieler)}',
                    style: TextStyle(
                      color: vorn ? Marke.gruen : Colors.white54,
                      fontSize: typoMetaHalbfein,
                    ),
                  ),
                ),
                Text(
                  'Rivale ${formatGeld(rennen.rivale.kapitalAn(tag))}',
                  style: const TextStyle(
                      color: Colors.white54, fontSize: typoMetaHalbfein),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Der Markt-Hinweis: das eigene Release-Datum des Rivalen und der
            // Bonus fuer den Ersten — dicht und ohne Umbruch-Overflow.
            Text(
              rest,
              style: TextStyle(
                color: rennen.bonusNochZuHolen(tag)
                    ? Marke.hinweis
                    : Colors.white38,
                fontSize: typoMetaHalbfein,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// SD-05: Die KUNDENLAUNE mit SPRECHBLASE.
///
/// Die Sprechblase ist die sichtbare Stimme des Kunden: sie sagt, wie er die
/// Lage sieht. Der Wert (0..100) steht daneben, damit die Richtung auch
/// messbar bleibt und nicht nur ein Gefuehl ist.
class KundenlauneBlase extends StatelessWidget {
  final Kundenlaune laune;

  const KundenlauneBlase({super.key, required this.laune});

  /// Die Farbe zur Laune-Stufe — aus der Marke plus Semantikfarben.
  static Color farbeFuer(LauneStufe stufe) => switch (stufe) {
        LauneStufe.begeistert => Marke.gruen,
        LauneStufe.zufrieden => Marke.blau,
        LauneStufe.ungeduldig => Marke.hinweis,
        LauneStufe.veraergert => _rot,
      };

  @override
  Widget build(BuildContext context) {
    final farbe = farbeFuer(laune.stufe);
    final text = laune.sprechblase();
    return Semantics(
      container: true,
      label: 'Kundenlaune: ${laune.stufe.bezeichnung}, '
          '${laune.wert} von 100. Der Kunde sagt: $text',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Das Kundengesicht — die Laune als Farbe des Kopfes.
          Icon(Icons.face, color: farbe, size: 28),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Kundenlaune',
                      style: TextStyle(
                          color: Colors.white54, fontSize: typoMetaFein),
                    ),
                    const SizedBox(width: 6),
                    // Flexible + Umbruch: die Stufe samt Wert darf die Zeile
                    // auf Handybreite nicht aus dem Bild druecken.
                    Flexible(
                      child: Text(
                        '${laune.stufe.bezeichnung} · ${laune.wert}/100',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: farbe,
                          fontSize: typoMetaFein,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                // Die Sprechblase selbst: abgerundete Flaeche mit Zipfel
                // links. Bewusst schlicht — ein Satz, keine Tabelle.
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Marke.karteHoch,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(2),
                      topRight: Radius.circular(10),
                      bottomLeft: Radius.circular(10),
                      bottomRight: Radius.circular(10),
                    ),
                    border: Border.all(color: farbe.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    '„$text“',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: typoBestandFliess,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const Color _rot = Farben.gefahr;
}
