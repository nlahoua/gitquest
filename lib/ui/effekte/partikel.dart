// AAA-MOT-05 — Das Partikelsystem (Konfetti/Muenzregen).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel kennt grosse Momente (Sternenfall, Release, Sieg), aber keinen
//   FUNKEN. Ein Konfetti-/Muenzregen macht aus einem Ergebnis eine Feier —
//   das Auge bekommt sofort "etwas Gutes ist passiert", bevor es die Zahl
//   liest. Diese Datei liefert EIN gepooltes Partikelsystem fuer alle
//   solchen Momente, statt es in jede Ansicht neu zu bauen.
//
// HARTE VORGABE: HOECHSTENS 150 PARTIKEL (aus dem Dokument)
//   Ein ungebremstes System sprengt den Frame: 400 Partikel kosten 400
//   Circle-Zeichnungen je Frame und lassen die Animation einbrechen. Der
//   Pool BEGRENZT daher HART auf [PartikelPool.maxPartikel] = 150 LEbende
//   Partikel. Wer mehr anfordert, bekommt nur die freien Plaetze — der
//   Rest wird verworfen. Das ist die Kernanforderung: die Grenze ist eine
//   Eigenschaft des POOLS, nicht guter Wille des Aufrufers.
//
// DETERMINISMUS (SIM-01)
//   KEIN ungeeedetes `Random()`, KEIN `DateTime.now()`. Die Streuung eines
//   Partikels folgt einer REINEN Funktion aus seinem Index
//   ([streuungFuerIndex]): derselbe Index ergibt immer dieselbe Richtung.
//   So ist derselbe Lauf bitgleich reproduzierbar.
//
// BEWEGUNG REDUZIEREN (AAA-QA-01)
//   Bei "Bewegung reduzieren" AN gibt es KEINEN Dauerregen — der Pool
//   springt sofort in den Endzustand (alle Partikel "ausgelaufen"). Das
//   Endbild ist ein ruhiges Standbild, kein zappelnder Vorhang.
//
// KEINE LITERALE
//   Farben, Abstaende, Typo und Bewegung kommen aus den Tokens.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../tokens/tokens.dart';

/// Die Art des Partikel-Regens — bestimmt Farbe und Form.
enum PartikelArt {
  /// Feier-Konfetti in den Markenfarben.
  konfetti,

  /// Muenzregen: goldene Kreise (Belohnung).
  muenzen,
}

/// Ein EINZELNES Partikel im Pool.
///
/// Die Felder sind der ZUSTAND des Partikels, nicht seine Zeichnung: die
/// Position wird bei jedem Frame aus (Index, Fortschritt) neu berechnet
/// ([PartikelPool.positionFuer]) — das haelt den Pool zustandslos zwischen
/// den Frames und damit deterministisch.
class Partikel {
  /// Sein Index im Pool (Quelle der deterministischen Streuung).
  final int index;

  /// Die Art (Form/Farbe).
  final PartikelArt art;

  /// Die Startfarbe (Rolle) — wird ueber die Fallzeit gedaempft.
  final Color farbe;

  /// Die Groesse (Kantenlaenge/Kreisdurchmesser).
  final double groesse;

  const Partikel({
    required this.index,
    required this.art,
    required this.farbe,
    required this.groesse,
  });
}

/// Ein gepoolter Partikelregen mit HARTER Obergrenze.
///
/// Der Pool kennt nur die AKTUELL lebenden Partikel. [anfordern] legt bis
/// zu [maxPartikel] an; alles darueber wird verworfen. [fortschritt] treibt
/// die Bewegung (0..1), aus der die Positionen als reine Funktion folgen.
class PartikelPool {
  /// Die HARTE Obergrenze lebender Partikel (Dokument-Vorgabe).
  static const int maxPartikel = 150;

