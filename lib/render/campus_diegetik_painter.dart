// Deterministische Vektor-Diegetik für den 2.5D-Branchen-Campus (ADR-009a).
//
// Enthält ausschließlich CustomPainter und reine Hilfsfunktionen (AV-03):
// keine öffentlichen Widget-Klassen, nur Design-Tokens aus `ui/tokens/`.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/campus_katalog.dart';
import '../core/campus_lagebild.dart';
import '../core/kennzahlen.dart';
import '../core/projektart.dart';
import '../ui/tokens/tokens.dart';

/// Branchenspezifische Akzentfarbe für Glows, Auswahlringe und Header-Akzente.
Color campusBranchenAkzent(Projektart art) => switch (art) {
      Projektart.software => Farben.akzentHell,
      Projektart.maschine => Farben.warnung,
      Projektart.anlage => GrafikFarben.cyber,
      Projektart.medizinprodukt => GrafikFarben.katBehoerde,
    };

/// Semantische Statusfarbe für Ampel- und Diegetik-Signale.
Color campusAmpelFarbe(AmpelStufe stufe) => switch (stufe) {
      AmpelStufe.gut => Farben.erfolgText,
      AmpelStufe.warnung => Farben.warnung,
      AmpelStufe.kritisch => Farben.gefahr,
    };

/// Abgerundetes Material-Icon für eine [CampusGewerk.symbolKey]-Kennung.
IconData campusSymbolFuer(String symbolKey) => switch (symbolKey) {
      'code' => Icons.code_rounded,
      'verified' => Icons.verified_rounded,
      'school' => Icons.school_rounded,
      'analytics' => Icons.analytics_rounded,
      'cloud' => Icons.cloud_done_rounded,
      'support' => Icons.support_agent_rounded,
      'groups' => Icons.groups_rounded,
      'bolt' => Icons.bolt_rounded,
      'precision' => Icons.precision_manufacturing_rounded,
      'memory' => Icons.memory_rounded,
      'inventory' => Icons.inventory_2_rounded,
      'local_shipping' => Icons.local_shipping_rounded,
      'recycling' => Icons.recycling_rounded,
      'factory' => Icons.factory_rounded,
      'water' => Icons.water_drop_rounded,
      'medical' => Icons.medical_services_rounded,
      _ => Icons.apartment_rounded,
    };

/// Subtiles Obsidian-Isometrie-Raster mit Branchen-Glow hinter dem Alpha-WebP.
class CampusHintergrundPainter extends CustomPainter {
  final Projektart projektart;

  const CampusHintergrundPainter({required this.projektart});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final akzent = campusBranchenAkzent(projektart);

    // 1. Tiefer Obsidian-Grund
    canvas.drawRect(rect, Paint()..color = Farben.flaeche0);

    // 2. Weicher radialer Branchen-Glow im Zentrum
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.04),
          radius: 0.82,
          colors: [
            akzent.withValues(alpha: 0.20),
            Farben.flaeche1.withValues(alpha: 0.55),
            Farben.flaeche0,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(rect),
    );

    // 3. Dezentes 2:1-Isometrie-Gitter
    final gridPaint = Paint()
      ..color = Farben.rahmen.withValues(alpha: 0.22)
      ..strokeWidth = 1.0;

    final stepX = (size.width / 16).clamp(28.0, 84.0);
    final stepY = stepX / 2.0;

    for (var x = -size.height * 2;
        x <= size.width + size.height * 2;
        x += stepX) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 2, size.height),
        gridPaint,
      );
      canvas.drawLine(
        Offset(x, 0),
        Offset(x - size.height * 2, size.height),
        gridPaint,
      );
    }

    // Subtile Boden-Horizont-Linie
    final centerY = size.height * 0.5;
    canvas.drawLine(
      Offset(0, centerY + stepY * 0.2),
      Offset(size.width, centerY + stepY * 0.2),
      Paint()
        ..color = akzent.withValues(alpha: 0.08)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CampusHintergrundPainter oldDelegate) =>
      oldDelegate.projektart != projektart;
}

