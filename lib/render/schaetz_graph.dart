// Der Schaetzgraph — die Folie "Schaetzgenauigkeit: Konfidenzintervall"
// als Bild.
//
// WAS HIER GEZEICHNET WIRD
//
// Drei Dinge uebereinander, und jedes hat eine Aufgabe:
//
//   1. Die PUNKTE — die Erfahrungswerte. Jeder Punkt ist eine Story, die
//      schon geschaetzt wurde: x = Umfang (Diff-Groesse), y = Punkte.
//   2. Die GERADE — die Ausgleichsgerade durch diese Punkte. Das ist das
//      Modell, mit dem eine neue Story geschaetzt wird.
//   3. Das BAND — das Konfidenzintervall. Es ist in der Mitte eng und
//      faechert zu den Raendern auf. Genau das ist die Aussage der Folie:
//      eine Schaetzung weit weg von den Stichproben ist unsicherer.
//
// Der angefragte Wert x_k wird als senkrechte Linie gezeigt, mit dem
// Intervall als Klammer. Wer sich das ansieht, versteht ohne Formel,
// warum eine 8er-Story ohne Vergleichswert riskant ist.
//
// Kein Chart-Paket — wie bei allen Graphen im Spiel: CustomPaint.

import 'dart:math';

import 'package:flutter/material.dart';

import '../core/schaetzung.dart' show SchaetzPunkt;
import 'marke.dart';
import '../ui/tokens/tokens.dart';

export '../core/schaetzung.dart' show SchaetzPunkt;

/// Der Graph der Schaetzgenauigkeit.
///
/// Es gibt ZWEI Zustaende, und sie sind sauber getrennt:
///
///   * MIT Anfrage ([anfrage] gesetzt): die angefragte Story wird als
///     senkrechte Linie mit Intervall-Klammer gezeigt, die Kopfzeile
///     traegt den Bereich (z. B. "5 P +- 1.8 P").
///   * OHNE Anfrage ([anfrage] == null, z. B. weil noch nichts gezogen
///     ist): es gibt keine Story zu schaetzen. Gezeigt werden nur die
///     reinen Vergleichspunkte (und deren Gerade) — KEINE Zahl, KEIN
///     Intervall, KEIN Marker. Ein Intervall fuer eine nicht existierende
///     Story waere schlicht erfunden.
class SchaetzGraph extends StatelessWidget {
  final String titel;

  /// Die Erfahrungswerte (x = Umfang, y = Punkte).
  final List<SchaetzPunkt> punkte;

  /// Die angefragte Stelle x_k — die neue Story, die geschaetzt wird.
  /// null heisst: es wird gerade NICHTS angefragt (keine Story gezogen).
  final double? anfrage;

  /// Die halbe Breite des Intervalls an der Stelle x_k (Range der Folie).
  final double range;

  /// Der geschaetzte Punktwert an der Stelle x_k.
  final double schaetzwert;

  /// Beschriftung der Breite, z. B. "5 P +- 1.8 P". Sie wird nur MIT
  /// Anfrage gezeigt; ohne Anfrage gibt es nichts zu beschriften.
  final String bereich;

  /// Ob es überhaupt eine Grundlage gibt.
  final bool hatGrundlage;

  final double hoehe;

  const SchaetzGraph({
    super.key,
    this.titel = 'Schätzgenauigkeit',
    required this.punkte,
    required this.anfrage,
    required this.range,
    required this.schaetzwert,
    required this.bereich,
    this.hatGrundlage = true,
    this.hoehe = 140,
  });

