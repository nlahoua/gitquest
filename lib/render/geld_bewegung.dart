// UI-02 — Geld und Zustand sichtbar bewegen.
//
// WARUM:
//   Bisher stand eine Kapitalaenderung nur als Zahl im Chip. Der Spieler
//   musste sie LESEN, um zu verstehen, was passiert ist. Diese Widgets
//   bewegen die Buchung SICHTBAR: eine Muenze/ein Betrag fliegt zum
//   Kontostand (Geld rein) bzw. faellt ab (Geld raus), der Kontostand
//   pulsiert kurz, und in der Krise faerbt sich der Rand.
//
// OHNE TEXT UNTERSCHEIDBAR:
//   "gut" und "schlecht" sind ohne Lesen erkennbar — ueber FARBE
//   (gruen = rein, rot = raus) UND RICHTUNG (Steigflug nach oben rechts
//   zum Kontostand vs. Abfallen nach unten). Die Technik lehnt sich an die
//   bestehende Konfetti-Zeichnung der Sterne-Feier an (deterministische
//   Partikel aus Fortschritt + Index), ist aber eine eigene, fokussierte
//   Zeichnung.
//
// DETERMINISMUS (SIM-01):
//   Kein Random, kein DateTime.now. Die Bahn ist eine reine Funktion des
//   Fortschritts [t] (0..1). Zweimal dasselbe [t] -> dasselbe Bild.
//
// ABSCHALTBAR:
//   [BuchungsFlug.animiert] koppelt an die vorhandene Animations-/Hinweis-
//   Einstellung; Default AN. Im Test abschaltbar (dann nur Endzustand).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../core/barrierefreiheit.dart';
import '../ui/format.dart';
import '../ui/tokens/tokens.dart';
import 'marke.dart';

/// Die Richtung einer Buchung fuer die Bewegung.
enum FlugRichtung {
  /// Geld rein (Betrag > 0): die Muenze steigt nach oben zum Kontostand.
  rein,

  /// Geld raus (Betrag < 0): der Betrag faellt nach unten ab.
  raus,

  /// Kein Geld bewegt (Betrag == 0): nur ein kurzes Pulsieren.
  neutral,
}

/// UI-02: Eine Buchung ueber 100 EUR erzeugt diese Animation — ein Betrag
/// fliegt zum Kontostand (gruen, aufsteigend) oder faellt ab (rot, sinkend).
/// [animiert] default AN; im Test aus, dann bleibt der Endzustand stehen.
class BuchungsFlug extends StatefulWidget {
  /// Der Betrag in EUR (Vorzeichen bestimmt die Richtung).
  final double betrag;

  /// Kontostand, auf den sich die Bewegung bezieht (Anzeigetext).
  final double kontostand;

  /// 0 = ok, 1 = Warnung, 2 = kritisch — faerbt den Rand in der Krise.
  final int kapitalStufe;

  /// Animation an/aus (Default AN).
  final bool animiert;

  /// Schwelle, ab der ueberhaupt animiert wird (Default 100 EUR).
  final double schwelle;

  const BuchungsFlug({
    super.key,
    required this.betrag,
    required this.kontostand,
    this.kapitalStufe = 0,
    this.animiert = true,
    this.schwelle = 100,
  });

  /// Wird diese Buchung animiert? (Betrag ueber der Schwelle.)
  bool get relevant => betrag.abs() > schwelle;

  FlugRichtung get richtung {
    if (betrag > 0) return FlugRichtung.rein;
    if (betrag < 0) return FlugRichtung.raus;
    return FlugRichtung.neutral;
  }

  @override
  State<BuchungsFlug> createState() => _BuchungsFlugState();
}

