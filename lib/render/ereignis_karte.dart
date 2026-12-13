// UI-03 — Ereigniskarten statt AlertDialog.
//
// WARUM:
//   Situationen und Huerden wurden als nackter AlertDialog gezeigt. Das
//   fuehlte sich wie ein Formular an, nicht wie ein Ereignis. Diese Datei
//   zeigt sie als EINGEFLOGENE KARTE mit gezeichnetem Piktogramm je Thema,
//   Titel, zwei Saetzen und 2-3 grossen Optionen mit Wirkungs-Chips. Die
//   Chips zeigen VOR der Wahl Geld, Zeit, Qualitaet, Moral/Bugs.
//
// WARUM EIGENE DATEI:
//   Der Karten-Dialog, die Piktogramme und die Wirkungs-Chips gehoeren
//   zusammen — aber NICHT in main.dart (sonst waechst die Datei ueber 800
//   Zeilen). Die Options-Logik selbst bleibt in main.dart; hier liegt NUR
//   die Darstellung.
//
// KEIN AlertDialog: der Aufrufer nutzt showGeneralDialog mit Slide/Fade.
// Hier gibt es dafuer [ereignisKarteZeigen].

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/entscheidung.dart';
import '../core/huerden.dart';
import '../core/situationen.dart';
import 'marke.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Ein Wirkungs-Chip zeigt VOR der Wahl einen Trade-off (Geld/Zeit/
/// Qualitaet/Bugs). Positive Wirkung gruen, negative rot, neutral grau.
class WirkungChip extends StatelessWidget {
  final IconData icon;
  final String text;

  /// +1 = gut, -1 = schlecht, 0 = neutral.
  final int richtung;

  const WirkungChip({
    super.key,
    required this.icon,
    required this.text,
    this.richtung = 0,
  });

  Color get _farbe => switch (richtung) {
        > 0 => Marke.gruen,
        < 0 => Farben.gefahr,
        _ => Colors.white60,
      };

  @override
  Widget build(BuildContext context) {
    // Welle 5 (Kit-Migration, AAA-VIS-08): Der Wirkungs-Chip ist genau die
    // Rolle, fuer die [SpielChip] gebaut ist — Icon + Beschriftung in einer
    // getoenten Etikette mit Rollenfarbe. Die Migration ersetzt den
    // hier handgebauten Container durch die Kit-Komponente. Der Aufrufer
    // (und damit die Options-/Reaktionslogik) bleibt unveraendert.
    return SpielChip(
      beschriftung: text,
      farbe: _farbe,
      icon: icon,
    );
  }
}

/// Baut die Wirkungs-Chips aus einer [OptionsWirkung] (Entscheidung/Situation).
List<WirkungChip> wirkungsChips(OptionsWirkung w) {
  final chips = <WirkungChip>[];
  if (w.kapital != 0) {
    chips.add(WirkungChip(
      icon: Icons.euro,
      text: formatGeld(w.kapital, mitVorzeichen: true),
      richtung: w.kapital > 0 ? 1 : -1,
    ));
  }
  if (w.tage != 0) {
    chips.add(WirkungChip(
      icon: Icons.schedule,
      text: w.tage > 0
          ? formatTage(w.tage, mitVorzeichen: true)
          : '${formatTage(w.tage.abs())} schneller',
      richtung: w.tage > 0 ? -1 : 1,
    ));
  }
  if (w.qualitaet != 0) {
    chips.add(WirkungChip(
      icon: Icons.verified_outlined,
      text: 'Qualität ${w.qualitaet > 0 ? '+' : ''}'
          '${w.qualitaet.toStringAsFixed(0)}',
      richtung: w.qualitaet > 0 ? 1 : -1,
    ));
  }
  if (w.reputation != 0) {
    chips.add(WirkungChip(
      icon: Icons.star_border,
      text: 'Ruf ${w.reputation > 0 ? '+' : ''}'
          '${w.reputation.toStringAsFixed(0)}',
      richtung: w.reputation > 0 ? 1 : -1,
    ));
  }
  if (w.bugs != 0) {
    chips.add(WirkungChip(
      icon: Icons.bug_report_outlined,
      text: '${w.bugs > 0 ? '+' : ''}${w.bugs} Bugs',
      richtung: w.bugs > 0 ? -1 : 1,
    ));
  }
  return chips;
}