  /// Die Streuung (x-Versatz 0..1) eines Partikels aus seinem Index.
  ///
  /// Reine Funktion, KEIN Random (SIM-01): der goldene Winkel bzw. ein
  /// irrationaler Multiplikator streut die Indizes gleichmaessig ueber die
  /// Breite, ohne je Zufall zu ziehen. Derselbe Index -> dieselbe Streuung.
  static double streuungFuerIndex(int index) {
    // Der irrationale Anteil ("goldener Schnitt") liegt nie auf einem
    // Gitter — die Indizes fuellen die Breite dicht und wiederholungsarm.
    const irrational = 0.618033988749895;
    final v = (index * irrational) % 1.0;
    return v;
  }

  /// Der Phasen-Versatz (0..1) eines Partikels aus seinem Index.
  ///
  /// Eine ZWEITE, unabhaengige Streuung, damit die Partikel nicht in einer
  /// Reihe fallen. Ebenfalls rein aus dem Index (SIM-01).
  static double phaseFuerIndex(int index) {
    const irrational = 0.7548776662466927; // plastische Zahl-Anteil
    return (index * irrational) % 1.0;
  }

  final List<Partikel> _lebendig = [];

  /// Die aktuell lebenden Partikel (hoechstens [maxPartikel]).
  List<Partikel> get lebendig => List.unmodifiable(_lebendig);

  /// Wie viele Partikel gerade leben.
  int get anzahl => _lebendig.length;

  /// Ob der Pool voll ist.
  bool get istVoll => _lebendig.length >= maxPartikel;

  /// Fordert [anzahl] Partikel der [art] an.
  ///
  /// Gibt GENAU die Zahl zurueck, die TATSAECHLICH angelegt wurde — bei
  /// einem fast vollen Pool also weniger als [anzahl]. Ueberschreitet die
  /// Anforderung die freien Plaetze, wird der Rest still verworfen
  /// (die harte Grenze aus dem Dokument).
  int anfordern(int anzahl, {required PartikelArt art}) {
    var angelegt = 0;
    for (var i = 0; i < anzahl; i++) {
      if (istVoll) break;
      _lebendig.add(_baue(_lebendig.length, art));
      angelegt++;
    }
    return angelegt;
  }

  /// Baut EIN Partikel aus seinem Pool-Index — Farbe/Groesse deterministisch.
  Partikel _baue(int index, PartikelArt art) {
    final streuung = streuungFuerIndex(index);
    final farben = switch (art) {
      PartikelArt.konfetti => konfettiFarben,
      PartikelArt.muenzen => muenzFarben,
    };
    // Die Farbe wird ueber die Streuung aus der festen Palette gewaehlt —
    // kein Random, nur eine Zuordnung.
    final farbe = farben[(streuung * farben.length).floor() % farben.length];
    final groesse = switch (art) {
      PartikelArt.konfetti => konfettiGroesse,
      PartikelArt.muenzen => muenzGroesse,
    };
    return Partikel(
      index: index,
      art: art,
      farbe: farbe,
      groesse: groesse,
    );
  }

  /// Leert den Pool (Neustart einer Feier).
  void leeren() => _lebendig.clear();

  /// Die Position eines Partikels bei [fortschritt] (0..1) in Normal-
  /// Koordinaten (0..1 quer, 0..1 hoch). Reine Funktion (SIM-01):
  ///
  ///   * x bleibt bei der Streuung (kein seitliches Wandern — ruhiger Regen).
  ///   * y faellt von oben (-0.1) nach unten (1.1), versetzt um die Phase.
  static Offset positionFuer(Partikel p, double fortschritt) {
    final t = (fortschritt + phaseFuerIndex(p.index)) % 1.0;
    final y = -0.1 + t * 1.2;
    return Offset(streuungFuerIndex(p.index), y);
  }

  /// Die Deckkraft eines Partikels bei [fortschritt]: blendet am Ende aus.
  static double deckkraftFuer(Partikel p, double fortschritt) {
    final t = (fortschritt + phaseFuerIndex(p.index)) % 1.0;
    if (t < 0.85) return 1.0;
    return ((1.0 - t) / 0.15).clamp(0.0, 1.0);
  }
}

/// Die Konfetti-Farbpalette (Rollen — KEINE Literale).
final List<Color> konfettiFarben = [
  Farben.akzent,
  Farben.erfolg,
  Farben.auszeichnung,
  Farben.gefahr,
  Farben.violett,
];

