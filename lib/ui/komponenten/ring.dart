// Ring — der kreisfoermige Fortschritt (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Manche Werte sitzen in einem Kreis: eine Quote, ein Auslastungsgrad,
//   eine Bewertung. Flutter liefert dafuer `CircularProgressIndicator`, aber
//   der ist ein unbestimmter Spinner — er kennt keinen praezisen Wert und
//   keine Spiel-Farben. Der [Ring] zeichnet einen BESTIMMTEN Wert 0..1 als
//   Bogen von oben im Uhrzeigersinn.
//
// WARUM EIN CUSTOMPAINTER
//   Ein Bogen mit runden Enden, einer Spur dahinter und exakter Wert-Grenze
//   ist mit Standard-Widgets nicht sauber zu bauen. Ein eigener Maler ist
//   hier der ehrliche Weg — kein Trick mit gestapelten Ringen.
//
// KEINE LITERALE: Farbe kommt als Rolle, Dicke/Radien als Parameter mit
// Token-Bezug.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// Ein Wert 0..1 als Kreisbogen.
class Ring extends StatelessWidget {
  /// Der Wert (wird auf 0..1 begrenzt).
  final double wert;

  /// Die Bogenfarbe (Rolle).
  final Color farbe;

  /// Die Spurfarbe hinter dem Bogen.
  final Color spur;

  /// Die Strichdicke.
  final double dicke;

  /// Der Durchmesser des Rings.
  final double groesse;

  /// Optionaler Inhalt in der Kreismitte (z. B. eine Prozentzahl).
  final Widget? mitte;

  const Ring({
    super.key,
    required this.wert,
    this.farbe = Farben.akzent,
    this.spur = Farben.aktionsSockel,
    this.dicke = 8,
    this.groesse = 72,
    this.mitte,
  });

  @override
  Widget build(BuildContext context) {
    final bogen = CustomPaint(
      size: Size.square(groesse),
      painter: _RingMaler(
        wert: wert.clamp(0.0, 1.0),
        farbe: farbe,
        spur: spur,
        dicke: dicke,
      ),
    );
    if (mitte == null) return bogen;
    return SizedBox(
      width: groesse,
      height: groesse,
      child: Stack(
        alignment: Alignment.center,
        children: [bogen, mitte!],
      ),
    );
  }
}

/// Malt Spur und Wertbogen im Uhrzeigersinn ab oben.
class _RingMaler extends CustomPainter {
  final double wert;
  final Color farbe;
  final Color spur;
  final double dicke;

  const _RingMaler({
    required this.wert,
    required this.farbe,
    required this.spur,
    required this.dicke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rechteck = Offset.zero & size;
    final rand = rechteck.deflate(dicke / 2);
    final spurStift = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = dicke
      ..strokeCap = StrokeCap.round
      ..color = spur;
    canvas.drawArc(rand, 0, 2 * math.pi, false, spurStift);

    if (wert <= 0) return;
    final wertStift = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = dicke
      ..strokeCap = StrokeCap.round
      ..color = farbe;
    // -pi/2 = oben; im Uhrzeigersinn.
    canvas.drawArc(rand, -math.pi / 2, 2 * math.pi * wert, false, wertStift);
  }

  @override
  bool shouldRepaint(_RingMaler alt) =>
      alt.wert != wert ||
      alt.farbe != farbe ||
      alt.spur != spur ||
      alt.dicke != dicke;
}
