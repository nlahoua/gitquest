// Dynamik — Graphen, die aus dem echten Spielverlauf SPANNUNG und
// ENTSCHEIDUNGSKRAFT sichtbar machen.
//
// Kein Chart-Paket: alle Kurven werden per CustomPaint gezeichnet,
// konsistent zu `graphen.dart`. Die DATEN und Ableitungen liegen in
// `lib/core/dynamik.dart` (reines Dart, headless testbar); hier stehen nur
// die zeichnenden Widgets (Flutter/dart:ui).
//
// SIM-02: die Ansicht veraendert KEINE Spielwerte, sie zeigt nur an.

import 'dart:math';
import 'package:flutter/material.dart';

import 'graphen.dart';
import '../core/dynamik.dart';
import '../ui/format.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

export '../core/dynamik.dart';

/// Burn-Rate-Graph mit Countdown-Banner (Grafik 1).
class BurnRateGraph extends StatelessWidget {
  final List<BurnPunkt> reihe;
  final double kapital;
  final double nettoBurn;
  final int? countdownTage;
  final double hoehe;

  const BurnRateGraph({
    super.key,
    required this.reihe,
    required this.kapital,
    required this.nettoBurn,
    this.countdownTage,
    this.hoehe = 150,
  });

  @override
  Widget build(BuildContext context) {
    final gefahr = nettoBurn > 0;
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Burn-Rate',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          // Der linke Wert und der rechte Countdown-Text koennen auf schmalen
          // Karten zusammen breiter werden als die Zeile (gemessen: 91 px
          // Overflow im Betrieb-Skin bei 312 px). Beide muessen daher
          // schrumpfen koennen — der Wert zuerst, der Countdown ebenfalls.
          Row(
            children: [
              Flexible(
                child: Text(
                  '${nettoBurn >= 0 ? '+' : ''}${formatGeld(nettoBurn)}/Tag',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: gefahr ? Farben.gefahr : Farben.erfolgBalken,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              if (countdownTage != null)
                Flexible(
                  child: Text(
                      countdownTage! >= 999
                          ? 'über 99 Tage'
                          : 'noch $countdownTage Tage',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                          color: Farben.gefahr,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w700)),
                )
              else
                const Flexible(
                  child: Text('im Plus — kein Countdown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          color: Farben.erfolgBalken, fontSize: typoMetaFein)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (reihe.isEmpty)
            const Text('Noch keine Buchungen.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _BurnMaler(reihe),
                size: Size.infinite,
              ),
            ),
        ],
      ),
    );
  }
}

class _BurnMaler extends CustomPainter {
  final List<BurnPunkt> reihe;
  _BurnMaler(this.reihe);

  @override
  void paint(Canvas canvas, Size size) {
    if (reihe.isEmpty) return;
    final maxW =
        reihe.expand((p) => [p.einnahmen, p.ausgaben]).fold<double>(1, max);
    final n = reihe.length;
    double x(int i) => n <= 1 ? size.width : i / (n - 1) * size.width;
    double y(double v) => size.height - (v / maxW) * size.height;

    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1;
    for (int g = 1; g <= 3; g++) {
      final gy = size.height * g / 4;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gitter);
    }

    final einP = Paint()
      ..color = Farben.erfolgBalken
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final ausP = Paint()
      ..color = Farben.gefahr
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final einPfad = Path();
    final ausPfad = Path();
    for (int i = 0; i < n; i++) {
      final p = reihe[i];
      if (i == 0) {
        einPfad.moveTo(x(i), y(p.einnahmen));
        ausPfad.moveTo(x(i), y(p.ausgaben));
      } else {
        einPfad.lineTo(x(i), y(p.einnahmen));
        ausPfad.lineTo(x(i), y(p.ausgaben));
      }
    }
    canvas.drawPath(einPfad, einP);
    canvas.drawPath(ausPfad, ausP);
  }

  @override
  bool shouldRepaint(_BurnMaler old) => old.reihe != reihe;
}

/// Firmengesundheit als Netz-/Radardiagramm (Grafik 3).
class GesundheitsRadar extends StatelessWidget {
  final GesundheitsProfil profil;
  final double groesse;