/// Baut die Wirkungs-Chips aus einer [HuerdenReaktion].
List<WirkungChip> reaktionsChips(HuerdenReaktion r) {
  final chips = <WirkungChip>[];
  if (r.kapital != 0) {
    chips.add(WirkungChip(
      icon: Icons.euro,
      text: formatGeld(r.kapital, mitVorzeichen: true),
      richtung: r.kapital > 0 ? 1 : -1,
    ));
  }
  if (r.tage != 0) {
    chips.add(WirkungChip(
      icon: Icons.schedule,
      text: r.tage > 0
          ? formatTage(r.tage, mitVorzeichen: true)
          : '${formatTage(r.tage.abs())} schneller',
      richtung: r.tage > 0 ? -1 : 1,
    ));
  }
  if (r.qualitaet != 0) {
    chips.add(WirkungChip(
      icon: Icons.verified_outlined,
      text: 'Qualität ${r.qualitaet > 0 ? '+' : ''}'
          '${r.qualitaet.toStringAsFixed(0)}',
      richtung: r.qualitaet > 0 ? 1 : -1,
    ));
  }
  if (r.bugs != 0) {
    chips.add(WirkungChip(
      icon: Icons.bug_report_outlined,
      text: '${r.bugs > 0 ? '+' : ''}${r.bugs} Bugs',
      richtung: r.bugs > 0 ? -1 : 1,
    ));
  }
  return chips;
}

/// Das gezeichnete Piktogramm je Thema/Huerdenart (CustomPaint, Markenfarben).
class Piktogramm extends StatelessWidget {
  /// Ein Schluessel wie 'umbau', 'hardware', 'Architektur', 'Security' …
  final String thema;
  final double groesse;
  const Piktogramm({super.key, required this.thema, this.groesse = 44});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(groesse, groesse),
      painter: _PiktogrammMaler(thema: thema),
    );
  }
}

