// AAA-MOT-06 — Kamera-Effekte (Bildschirmwackeln + Vignette).
//
// WARUM ES DIESE DATEI GIBT
//   Ein Krisen-Moment (Insolvenznaehe, verlorene Huerde) soll sich ANDERS
//   anfuehlen als ein ruhiger Tag. Heute sieht beides gleich aus. Das
//   Kamera-Wackeln gibt dem Schlag eine koerperliche Wirkung; die Vignette
//   dunkelt die Raender ab und zieht den Blick in die Mitte — die uebliche
//   Krisen-Anmutung.
//
// HARTE VORGABEN AUS DEM DOKUMENT
//   * Wackeln: hoechstens 4 px Amplitude, 200 ms Dauer. Deutlich mehr wird
//     schwindelerregend, deutlich weniger sieht man nicht.
//   * Deterministisch (SIM-01): Die Auslenkung folgt einer reinen Winkelfunk-
//     tion der Phase — KEIN Random, kein DateTime.now().
//   * Bewegung reduzieren (AAA-QA-01): bei AN KEINE Wackelei — der Inhalt
//     steht still. Die Vignette ist kein Bewegungs-Effekt und bleibt.
//
// KEINE LITERALE: Farben/Tiefe/Dauer aus den Tokens.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../tokens/tokens.dart';

/// Die maximale Wackel-Amplitude in logical pixels (Dokument-Vorgabe: 4).
const double wackelAmplitude = 4;

/// Die Dauer des Wackelns (Dokument-Vorgabe: 200 ms).
const Duration wackelDauer = Duration(milliseconds: 200);

/// Alias fuer den Konstruktor-Default.
///
/// WARUM EIN ALIAS: Im Konstruktor verdeckt das Feld `wackelDauer` den
/// gleichnamigen Top-Level-Namen — ein `= wackelDauer` dort waere kein
/// const-Ausdruck mehr. Der Alias nennt denselben Wert unter einem freien
/// Namen, damit der Default const bleibt.
const Duration wackelDauerStandard = wackelDauer;

/// Die Auslenkung (x, y) in px zu einer Phase (0..1).
///
/// Reine Funktion (SIM-01): zwei verschiedene Frequenzen auf x und y, damit
/// die Bewegung unregelmaessig wirkt — aber voellig deterministisch
/// reproduzierbar. Die Auslenkung ist auf +-[amplitude] begrenzt.
Offset wackelVersatz(double phase, {double amplitude = wackelAmplitude}) {
  final p = phase % 1.0;
  final x = math.sin(p * 2 * math.pi * 3) * amplitude;
  final y = math.cos(p * 2 * math.pi * 2) * amplitude * 0.6;
  return Offset(x, y);
}

/// Ein Wrapper, der seinen Inhalt wackeln laesst und/oder vignettiert
/// (AAA-MOT-06).
///
/// Beides ist einzeln abschaltbar; der Default ist "nur Vignette" fuer
/// einen ruhigen Krisen-Blick. Wer den Schlag will, setzt [wackelt].
class KameraEffekt extends StatefulWidget {
  /// Der Inhalt, auf den der Effekt wirkt.
  final Widget child;

  /// Ob gewackelt wird (bei "Bewegung reduzieren" wirkungslos).
  final bool wackelt;

  /// Die Wackel-Amplitude in px (Default [wackelAmplitude]).
  final double amplitude;

  /// Die Wackel-Dauer (Default [wackelDauer]).
  final Duration wackelDauer;

  /// Ob eine Vignette (dunkle Raender) gelegt wird.
  final bool vignette;

  /// Die Staerke der Vignette (0..1).
  final double vignetteStaerke;

  /// Animation an/aus (Tests schalten ab — Standbild).
  final bool animiert;

  const KameraEffekt({
    super.key,
    required this.child,
    this.wackelt = false,
    this.amplitude = wackelAmplitude,
    this.wackelDauer = wackelDauerStandard,
    this.vignette = true,
    this.vignetteStaerke = 0.5,
    this.animiert = true,
  });

  @override
  State<KameraEffekt> createState() => KameraEffektState();
}

class KameraEffektState extends State<KameraEffekt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.wackelDauer,
  );

  @override
  void initState() {
    super.initState();
    bewegungReduzieren.addListener(_aufSchalter);
    _starten();
  }

  @override
  void didUpdateWidget(KameraEffekt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wackelt != oldWidget.wackelt ||
        widget.animiert != oldWidget.animiert) {
      _starten();
    }
  }

  void _starten() {
    if (!widget.wackelt || !widget.animiert || bewegungReduzieren.value) {
      _c.value = 1; // Kein Wackeln: Standbild.
    } else {
      _c.forward(from: 0);
    }
  }

  void _aufSchalter() {
    if (!mounted) return;
    if (bewegungReduzieren.value) _c.value = 1;
    setState(() {});
  }

  @override
  void dispose() {
    bewegungReduzieren.removeListener(_aufSchalter);
    _c.dispose();
    super.dispose();
  }

  /// Der aktuelle Wackel-Versatz — fuer den Test greifbar.
  Offset get aktuellerVersatz =>
      (widget.animiert && widget.wackelt && !bewegungReduzieren.value)
          ? wackelVersatz(_c.value, amplitude: widget.amplitude)
          : Offset.zero;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final versatz = aktuellerVersatz;
        Widget inhalt = Transform.translate(
          offset: versatz,
          child: widget.child,
        );
        if (widget.vignette) {
          inhalt = Stack(
            children: [
              inhalt,
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('kamera-vignette'),
                    painter: VignetteMaler(staerke: widget.vignetteStaerke),
                  ),
                ),
              ),
            ],
          );
        }
        return inhalt;
      },
    );
  }
}

/// Malt eine Vignette: transparente Mitte, dunkle Raender.
///
/// Deterministisch (kein Zufall, kein Datum) — ein reiner Radial-Verlauf.
class VignetteMaler extends CustomPainter {
  /// Die Staerke der Abdunklung (0..1).
  final double staerke;

  const VignetteMaler({required this.staerke});

  @override
  void paint(Canvas canvas, Size size) {
    final rechteck = Offset.zero & size;
    final radius = size.longestSide * 0.6;
    final farbe = Farben.flaeche0.withValues(alpha: staerke.clamp(0.0, 1.0));
    final verlauf = RadialGradient(
      radius: 0.9,
      colors: [
        Farben.flaeche0.withValues(alpha: 0),
        farbe,
      ],
      stops: const [0.5, 1.0],
    );
    canvas.drawRect(
      rechteck,
      Paint()
        ..shader = verlauf.createShader(
          Rect.fromCircle(center: rechteck.center, radius: radius),
        ),
    );
  }

  @override
  bool shouldRepaint(VignetteMaler alt) => alt.staerke != staerke;
}
