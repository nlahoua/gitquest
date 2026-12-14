// Splash — der animierte Marken-Aufbau beim App-Start (PROF-01 / P1).
//
// WARUM EIN EIGENER SPLASH:
//   Der native Android-Launch (launch_background.xml) deckt nur den Moment
//   ab, in dem die Engine noch startet. Sobald Flutter sein erstes Frame
//   malt, wäre sonst sofort der Startauswahl-Bildschirm da — ein harter
//   Schnitt. Dieser Splash überbrückt den Übergang mit einem kurzen,
//   ruhigen Marken-Aufbau (~1,2 s) und leitet dann ins Hauptmenü weiter.
//
// DETERMINISMUS (SIM-01):
//   Der Splash nutzt NUR einen AnimationController — reine Anzeige. Er liest
//   keine Spielzahlen, schreibt keine und zieht keine Zeit in die
//   Spiel-Konfiguration. Kein DateTime.now(). Die Dauer ist für den Spieler
//   sichtbar, aber für das Spielergebnis bedeutungslos: der Spielstart
//   erfolgt erst durch eine aktive Menü-Wahl.
//
// KEIN ZUSATZ-PAKET:
//   Nur Material-Icons und ein CustomPainter für das Markenmotiv. Bewusst
//   kein Asset und kein Animations-Paket (siehe Projektregel „Keine
//   Chart-/UI-Pakete").

import 'package:flutter/material.dart';

import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// Das Markenmotiv: eine Git-Branch-Gabelung, die zu einem aufsteigenden
/// Balken (Wachstum) wird. Rein geometrisch gezeichnet — kein Asset, keine
/// Abhängigkeit. Die Farbe kommt von außen (Marken-Akzent).
class MarkenMotiv extends StatelessWidget {
  final double groesse;
  final Color farbe;
  const MarkenMotiv({
    super.key,
    this.groesse = 96,
    this.farbe = Marke.motivGabelung, // Git-Gabelung = Marken-Akzent-Blau
  });

  @override
  Widget build(BuildContext context) => Container(
        width: groesse,
        height: groesse,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              farbe.withValues(alpha: 0.22),
              Marke.motivBalken.withValues(alpha: 0.08),
              Farben.transparent,
            ],
          ),
        ),
        child: CustomPaint(
          size: Size.square(groesse),
          painter: _MarkenMotivMaler(farbe),
        ),
      );
}

class _MarkenMotivMaler extends CustomPainter {
  final Color farbe;
  const _MarkenMotivMaler(this.farbe);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strich = Paint()
      ..color = farbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round;

    // Die Hauptlinie (der "main branch") läuft senkrecht links.
    final x0 = w * 0.28;
    canvas.drawLine(Offset(x0, h * 0.16), Offset(x0, h * 0.84), strich);

    // Der abzweigende Branch: nach rechts weg und wieder hinauf — die
    // Gabelung. Drei Punkte, damit es wie ein Verlauf aussieht.
    final pfad = Path()
      ..moveTo(x0, h * 0.60)
      ..quadraticBezierTo(w * 0.62, h * 0.60, w * 0.68, h * 0.36);
    canvas.drawPath(pfad, strich);

    // Die "Commits": gefüllte Punkte auf Haupt- und Nebenlinie.
    final punkt = Paint()..color = farbe;
    canvas.drawCircle(Offset(x0, h * 0.20), w * 0.085, punkt);
    canvas.drawCircle(Offset(x0, h * 0.80), w * 0.085, punkt);
    canvas.drawCircle(Offset(w * 0.72, h * 0.32), w * 0.085, punkt);

    // Der aufsteigende Balken (Wachstum) rechts unten.
    final balken = Paint()
      ..color = Marke.motivBalken // aufsteigender Balken = Marken-Grün
      ..style = PaintingStyle.fill;
    final bw = w * 0.09;
    for (var i = 0; i < 3; i++) {
      final bh = h * (0.14 + i * 0.11);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * (0.80 + i * 0.0), h * 0.84 - bh, bw, bh),
          Radius.circular(bw * 0.35),
        ),
        balken,
      );
      // drei Balken nebeneinander
      canvas.translate(bw * 1.4, 0);
    }
  }

  @override
  bool shouldRepaint(_MarkenMotivMaler old) => old.farbe != farbe;
}

/// Der Startbildschirm: Marken-Aufbau, dann meldet er sich per [onFertig].
///
/// [dauer] ist bewusst konfigurierbar: die App nutzt die Vorgabe (~1,2 s),
/// Tests kürzen sie, damit sie nicht in Echtzeit warten müssen.
class SplashAnsicht extends StatefulWidget {
  /// Wird genau einmal gerufen, wenn der Aufbau durch ist.
  final VoidCallback onFertig;

  /// Anzeigedauer des Aufbaus. Reine Anzeige — sie beeinflusst NICHTS am
  /// Spiel (Determinismus, SIM-01).
  final Duration dauer;

  const SplashAnsicht({
    super.key,
    required this.onFertig,
    this.dauer = const Duration(milliseconds: 1200),
  });

  @override
  State<SplashAnsicht> createState() => _SplashAnsichtState();
}

class _SplashAnsichtState extends State<SplashAnsicht>
    with SingleTickerProviderStateMixin {
  late final AnimationController _steuerung;
  late final Animation<double> _einblendung;
  late final Animation<double> _aufbau;

  @override
  void initState() {
    super.initState();
    _steuerung = AnimationController(vsync: this, duration: widget.dauer);
    // Sanftes Einblenden des Logos ...
    _einblendung = CurvedAnimation(
      parent: _steuerung,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    // ... und ein dezentes Aufziehen (Marken-Aufbau).
    _aufbau = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(
        parent: _steuerung,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
      ),
    );
    _steuerung.forward().whenComplete(() {
      if (mounted) widget.onFertig();
    });
  }

  @override
  void dispose() {
    _steuerung.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        // Derselbe dunkle Markenhintergrund wie der native Launch — der
        // Übergang vom Android-Fenster in Flutter ist dadurch nahtlos.
        backgroundColor: Marke.hintergrund,
        body: Center(
          child: FadeTransition(
            opacity: _einblendung,
            child: ScaleTransition(
              scale: _aufbau,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MarkenMotiv(groesse: 108),
                  const SizedBox(height: 20),
                  Text(
                    'Commit & Co.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.96),
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: Abstaende.s),
                  Text(
                    'Euer Repo ist eine Firma.',
                    style: TextStyle(
                      color: Marke.blau.withValues(alpha: 0.85),
                      fontSize: typoLabel,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