class _PiktogrammMaler extends CustomPainter {
  final String thema;
  const _PiktogrammMaler({required this.thema});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    // Grundkreis in Markenfarbe (blau), je Thema eine andere Note.
    canvas.drawCircle(
        c, r, Paint()..color = Marke.blau.withValues(alpha: 0.15));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Marke.rahmenHoch,
    );
    final s = size.width;
    final strich = Paint()
      ..color = Marke.blau
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;
    final gruen = Paint()
      ..color = Marke.gruen
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;
    final warn = Paint()
      ..color = Marke.hinweis
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;

    switch (_familie(thema)) {
      case _Pik.umbau:
        // Zwei Kreise + Pfeil = Teamwechsel / Umbau.
        canvas.drawCircle(Offset(s * 0.36, s * 0.5), s * 0.1, strich);
        canvas.drawCircle(Offset(s * 0.64, s * 0.5), s * 0.1, gruen);
        canvas.drawLine(
            Offset(s * 0.44, s * 0.5), Offset(s * 0.56, s * 0.5), strich);
      case _Pik.hardware:
        // Ein Blitz = Ausfall.
        final p = Path()
          ..moveTo(s * 0.55, s * 0.25)
          ..lineTo(s * 0.4, s * 0.55)
          ..lineTo(s * 0.52, s * 0.55)
          ..lineTo(s * 0.45, s * 0.78);
        canvas.drawPath(p, warn);
      case _Pik.spezifikation:
        // Drei Zeilen = unklare Anforderung.
        for (var i = 0; i < 3; i++) {
          final y = s * (0.36 + i * 0.14);
          canvas.drawLine(Offset(s * 0.32, y),
              Offset(s * (i == 2 ? 0.5 : 0.68), y), strich);
        }
      case _Pik.widerspruch:
        // Zwei gegenlaeufige Pfeile = Widerspruch.
        canvas.drawLine(
            Offset(s * 0.30, s * 0.40), Offset(s * 0.70, s * 0.40), strich);
        canvas.drawLine(
            Offset(s * 0.30, s * 0.60), Offset(s * 0.70, s * 0.60), warn);
      case _Pik.kunde:
        // Sprechblase = Kunde.
        final rr = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.28, s * 0.30, s * 0.44, s * 0.30),
          Radius.circular(s * 0.08),
        );
        canvas.drawRRect(rr, strich..style = PaintingStyle.stroke);
        canvas.drawLine(
            Offset(s * 0.40, s * 0.60), Offset(s * 0.36, s * 0.72), strich);
      case _Pik.bug:
        // Kreis mit Beinen = Bug.
        canvas.drawCircle(
            Offset(s * 0.5, s * 0.5), s * 0.12, Paint()..color = Marke.hinweis);
        for (final d in [-1, 0, 1]) {
          final y = s * (0.5 + d * 0.14);
          canvas.drawLine(Offset(s * 0.30, y), Offset(s * 0.38, y), strich);
          canvas.drawLine(Offset(s * 0.62, y), Offset(s * 0.70, y), strich);
        }
      case _Pik.sicherheit:
        // Schloss = Security.
        canvas.drawRect(
          Rect.fromLTWH(s * 0.38, s * 0.48, s * 0.24, s * 0.22),
          gruen..style = PaintingStyle.stroke,
        );
        canvas.drawArc(
          Rect.fromLTWH(s * 0.41, s * 0.32, s * 0.18, s * 0.24),
          3.14,
          3.14,
          false,
          gruen,
        );
      case _Pik.zeit:
        // Uhr = Verzug / Release.
        canvas.drawCircle(c, s * 0.18, strich..style = PaintingStyle.stroke);
        canvas.drawLine(c, Offset(c.dx, c.dy - s * 0.11), strich);
        canvas.drawLine(c, Offset(c.dx + s * 0.09, c.dy), strich);
      case _Pik.debt:
        // Gewicht/Kette = Tech-Debt.
        canvas.drawLine(
            Offset(s * 0.32, s * 0.4), Offset(s * 0.68, s * 0.4), warn);
        canvas.drawCircle(Offset(s * 0.5, s * 0.62), s * 0.12,
            warn..style = PaintingStyle.stroke);
      case _Pik.wachstum:
        // Aufsteigender Balken = Wachstum / Prozess.
        for (var i = 0; i < 3; i++) {
          final h = s * (0.16 + i * 0.12);
          canvas.drawRect(
            Rect.fromLTWH(s * (0.32 + i * 0.14), s * 0.7 - h, s * 0.08, h),
            i == 2
                ? (gruen..style = PaintingStyle.fill)
                : (strich..style = PaintingStyle.fill),
          );
        }
    }
  }

  _Pik _familie(String t) {
    final x = t.toLowerCase();
    if (x.contains('umbau') ||
        x.contains('team') ||
        x.contains('platform') ||
        x.contains('plattform')) {
      return _Pik.umbau;
    }
    if (x.contains('hardware') ||
        x.contains('system') ||
        x.contains('langsam')) {
      return _Pik.hardware;
    }
    if (x.contains('spezifikation') ||
        x.contains('anforderung') ||
        x.contains('architektur')) {
      return _Pik.spezifikation;
    }
    if (x.contains('widerspruch')) return _Pik.widerspruch;
    if (x.contains('kunde') || x.contains('gedaechtnis')) return _Pik.kunde;
    if (x.contains('bug') ||
        x.contains('datenverlust') ||
        x.contains('audit')) {
      return _Pik.bug;
    }
    if (x.contains('security') || x.contains('sicherheit')) {
      return _Pik.sicherheit;
    }
    if (x.contains('zeit') || x.contains('release') || x.contains('verzug')) {
      return _Pik.zeit;
    }
    if (x.contains('debt') || x.contains('schuld')) return _Pik.debt;
    if (x.contains('wachstum') ||
        x.contains('prozess') ||
        x.contains('moral')) {
      return _Pik.wachstum;
    }
    return _Pik.spezifikation;
  }

  @override
  bool shouldRepaint(_PiktogrammMaler old) => old.thema != thema;
}

enum _Pik {
  umbau,
  hardware,
  spezifikation,
  widerspruch,
  kunde,
  bug,
  sicherheit,
  zeit,
  debt,
  wachstum,
}

/// GFX-07: Illustriertes Kopfbild (16:9) für Ereignis- und Entscheidungskarten.
///
/// Zeigt ein thematisches Vektor-Motiv je nach [KartenKategorie] im Stil der
/// Art-Bible (isometrisch 2:1, Markenfarben). Ersetzt den Symbol-Kreis.
class EreignisKopfbild extends StatelessWidget {
  final String thema;
  final double hoehe;

  const EreignisKopfbild({
    super.key,
    required this.thema,
    this.hoehe = 105,
  });