  const GesundheitsRadar({
    super.key,
    required this.profil,
    this.groesse = 190,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welle 11 (AAA-QA-05): Der Titel 'Firmengesundheit' und der
          // Prozentwert sind bei +30 % Schriftgroesse zusammen breiter als
          // die Karte — die Zeile lief um 4.9 px rechts ueber. Der starre
          // [Spacer] dazwischen half nicht: beide Texte waren unflexibel.
          // Der Titel bekommt Expanded (gibt nach, mit Ellipsis), der
          // Prozentwert bleibt immer voll sichtbar.
          Row(
            children: [
              const Expanded(
                child: Text('Firmengesundheit',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: Abstaende.s),
              Text('${(profil.mittel * 100).toStringAsFixed(0)} %',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          SizedBox(
            height: groesse,
            width: groesse,
            child: CustomPaint(
              painter: _RadarMaler(profil),
              size: Size(groesse, groesse),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              for (int i = 0; i < GesundheitsProfil.achsen.length; i++)
                Text(
                  '${GesundheitsProfil.achsen[i]} ${(profil.werte[i] * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                      color: Colors.white38, fontSize: typoMikro),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RadarMaler extends CustomPainter {
  final GesundheitsProfil profil;
  _RadarMaler(this.profil);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) / 2 - 24;
    final achsen = GesundheitsProfil.achsen.length;
    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (int ring = 1; ring <= 4; ring++) {
      final pfad = Path();
      for (int i = 0; i < achsen; i++) {
        final a = -pi / 2 + i * 2 * pi / achsen;
        final p = c + Offset(cos(a), sin(a)) * (r * ring / 4);
        if (i == 0) {
          pfad.moveTo(p.dx, p.dy);
        } else {
          pfad.lineTo(p.dx, p.dy);
        }
      }
      pfad.close();
      canvas.drawPath(pfad, gitter);
    }
    for (int i = 0; i < achsen; i++) {
      final a = -pi / 2 + i * 2 * pi / achsen;
      canvas.drawLine(c, c + Offset(cos(a), sin(a)) * r, gitter);
    }
    final werte = profil.werte;
    final form = Path();
    for (int i = 0; i < achsen; i++) {
      final a = -pi / 2 + i * 2 * pi / achsen;
      final p = c + Offset(cos(a), sin(a)) * (r * werte[i].clamp(0.0, 1.0));
      if (i == 0) {
        form.moveTo(p.dx, p.dy);
      } else {
        form.lineTo(p.dx, p.dy);
      }
    }
    form.close();
    canvas.drawPath(
        form,
        Paint()
          ..color = const Color(0x336FC3FF)
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        form,
        Paint()
          ..color = Farben.akzent
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_RadarMaler old) =>
      old.profil.kapital != profil.kapital ||
      old.profil.qualitaet != profil.qualitaet;
}

/// Ziel-Fortschrittsbalken (Grafik 4).
class ZielFortschrittGraph extends StatelessWidget {
  final List<ZielFortschritt> fortschritte;
  final int stichtag;
  final int tag;

  const ZielFortschrittGraph({
    super.key,
    required this.fortschritte,
    required this.stichtag,
    required this.tag,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Quartalsziele',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('Tag $tag / $stichtag',
                  style: const TextStyle(
                      color: Colors.white38, fontSize: typoMikro)),
            ],
          ),
          const SizedBox(height: 10),
          if (fortschritte.isEmpty)
            const Text('Keine Ziele definiert.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            for (final f in fortschritte) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      f.titel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white54, fontSize: typoMikro),
                    ),
                  ),
                  const SizedBox(width: Abstaende.s),
                  // UI-07: Kein Emoji als Funktionsbild — ein Material-Icon
                  // zeigt "erfuellt", der Text bleibt fuer die Warnung.
                  if (f.erfuellt)
                    const Icon(Icons.check_circle,
                        color: Farben.erfolgBalken, size: 14)
                  else if (f.inGefahr)
                    const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.warning_amber_rounded,
                          color: Farben.warnung, size: 13),
                      SizedBox(width: 3),
                      Text('in Gefahr',
                          style: TextStyle(
                              color: Farben.warnung, fontSize: typoMikro)),
                    ])
                  else
                    const Text('auf Kurs',
                        style: TextStyle(
                            color: Farben.erfolgBalken, fontSize: typoMikro)),
                ],
              ),
              const SizedBox(height: Abstaende.xs),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: f.anteil.clamp(0.0, 1.0),
                  minHeight: 9,
                  backgroundColor: Farben.aktionsSockel,
                  valueColor: AlwaysStoppedAnimation(
                    f.erfuellt
                        ? Farben.erfolgBalken
                        : (f.inGefahr ? Farben.warnung : Farben.akzent),
                  ),
                ),
              ),
              const SizedBox(height: 9),
            ],
        ],
      ),
    );
  }
}

