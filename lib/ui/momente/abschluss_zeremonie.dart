// AAA-MOM-04 — Die Abschluss-Zeremonie (Nacht-Szene, Sternenfall, Bericht).
//
// WARUM ES DIESE DATEI GIBT
//   Der Projektabschluss ist der letzte und groesste Moment des Spiels — er
//   verdient mehr als eine Zahlenliste. AAA-MOM-04 verlangt eine ZEREMONIE:
//   die Szene wird zur Nacht (dunkler Verlauf), Sterne fallen von oben, und
//   der Bericht blendet als Karte ein. Das macht aus dem Ergebnis eine
//   BELOHNUNG, die man ansieht — nicht eine Tabelle, die man liest.
//
// WAS DIESER ERSTE SCHNITT WIRKLICH INSZENIERT
//   * Eine NACHT-Szene: ein dunkler Verlauf als Gemaelde-Hintergrund
//     (CustomPaint), deterministisch — kein Zufall.
//   * Einen STERNENFALL: Sterne fallen von oben nach unten. Ihre Position ist
//     eine reine Funktion aus (Index, Fortschritt) — keine Zufallszahlen,
//     damit die Szene reproduzierbar ist (SIM-01). Der Test prueft, dass
//     sich die Positionen zu zwei Zeitpunkten UNTERSCHEIDEN.
//   * Einen Bericht, der als Karte einblendet und den Endbetrag ueber
//     [ZahlTicker] hochzaehlt (AAA-MOT-04).
//   * Bewegung aus den Tokens; bei "Bewegung reduzieren" ist der Endzustand
//     (Bericht sichtbar, Sterne am Endbild) sofort erreicht.
//
// WAS FEHLT (ehrlich)
//   Der Sternefall ist ein malerischer Vorhang, keine physikalische
//   Simulation (keine Sternbilder, keine Farbigkeit nach Ergebnis). Der
//   volle Bericht (Kapitel/Lehren) bleibt in `abschluss_ansichten.dart`;
//   diese Karte zeigt den KOPF (Ergebnis + Sterne-Zahl).

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../format.dart';
import '../komponenten/komponenten.dart';
import '../tokens/tokens.dart';

/// Ein fallender Stern in Normal-Koordinaten (0..1).
@immutable
class Stern {
  /// Die x-Position (0..1 quer).
  final double x;

  /// Der Phasen-Versatz (0..1) — versetzt die Fall-Zeit.
  final double phase;

  const Stern({required this.x, required this.phase});
}

/// Die feste Sternen-Konstellation (deterministisch — KEIN Random, SIM-01).
///
/// WARUM FESTE WERTE: Ein ungeeedeter Zufall waere im Test nicht
/// reproduzierbar. Eine feste Liste ist ehrlich, stabil und erfuellt die
/// Determinismus-Auflage: dasselbe Spiel zeigt immer denselben Sternenhimmel.
const List<Stern> sterneKonstellation = [
  Stern(x: 0.10, phase: 0.00),
  Stern(x: 0.27, phase: 0.35),
  Stern(x: 0.44, phase: 0.70),
  Stern(x: 0.61, phase: 0.15),
  Stern(x: 0.78, phase: 0.50),
  Stern(x: 0.92, phase: 0.85),
];

/// Die y-Position eines Sterns zu einem Fortschritt — reine Funktion.
///
/// Fuer [fortschritt] in 0..1 wandert der Stern von oben (-0.1) nach unten
/// (1.1). Der [Stern.phase] versetzt ihn. Deterministisch (SIM-01).
double sternY(Stern stern, double fortschritt) {
  final t = (fortschritt + stern.phase) % 1.0;
  return -0.1 + t * 1.2;
}

/// Die Abschluss-Zeremonie (AAA-MOM-04).
class AbschlussZeremonie extends StatefulWidget {
  /// Der Endbetrag (wird im Bericht hochgezaehlt).
  final double ergebnis;

  /// Die Anzahl der Sterne (0..3).
  final int sterne;

  /// Ob das Projekt im Plus endete (steuert die Bericht-Farbe).
  final bool imPlus;

  /// Animation an/aus (Tests schalten ab — Standbild am Ende).
  final bool animiert;

  /// UX-19: Der klare Satz zum Ausgang (Sieg, Insolvenz an Tag X, Verzug > 50 %,
  /// Ziele verfehlt). Ersetzt die generische Bildunterschrift.
  final String? ausgangSatz;

  /// UX-19: Ob der Bericht eine eigene Sterne-Zeile zeigt. In der [EndAnsicht]
  /// auf `false` gesetzt, damit genau ein Sterne-Block existiert.
  final bool zeigeSterne;

