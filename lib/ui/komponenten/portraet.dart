// Portraet — der Figuren-Platzhalter (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel hat Personen (Berater, Gegenspieler, Teammitglieder), aber
//   keine Bilddateien dafuer. Statt eines leeren Kästchens zeigt das
//   [Portraet] eine Silhouette in einem Kreis — es sagt "hier ist eine
//   Person", ohne etwas vorzutaeuschen, das es nicht gibt.
//
// WARUM EINE SILHOUETTE UND KEIN INITIAL
//   Ein Buchstaben-Initial sieht in vierzehn Kreisen wie ein Fehler aus
//   (gleiche Form, wechselnde Farbe). Eine gezeichnete Silhouette ist
//   neutral, immer gleich erkennbar und braucht kein Asset.
//
// KEINE LITERALE: Farben aus [Farben], Radius als Rolle, Groesse als Parameter.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// Ein runder Figuren-Platzhalter mit Silhouette.
class Portraet extends StatelessWidget {
  /// Der Durchmesser.
  final double groesse;

  /// Die Rollenfarbe (Personal-/Rollenkennzeichnung).
  final Color farbe;

  /// Ein optionales Merkmal (z. B. Statuspunkt in der Ecke).
  final Color? merkmal;

  const Portraet({
    super.key,
    this.groesse = 48,
    this.farbe = Farben.akzent,
    this.merkmal,
  });

  @override
  Widget build(BuildContext context) {
    final silhouette = ClipOval(
      child: Container(
        width: groesse,
        height: groesse,
        color: farbe.withValues(alpha: 0.18),
        child: CustomPaint(
          painter: _SilhouetteMaler(
            farbe: farbe.withValues(alpha: 0.85),
          ),
        ),
      ),
    );

    if (merkmal == null) {
      return Container(
        width: groesse,
        height: groesse,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: farbe.withValues(alpha: 0.6)),
        ),
        child: silhouette,
      );
    }

    return SizedBox(
      width: groesse,
      height: groesse,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: groesse,
            height: groesse,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: farbe.withValues(alpha: 0.6)),
            ),
            child: silhouette,
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: groesse * 0.3,
              height: groesse * 0.3,
              decoration: BoxDecoration(
                color: merkmal,
                shape: BoxShape.circle,
                border: Border.all(color: Farben.flaeche1, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Zeichnet Kopf und Schultern als Silhouette.
class _SilhouetteMaler extends CustomPainter {
  final Color farbe;

  const _SilhouetteMaler({required this.farbe});

  @override
  void paint(Canvas canvas, Size size) {
    final stift = Paint()..color = farbe;
    final w = size.width;
    final h = size.height;
    final kopfRadius = w * 0.18;
    // Kopf etwas ueber der Mitte.
    canvas.drawCircle(Offset(w / 2, h * 0.36), kopfRadius, stift);
    // Schultern als Bogen (unterer Teil eines breiten Kreises).
    final schulter = Rect.fromCenter(
      center: Offset(w / 2, h * 0.95),
      width: w * 0.72,
      height: h * 0.7,
    );
    canvas.drawArc(schulter, 3.14159, 3.14159, true, stift);
  }

  @override
  bool shouldRepaint(_SilhouetteMaler alt) => alt.farbe != farbe;
}
