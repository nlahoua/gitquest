// GFX-08: Medaillen- und Abzeichen-Grafiken in purem CustomPainter.
//
// WARUM:
//   Vorher wurden Abzeichen nur als einheitliche Icons oder Text-Toasts
//   gezeigt. Diese Datei implementiert physisch anmutende Medaillen gemäß
//   Art-Bible (GFX-04 / GFX-08):
//   - Gesperrt: Dunkles mattes Anthrazit mit Schloss-Silhouette und dezentem Relief.
//   - Freigeschaltet: Metallische Glanzverläufe (Gold, Silber, Bronze, Cyber-Blau),
//     geprägte Bänder und scharf gezeichnete Wappen/Symbole.
//   - Vollständig rein Dart/Flutter (ADR-009, 0 externe Pakete).

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/akademie.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// Die Metall-Klasse der Medaille.
enum MedailleMetall {
  gold,
  silber,
  bronze,
  cyberBlau,
}

/// GFX-08: Die Vektor-Medaille für Abzeichen und Achievements.
class MedailleGrafik extends StatelessWidget {
  final String abzeichenId;
  final String titel;
  final String? iconKey;
  final IconData? icon;
  final bool aktiv;
  final double groesse;

  const MedailleGrafik({
    super.key,
    required this.abzeichenId,
    required this.titel,
    this.iconKey,
    this.icon,
    required this.aktiv,
    this.groesse = 24.0,
  });

  /// Erzeugt die Medaille direkt aus einem [AkademieAbzeichen].
  factory MedailleGrafik.ausAbzeichen({
    Key? key,
    required AkademieAbzeichen abzeichen,
    required bool aktiv,
    double groesse = 24.0,
  }) {
    return MedailleGrafik(
      key: key,
      abzeichenId: abzeichen.id,
      titel: abzeichen.titel,
      iconKey: abzeichen.icon,
      aktiv: aktiv,
      groesse: groesse,
    );
  }

  MedailleMetall get metall {
    final id = abzeichenId.toLowerCase();
    if (id.contains('absolvent') ||
        id.contains('stufe-3') ||
        id.contains('stars') ||
        id.contains('champion')) {
      return MedailleMetall.gold;
    }
    if (id.contains('stufe-2') ||
        id.contains('meister') ||
        id.contains('profi') ||
        id.contains('experte')) {
      return MedailleMetall.silber;
    }
    if (id.contains('einstufung') || id.contains('pionier')) {
      return MedailleMetall.bronze;
    }
    return MedailleMetall.cyberBlau;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Medaille $titel, ${aktiv ? "freigeschaltet" : "gesperrt"}',
      child: CustomPaint(
        key: Key('medaille-paint-$abzeichenId'),
        size: Size(groesse, groesse),
        painter: _MedaillePainter(
          abzeichenId: abzeichenId,
          iconKey: iconKey ?? 'stars',
          icon: icon,
          aktiv: aktiv,
          metall: metall,
        ),
      ),
    );
  }
}

class _MedaillePainter extends CustomPainter {
  final String abzeichenId;
  final String iconKey;
  final IconData? icon;
  final bool aktiv;
  final MedailleMetall metall;

  const _MedaillePainter({
    required this.abzeichenId,
    required this.iconKey,
    this.icon,
    required this.aktiv,
    required this.metall,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    final r = s * 0.44;

    if (!aktiv) {
      _maleGesperrt(canvas, c, r, s);
    } else {
      _maleFreigeschaltet(canvas, c, r, s);
    }
  }

  void _maleGesperrt(Canvas canvas, Offset c, double r, double s) {
    // 1. Mattes dunkles Anthrazit
    final bgPaint = Paint()..color = GrafikFarben.schlossGrau;
    canvas.drawCircle(c, r, bgPaint);

    // 2. Äußerer Ring
    final borderPaint = Paint()
      ..color = GrafikFarben.schlossRand
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.08;
    canvas.drawCircle(c, r, borderPaint);

    // 3. Schloss-Emblem
    final schlossPaint = Paint()
      ..color = GrafikFarben.schlossSymbol
      ..style = PaintingStyle.fill;

    final kw = s * 0.28;
    final kh = s * 0.24;
    final kr = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(c.dx, c.dy + s * 0.06), width: kw, height: kh),
      Radius.circular(s * 0.04),
    );
    canvas.drawRRect(kr, schlossPaint);