  KartenKategorie get kategorie => KartenKategorie.ausThema(thema);

  static bool hatBildFuer(KartenKategorie kategorie) => true;

  @override
  Widget build(BuildContext context) {
    final kat = kategorie;
    final farbe = _kategorieFarbe(kat);

    return SizedBox(
      height: hoehe,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _EreignisKopfbildMaler(kategorie: kat, thema: thema),
          ),
          Positioned(
            top: Abstaende.s,
            right: Abstaende.s,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(Radien.klein),
                border: Border.all(color: farbe.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_kategorieIcon(kat), size: 12, color: farbe),
                  const SizedBox(width: 4),
                  Text(
                    kat.label,
                    style: TextStyle(
                      color: farbe,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Color _kategorieFarbe(KartenKategorie kat) {
    return switch (kat) {
      KartenKategorie.kunde => Marke.blau,
      KartenKategorie.team => Marke.gruen,
      KartenKategorie.technik => GrafikFarben.katTechnik,
      KartenKategorie.sicherheit => GrafikFarben.katSicherheit,
      KartenKategorie.markt => GrafikFarben.gold,
      KartenKategorie.krise => Farben.gefahr,
      KartenKategorie.glueck => GrafikFarben.katGlueck,
      KartenKategorie.behoerde => GrafikFarben.katBehoerde,
    };
  }

  static IconData _kategorieIcon(KartenKategorie kat) {
    return switch (kat) {
      KartenKategorie.kunde => Icons.handshake_rounded,
      KartenKategorie.team => Icons.groups_rounded,
      KartenKategorie.technik => Icons.developer_board_rounded,
      KartenKategorie.sicherheit => Icons.shield_rounded,
      KartenKategorie.markt => Icons.trending_up_rounded,
      KartenKategorie.krise => Icons.warning_amber_rounded,
      KartenKategorie.glueck => Icons.auto_awesome_rounded,
      KartenKategorie.behoerde => Icons.gavel_rounded,
    };
  }
}

class _EreignisKopfbildMaler extends CustomPainter {
  final KartenKategorie kategorie;
  final String thema;

  const _EreignisKopfbildMaler({
    required this.kategorie,
    required this.thema,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final rect = Offset.zero & size;
    final farbe = EreignisKopfbild._kategorieFarbe(kategorie);

    // 1. Hintergrund-Gradient (Atmosphäre)
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          GrafikFarben.szeneBg1,
          GrafikFarben.szeneBg2,
          farbe.withValues(alpha: 0.14),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Isometrisches Boden-Gitter (2:1 Neigung)
    final gitterFarbe = farbe.withValues(alpha: 0.08);
    final gitterPaint = Paint()
      ..color = gitterFarbe
      ..strokeWidth = 1.0;

    const schritt = 28.0;
    for (double x = -w; x < w * 2; x += schritt) {
      canvas.drawLine(
        Offset(x, h * 0.35),
        Offset(x + h * 0.65 * 2.0, h),
        gitterPaint,
      );
      canvas.drawLine(
        Offset(x, h * 0.35),
        Offset(x - h * 0.65 * 2.0, h),
        gitterPaint,
      );
    }

    // 3. Ambient Glow im Zentrum
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.1),
        radius: 0.65,
        colors: [
          farbe.withValues(alpha: 0.22),
          farbe.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, glowPaint);

    // 4. Kategorie-spezifisches Motiv
    switch (kategorie) {
      case KartenKategorie.kunde:
        _maleKunde(canvas, size, farbe);
      case KartenKategorie.team:
        _maleTeam(canvas, size, farbe);
      case KartenKategorie.technik:
        _maleTechnik(canvas, size, farbe);
      case KartenKategorie.sicherheit:
        _maleSicherheit(canvas, size, farbe);
      case KartenKategorie.markt:
        _maleMarkt(canvas, size, farbe);
      case KartenKategorie.krise:
        _maleKrise(canvas, size, farbe);
      case KartenKategorie.glueck:
        _maleGlueck(canvas, size, farbe);
      case KartenKategorie.behoerde:
        _maleBehoerde(canvas, size, farbe);
    }

    // 5. Feiner Innenrahmen unten
    canvas.drawLine(
      Offset(0, h - 1),
      Offset(w, h - 1),
      Paint()
        ..color = farbe.withValues(alpha: 0.35)
        ..strokeWidth = 1.0,
    );
  }

  void _maleKunde(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.55;

    // Isometrischer Verhandlungstisch
    final tisch = Path()
      ..moveTo(cx, cy - 25)
      ..lineTo(cx + 70, cy + 10)
      ..lineTo(cx, cy + 45)
      ..lineTo(cx - 70, cy + 10)
      ..close();
    canvas.drawPath(tisch, Paint()..color = GrafikFarben.tisch);
    canvas.drawPath(
        tisch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = farbe.withValues(alpha: 0.6));

    // Vertrag auf dem Tisch
    final vertrag = Path()
      ..moveTo(cx - 15, cy + 5)
      ..lineTo(cx + 10, cy - 8)
      ..lineTo(cx + 25, cy)
      ..lineTo(cx, cy + 13)
      ..close();
    canvas.drawPath(vertrag, Paint()..color = Colors.white70);

    // Handshake / Sprechblasen-Glow im Zentrum
    canvas.drawCircle(Offset(cx, cy - 35), 20,
        Paint()..color = farbe.withValues(alpha: 0.25));
    final pLinks = Path()
      ..moveTo(cx - 30, cy - 45)
      ..lineTo(cx - 10, cy - 45)
      ..lineTo(cx - 10, cy - 30)
      ..lineTo(cx - 20, cy - 30)
      ..lineTo(cx - 25, cy - 22)
      ..lineTo(cx - 25, cy - 30)
      ..lineTo(cx - 30, cy - 30)
      ..close();
    canvas.drawPath(pLinks, Paint()..color = farbe);
  }

  void _maleTeam(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.52;

    // Whiteboard an der Wand
    final wb = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy - 38), width: 110, height: 42),
      const Radius.circular(4),
    );
    canvas.drawRRect(wb, Paint()..color = GrafikFarben.board);
    canvas.drawRRect(
        wb,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white30);

    // Bunte Haftnotizen auf dem Board
    canvas.drawRect(Rect.fromLTWH(cx - 40, cy - 50, 12, 12),
        Paint()..color = GrafikFarben.notizGelb);
    canvas.drawRect(Rect.fromLTWH(cx - 22, cy - 50, 12, 12),
        Paint()..color = GrafikFarben.notizCyan);
    canvas.drawRect(Rect.fromLTWH(cx - 4, cy - 50, 12, 12),
        Paint()..color = GrafikFarben.notizGruen);
    canvas.drawRect(Rect.fromLTWH(cx + 14, cy - 50, 12, 12),
        Paint()..color = GrafikFarben.notizRot);

    // Doppel-Arbeitstisch mit Monitoren
    final tisch = Path()
      ..moveTo(cx - 65, cy + 18)
      ..lineTo(cx + 65, cy + 18)
      ..lineTo(cx + 50, cy + 42)
      ..lineTo(cx - 50, cy + 42)
      ..close();
    canvas.drawPath(tisch, Paint()..color = GrafikFarben.tisch);

    // Zwei Monitore mit Code-Zeilen
    for (final xOff in [-28.0, 28.0]) {
      final mon = Rect.fromCenter(
          center: Offset(cx + xOff, cy + 6), width: 30, height: 20);
      canvas.drawRect(mon, Paint()..color = GrafikFarben.monitor);
      canvas.drawRect(
          mon,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = farbe);
      // Codezeilen
      canvas.drawLine(
          Offset(cx + xOff - 10, cy + 2),
          Offset(cx + xOff + 8, cy + 2),
          Paint()
            ..color = farbe
            ..strokeWidth = 2);
      canvas.drawLine(
          Offset(cx + xOff - 10, cy + 8),
          Offset(cx + xOff + 4, cy + 8),
          Paint()
            ..color = Colors.white54
            ..strokeWidth = 1.5);
    }
  }

  void _maleTechnik(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.55;

    // Server-Rack links
    final rack = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 85, cy - 45, 36, 75),
      const Radius.circular(4),
    );
    canvas.drawRRect(rack, Paint()..color = GrafikFarben.rack);
    canvas.drawRRect(
        rack,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = GrafikFarben.rackRand);

