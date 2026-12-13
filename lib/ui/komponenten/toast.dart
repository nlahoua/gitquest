// Toast — die fluechtige Meldung (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel nutzt Material-`SnackBar` fuer kurze Rueckmeldungen
//   ("Gespeichert", "Kein Geld"). Die SnackBar traegt Googles Layout,
//   Position und Farbe. Der [Toast] ist die Spiel-Variante — gleiche
//   MELDESTUFE wie der [Ticker] (AAA-HUD-02), damit dieselbe Sprache gilt.
//
// WARUM EIN TOAST UND KEIN DIALOG
//   Ein Toast BESTAETIGT nur; er verlangt keine Antwort. Deshalb verschwindet
//   er von selbst ([dauer]) — wer ihn liest, ist bedient; wer nicht, wird
//   nicht aufgehalten. Ein Dialog waere hier die falsche Gewichtung.
//
// WARUM DER TIMER UEBER DEN SCHALTER LAEUFT
//   Die Standzeit ist keine "Bewegung", aber ein zappeliger Toast stoert
//   genauso. Bei reduzierter Bewegung steht der Toast ohne Einblend-
//   Animation — nur die Standzeit bleibt.
//
// KEINE LITERALE: Farben aus [Farben], Masse/Typo aus den Tokens.

import 'dart:async';

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'komponenten_masse.dart';
import 'ticker.dart' show Meldestufe, meldestufenFarbe;

/// Eine kurz erscheinende Meldung.
class Toast extends StatefulWidget {
  /// Der Meldetext.
  final String text;

  /// Die Stufe (steuert Farbe).
  final Meldestufe stufe;

  /// Wie lange der Toast steht, bevor er sich meldet.
  final Duration dauer;

  /// Wird gerufen, wenn die Standzeit abgelaufen ist.
  final VoidCallback? onAbgelaufen;

  /// Optionales Vektor-Bild / Medaille (GFX-08). Wenn gesetzt, ersetzt es den Punkt.
  final Widget? grafik;

  const Toast({
    super.key,
    required this.text,
    this.stufe = Meldestufe.info,
    this.dauer = const Duration(milliseconds: 2600),
    this.onAbgelaufen,
    this.grafik,
  });

  @override
  State<Toast> createState() => _ToastState();
}

class _ToastState extends State<Toast> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Nur die STEHZEIT — ein Toast ohne Entferner ist eine Falle fuer den
    // Aufrufer, deshalb uebernimmt der Toast das selbst.
    _timer = Timer(widget.dauer, () => widget.onAbgelaufen?.call());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final farbe = meldestufenFarbe(widget.stufe);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.klein),
        border: Border.all(color: farbe.withValues(alpha: 0.6)),
        boxShadow: Tiefe.overlay.schattenListe,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.grafik != null)
            widget.grafik!
          else
            Icon(Icons.circle, size: Abstaende.s, color: farbe),
          const SizedBox(width: Abstaende.s),
          Flexible(
            child: Text(
              widget.text,
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: Typo.label.groesse,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