  const AbschlussZeremonie({
    super.key,
    required this.ergebnis,
    required this.sterne,
    this.imPlus = true,
    this.animiert = true,
    this.ausgangSatz,
    this.zeigeSterne = true,
  });

  @override
  State<AbschlussZeremonie> createState() => AbschlussZeremonieState();
}

class AbschlussZeremonieState extends State<AbschlussZeremonie>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: BewegungsDauer.gross,
  );

  @override
  void initState() {
    super.initState();
    bewegungReduzieren.addListener(_aufSchalter);
    _starten();
  }

  void _starten() {
    if (!widget.animiert || bewegungReduzieren.value) {
      _c.value = 1;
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

  /// Die Positionen der Sterne zum AKTUELLEN Fortschritt — fuer den Test.
  List<Offset> sternPositionenFuerTest() => [
        for (final s in sterneKonstellation) Offset(s.x, sternY(s, _c.value)),
      ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Column(
        children: [
          // Die Nacht-Szene mit fallenden Sternen.
          SizedBox(
            height: 160,
            width: double.infinity,
            child: CustomPaint(
              painter: NachtSzenePainter(fortschritt: _c.value),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Abstaende.m,
                    vertical: Abstaende.l,
                  ),
                  child: Text(
                    widget.ausgangSatz ??
                        (widget.sterne > 0
                            ? 'Sieg: Projekt erfolgreich abgeschlossen.'
                            : 'Projekt vorzeitig beendet.'),
                    key: const Key('ende-ausgang-grund'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Farben.textPrimaer.withValues(alpha: 0.95),
                      fontSize: typoLabel,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: Abstaende.l),
          // Der einblendende Bericht.
          Opacity(
            opacity: _c.value.clamp(0.0, 1.0),
            child: _bericht(),
          ),
        ],
      ),
    );
  }

  Widget _bericht() {
    final farbe = widget.imPlus ? Farben.erfolgText : Farben.gefahr;
    return Container(
      key: const Key('zeremonie-bericht'),
      width: double.infinity,
      padding: const EdgeInsets.all(Abstaende.l),
      decoration: BoxDecoration(
        color: Farben.flaeche1,
        borderRadius: BorderRadius.circular(Radien.mittel_),
        border: Border.all(color: farbe.withValues(alpha: 0.5)),
        boxShadow: Tiefe.moment.schattenListe,
      ),
      child: Column(
        children: [
          if (widget.zeigeSterne) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      i < widget.sterne
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: i < widget.sterne
                          ? Farben.auszeichnung
                          : Farben.textGedaempft2,
                      size: Typo.titel.groesse,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Abstaende.s),
            Text(
              '${widget.sterne} von 3 Sternen',
              style: const TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoMikro,
              ),
            ),
            const SizedBox(height: Abstaende.m),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Ergebnis ',
                style: TextStyle(
                  color: Farben.textSekundaer,
                  fontSize: typoLabel,
                ),
              ),
              ZahlTicker(
                key: const Key('zeremonie-ergebnis'),
                von: 0,
                auf: widget.ergebnis,
                dauer: widget.animiert ? BewegungsDauer.gross : Duration.zero,
                formatierer: formatGeld,
                farbe: farbe,
                stufe: Typo.ueberschrift,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Der Maler der Nacht-Szene: dunkler Verlauf + fallende Sterne.
///
/// Rein deterministisch (SIM-01): Sternpositionen aus [sterneKonstellation]
/// und [fortschritt].
class NachtSzenePainter extends CustomPainter {
  /// Der Fortschritt 0..1.
  final double fortschritt;

  const NachtSzenePainter({required this.fortschritt});

  @override
  void paint(Canvas canvas, Size size) {
    // Nacht-Verlauf: oben tiefdunkel, unten ein wenig heller (Horizont).
    final verlauf = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Farben.flaeche0,
          Color.alphaBlend(
            Farben.violett.withValues(alpha: 0.25),
            Farben.flaeche0,
          ),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, verlauf);

    // Die fallenden Sterne.
    for (final s in sterneKonstellation) {
      final y = sternY(s, fortschritt);
      if (y < -0.05 || y > 1.05) continue;
      final pos = Offset(s.x * size.width, y * size.height);
      // Der Schweif: eine kurze Linie schraeg nach oben links.
      final schweif = Paint()
        ..color = Farben.textPrimaer.withValues(alpha: 0.5)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pos, Offset(pos.dx - 6, pos.dy - 10), schweif);
      canvas.drawCircle(
        pos,
        2.0,
        Paint()..color = Farben.textPrimaer,
      );
    }
  }

  @override
  bool shouldRepaint(NachtSzenePainter old) => old.fortschritt != fortschritt;
}