    // Blinking Server LEDs
    for (var i = 0; i < 5; i++) {
      final y = cy - 35 + i * 14;
      canvas.drawLine(
          Offset(cx - 80, y),
          Offset(cx - 55, y),
          Paint()
            ..color = GrafikFarben.rackLeiste
            ..strokeWidth = 6);
      canvas.drawCircle(Offset(cx - 76, y), 2,
          Paint()..color = i == 2 ? GrafikFarben.ledOrange : farbe);
      canvas.drawCircle(
          Offset(cx - 70, y), 2, Paint()..color = GrafikFarben.notizGruen);
    }

    // Git-DAG Verzweigung im Zentrum / rechts
    final dagPaint = Paint()
      ..color = farbe
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final commitFill = Paint()..color = farbe;

    canvas.drawLine(
        Offset(cx - 25, cy + 10), Offset(cx + 65, cy + 10), dagPaint);
    final branch = Path()
      ..moveTo(cx - 10, cy + 10)
      ..lineTo(cx + 10, cy - 18)
      ..lineTo(cx + 45, cy - 18)
      ..lineTo(cx + 65, cy + 10);
    canvas.drawPath(branch, dagPaint..color = GrafikFarben.notizGruen);

    for (final off in [
      Offset(cx - 25, cy + 10),
      Offset(cx - 10, cy + 10),
      Offset(cx + 10, cy - 18),
      Offset(cx + 45, cy - 18),
      Offset(cx + 65, cy + 10),
    ]) {
      canvas.drawCircle(off, 4.5, commitFill);
      canvas.drawCircle(
          off,
          4.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = Colors.white
            ..strokeWidth = 1.5);
    }
  }

  void _maleSicherheit(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.52;

    // Glowing Cyber-Schild
    final schild = Path()
      ..moveTo(cx, cy - 40)
      ..lineTo(cx + 36, cy - 25)
      ..lineTo(cx + 32, cy + 10)
      ..quadraticBezierTo(cx + 25, cy + 35, cx, cy + 45)
      ..quadraticBezierTo(cx - 25, cy + 35, cx - 32, cy + 10)
      ..lineTo(cx - 36, cy - 25)
      ..close();

    // Shield Aura
    canvas.drawPath(
        schild,
        Paint()
          ..color = farbe.withValues(alpha: 0.22)
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        schild,
        Paint()
          ..color = farbe
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);

    // Schloss-Symbol im Schild
    final schlossR = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy + 5), width: 22, height: 18),
      const Radius.circular(3),
    );
    canvas.drawRRect(schlossR, Paint()..color = Colors.white);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy - 4), width: 14, height: 16),
      3.14,
      3.14,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
  }

  void _maleMarkt(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.58;

    // 3D-Balken Diagramm (4 Stufen)
    const balkenBreite = 18.0;
    final hoehen = [20.0, 36.0, 52.0, 72.0];
    for (var i = 0; i < 4; i++) {
      final x = cx - 48 + i * 26;
      final h = hoehen[i];
      final r = Rect.fromLTWH(x, cy - h + 15, balkenBreite, h);
      final bPaint = Paint()
        ..color = i == 3 ? farbe : farbe.withValues(alpha: 0.35 + i * 0.15);
      canvas.drawRect(r, bPaint);
      canvas.drawRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Colors.white30);
    }

    // Aufsteigende Trend-Linie mit Pfeil
    final pfeil = Path()
      ..moveTo(cx - 52, cy + 8)
      ..lineTo(cx - 22, cy - 10)
      ..lineTo(cx + 4, cy - 25)
      ..lineTo(cx + 38, cy - 55);
    canvas.drawPath(
        pfeil,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = GrafikFarben.katSicherheit);

    // Pfeilspitze
    final spitze = Path()
      ..moveTo(cx + 38, cy - 55)
      ..lineTo(cx + 26, cy - 53)
      ..lineTo(cx + 36, cy - 43)
      ..close();
    canvas.drawPath(spitze, Paint()..color = GrafikFarben.katSicherheit);
  }

  void _maleKrise(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.52;

    // Warn-Aura
    canvas.drawCircle(
        Offset(cx, cy), 45, Paint()..color = farbe.withValues(alpha: 0.18));

    // Großes Warndreieck
    final dreieck = Path()
      ..moveTo(cx, cy - 42)
      ..lineTo(cx + 45, cy + 30)
      ..lineTo(cx - 45, cy + 30)
      ..close();
    canvas.drawPath(dreieck, Paint()..color = GrafikFarben.kriseDreieck);
    canvas.drawPath(
        dreieck,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = farbe);

    // Ausrufezeichen
    canvas.drawLine(
      Offset(cx, cy - 22),
      Offset(cx, cy + 6),
      Paint()
        ..color = farbe
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(cx, cy + 18), 3.5, Paint()..color = farbe);

    // Funken / Blitzlinien
    final blitz = Path()
      ..moveTo(cx + 25, cy - 28)
      ..lineTo(cx + 35, cy - 35)
      ..lineTo(cx + 30, cy - 22)
      ..lineTo(cx + 42, cy - 25);
    canvas.drawPath(
        blitz,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = GrafikFarben.blitzGelb);
  }

  void _maleGlueck(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.52;

    // Strahlenkranz
    final strahlenP = Paint()
      ..color = farbe.withValues(alpha: 0.15)
      ..strokeWidth = 2;
    for (var i = 0; i < 8; i++) {
      final rad = i * (3.14159 / 4);
      canvas.drawLine(
        Offset(cx + math.cos(rad) * 20, cy + math.sin(rad) * 20),
        Offset(cx + math.cos(rad) * 55, cy + math.sin(rad) * 55),
        strahlenP,
      );
    }

    // Vierblättriges Kleeblatt
    const kleeblattFarbe = GrafikFarben.kleeblatt;
    const blattR = 14.0;
    for (final off in [
      Offset(cx - 10, cy - 10),
      Offset(cx + 10, cy - 10),
      Offset(cx - 10, cy + 10),
      Offset(cx + 10, cy + 10),
    ]) {
      canvas.drawCircle(off, blattR, Paint()..color = kleeblattFarbe);
      canvas.drawCircle(
          off,
          blattR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = farbe);
    }

    // Kleeblatt-Stiel
    final stiel = Path()
      ..moveTo(cx, cy + 10)
      ..quadraticBezierTo(cx + 4, cy + 30, cx + 18, cy + 38);
    canvas.drawPath(
        stiel,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = kleeblattFarbe);

    // Glanz-Gleam
    canvas.drawCircle(Offset(cx, cy), 5, Paint()..color = farbe);
  }

  void _maleBehoerde(Canvas canvas, Size size, Color farbe) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.52;

    // Klassischer Giebel / Behörden-Bau
    final giebel = Path()
      ..moveTo(cx - 55, cy - 20)
      ..lineTo(cx, cy - 42)
      ..lineTo(cx + 55, cy - 20)
      ..close();
    canvas.drawPath(giebel, Paint()..color = GrafikFarben.tisch);
    canvas.drawPath(
        giebel,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = farbe);

    // 4 Säulen
    for (final x in [-40.0, -14.0, 14.0, 40.0]) {
      canvas.drawLine(
        Offset(cx + x, cy - 18),
        Offset(cx + x, cy + 22),
        Paint()
          ..color = Colors.white70
          ..strokeWidth = 4,
      );
    }

    // Sockel
    canvas.drawRect(
      Rect.fromLTWH(cx - 58, cy + 22, 116, 12),
      Paint()..color = GrafikFarben.tisch,
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - 58, cy + 22, 116, 12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = farbe,
    );

    // Amtliches Siegel / Stempel
    canvas.drawCircle(
        Offset(cx + 36, cy + 8), 12, Paint()..color = GrafikFarben.siegelRot);
    canvas.drawCircle(
        Offset(cx + 36, cy + 8),
        10,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white70);
  }

  @override
  bool shouldRepaint(_EreignisKopfbildMaler old) =>
      old.kategorie != kategorie || old.thema != thema;
}