class _BuchungsFlugState extends State<BuchungsFlug>
    with SingleTickerProviderStateMixin {
  /// AAA-QA-01: Die Dauer laeuft durch [bewegungDauer] — ist der Schalter
  /// "Bewegung reduzieren" AN, wird sie auf hoechstens 150 ms gekappt.
  /// Der Flug bleibt sichtbar, zieht aber nicht mehr 900 ms lang.
  ///
  /// AAA-MOT-01: Der Nominalwert nutzt die Bewegungs-Token (gross = 800 ms
  /// nahe dem bisherigen 900 ms) — die Tokens sind hiermit auch ueber den
  /// main.dart-Importgraphen erreichbar (Architekturtest).
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: bewegungDauer(BewegungsDauer.betont + BewegungsDauer.klein),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animiert && widget.relevant) _c.forward();
    // AAA-QA-01: Folgt der Schalter spaeter, uebernehmen wir die neue Dauer
    // sofort — sonst wirkte der Schalter erst nach einem Neustart.
    bewegungReduzieren.addListener(_bewegungGeaendert);
  }

  /// AAA-QA-01: Setzt die gekappte Dauer erneut, wenn der Schalter kippt.
  void _bewegungGeaendert() {
    _c.duration = bewegungDauer(BewegungsDauer.betont + BewegungsDauer.klein);
  }

  @override
  void dispose() {
    bewegungReduzieren.removeListener(_bewegungGeaendert);
    _c.dispose();
    super.dispose();
  }

  Color get _rand => switch (widget.kapitalStufe) {
        2 => Farben.gefahr,
        1 => Marke.hinweis,
        _ => Marke.rahmenKarte,
      };

  @override
  Widget build(BuildContext context) {
    final farbe = widget.betrag > 0 ? Marke.gruen : Farben.gefahr;
    final vorzeichen = widget.betrag >= 0 ? '+' : '−';
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = widget.animiert && widget.relevant ? _c.value : 1.0;
        // Puls des Kontostands: kurz aufleuchten, dann zurueck.
        final puls = 1 + 0.06 * math.sin(t * math.pi);
        return Container(
          key: const Key('buchungs-flug'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Marke.kartenFlaeche,
            borderRadius: BorderRadius.circular(Radien.klein),
            border: Border.all(
                color: _rand, width: widget.kapitalStufe > 0 ? 2 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 20,
                child: CustomPaint(
                  painter: _MuenzeMaler(
                    fortschritt: t,
                    richtung: widget.richtung,
                    farbe: farbe,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Transform.scale(
                scale: puls,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$vorzeichen${formatGeld(widget.betrag.abs())}',
                      style: TextStyle(
                        color: farbe,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Kontostand ${formatGeld(widget.kontostand)}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: typoMetaFein,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Zeichnet die fliegende/fallende Muenze plus eine kleine Bahn. Die Bahn
/// ist eine reine Funktion von [fortschritt] — kein Zufall.
///
/// REIN: der Betrag steigt nach oben rechts (gruener Bogen + Pfeil auf).
/// RAUS: der Betrag faellt nach unten (roter Bogen + Pfeil ab).
/// NEUTRAL: ein ruhiger Punkt in der Mitte.
class _MuenzeMaler extends CustomPainter {
  final double fortschritt;
  final FlugRichtung richtung;
  final Color farbe;

  const _MuenzeMaler({
    required this.fortschritt,
    required this.richtung,
    required this.farbe,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Bahn als dezente Linie zeichnen.
    final bahn = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = farbe.withValues(alpha: 0.45);

    final t = fortschritt.clamp(0.0, 1.0);
    switch (richtung) {
      case FlugRichtung.rein:
        // Aufsteigender Bogen nach rechts oben.
        final path = Path()
          ..moveTo(2, size.height - 4)
          ..quadraticBezierTo(
            size.width * 0.5,
            size.height * (1 - t) - 2,
            size.width - 4,
            3,
          );
        canvas.drawPath(path, bahn);
      case FlugRichtung.raus:
        // Abfallender Bogen nach rechts unten.
        final path = Path()
          ..moveTo(2, 3)
          ..quadraticBezierTo(
            size.width * 0.5,
            size.height * t + 2,
            size.width - 4,
            size.height - 3,
          );
        canvas.drawPath(path, bahn);
      case FlugRichtung.neutral:
        break;
    }

    // Die Muenze: Position aus der Richtung.
    final (double x, double y) = switch (richtung) {
      FlugRichtung.rein => (
          2 + (size.width - 6) * t,
          size.height - 4 - (size.height - 8) * t
        ),
      FlugRichtung.raus => (
          2 + (size.width - 6) * t,
          3 + (size.height - 8) * t
        ),
      FlugRichtung.neutral => (size.width / 2, size.height / 2),
    };
    final r = 4.5 * (1 - 0.25 * t);
    canvas.drawCircle(Offset(x, y), r, Paint()..color = farbe);
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Marke.hintergrund.withValues(alpha: 0.6),
    );

    // Ein kleiner Richtungspfeil am Ziel — verstaerkt die Lesbarkeit ohne Text.
    final pfeil = Paint()
      ..color = farbe
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    if (richtung == FlugRichtung.rein) {
      canvas.drawLine(
          Offset(size.width - 8, 6), Offset(size.width - 4, 3), pfeil);
      canvas.drawLine(
          Offset(size.width - 8, 2), Offset(size.width - 4, 3), pfeil);
    } else if (richtung == FlugRichtung.raus) {
      canvas.drawLine(Offset(size.width - 8, size.height - 6),
          Offset(size.width - 4, size.height - 3), pfeil);
      canvas.drawLine(Offset(size.width - 8, size.height - 2),
          Offset(size.width - 4, size.height - 3), pfeil);
    }
  }

  @override
  bool shouldRepaint(_MuenzeMaler old) =>
      old.fortschritt != fortschritt ||
      old.richtung != richtung ||
      old.farbe != farbe;
}

/// UI-02: Der Kontostand-Header mit kurzem Pulsieren und Krisenrand. Der
/// [wert] wird beim Wechsel kurz groesser skaliert (Puls) — das macht jede
/// Buchung ueber 100 EUR am Kontostand selbst sichtbar.
class KontostandPuls extends StatefulWidget {
  final double wert;
  final int kapitalStufe;
  final bool animiert;
  const KontostandPuls({
    super.key,
    required this.wert,
    this.kapitalStufe = 0,
    this.animiert = true,
  });

  @override
  State<KontostandPuls> createState() => _KontostandPulsState();
}

class _KontostandPulsState extends State<KontostandPuls>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didUpdateWidget(covariant KontostandPuls old) {
    super.didUpdateWidget(old);
    if (widget.animiert && widget.wert != old.wert) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Color get _farbe => switch (widget.kapitalStufe) {
        2 => Farben.gefahr,
        1 => Marke.hinweis,
        _ => Marke.gruen,
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final puls = 1 + 0.12 * math.sin(_c.value * math.pi);
        return Transform.scale(
          scale: widget.animiert ? puls : 1,
          child: Text(
            formatGeld(widget.wert),
            key: const Key('kontostand-puls'),
            style: TextStyle(
              color: _farbe,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
    );
  }
}