/// Die Muenz-Farbpalette (Goldtöne aus den Rollen).
final List<Color> muenzFarben = [
  Farben.auszeichnung,
  Farben.warnung,
];

/// Die Kantenlaenge eines Konfetti-Schnipsels.
const double konfettiGroesse = 8;

/// Der Durchmesser einer Muze.
const double muenzGroesse = 10;

/// Der Partikel-Regen als Widget (AAA-MOT-05).
///
/// Ein schlanker Wrapper: er haelt den [PartikelPool] und malt ihn ueber
/// [PartikelMaler]. Die Bewegung laeuft ueber einen Controller; bei
/// "Bewegung reduzieren" steht sofort der Endzustand (kein Dauerregen).
class PartikelRegen extends StatefulWidget {
  /// Die Art des Regens.
  final PartikelArt art;

  /// Wie viele Partikel angefordert werden (der Pool deckelt hart).
  final int anzahl;

  /// Die Dauer eines vollen Durchlaufs.
  final Duration dauer;

  /// Animation an/aus (Tests schalten ab — Standbild am Ende).
  final bool animiert;

  const PartikelRegen({
    super.key,
    this.art = PartikelArt.konfetti,
    this.anzahl = PartikelPool.maxPartikel,
    this.dauer = BewegungsDauer.gross,
    this.animiert = true,
  });

  @override
  State<PartikelRegen> createState() => PartikelRegenState();
}

class PartikelRegenState extends State<PartikelRegen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.dauer,
  );

  /// Der Pool dieses Regens (haelt die harte 150er-Grenze).
  final PartikelPool pool = PartikelPool();

  @override
  void initState() {
    super.initState();
    pool.anfordern(widget.anzahl, art: widget.art);
    bewegungReduzieren.addListener(_aufSchalter);
    _starten();
  }

  void _starten() {
    if (!widget.animiert || bewegungReduzieren.value) {
      _c.value = 1; // Endzustand sofort — kein Dauerregen.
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

  /// Die Zahl der lebenden Partikel — fuer den Test greifbar.
  int get lebendePartikel => pool.anzahl;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(
        key: const Key('partikel-regen'),
        painter: PartikelMaler(
          partikel: pool.lebendig,
          fortschritt: _c.value,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// Malt den Partikel-Pool bei einem Fortschritt (deterministisch).
class PartikelMaler extends CustomPainter {
  /// Die zu malenden Partikel (hoechstens 150 — der Pool begrenzt).
  final List<Partikel> partikel;

  /// Der Fortschritt 0..1.
  final double fortschritt;

  const PartikelMaler({required this.partikel, required this.fortschritt});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in partikel) {
      final pos = PartikelPool.positionFuer(p, fortschritt);
      final deckkraft = PartikelPool.deckkraftFuer(p, fortschritt);
      if (deckkraft <= 0) continue;
      final oben = pos.dy * size.height;
      // Ausserhalb des Sichtbereichs: nicht zeichnen.
      if (oben < -size.height * 0.15 || oben > size.height * 1.15) continue;
      final links = pos.dx * size.width;
      final farbe = p.farbe.withValues(alpha: deckkraft);
      final stift = Paint()..color = farbe;
      switch (p.art) {
        case PartikelArt.konfetti:
          // Ein kleines gedrehtes Rechteck (Schnipsel).
          canvas.save();
          canvas.translate(links, oben);
          canvas.rotate(streuungFuerIndexKompakt(p.index) * math.pi);
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.groesse,
              height: p.groesse * 0.6,
            ),
            stift,
          );
          canvas.restore();
        case PartikelArt.muenzen:
          canvas.drawCircle(Offset(links, oben), p.groesse / 2, stift);
      }
    }
  }

  @override
  bool shouldRepaint(PartikelMaler alt) => alt.fortschritt != fortschritt;
}

/// Eine robuste, WINZIGE Rotations-Streuung aus dem Index (kein Random).
double streuungFuerIndexKompakt(int index) =>
    PartikelPool.phaseFuerIndex(index);