  /// Wird gerade eine Story angefragt? Ohne Anfrage zeigt der Graph nur
  /// die Vergleichspunkte — kein Intervall, keine Zahl.
  bool get hatAnfrage => anfrage != null;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  titel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (hatAnfrage)
                Text(
                  bereich,
                  style: TextStyle(
                    color: hatGrundlage ? Farben.akzent : Farben.warnung,
                    fontSize: typoMetaHalbfein,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            !hatAnfrage
                ? 'Noch nichts gezogen — zieh eine Story, dann schätzt '
                    'das Spiel ihre Punkte. Bis dahin nur die '
                    'Vergleichswerte.'
                : hatGrundlage
                    ? 'x = Umfang der Story, y = geschätzte Punkte. Das Band '
                        'ist das 95%-Intervall.'
                    : 'Noch keine Vergleichswerte: die Schätzung stammt aus '
                        'einer Faustregel, nicht aus Messung.',
            style: const TextStyle(color: Colors.white38, fontSize: typoMikro),
          ),
          const SizedBox(height: Abstaende.s),
          SizedBox(
            height: hoehe,
            width: double.infinity,
            child: CustomPaint(
              painter: _SchaetzMaler(
                punkte: punkte,
                anfrage: anfrage,
                range: range,
                hatGrundlage: hatGrundlage,
              ),
            ),
          ),
          const SizedBox(height: 5),
          // Die Legende darf UMBRECHEN: auf schmalen Viewports (z. B. 360 px)
          // passen drei Eintraege mit festen Abstaenden nicht in eine Zeile und
          // liefen rechts aus dem Graphen heraus (gemessen: 173 px Overflow).
          // Wrap statt Row — die Aussage bleibt, das Layout bricht sauber um.
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _legende(Farben.akzent, 'Erfahrungswerte'),
              _legende(Farben.erfolg, 'Ausgleichsgerade'),
              _legende(
                Farben.warnung.withValues(alpha: 0.35),
                '95%-Intervall',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legende(Color farbe, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: farbe,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: Abstaende.xs),
          Text(
            text,
            style:
                const TextStyle(color: Colors.white38, fontSize: typoMetaFein),
          ),
        ],
      );
}

class _SchaetzMaler extends CustomPainter {
  final List<SchaetzPunkt> punkte;
  final double? anfrage;
  final double range;
  final bool hatGrundlage;

