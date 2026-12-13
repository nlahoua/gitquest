// AAA-MOM-05 — Das Insolvenz-Drama (Farbverlust + Herzschlag-Rhythmus).
//
// WARUM ES DIESE DATEI GIBT
//   Die Insolvenz ist der tiefste Punkt des Spiels — aber heute sieht sie
//   aus wie eine Meldung. AAA-MOM-05 verlangt ein DRAMA: die Farben
//   VERBLASSEN (das Spiel verliert seine Saettigung), und ein Puls schlaegt
//   im Herzschlag-Rhythmus. So SPUERT der Spieler den Absturz, statt ihn nur
//   zu lesen.
//
// WAS DIESER ERSTE SCHNITT WIRKLICH INSZENIERT
//   * Einen FARBVERLUST: ueber die Dauer faellt die Saettigung messbar
//     (Anfangswert > Endwert). Umgesetzt ueber eine Farbmatrix
//     (Saettigungs-Skalierung) auf der Kind-Oberflaeche — die Kern-Idee.
//     Die Kennzahl [saettigung] ist eine reine Funktion des Fortschritts.
//   * Einen HERZSCHLAG-RHYTHMUS: der Puls skaliert im Takt. Der Schlag ist
//     ein Doppel-Impuls (Systole-Diastole), deterministisch aus der Phase —
//     kein Zufall.
//   * Bewegung aus den Tokens; bei "Bewegung reduzieren" steht das Bild
//     sofort (volle Entsaettigung, kein Puls).
//
// DETERMINISMUS (SIM-01)
//   Der Puls kommt aus `math.sin` der Phase — kein Random, kein
//   DateTime.now. Die Saettigung ist eine lineare Funktion des Fortschritts.
//
// WAS FEHLT (ehrlich)
//   Die Szene entsaettigt die GANZE beigelegte Oberflaeche, nicht ein
//   einzelnes Buehnen-Gemaelde; der Herzschlag ist eine Skalierung des
//   Emblems, keine Verlaufsblut-Animation. Das genuegt fuer den ersten
//   Schnitt der Kern-Idee.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../tokens/tokens.dart';

/// Die Saettigung zu einem Fortschritt (0..1): faellt von 1.0 auf [minimum].
///
/// Reine Funktion — der Test prueft, dass der Anfangswert > Endwert ist.
double saettigung(double fortschritt, {double minimum = 0.0}) {
  final t = fortschritt.clamp(0.0, 1.0);
  return 1.0 - (1.0 - minimum) * t;
}

/// Der Puls-Faktor (1.0 = Ruhe) zu einer Phase — Doppel-Impuls (Herzschlag).
///
/// Determinismus: reine Winkelfunktion der Phase, kein Zufall (SIM-01).
double herzschlag(double phase) {
  final p = phase % 1.0;
  // Zwei Ausschlaege je Zyklus: der kraeftige erste, der sanftere zweite.
  final s1 = math.exp(-math.pow((p - 0.15) / 0.06, 2).toDouble());
  final s2 = 0.6 * math.exp(-math.pow((p - 0.32) / 0.07, 2).toDouble());
  return 1.0 + 0.18 * (s1 + s2);
}

/// Das Insolvenz-Drama (AAA-MOM-05).
class InsolvenzDrama extends StatefulWidget {
  /// Der Text unter dem Puls (z. B. "Das Kapital ist aufgebraucht.").
  final String text;

  /// Die anzuzeigende Kind-Oberflaeche, die entsaettigt wird.
  final Widget child;

  /// Animation an/aus (Tests schalten ab — Endzustand).
  final bool animiert;

  const InsolvenzDrama({
    super.key,
    required this.text,
    required this.child,
    this.animiert = true,
  });

  @override
  State<InsolvenzDrama> createState() => InsolvenzDramaState();
}

class InsolvenzDramaState extends State<InsolvenzDrama>
    // ZWEI Controller (Verlauf + Puls) brauchen den vollen TickerProvider —
    // SingleTickerProvider erlaubt nur EINEN.
    with
        TickerProviderStateMixin {
  late final AnimationController _c;

  /// Der separate Puls-Controller (wiederholend).
  late final AnimationController _puls;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: BewegungsDauer.gross);
    _puls = AnimationController(vsync: this, duration: BewegungsDauer.gross);
    bewegungReduzieren.addListener(_aufSchalter);
    _starten();
  }

  void _starten() {
    if (!widget.animiert || bewegungReduzieren.value) {
      _c.value = 1;
      _puls.stop();
    } else {
      _c.forward(from: 0);
      _puls.repeat();
    }
  }

  void _aufSchalter() {
    if (!mounted) return;
    if (bewegungReduzieren.value) {
      _c.value = 1;
      if (_puls.isAnimating) _puls.stop();
    }
    setState(() {});
  }

  @override
  void dispose() {
    bewegungReduzieren.removeListener(_aufSchalter);
    _c.dispose();
    _puls.dispose();
    super.dispose();
  }

  /// Die aktuelle Saettigung — fuer den Test greifbar.
  double get aktuelleSaettigung => saettigung(_c.value);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, _puls]),
      builder: (context, _) {
        final s = _c.value;
        final sat = saettigung(s);
        final puls = _puls.isAnimating ? herzschlag(_puls.value) : 1.0;
        return Container(
          padding: const EdgeInsets.all(Abstaende.l),
          decoration: BoxDecoration(
            color: Farben.flaeche1,
            borderRadius: BorderRadius.circular(Radien.mittel_),
            border: Border.all(color: Farben.gefahr.withValues(alpha: 0.6)),
            boxShadow: Tiefe.moment.schattenListe,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Das pulsierende Herz-Emblem (Takt = Herzschlag).
              Transform.scale(
                scale: puls,
                child: Icon(
                  Icons.favorite,
                  key: const Key('insolvenz-puls'),
                  color: Farben.gefahr.withValues(alpha: 0.4 + 0.6 * s),
                  size: Abstaende.xxxl,
                ),
              ),
              const SizedBox(height: Abstaende.m),
              Text(
                widget.text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Farben.textSekundaer,
                  fontSize: typoLabel,
                ),
              ),
              const SizedBox(height: Abstaende.l),
              // Die entsaettigte Oberflaeche (Farbverlust).
              ColorFiltered(
                key: const Key('insolvenz-entsaettigt'),
                colorFilter: ColorFilter.matrix(_saettigungsMatrix(sat)),
                child: widget.child,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Die Farbmatrix fuer eine Saettigungs-Stufe [sat] (1 = voll, 0 = grau).
///
/// Standard-Graustufen-Luminanz-Matrix, zwischen Original und Grau
/// interpoliert. Oeffentlich, damit der Test die Wirkung pruefen kann.
List<double> saettigungsMatrixOeffentlich(double sat) =>
    _saettigungsMatrix(sat);

List<double> _saettigungsMatrix(double sat) {
  final s = sat.clamp(0.0, 1.0);
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final inv = 1 - s;
  return <double>[
    inv * r + s,
    inv * g,
    inv * b,
    0,
    0,
    inv * r,
    inv * g + s,
    inv * b,
    0,
    0,
    inv * r,
    inv * g,
    inv * b + s,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}