    // Bügel
    final buegelPaint = Paint()
      ..color = GrafikFarben.schlossSymbol
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(c.dx, c.dy - s * 0.04),
          width: kw * 0.65,
          height: kh * 0.8),
      math.pi,
      math.pi,
      false,
      buegelPaint,
    );
  }

  void _maleFreigeschaltet(Canvas canvas, Offset c, double r, double s) {
    // 1. Ordens-Band oben
    _maleBand(canvas, c, r, s);

    // 2. Metall-Farben je nach Typ
    final (hell, mittel, dunkel, akzent) = switch (metall) {
      MedailleMetall.gold => (
          GrafikFarben.goldHell,
          GrafikFarben.gold,
          GrafikFarben.goldDunkel,
          GrafikFarben.goldAkzent,
        ),
      MedailleMetall.silber => (
          GrafikFarben.silberHell,
          GrafikFarben.silber,
          GrafikFarben.silberDunkel,
          GrafikFarben.silberAkzent,
        ),
      MedailleMetall.bronze => (
          GrafikFarben.bronzeHell,
          GrafikFarben.bronze,
          GrafikFarben.bronzeDunkel,
          GrafikFarben.bronzeAkzent,
        ),
      MedailleMetall.cyberBlau => (
          GrafikFarben.cyberHell,
          GrafikFarben.cyber,
          GrafikFarben.cyberDunkel,
          GrafikFarben.cyberAkzent,
        ),
    };

    // 3. Äußerer metallischer Glanz-Kranz
    final kranzGradient = SweepGradient(
      center: Alignment.center,
      colors: [hell, dunkel, hell, mittel, dunkel, hell],
      stops: const [0.0, 0.2, 0.45, 0.65, 0.85, 1.0],
    );
    final kranzPaint = Paint()
      ..shader =
          kranzGradient.createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, kranzPaint);

    // 4. Vertiefter Rand
    final randPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07
      ..color = dunkel;
    canvas.drawCircle(c, r * 0.94, randPaint);

    // 5. Medaillen-Spiegel (Zentraler Innenbereich)
    final spiegelGradient = RadialGradient(
      center: const Alignment(-0.25, -0.25),
      radius: 0.8,
      colors: [hell, mittel, dunkel],
    );
    final spiegelPaint = Paint()
      ..shader = spiegelGradient.createShader(
        Rect.fromCircle(center: c, radius: r * 0.76),
      );
    canvas.drawCircle(c, r * 0.76, spiegelPaint);

    // 6. Geprägtes Motiv
    _maleMotiv(canvas, c, r * 0.5, s, akzent);

    // 7. Glanz-Sternchen / Specular Gleam oben links
    final glanzPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = s * 0.04
      ..strokeCap = StrokeCap.round;
    final gleamCenter = Offset(c.dx - r * 0.42, c.dy - r * 0.42);
    final gl = s * 0.08;
    canvas.drawLine(Offset(gleamCenter.dx - gl, gleamCenter.dy),
        Offset(gleamCenter.dx + gl, gleamCenter.dy), glanzPaint);
    canvas.drawLine(Offset(gleamCenter.dx, gleamCenter.dy - gl),
        Offset(gleamCenter.dx, gleamCenter.dy + gl), glanzPaint);
  }

  void _maleBand(Canvas canvas, Offset c, double r, double s) {
    final bandPaint = Paint()
      ..color = GrafikFarben.bandRot
      ..style = PaintingStyle.fill;
    final bandZierPaint = Paint()
      ..color = GrafikFarben.bandGelb
      ..style = PaintingStyle.fill;

    // Linke Bandschleife
    final pLinks = Path()
      ..moveTo(c.dx - r * 0.7, c.dy - r * 0.2)
      ..lineTo(c.dx - r * 0.9, 0)
      ..lineTo(c.dx - r * 0.4, 0)
      ..lineTo(c.dx - r * 0.2, c.dy - r * 0.6)
      ..close();
    canvas.drawPath(pLinks, bandPaint);

    // Rechte Bandschleife
    final pRechts = Path()
      ..moveTo(c.dx + r * 0.7, c.dy - r * 0.2)
      ..lineTo(c.dx + r * 0.9, 0)
      ..lineTo(c.dx + r * 0.4, 0)
      ..lineTo(c.dx + r * 0.2, c.dy - r * 0.6)
      ..close();
    canvas.drawPath(pRechts, bandPaint);

    // Mittelstreifen im Band
    final pMitte = Path()
      ..moveTo(c.dx - r * 0.6, 0)
      ..lineTo(c.dx - r * 0.5, 0)
      ..lineTo(c.dx - r * 0.35, c.dy - r * 0.45)
      ..lineTo(c.dx - r * 0.45, c.dy - r * 0.4)
      ..close();
    canvas.drawPath(pMitte, bandZierPaint);
  }

  void _maleMotiv(
      Canvas canvas, Offset c, double radius, double s, Color akzentFarbe) {
    final p = Paint()
      ..color = akzentFarbe
      ..style = PaintingStyle.fill;
    final strokeP = Paint()
      ..color = akzentFarbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final key = iconKey.toLowerCase();
    if (key.contains('star') || key.contains('workspace')) {
      _maleStern(canvas, c, radius * 0.9, p);
    } else if (key.contains('bug')) {
      // Käfer / Bug
      canvas.drawCircle(c, radius * 0.45, p);
      canvas.drawLine(Offset(c.dx - radius * 0.7, c.dy),
          Offset(c.dx + radius * 0.7, c.dy), strokeP);
      canvas.drawLine(Offset(c.dx - radius * 0.5, c.dy - radius * 0.3),
          Offset(c.dx + radius * 0.5, c.dy - radius * 0.3), strokeP);
      canvas.drawLine(Offset(c.dx - radius * 0.5, c.dy + radius * 0.3),
          Offset(c.dx + radius * 0.5, c.dy + radius * 0.3), strokeP);
    } else if (key.contains('code') ||
        key.contains('data') ||
        key.contains('functions')) {
      // Code-Klammern < / >
      final p1 = Path()
        ..moveTo(c.dx - radius * 0.2, c.dy - radius * 0.4)
        ..lineTo(c.dx - radius * 0.6, c.dy)
        ..lineTo(c.dx - radius * 0.2, c.dy + radius * 0.4);
      final p2 = Path()
        ..moveTo(c.dx + radius * 0.2, c.dy - radius * 0.4)
        ..lineTo(c.dx + radius * 0.6, c.dy)
        ..lineTo(c.dx + radius * 0.2, c.dy + radius * 0.4);
      canvas.drawPath(p1, strokeP);
      canvas.drawPath(p2, strokeP);
    } else if (key.contains('trending') ||
        key.contains('alt_route') ||
        key.contains('fork')) {
      // Aufwärtspfeil / Branch
      final pfeil = Path()
        ..moveTo(c.dx - radius * 0.5, c.dy + radius * 0.4)
        ..lineTo(c.dx, c.dy - radius * 0.4)
        ..lineTo(c.dx + radius * 0.5, c.dy + radius * 0.4);
      canvas.drawPath(pfeil, strokeP);
      canvas.drawLine(Offset(c.dx, c.dy - radius * 0.4),
          Offset(c.dx, c.dy + radius * 0.5), strokeP);
    } else {
      // Universal: Siegeskranz / Stern
      _maleStern(canvas, c, radius * 0.8, p);
    }
  }

  void _maleStern(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    const punkte = 5;
    final rInnen = r * 0.42;

    for (var i = 0; i < punkte * 2; i++) {
      final rad = (i * math.pi) / punkte - math.pi / 2;
      final dist = (i % 2 == 0) ? r : rInnen;
      final x = c.dx + dist * math.cos(rad);
      final y = c.dy + dist * math.sin(rad);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_MedaillePainter old) =>
      old.abzeichenId != abzeichenId ||
      old.aktiv != aktiv ||
      old.metall != metall ||
      old.iconKey != iconKey;
}