/// UI-03: Eine Ereigniskarte — eingeflogen, mit thematischem 16:9-Kopfbild
/// (GFX-07), Titel, 2 Sätzen und 2-3 großen Optionen mit Wirkungs-Chips.
///
/// [chipsJeOption] liefert die Wirkungs-Chips je Options-Index; der Aufrufer
/// kennt Geld/Zeit/Qualität/Moral.
class EreignisKarte extends StatelessWidget {
  final String thema;
  final String titel;
  final String text;

  /// Die Optionen: Beschriftung, Chips und Rückgabe-Id.
  final List<EreignisOption> optionen;

  /// Optionaler Zusatzinhalt unter den Optionen (z.B. echte Buttons für
  /// Accessibility/Tests). Wird NACH den Optionen gezeigt.
  final Widget? zusatz;

  /// UX-02: Zähler bei mehreren anstehenden Ereignissen (z.B. "1 von 2").
  final String? hinweisZaehler;

  const EreignisKarte({
    super.key,
    required this.thema,
    required this.titel,
    required this.text,
    required this.optionen,
    this.zusatz,
    this.hinweisZaehler,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // AV-07: Die Ereigniskarte ist ein Dialog mit Handlungsappell. Das
      // Semantics-Label fasst Titel und Text zusammen — sonst liest ein
      // Screenreader nur Bruchstücke vor. `scopesRoute`/`namesRoute` machen
      // sie als eigene Ansicht erkennbar.
      container: true,
      explicitChildNodes: true,
      scopesRoute: true,
      namesRoute: true,
      label: '$titel. $text',
      child: Dialog(
        backgroundColor: Marke.kartenFlaeche,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Marke.rahmenHoch),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                EreignisKopfbild(
                  key: const Key('ereignis-kopfbild'),
                  thema: thema,
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hinweisZaehler != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Abstaende.s,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Marke.chip,
                            borderRadius: BorderRadius.circular(Radien.klein),
                          ),
                          child: Text(
                            hinweisZaehler!,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: typoMikro,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: Abstaende.xs),
                      ],
                      Text(
                        titel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: Abstaende.xs),
                      Text(
                        text,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: typoBestandFliess,
                        ),
                      ),
                      const SizedBox(height: Abstaende.l),
                      const Text(
                        'Wie reagierst du?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: typoBestandFliess,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Abstaende.s),
                      for (final o in optionen) ...[
                        o,
                        const SizedBox(height: 10),
                      ],
                      if (zusatz != null) zusatz!,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Eine grosse Option in der [EreignisKarte] — Titel, Handel, Wirkungs-Chips.
class EreignisOption extends StatelessWidget {
  final String titel;
  final String handel;
  final List<WirkungChip> chips;
  final VoidCallback onTap;
  final Key? optionKey;

  const EreignisOption({
    super.key,
    required this.titel,
    required this.handel,
    required this.chips,
    required this.onTap,
    this.optionKey,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: optionKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radien.mittel),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.karteHoch,
          borderRadius: BorderRadius.circular(Radien.mittel),
          border: const Border(left: BorderSide(color: Marke.blau, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: typoTextKlein,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              handel,
              style:
                  const TextStyle(color: Colors.white60, fontSize: typoMikro),
            ),
            if (chips.isNotEmpty) ...[
              const SizedBox(height: Abstaende.s),
              Wrap(spacing: 6, runSpacing: 6, children: chips),
            ],
          ],
        ),
      ),
    );
  }
}