/// Deterministischer Vektor-Ersatz, falls ein WebP-Asset im Test/Runtime fehlt.
class CampusFallbackDioramaPainter extends CustomPainter {
  final CampusSnapshot snapshot;

  const CampusFallbackDioramaPainter({required this.snapshot});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final akzent = campusBranchenAkzent(snapshot.projektart);

    // Isometrische Grundplatte
    final cx = size.width * 0.5;
    final cy = size.height * 0.53;
    final rx = size.width * 0.44;
    final ry = size.height * 0.40;
    final platte = Path()
      ..moveTo(cx, cy - ry)
      ..lineTo(cx + rx, cy)
      ..lineTo(cx, cy + ry)
      ..lineTo(cx - rx, cy)
      ..close();

    canvas.drawPath(platte, Paint()..color = Farben.flaeche1);
    canvas.drawPath(
      platte,
      Paint()
        ..color = akzent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Kleine isometrische Gebäudeblöcke an jedem Gewerk-Anker
    for (final s in snapshot.gewerke) {
      final px = s.gewerk.ankerU * size.width;
      final py = s.gewerk.ankerV * size.height;
      final bW = size.width * 0.042;
      final bH = bW * 0.5;
      final hoehe = s.bauStatus == GewerkBauStatus.geplant
          ? bW * 0.25
          : s.gewerk.kategorie == GewerkKategorie.kern
              ? bW * 0.85
              : bW * 0.55;
      final basisFarbe = s.bauStatus == GewerkBauStatus.geplant
          ? Farben.flaeche3
          : campusAmpelFarbe(s.ampel).withValues(alpha: 0.28);

      final dach = Path()
        ..moveTo(px, py - hoehe - bH)
        ..lineTo(px + bW, py - hoehe)
        ..lineTo(px, py - hoehe + bH)
        ..lineTo(px - bW, py - hoehe)
        ..close();
      final links = Path()
        ..moveTo(px - bW, py - hoehe)
        ..lineTo(px, py - hoehe + bH)
        ..lineTo(px, py + bH)
        ..lineTo(px - bW, py)
        ..close();
      final rechts = Path()
        ..moveTo(px + bW, py - hoehe)
        ..lineTo(px, py - hoehe + bH)
        ..lineTo(px, py + bH)
        ..lineTo(px + bW, py)
        ..close();

      canvas.drawPath(links, Paint()..color = Farben.flaeche2);
      canvas.drawPath(rechts, Paint()..color = Farben.flaeche3);
      canvas.drawPath(
        dach,
        Paint()..color = Color.alphaBlend(basisFarbe, Farben.flaeche2),
      );
      canvas.drawPath(
        dach,
        Paint()
          ..color = akzent.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CampusFallbackDioramaPainter oldDelegate) =>
      oldDelegate.snapshot != snapshot;
}

/// Zeichnet Bau-Ringe, Warn-Beacons, Auswahlmarkierungen und Liefer-Pulse.
class CampusDiegetikPainter extends CustomPainter {
  final CampusSnapshot snapshot;
  final String? ausgewaehltId;
  final double phase;
  final bool kompakt;

  const CampusDiegetikPainter({
    required this.snapshot,
    this.ausgewaehltId,
    required this.phase,
    this.kompakt = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final akzent = campusBranchenAkzent(snapshot.projektart);
    final pulse = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);

    // 1. Liefer- & Service-Pfade mit bewegtem Energie-/Fahrzeug-Puls
    if (snapshot.aktiveAnzahl > 0) {
      for (var i = 0; i < snapshot.lieferPfade.length; i++) {
        final pfad = snapshot.lieferPfade[i];
        if (pfad.punkte.length < 2) continue;
        final offsets = [
          for (final p in pfad.punkte)
            Offset(p.u * size.width, p.v * size.height),
        ];

        final routePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
        for (var j = 1; j < offsets.length; j++) {
          routePath.lineTo(offsets[j].dx, offsets[j].dy);
        }

        canvas.drawPath(
          routePath,
          Paint()
            ..color = akzent.withValues(alpha: kompakt ? 0.25 : 0.34)
            ..style = PaintingStyle.stroke
            ..strokeWidth = kompakt ? 1.5 : 2.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );

        final metrics = routePath.computeMetrics().toList();
        if (metrics.isNotEmpty) {
          final m = metrics.first;
          final t = (phase + i * 0.43) % 1.0;
          final tangent = m.getTangentForOffset(m.length * t);
          if (tangent != null) {
            canvas.drawCircle(
              tangent.position,
              kompakt ? 5.0 : 8.0,
              Paint()..color = akzent.withValues(alpha: 0.28),
            );
            canvas.drawCircle(
              tangent.position,
              kompakt ? 2.4 : 3.6,
              Paint()..color = akzent,
            );
          }
        }
      }
    }

    // 2. Gebäude-Diegetik pro Gewerk-Anker
    for (final s in snapshot.gewerke) {
      final center = Offset(
        s.gewerk.ankerU * size.width,
        s.gewerk.ankerV * size.height,
      );
      final rx = kompakt ? size.width * 0.036 : size.width * 0.044;
      final ry = rx * 0.56;
      final ellipseRect =
          Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);

      // Geplant: gestrichelte Blaupausen-Ellipse
      if (s.bauStatus == GewerkBauStatus.geplant) {
        _zeichneGestrichelteEllipse(
          canvas,
          ellipseRect,
          Farben.neutral.withValues(alpha: 0.65),
          kompakt ? 1.2 : 1.7,
        );
      }

      // Im Bau: Fortschritts-Bogen in Warn-Amber / Branchen-Akzent
      if (s.bauStatus == GewerkBauStatus.imBau) {
        canvas.drawOval(
          ellipseRect,
          Paint()
            ..color = Farben.flaeche0.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = kompakt ? 2.0 : 3.2,
        );
        canvas.drawArc(
          ellipseRect,
          -math.pi / 2,
          (s.bauFortschritt.clamp(0.08, 1.0)) * 2 * math.pi,
          false,
          Paint()
            ..color = Farben.warnung
            ..style = PaintingStyle.stroke
            ..strokeWidth = kompakt ? 2.2 : 3.2
            ..strokeCap = StrokeCap.round,
        );
      }

      // Diegetische Warnung: pulsierender doppelter Alarm-Ring
      if (s.diegetikWarnung) {
        final expand = 1.0 + pulse * 0.35;
        final warnRect = Rect.fromCenter(
          center: center,
          width: rx * 2 * expand,
          height: ry * 2 * expand,
        );
        canvas.drawOval(
          warnRect,
          Paint()
            ..color = Farben.gefahr.withValues(alpha: 0.55 - pulse * 0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = kompakt ? 1.5 : 2.2,
        );
        canvas.drawOval(
          ellipseRect,
          Paint()
            ..color = Farben.gefahr.withValues(alpha: 0.22 + pulse * 0.14)
            ..style = PaintingStyle.fill,
        );
      }

      // Ausgewähltes Gewerk: präziser Leuchtrahmen
      if (ausgewaehltId == s.gewerk.id) {
        final selRect = Rect.fromCenter(
          center: center,
          width: rx * 2.35,
          height: ry * 2.35,
        );
        canvas.drawOval(
          selRect,
          Paint()
            ..color = akzent.withValues(alpha: 0.20)
            ..style = PaintingStyle.fill,
        );
        canvas.drawOval(
          selRect,
          Paint()
            ..color = akzent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }
  }

  void _zeichneGestrichelteEllipse(
    Canvas canvas,
    Rect rect,
    Color farbe,
    double strichBreite,
  ) {
    final ovalPath = Path()..addOval(rect);
    final metrics = ovalPath.computeMetrics();
    final paint = Paint()
      ..color = farbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = strichBreite
      ..strokeCap = StrokeCap.round;

    for (final metric in metrics) {
      var dist = 0.0;
      const dash = 7.0;
      const gap = 5.0;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CampusDiegetikPainter oldDelegate) =>
      oldDelegate.snapshot != snapshot ||
      oldDelegate.ausgewaehltId != ausgewaehltId ||
      oldDelegate.phase != phase ||
      oldDelegate.kompakt != kompakt;
}