/// GFX-08: Zeigt ein großes modales Medaillen-Popup mit Glanzanimation
/// bei Freischaltung eines neuen Abzeichens.
Future<void> zeigeMedailleFreigeschaltetDialog({
  required BuildContext context,
  required String titel,
  required String beschreibung,
  required String abzeichenId,
  String iconKey = 'workspace_premium',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Auszeichnung',
    barrierColor: Colors.black.withValues(alpha: 0.75),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (ctx, anim, _) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            key: const Key('medaille-freischaltung-dialog'),
            width: 320,
            padding: const EdgeInsets.all(Abstaende.l),
            decoration: BoxDecoration(
              color: Marke.kartenFlaeche,
              borderRadius: BorderRadius.circular(Radien.mittel),
              border: Border.all(color: GrafikFarben.gold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: GrafikFarben.gold.withValues(alpha: 0.35),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'AUSZEICHNUNG FREIGESCHALTET!',
                  style: TextStyle(
                    color: GrafikFarben.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: Abstaende.m),
                MedailleGrafik(
                  key: const Key('medaille-freigeschaltet-gross'),
                  abzeichenId: abzeichenId,
                  titel: titel,
                  iconKey: iconKey,
                  aktiv: true,
                  groesse: 84,
                ),
                const SizedBox(height: Abstaende.m),
                Text(
                  titel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: Abstaende.xs),
                Text(
                  beschreibung,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: typoTextKlein,
                  ),
                ),
                const SizedBox(height: Abstaende.l),
                ElevatedButton(
                  key: const Key('medaille-dialog-schliessen'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GrafikFarben.gold,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radien.klein),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('GROSSARTIG',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.elasticOut);
      return ScaleTransition(
        scale: Tween<double>(begin: 0.6, end: 1.0).animate(curved),
        child: FadeTransition(
          opacity: anim,
          child: child,
        ),
      );
    },
  );
}