/// Momentum-Cockpit (Grafik 5).
class MomentumCockpit extends StatelessWidget {
  final List<MomentumZeile> zeilen;
  final int wochen;

  const MomentumCockpit({
    super.key,
    required this.zeilen,
    this.wochen = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Momentum (${wochen}W)',
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (zeilen.isEmpty)
            const Text('Noch keine Daten.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            for (final z in zeilen)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: Text(z.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: typoMikro)),
                    ),
                    Text(z.pfeil,
                        style: TextStyle(
                          fontSize: typoTextKlein,
                          fontWeight: FontWeight.w700,
                          color: z.trend == Trend.steigend
                              ? Farben.erfolgBalken
                              : (z.trend == Trend.fallend
                                  ? Farben.gefahr
                                  : Colors.white38),
                        )),
                    const SizedBox(width: Abstaende.s),
                    Text(
                        '${z.delta >= 0 ? '+' : ''}${z.delta.toStringAsFixed(0)}',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: typoMikro)),
                    const Spacer(),
                    Text(
                      z.prognoseStichtag == null
                          ? ''
                          : '→ ${z.prognoseStichtag!.toStringAsFixed(0)}',
                      style: const TextStyle(
                          color: Colors.white38, fontSize: typoMikro),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Quality-vs-Kapital-Streuplot (Grafik 6).
class TradeoffPlot extends StatelessWidget {
  final List<TradeoffPunkt> punkte;
  final double hoehe;

  const TradeoffPlot({super.key, required this.punkte, this.hoehe = 170});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Trade-off: Qualität vs. Kapital',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (punkte.isEmpty)
            const Text('Noch keine Daten.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _TradeoffMaler(punkte),
                size: Size.infinite,
              ),
            ),
        ],
      ),
    );
  }
}

class _TradeoffMaler extends CustomPainter {
  final List<TradeoffPunkt> punkte;
  _TradeoffMaler(this.punkte);