  _SchaetzMaler({
    required this.punkte,
    required this.anfrage,
    required this.range,
    required this.hatGrundlage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (punkte.isEmpty) return;

    // --- Wertebereich ----------------------------------------------------
    // Der Bereich umfasst die Stichproben UND die Anfrage, und beim
    // Intervall auch dessen Raender — sonst laeuft das Band aus dem Bild.
    var minX = punkte.map((p) => p.x).reduce(min);
    var maxX = punkte.map((p) => p.x).reduce(max);
    var minY = punkte.map((p) => p.y).reduce(min);
    var maxY = punkte.map((p) => p.y).reduce(max);

    final b0b1 = _gerade();
    if (b0b1 != null && anfrage != null) {
      final geschaetzt = b0b1.$1 + b0b1.$2 * anfrage!;
      minY = min(minY, geschaetzt - range);
      maxY = max(maxY, geschaetzt + range);
      minX = min(minX, anfrage!);
      maxX = max(maxX, anfrage!);
    }
    if (maxX - minX < 1e-9) {
      maxX += 1;
      minX -= 1;
    }
    if (maxY - minY < 1e-9) {
      maxY += 1;
      minY -= 1;
    }
    // Etwas Luft, damit Punkte am Rand nicht auf der Kante kleben.
    final padY = (maxY - minY) * 0.12;
    minY -= padY;
    maxY += padY;
    final padX = (maxX - minX) * 0.06;
    minX -= padX;
    maxX += padX;

    const l = 6.0;
    final r = size.width - 6.0;
    const o = 6.0;
    final u = size.height - 6.0;
    double xFuer(double v) => l + (v - minX) / (maxX - minX) * (r - l);
    double yFuer(double v) => u - (v - minY) / (maxY - minY) * (u - o);

    // --- Gitter ----------------------------------------------------------
    final gitter = Paint()
      ..color = Marke.rahmen
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = o + (u - o) * i / 2;
      canvas.drawLine(Offset(l, y), Offset(r, y), gitter);
    }
    for (int i = 0; i <= 2; i++) {
      final x = l + (r - l) * i / 2;
      canvas.drawLine(Offset(x, o), Offset(x, u), gitter);
    }

    // --- Das Konfidenzband ----------------------------------------------
    // Ein Band, das in der Mitte eng ist und zu den Raendern auffaechert.
    // Die Form ist nicht gemalt, sondern gerechnet: fuer jede x-Stelle
    // wird die Breite nach der Formel der Folie bestimmt. Dadurch sieht
    // man die Hyperbel-Form, die die Aussage traegt.
    if (b0b1 != null && hatGrundlage) {
      final b0 = b0b1.$1, b1 = b0b1.$2;
      final oben = <Offset>[];
      final unten = <Offset>[];
      const schritte = 40;
      for (int i = 0; i <= schritte; i++) {
        final x = minX + (maxX - minX) * i / schritte;
        final yMitte = b0 + b1 * x;
        final breite = _bandBreite(x);
        oben.add(Offset(xFuer(x), yFuer(yMitte + breite)));
        unten.add(Offset(xFuer(x), yFuer(yMitte - breite)));
      }
      final band = Path()..moveTo(oben.first.dx, oben.first.dy);
      for (final p in oben.skip(1)) {
        band.lineTo(p.dx, p.dy);
      }
      for (final p in unten.reversed) {
        band.lineTo(p.dx, p.dy);
      }
      band.close();
      canvas.drawPath(
        band,
        Paint()..color = Farben.warnung.withValues(alpha: 0.18),
      );
      canvas.drawPath(
        band,
        Paint()
          ..color = Farben.warnung.withValues(alpha: 0.45)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );

      // --- Die Ausgleichsgerade ------------------------------------------
      canvas.drawLine(
        Offset(xFuer(minX), yFuer(b0 + b1 * minX)),
        Offset(xFuer(maxX), yFuer(b0 + b1 * maxX)),
        Paint()
          ..color = Farben.erfolg
          ..strokeWidth = 1.8,
      );
    }

    // --- Die Erfahrungswerte ---------------------------------------------
    for (final p in punkte) {
      final o1 = Offset(xFuer(p.x), yFuer(p.y));
      canvas.drawCircle(o1, 3.0, Paint()..color = Farben.akzent);
      canvas.drawCircle(
        o1,
        5.2,
        Paint()..color = Farben.akzent.withValues(alpha: 0.22),
      );
    }

    // --- Die angefragte Stelle x_k ---------------------------------------
    // Ohne Anfrage gibt es keinen Marker und keine Klammer: es wird
    // gerade KEINE Story geschaetzt. Ein Intervall hier waere fuer eine
    // Story erfunden, die es nicht gibt.
    if (anfrage != null) {
      final xk = xFuer(anfrage!);
      final gestrichelt = Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.35)
        ..strokeWidth = 1.1;
      for (double y = o; y < u; y += 7) {
        canvas.drawLine(
            Offset(xk, y), Offset(xk, min(y + 3.5, u)), gestrichelt);
      }

      // Die Intervall-Klammer an x_k: die Aussage der Folie in einem Bild.
      if (hatGrundlage && b0b1 != null) {
        final b0 = b0b1.$1, b1 = b0b1.$2;
        final yMitte = b0 + b1 * anfrage!;
        final yOben = yFuer(yMitte + range);
        final yUnten = yFuer(yMitte - range);
        final klammer = Paint()
          ..color = Farben.warnung
          ..strokeWidth = 1.8;
        canvas.drawLine(Offset(xk, yOben), Offset(xk, yUnten), klammer);
        canvas.drawLine(
          Offset(xk - 4, yOben),
          Offset(xk + 4, yOben),
          klammer,
        );
        canvas.drawLine(
          Offset(xk - 4, yUnten),
          Offset(xk + 4, yUnten),
          klammer,
        );
      }
    }
  }

  /// Die Breite des Konfidenzbandes an der Stelle x, nach der Formel der
  /// Folie. Sie ist NICHT an den Stichproben konstant, sondern waechst mit
  /// dem Abstand — das ist die Form, die man im Bild sieht.
  double _bandBreite(double x) {
    final n = punkte.length;
    if (n < 3 || range <= 0) return 0;
    final xs = punkte.map((p) => p.x).toList();
    final mx = xs.reduce((a, b) => a + b) / n;
    final sxx = xs.fold(0.0, (s, v) => s + pow(v - mx, 2).toDouble());
    if (sxx <= 0) return range;
    final basis = range / sqrt(1 + 1 / n);
    final faktor = sqrt(1 + 1 / n + pow(x - mx, 2).toDouble() / sxx);
    return basis * faktor;
  }

  /// Die Ausgleichsgerade durch die Erfahrungswerte: (b0, b1).
  (double, double)? _gerade() {
    final n = punkte.length;
    if (n < 3) return null;
    final mx = punkte.map((p) => p.x).reduce((a, b) => a + b) / n;
    final my = punkte.map((p) => p.y).reduce((a, b) => a + b) / n;
    var sxy = 0.0, sxx = 0.0;
    for (final p in punkte) {
      sxy += (p.x - mx) * (p.y - my);
      sxx += pow(p.x - mx, 2).toDouble();
    }
    if (sxx == 0) return null;
    final b1 = sxy / sxx;
    return (my - b1 * mx, b1);
  }

  @override
  bool shouldRepaint(covariant _SchaetzMaler alt) =>
      alt.punkte.length != punkte.length ||
      alt.range != range ||
      alt.anfrage != anfrage;
}