/// UI-03: Zeigt eine [EreignisKarte] als eingeflogenen Dialog (Slide von
/// unten + Fade). Wird fuer Huerden, Entscheidungen, Situationen und die
/// Insolvenz-Rettung genutzt — KEIN AlertDialog mehr.
Future<T?> ereignisKarteZeigen<T>({
  required BuildContext context,
  required Widget karte,
  bool barrierDismissible = false,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Ereignis',
    barrierColor: Marke.hintergrund.withValues(alpha: 0.75),
    transitionDuration: BewegungsDauer.standard,
    pageBuilder: (ctx, _, __) => karte,
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Die komplette Ueberladung: baut das Ergebnis [T] aus der Wahl-Id ueber
/// [aufloesung] und oeffnet den Karten-Dialog. So bleibt die Options-Logik
/// beim Aufrufer (identische Rueckgabewerte wie zuvor beim AlertDialog).
Future<T?> ereignisKarteMitAufloesung<T>({
  required BuildContext context,
  required Widget Function(BuildContext ctx, void Function() schliessen) bauen,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Ereignis',
    barrierColor: Marke.hintergrund.withValues(alpha: 0.75),
    transitionDuration: BewegungsDauer.standard,
    pageBuilder: (ctx, _, __) => bauen(ctx, () {}),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Bauhilfen: die drei Dialogarten (Situation, Entscheidung, Huerde) als
/// Karte. Die Wirkungs-Chips stammen aus den jeweiligen Wirkungs-Modellen.
List<WirkungChip> situationChips(SituationsOption o) =>
    wirkungsChips(o.wirkung);