  @override
  void paint(Canvas canvas, Size size) {
    if (punkte.isEmpty) return;
    final minKap = punkte.map((p) => p.kapital).reduce(min);
    final maxKap = punkte.map((p) => p.kapital).reduce(max);
    final spanne = max(1.0, maxKap - minKap);
    double x(double q) => (q / 100).clamp(0.0, 1.0) * size.width;
    double y(double k) => size.height - ((k - minKap) / spanne) * size.height;

    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1;
    for (int g = 1; g <= 3; g++) {
      final gx = size.width * g / 4;
      canvas.drawLine(Offset(gx, 0), Offset(gx, size.height), gitter);
    }

    final pfad = Path();
    for (int i = 0; i < punkte.length; i++) {
      final p = punkte[i];
      if (i == 0) {
        pfad.moveTo(x(p.qualitaet), y(p.kapital));
      } else {
        pfad.lineTo(x(p.qualitaet), y(p.kapital));
      }
    }
    canvas.drawPath(
        pfad,
        Paint()
          ..color = Farben.violett
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);
    final letzter = punkte.last;
    canvas.drawCircle(Offset(x(letzter.qualitaet), y(letzter.kapital)), 4,
        Paint()..color = const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(_TradeoffMaler old) => old.punkte != punkte;
}

/// Entscheidungs-Timeline als Markerliste (Grafik 2).
class EntscheidungsTimelineGraph extends StatelessWidget {
  final List<EntscheidungsMarke> marken;
  final int bisTag;

  const EntscheidungsTimelineGraph({
    super.key,
    required this.marken,
    required this.bisTag,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Entscheidungen (${marken.length})',
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: Abstaende.s),
          if (marken.isEmpty)
            const Text('Noch keine Entscheidung getroffen.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            for (final m in marken.reversed.take(6))
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 46,
                      child: Text('Tag ${m.tag}',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: typoMikro)),
                    ),
                    Expanded(
                      child: Text(m.optionsId,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: typoMikro)),
                    ),
                    Text(
                      '${m.kapitalEffekt >= 0 ? '+' : ''}${formatGeld(m.kapitalEffekt)}',
                      style: TextStyle(
                        color: m.kapitalEffekt >= 0
                            ? Farben.erfolgBalken
                            : Farben.gefahr,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Etappe 2: Ereignis-Marker, Schattenlinie, Burndown, Heatmap, Vor/Nach
// ---------------------------------------------------------------------------

/// UI-07: Das Material-Icon je Ereignis-Marker. Der Marker nennt ein
/// festes Label ('Merge', 'CI rot', ...); daraus wird das Funktionsbild.
IconData _markerIcon(String label) => switch (label) {
      'Merge' => Icons.merge,
      'Release' => Icons.rocket_launch,
      'Rueckruf' => Icons.undo,
      'CI rot' => Icons.error,
      'Entscheidung' => Icons.balance,
      'Grossauftrag' => Icons.work,
      'Security' => Icons.lock,
      'Huerde' => Icons.warning_amber_rounded,
      _ => Icons.circle,
    };

/// Kapitalkurve MIT Ereignis-Markern und optionaler Schattenlinie (7+8).
class EreignisKapitalGraph extends StatelessWidget {
  final List<VerlaufsPunkt> kapital;
  final List<({int tag, double wert})> schatten;
  final List<EreignisMarker> marker;
  final double hoehe;

  const EreignisKapitalGraph({
    super.key,
    required this.kapital,
    this.schatten = const [],
    this.marker = const [],
    this.hoehe = 170,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welle 11 (AAA-QA-05): Sobald eine volle Partie Marker/Schatten
          // liefert, erscheint der Zusatz 'grau = ohne Entscheidungen' neben
          // dem Titel — beide Texte waren starr, der Spacer dazwischen half
          // nicht: die Zeile lief auf Handybreite um 262 px rechts ueber
          // (gemessen mit voller Partie, ohne Textskalierung!). Der Titel
          // bekommt Expanded (gibt nach, Ellipsis), der Hinweis Flexible
          // (kuerzt zuletzt) — die Zeile kann nie mehr ueberlaufen.
          Row(
            children: [
              const Expanded(
                child: Text('Kapital mit Ereignissen',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w600)),
              ),
              if (schatten.isNotEmpty) ...[
                const SizedBox(width: Abstaende.s),
                const Flexible(
                  child: Text('grau = ohne Entscheidungen',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: TextStyle(
                          color: Colors.white38, fontSize: typoMetaFein)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (kapital.isEmpty)
            const Text('Noch keine Buchungen.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _EreignisMaler(kapital, schatten, marker),
                size: Size.infinite,
              ),
            ),
          if (marker.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 3,
              children: [
                for (final m in marker.take(10))
                  // UI-07: Ereignis-Marker mit Material-Icon statt Emoji.
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_markerIcon(m.label),
                          color: m.istGut ? Farben.erfolgBalken : Farben.gefahr,
                          size: 12),
                      const SizedBox(width: 3),
                      Text(m.label,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: typoMetaFein)),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EreignisMaler extends CustomPainter {
  final List<VerlaufsPunkt> kapital;
  final List<({int tag, double wert})> schatten;
  final List<EreignisMarker> marker;
  _EreignisMaler(this.kapital, this.schatten, this.marker);

  @override
  void paint(Canvas canvas, Size size) {
    if (kapital.isEmpty) return;
    final alleWerte = [
      ...kapital.map((p) => p.wert),
      ...schatten.map((p) => p.wert),
    ];
    final minW = alleWerte.reduce(min);
    final maxW = alleWerte.reduce(max);
    final spanne = max(1.0, maxW - minW);
    final maxTag = kapital.last.tag;
    double x(int t) => maxTag <= 1 ? 0 : (t - 1) / (maxTag - 1) * size.width;
    double y(double v) => size.height - ((v - minW) / spanne) * size.height;

    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1;
    for (int g = 1; g <= 3; g++) {
      final gy = size.height * g / 4;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gitter);
    }

    // Schattenlinie (Passiv-Baseline)
    if (schatten.isNotEmpty) {
      final sp = Path();
      for (int i = 0; i < schatten.length; i++) {
        final p = schatten[i];
        final px = maxTag <= 1 ? 0.0 : (p.tag - 1) / (maxTag - 1) * size.width;
        if (i == 0) {
          sp.moveTo(px, y(p.wert));
        } else {
          sp.lineTo(px, y(p.wert));
        }
      }
      canvas.drawPath(
          sp,
          Paint()
            ..color = const Color(0xFF6E7681)
            ..strokeWidth = 1.5
            ..style = PaintingStyle.stroke);
    }

    // Kapitalkurve
    final kp = Path();
    for (int i = 0; i < kapital.length; i++) {
      final p = kapital[i];
      if (i == 0) {
        kp.moveTo(x(p.tag), y(p.wert));
      } else {
        kp.lineTo(x(p.tag), y(p.wert));
      }
    }
    canvas.drawPath(
        kp,
        Paint()
          ..color = Farben.erfolg
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);

    // Ereignis-Marker
    for (final m in marker) {
      canvas.drawCircle(Offset(x(m.tag), y(m.kapital)), 3,
          Paint()..color = m.istGut ? Farben.erfolgBalken : Farben.gefahr);
    }
  }

  @override
  bool shouldRepaint(_EreignisMaler old) =>
      old.kapital != kapital || old.marker != marker;
}

/// Sprint-Burndown mit Ideal-Linie (9).
class BurndownGraph extends StatelessWidget {
  final List<double> ist;
  final List<double> ideal;
  final double umfang;

  const BurndownGraph({
    super.key,
    required this.ist,
    required this.ideal,
    required this.umfang,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sprint-Burndown',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (ist.isEmpty)
            const Text('Noch keine Sprintdaten.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            SizedBox(
              height: 140,
              child: CustomPaint(
                painter: _BurndownMaler(ist, ideal, umfang),
                size: Size.infinite,
              ),
            ),
        ],
      ),
    );
  }
}

class _BurndownMaler extends CustomPainter {
  final List<double> ist;
  final List<double> ideal;
  final double umfang;
  _BurndownMaler(this.ist, this.ideal, this.umfang);

  @override
  void paint(Canvas canvas, Size size) {
    final n = ist.length;
    if (n == 0) return;
    final maxV = max(1.0, umfang);
    double x(int i) => n <= 1 ? 0 : i / (n - 1) * size.width;
    double y(double v) => size.height - (v / maxV) * size.height;

    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1;
    for (int g = 1; g <= 3; g++) {
      final gy = size.height * g / 4;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gitter);
    }

    // Ideal gestrichelt
    final ip = Paint()
      ..color = Farben.neutral
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (int i = 1; i < ideal.length; i++) {
      canvas.drawLine(
          Offset(x(i - 1), y(ideal[i - 1])), Offset(x(i), y(ideal[i])), ip);
    }
    // Ist
    final istPfad = Path();
    for (int i = 0; i < n; i++) {
      if (i == 0) {
        istPfad.moveTo(x(i), y(ist[i]));
      } else {
        istPfad.lineTo(x(i), y(ist[i]));
      }
    }
    canvas.drawPath(
        istPfad,
        Paint()
          ..color = Farben.akzentHell
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_BurndownMaler old) => old.ist != ist;
}

/// Heatmap Woche x Kennzahl (10).
class HeatmapGraph extends StatelessWidget {
  final List<HeatmapZeile> zeilen;

  const HeatmapGraph({super.key, required this.zeilen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Heatmap Woche',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (zeilen.isEmpty)
            const Text('Noch keine Daten.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            for (final z in zeilen)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 84,
                      child: Text(z.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: typoMikro)),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          for (final w in z.wochen)
                            Expanded(
                              child: Container(
                                height: 16,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  color: Color.lerp(
                                      Farben.rotDunkel, Farben.erfolg, w),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Vorher/Nachher-Balken fuer die letzte Entscheidung (11).
class VorNachBalken extends StatelessWidget {
  final EntscheidungsWirkung wirkung;

  const VorNachBalken({super.key, required this.wirkung});

  @override
  Widget build(BuildContext context) {
    final werte = [
      ('Kapital', wirkung.kapitalDelta, '€'),
      ('Qualität', wirkung.qualitaetDelta, ''),
      ('Schulden', wirkung.debtDelta, '€'),
    ];
    final maxW = werte.map((w) => w.$2.abs()).fold<double>(1, max);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Wirkung: ${wirkung.optionId}',
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: typoMetaFein,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: Abstaende.s),
          for (final w in werte)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 62,
                    child: Text(w.$1,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: typoMikro)),
                  ),
                  Expanded(
                    child: Align(
                      alignment: w.$2 >= 0
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: (w.$2.abs() / maxW).clamp(0.05, 1.0),
                        child: Container(
                          height: 9,
                          decoration: BoxDecoration(
                            color:
                                w.$2 >= 0 ? Farben.erfolgBalken : Farben.gefahr,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 54,
                    child: Text(
                      '${w.$2 >= 0 ? '+' : ''}${w.$2.toStringAsFixed(0)}${w.$3.isEmpty ? '' : ' ${w.$3}'}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: typoMikro),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// KI-Wirkung in der Analyse (KI-02)
// ---------------------------------------------------------------------------
//
// WARUM EIGENE DARSTELLUNGEN STATT EINER RADAR-ACHSE:
//   Der Nutzer wollte, dass sich der KI-EINSATZ in der Analyse spiegelt —
//   wie Qualitaet und Geschwindigkeit. Das Radar hat aber FESTE 5 Achsen und
//   ein Mittel ueber alle; eine KI-Achse dort haette die Bedeutung des
//   Mittels verschoben und bestehende Tests stillschweigend veraendert. Die
//   KI bekommt deshalb ZWEI eigene, klar erklaerte Darstellungen:
//     * Geschwindigkeit: Durchsatz Menschen vs. KI ueber die Projektzeit.
//     * Wirkung: Kennzahlen-Karte (Reifegrad, Tempo-Gewinn, Nacharbeit, Kosten).
//   Beide rendern OHNE Abo sauber (Nullzustand, klar als „kein Abo" benannt).

/// Geschwindigkeits-Graph der KI: der Tagesdurchsatz als GESTOCKELTE Flaeche
/// — unten die Menschen, oben die KI.
///
/// WARUM GESTO CKELT UND NICHT ZWEI LINIEN:
///   Der interessante Wert ist der ANTEIL der KI am GESAMT-Durchsatz. Ein
///   gestocktes Bild zeigt ihn direkt: waechst die KI mit ihrer Reife, wird
///   ihr Band breiter. Zwei getrennte Linien liessen offen, wie sie sich zum
///   Gesamt addieren.
class KiDurchsatzGraph extends StatelessWidget {
  final List<KiDurchsatzPunkt> reihe;
  final double hoehe;

  const KiDurchsatzGraph({
    super.key,
    required this.reihe,
    this.hoehe = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Geschwindigkeit: Menschen vs. KI',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: Abstaende.s),
              _legendePunkt(Marke.gruen, 'Menschen'),
              const SizedBox(width: Abstaende.s),
              _legendePunkt(Marke.blau, 'KI'),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          if (reihe.isEmpty)
            const Text('Noch keine Daten.',
                style: TextStyle(
                    color: Colors.white38, fontSize: typoMetaHalbfein))
          else
            SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _KiDurchsatzMaler(reihe),
                size: Size.infinite,
              ),
            ),
        ],
      ),
    );
  }

  Widget _legendePunkt(Color c, String text) => Row(
        children: [
          Container(width: 8, height: 8, color: c),
          const SizedBox(width: 3),
          Text(text,
              style:
                  const TextStyle(color: Colors.white38, fontSize: typoMikro)),
        ],
      );
}

class _KiDurchsatzMaler extends CustomPainter {
  final List<KiDurchsatzPunkt> reihe;
  _KiDurchsatzMaler(this.reihe);

  @override
  void paint(Canvas canvas, Size size) {
    if (reihe.isEmpty) return;
    final maxWert =
        reihe.map((p) => p.gesamt).fold<double>(1.0, (a, b) => b > a ? b : a);
    final n = reihe.length;
    double x(int i) => n <= 1 ? 0 : i / (n - 1) * size.width;
    double y(double v) => size.height - (v / maxWert) * size.height;

    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1;
    for (int g = 1; g <= 3; g++) {
      final gy = size.height * g / 4;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gitter);
    }

    // Untere Flaeche: die MENSCHEN. Obere Flaeche: die KI (gestockelt).
    final menschen = Path()..moveTo(x(0), size.height);
    for (var i = 0; i < n; i++) {
      menschen.lineTo(x(i), y(reihe[i].menschen));
    }
    menschen
      ..lineTo(x(n - 1), size.height)
      ..close();
    canvas.drawPath(
        menschen, Paint()..color = Marke.gruen.withValues(alpha: 0.45));

    final ki = Path()..moveTo(x(0), size.height);
    for (var i = 0; i < n; i++) {
      ki.lineTo(x(i), y(reihe[i].menschen + reihe[i].ki));
    }
    for (var i = n - 1; i >= 0; i--) {
      ki.lineTo(x(i), y(reihe[i].menschen));
    }
    ki.close();
    canvas.drawPath(ki, Paint()..color = Marke.blau.withValues(alpha: 0.55));

    // Die Gesamt-Linie macht den Rand sichtbar.
    final rand = Path();
    for (var i = 0; i < n; i++) {
      final p = Offset(x(i), y(reihe[i].gesamt));
      if (i == 0) {
        rand.moveTo(p.dx, p.dy);
      } else {
        rand.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
        rand,
        Paint()
          ..color = Colors.white70
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_KiDurchsatzMaler old) => old.reihe != reihe;
}

/// Die KI-WIRKUNG als Kennzahlen-Karte — der KI-Einsatz in Zahlen.
///
/// Sie zeigt den Reifegrad (aus gelieferten Punkten), den Tempo-Gewinn, die
/// Nacharbeit-Wirkung (Verstaerker senkt, Ersatz ohne Review hebt) und die
/// Kosten. Ohne Abo ein klarer Nullzustand — nichts erfunden.
class KiWirkungKarte extends StatelessWidget {
  final KiWirkung wirkung;

  const KiWirkungKarte({super.key, required this.wirkung});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('KI-Wirkung',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(
                wirkung.aktiv
                    ? '${wirkung.ausrichtung} · Stufe ${wirkung.stufe}'
                    : 'kein Abo',
                style:
                    const TextStyle(color: Colors.white54, fontSize: typoMikro),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!wirkung.aktiv)
            const Text(
              'Kein KI-Abo. Das Team arbeitet allein — Reifegrad, Tempo-Gewinn '
              'und KI-Kosten sind alle null.',
              style:
                  TextStyle(color: Colors.white38, fontSize: typoMetaHalbfein),
            )
          else ...[
            _zeile(
                'Reifegrad',
                '${(wirkung.reifegrad * 100).toStringAsFixed(0)} %',
                Marke.meta),
            _zeile(
                'Tempo',
                '${wirkung.menschenProTag.toStringAsFixed(1)} → '
                    '${wirkung.gesamtProTag.toStringAsFixed(1)} P/Tag '
                    '(+${(wirkung.tempoGewinnAnteil * 100).toStringAsFixed(0)} %)',
                Marke.gruen),
            _zeile(
                'Nacharbeit',
                wirkung.nacharbeitDelta == 0
                    ? 'unveraendert'
                    : '${wirkung.nacharbeitDelta > 0 ? '+' : ''}${wirkung.nacharbeitDelta.toStringAsFixed(0)} P '
                        '(${wirkung.nacharbeitDelta > 0 ? 'Ersatz ohne Review — die Falle' : 'Review senkt sie'})',
                wirkung.nacharbeitDelta > 0 ? Marke.hinweis : Marke.gruen),
            _zeile('Kosten', '${formatGeld(wirkung.kostenProTag)}/Tag',
                Marke.hinweis),
          ],
        ],
      ),
    );
  }

  Widget _zeile(String name, String wert, Color farbe) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 78,
              child: Text(name,
                  style: const TextStyle(
                      color: Colors.white54, fontSize: typoMetaFein)),
            ),
            Expanded(
              child: Text(wert,
                  style: TextStyle(
                      color: farbe,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
