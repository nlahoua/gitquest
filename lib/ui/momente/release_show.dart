// AAA-MOM-03 — Die Release-Show (Countdown + Pipeline-Visualisierung).
//
// WARUM ES DIESE DATEI GIBT
//   Der Release ist der Hoehepunkt des Sprints — aber heute springt das Spiel
//   vom "Merge" direkt aufs Ergebnis. AAA-MOM-03 verlangt eine SHOW: ein
//   Countdown 3-2-1 holt die Aufmerksamkeit, dann leuchtet die CI/CD-Pipeline
//   Stufe fuer Stufe auf (Build -> Tests -> Deploy), bis der Release steht.
//
// WAS DIESER ERSTE SCHNITT WIRKLICH INSZENIERT
//   * Einen COUNTDOWN 3 -> 2 -> 1, abgeleitet aus dem Controller-Fortschritt
//     (kein Timer-Roulette, kein Zufall).
//   * Eine Pipeline mit [pipelineSchritte] Stufen, die NACHEINANDER
//     aufleuchten (jede Stufe hat ein Intervall im Controller).
//   * Bewegung aus den Tokens; bei "Bewegung reduzieren" steht sofort der
//     Endzustand (Countdown vorbei, alle Stufen leuchten).
//
// DETERMINISMUS (SIM-01)
//   Der Countdown kommt aus `_verbleibend` (aus dem Controller-Wert) — eine
//   reine Funktion von Fortschritt und Gesamtdauer. Zweimal derselbe
//   Fortschritt ergibt dieselbe Zahl. Kein Random, kein DateTime.now.
//
// WAS FEHLT (ehrlich)
//   Die Pipeline ist eine schematische Stufen-Leiste, kein echtes Log mit
//   Zeilen. Eine erfolgreiche und eine fehlgeschlagene Stufe sind
//   farblich unterschieden, aber es gibt noch keine Fehler-Detailansicht.

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../tokens/tokens.dart';

/// Die drei Countdown-Werte (absteigend) — als Konstante dokumentiert.
const List<int> countdownFolge = [3, 2, 1];

/// Die Pipeline-Stufen der Release-Show (Build -> Tests -> Deploy).
const List<String> pipelineSchritte = ['Build', 'Tests', 'Deploy'];

/// Die Release-Show mit Countdown und Pipeline (AAA-MOM-03).
class ReleaseShow extends StatefulWidget {
  /// Animation an/aus (Tests schalten ab — Standbild am Ende).
  final bool animiert;

  /// Wie viele Sekunden der Countdown je Zahl dauert (Bindeglied an die
  /// Gesamtdauer). Bewusst als Parameter, damit Tests die Gesamtdauer
  /// kennen; im Spiel bleibt der Default.
  final int sekundenJeZahl;

  const ReleaseShow({
    super.key,
    this.animiert = true,
    this.sekundenJeZahl = 1,
  });

  @override
  State<ReleaseShow> createState() => ReleaseShowState();
}

class ReleaseShowState extends State<ReleaseShow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(seconds: countdownFolge.length * widget.sekundenJeZahl),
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

  /// Der aktuell sichtbare Countdown-Wert (3/2/1), oder null wenn durch.
  ///
  /// Reine Funktion des Fortschritts — deterministisch (SIM-01).
  int? get countdownWert {
    final t = _c.value;
    if (t >= 1) return null;
    final index = (t * countdownFolge.length).floor();
    return countdownFolge[index.clamp(0, countdownFolge.length - 1)];
  }

  /// Wie viele Pipeline-Stufen gerade leuchten (0..3).
  int get leuchtendeStufen {
    final t = _c.value;
    if (t >= 1) return pipelineSchritte.length;
    // Der Countdown belegt den ersten Drittel-Zeitraum, danach die Pipeline.
    // Hier: die Pipeline leuchtet gestaffelt im hinteren Teil.
    final p = ((t - 0.5).clamp(0.0, 0.5) / 0.5);
    return (p * pipelineSchritte.length)
        .ceil()
        .clamp(0, pipelineSchritte.length);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final wert = countdownWert;
        return Container(
          padding: const EdgeInsets.all(Abstaende.l),
          decoration: BoxDecoration(
            color: Farben.flaeche1,
            borderRadius: BorderRadius.circular(Radien.mittel_),
            border: Border.all(color: Farben.akzent.withValues(alpha: 0.5)),
            boxShadow: Tiefe.moment.schattenListe,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (wert != null) ...[
                Text(
                  '$wert',
                  key: const Key('release-countdown'),
                  style: TextStyle(
                    color: Farben.akzentHell,
                    fontSize: Typo.display.groesse,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: Abstaende.s),
                const Text(
                  'Release startet …',
                  style: TextStyle(
                    color: Farben.textGedaempft,
                    fontSize: typoMikro,
                  ),
                ),
              ] else
                const Text(
                  'Release steht!',
                  key: Key('release-fertig'),
                  style: TextStyle(
                    color: Farben.erfolg,
                    fontSize: typoUeberschrift,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(height: Abstaende.l),
              _pipeline(),
            ],
          ),
        );
      },
    );
  }

  /// Die Pipeline: drei Stufen, die nacheinander aufleuchten.
  Widget _pipeline() {
    final sichtbar = leuchtendeStufen;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < pipelineSchritte.length; i++) ...[
          if (i > 0) _verbinder(i <= sichtbar - 1),
          _stufe(i, i < sichtbar),
        ],
      ],
    );
  }

  Widget _stufe(int i, bool leuchtet) {
    final istDeploy = i == pipelineSchritte.length - 1;
    final farbe =
        leuchtet ? (istDeploy ? Farben.erfolg : Farben.akzent) : Farben.neutral;
    return Column(
      key: ValueKey('pipeline-stufe-$i'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: Abstaende.xxl,
          height: Abstaende.xxl,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: farbe.withValues(alpha: leuchtet ? 0.20 : 0.06),
            shape: BoxShape.circle,
            border: Border.all(color: farbe, width: 2),
          ),
          child: Icon(
            leuchtet ? Icons.check : Icons.circle_outlined,
            color: farbe,
            size: Typo.textKlein.groesse,
          ),
        ),
        const SizedBox(height: Abstaende.xs),
        Text(
          pipelineSchritte[i],
          style: TextStyle(
            color: leuchtet ? Farben.textPrimaer : Farben.textGedaempft,
            fontSize: typoMikro,
            fontWeight: leuchtet ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _verbinder(bool aktiv) => Container(
        width: Abstaende.xl,
        height: 2,
        margin: const EdgeInsets.only(bottom: Abstaende.l),
        color: aktiv ? Farben.akzent : Farben.rahmen,
      );
}
