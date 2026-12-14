// PM-Workbench-Karten: Visualisierung und Steuerung fuer CPM/PERT, WSJF+PCKP,
// Earned Value Management (EVM) und Brooks/Kingman Team-Flow-Dynamik.
//
// Rein darstellend (SIM-02): alle Berechnungen stammen aus
// `lib/core/pm_algorithmen.dart`; diese Datei rendert nur deterministisch.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/backlog.dart';
import '../core/pm_algorithmen.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'marke.dart';

/// Interaktive Optimierungsleiste im Sprint-Planning (WSJF + 0/1-PCKP + Kingman).
class PmSprintOptimiererLeiste extends StatelessWidget {
  final SprintPlan plan;
  final Map<String, int> pokerPunkte;
  final bool abgeschlossen;
  final VoidCallback? onOptimiere;

  const PmSprintOptimiererLeiste({
    super.key,
    required this.plan,
    this.pokerPunkte = const {},
    this.abgeschlossen = false,
    this.onOptimiere,
  });

  @override
  Widget build(BuildContext context) {
    final ergebnis = WsjfKnapsackOptimierer.optimiereSprint(
      plan,
      pokerPunkte: pokerPunkte,
    );
    final cpm = CpmPertNetzplan.berechne(
      backlog: plan.backlog,
      erledigt: plan.erledigt,
      teamVelocityProTag: plan.kapazitaetProTagWirksam,
      pokerPunkte: pokerPunkte,
    );

    final gezogeneIds = plan.gezogeneIds;
    final kritischOffen = cpm.kritischerPfad.length;
    final kritischImSprint =
        cpm.kritischerPfad.where(gezogeneIds.contains).length;

    final auslastung =
        plan.kapazitaet <= 0 ? 0.0 : plan.gezogenePunkte / plan.kapazitaet;
    final (String flussLabel, Color flussFarbe) = switch (auslastung) {
      <= 0.85 => ('Flow optimal (<=85%)', Farben.erfolgBalken),
      <= 0.95 => ('Warteschlange steigt', Farben.warnung),
      _ => ('Kingman-Stau (>95%)', Farben.gefahr),
    };
    final kingman = TeamFlowDynamik.kingmanPunkt(
      rho: auslastung.clamp(0.10, 0.98),
    );

    final potenzialPct = ergebnis.optimalerCod <= 1e-9
        ? 0.0
        : math.max(
            0.0,
            (ergebnis.optimalerCod - ergebnis.aktuellerCod) /
                ergebnis.optimalerCod *
                100.0,
          );

    return Container(
      key: const Key('pm-sprint-optimierer-leiste'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border.all(color: Farben.akzent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hub_outlined,
                  color: Farben.akzentHell, size: 15),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'OR · WSJF & 0/1-Knapsack',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoMetaHalbfein,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(child: _statusChip(flussLabel, flussFarbe)),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _metaText(
                'CoD Ist/Opt: ${ergebnis.aktuellerCod.toStringAsFixed(1)}'
                ' / ${ergebnis.optimalerCod.toStringAsFixed(1)}',
              ),
              _metaText(
                'Krit. Pfad: $kritischImSprint/$kritischOffen',
              ),
              _metaText(
                'Flow-Effizienz: ${(kingman.flussEffizienz * 100).round()} %',
              ),
            ],
          ),
          if (!abgeschlossen && onOptimiere != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SpielKnopf.kompakt(
                key: const Key('wsjf-knapsack-optimieren'),
                beschriftung: potenzialPct > 0.5
                    ? 'WSJF + Knapsack (+${potenzialPct.round()}%)'
                    : 'WSJF + Knapsack (Opt.)',
                rolle: KnopfRolle.sekundaer,
                onDruck: onOptimiere,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusChip(String text, Color farbe) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(Radien.klein_),
        ),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          style: TextStyle(
            color: farbe,
            fontSize: typoMikro,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  Widget _metaText(String text) => Text(
        text,
        style:
            const TextStyle(color: Farben.textSekundaer, fontSize: typoMikro),
      );
}

/// CPM/PERT-Netzplan- und Pufferanalyse fuer den Roadmap-Reiter.
class PmRoadmapCpmKarte extends StatelessWidget {
  final List<Anforderung> backlog;
  final Set<String> erledigt;
  final double velocityProTag;
  final int zielTage;

  const PmRoadmapCpmKarte({
    super.key,
    required this.backlog,
    this.erledigt = const {},
    this.velocityProTag = 3.2,
    this.zielTage = 90,
  });

  @override
  Widget build(BuildContext context) {
    final cpm = CpmPertNetzplan.berechne(
      backlog: backlog,
      erledigt: erledigt,
      teamVelocityProTag: velocityProTag,
      zielTage: zielTage,
    );
    final knoten = [
      for (final id in cpm.topologischeReihenfolge)
        if (cpm.knoten.containsKey(id)) cpm.knoten[id]!,
    ];
    final pfadNamen = [
      for (final id in cpm.kritischerPfad)
        cpm.knoten[id]?.anforderung.titel ?? id,
    ];
    final terminPct = (cpm.pTermingerecht * 100).clamp(0, 100).round();
    final terminFarbe = terminPct >= 75
        ? Farben.erfolgBalken
        : (terminPct >= 45 ? Farben.warnung : Farben.gefahr);

    return Container(
      key: const Key('pm-roadmap-cpm-karte'),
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
              const Icon(Icons.account_tree_outlined,
                  color: Farben.akzentHell, size: 16),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'CPM & PERT · Krit. Pfad',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '$terminPct % ($zielTage T)',
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: terminFarbe,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _kpiPill('P50 (CPM)', '${cpm.p50Tage.toStringAsFixed(1)} T',
                  Farben.akzentHell),
              _kpiPill('P85 (PERT)', '${cpm.p85Tage.toStringAsFixed(1)} T',
                  Farben.warnung),
              _kpiPill('P95 (PERT)', '${cpm.p95Tage.toStringAsFixed(1)} T',
                  Farben.gefahr),
              _kpiPill('Knoten', '${knoten.length}', Farben.textSekundaer),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            pfadNamen.isEmpty
                ? 'Keine offenen Aufgaben im Netzplan.'
                : 'Kritischer Pfad (TF = 0): ${pfadNamen.join(' -> ')}',
            style: const TextStyle(
                color: Farben.textSekundaer, fontSize: typoMikro),
          ),
          const SizedBox(height: 10),
          for (final k in knoten.take(8)) _knotenZeile(k),
        ],
      ),
    );
  }

  Widget _kpiPill(String label, String wert, Color farbe) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Marke.karteHoch,
          borderRadius: BorderRadius.circular(Radien.klein_),
        ),
        child: Text(
          '$label: $wert',
          style: TextStyle(
            color: farbe,
            fontSize: typoMikro,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Widget _knotenZeile(CpmKnoten k) {
    final farbe = k.istKritisch ? Farben.gefahr : Farben.erfolgBalken;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: farbe, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              k.anforderung.titel,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Farben.textPrimaer, fontSize: typoMikro),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${k.es.toStringAsFixed(0)}-${k.ef.toStringAsFixed(0)}T · '
              'TF ${k.gesamtpuffer.toStringAsFixed(1)}T',
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(color: farbe, fontSize: typoMetaFein),
            ),
          ),
        ],
      ),
    );
  }
}

/// 1) Earned Value Management (PV, EV, AC, CPI, SPI, EAC) als CustomPaint-Karte.
class PmEvmGraph extends StatelessWidget {
  final EvmBericht? bericht;
  final double hoehe;

  const PmEvmGraph({super.key, required this.bericht, this.hoehe = 140});

  @override
  Widget build(BuildContext context) {
    final b = bericht;
    final hatVerlauf = b != null && b.verlauf.isNotEmpty;
    return _PmKartenRahmen(
      titel: 'Earned Value Management (EVM)',
      rechts: b == null
          ? 'Nullzustand'
          : 'CPI ${b.cpi.toStringAsFixed(2)} · SPI ${b.spi.toStringAsFixed(2)}',
      rechtsFarbe: b == null
          ? Farben.textGedaempft
          : (b.cpi >= 0.95 && b.spi >= 0.95
              ? Farben.erfolgBalken
              : Farben.warnung),
      leerHinweis: hatVerlauf
          ? null
          : 'Noch keine EVM-Verlaufswerte — nach dem ersten Spieltag sichtbar.',
      unterzeile: b == null
          ? null
          : 'BAC ${formatGeld(b.bac)} · EAC ${formatGeld(b.eacKomp)} · '
              'VAC ${formatGeld(b.vac)}',
      child: hatVerlauf
          ? SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _EvmMaler(b.verlauf),
                size: Size.infinite,
              ),
            )
          : null,
    );
  }
}

/// 2) CPM-Puffer- & Critical-Path-Balken als CustomPaint-Karte.
class PmCpmSlackGraph extends StatelessWidget {
  final CpmErgebnis? cpm;
  final double hoehe;

  const PmCpmSlackGraph({super.key, required this.cpm, this.hoehe = 140});

  @override
  Widget build(BuildContext context) {
    final ergebnis = cpm;
    final knoten = ergebnis == null
        ? const <CpmKnoten>[]
        : [
            for (final id in ergebnis.topologischeReihenfolge)
              if (ergebnis.knoten.containsKey(id)) ergebnis.knoten[id]!,
          ];
    return _PmKartenRahmen(
      titel: 'CPM-Netzplan & PERT-Puffer',
      rechts: ergebnis == null
          ? 'Nullzustand'
          : 'P50 ${ergebnis.p50Tage.toStringAsFixed(0)}T / '
              'P95 ${ergebnis.p95Tage.toStringAsFixed(0)}T',
      rechtsFarbe: Farben.akzentHell,
      leerHinweis:
          knoten.isEmpty ? 'Keine offenen Aufgaben im CPM-Netzplan.' : null,
      unterzeile: ergebnis == null
          ? null
          : 'Kritischer Pfad: ${ergebnis.kritischerPfad.length} Knoten · '
              'Termintreue ${(ergebnis.pTermingerecht * 100).round()} %',
      child: knoten.isNotEmpty
          ? SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _CpmMaler(
                    knoten.take(8).toList(), ergebnis!.gesamtDauerTage),
                size: Size.infinite,
              ),
            )
          : null,
    );
  }
}

/// 3) WSJF-Priorisierung & 0/1-PCKP-Optimalitaetsluecke als CustomPaint-Karte.
class PmWsjfParetoGraph extends StatelessWidget {
  final KnapsackSprintErgebnis? ergebnis;
  final double hoehe;

  const PmWsjfParetoGraph({
    super.key,
    required this.ergebnis,
    this.hoehe = 140,
  });

  @override
  Widget build(BuildContext context) {
    final e = ergebnis;
    final top = e == null
        ? const <WsjfBewertung>[]
        : ([
            for (final b in e.bewertungen)
              if (!b.istBallast) b,
          ]..sort((a, b) => b.wsjf.compareTo(a.wsjf)))
            .take(6)
            .toList();

    return _PmKartenRahmen(
      titel: 'WSJF & 0/1-Knapsack-Wertausbeute',
      rechts: e == null
          ? 'Nullzustand'
          : 'Opt ${e.optimalerCod.toStringAsFixed(1)} CoD '
              '(${e.besuchteKnoten} B&B)',
      rechtsFarbe: Farben.erfolgBalken,
      leerHinweis: top.isEmpty ? 'Keine Backlog-Items bewertet.' : null,
      unterzeile: e == null
          ? null
          : 'Heuristik-Luecke: ${e.optimalitaetsLueckeProzent.toStringAsFixed(1)} % · '
              'Budget ${e.kapazitaetsBudget} P',
      child: top.isNotEmpty
          ? SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _WsjfMaler(
                  top,
                  {for (final a in e!.optimalerPlan.gezogen) a.id},
                ),
                size: Size.infinite,
              ),
            )
          : null,
    );
  }
}

/// 4) Brooks's-Law-Skalierung & Kingman-VUT-Warteschlange als CustomPaint-Karte.
class PmBrooksKingmanGraph extends StatelessWidget {
  final BrooksAnalyse? brooks;
  final double aktuelleAuslastung;
  final double hoehe;

  const PmBrooksKingmanGraph({
    super.key,
    required this.brooks,
    this.aktuelleAuslastung = 0.80,
    this.hoehe = 140,
  });

  @override
  Widget build(BuildContext context) {
    final b = brooks;
    final kingman = TeamFlowDynamik.kingmanKurve();
    final mult = TeamFlowDynamik.kingmanVerzoegerungsMultiplikator();
    return _PmKartenRahmen(
      titel: 'Brooks-Skalierung & Kingman-Fluss',
      rechts: b == null
          ? 'Nullzustand'
          : 'n* = ${b.optimalTeamGroesse} · 98%/85% ${mult.toStringAsFixed(1)}x',
      rechtsFarbe: Farben.warnung,
      leerHinweis: b == null
          ? 'Teamgroesse nicht verfuegbar — Nullzustand aktiv.'
          : null,
      unterzeile: b == null
          ? null
          : 'Kanaele K(${b.teamGroesseJetzt}) = '
              '${TeamFlowDynamik.kommunikationsKanaele(b.teamGroesseJetzt)} · '
              'Auslastung ${(aktuelleAuslastung * 100).round()} %',
      child: b != null
          ? SizedBox(
              height: hoehe,
              child: CustomPaint(
                painter: _BrooksKingmanMaler(b.kurve, kingman),
                size: Size.infinite,
              ),
            )
          : null,
    );
  }
}

class _PmKartenRahmen extends StatelessWidget {
  final String titel;
  final String rechts;
  final Color rechtsFarbe;
  final String? leerHinweis;
  final String? unterzeile;
  final Widget? child;

  const _PmKartenRahmen({
    required this.titel,
    required this.rechts,
    required this.rechtsFarbe,
    this.leerHinweis,
    this.unterzeile,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Farben.flaeche2, Farben.flaeche1],
        ),
        borderRadius: BorderRadius.circular(Radien.mittel_),
        border: Border.all(color: Farben.rahmenKarte.withValues(alpha: 0.8)),
        boxShadow: Tiefe.karte.schattenListe,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  titel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  rechts,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: rechtsFarbe,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (leerHinweis != null)
            Text(
              leerHinweis!,
              style: const TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMetaHalbfein),
            )
          else if (child != null)
            child!,
          if (unterzeile != null) ...[
            const SizedBox(height: 6),
            Text(
              unterzeile!,
              style: const TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMetaFein),
            ),
          ],
        ],
      ),
    );
  }
}

class _EvmMaler extends CustomPainter {
  final List<EvmTagesPunkt> verlauf;
  _EvmMaler(this.verlauf);

  @override
  void paint(Canvas canvas, Size size) {
    if (verlauf.isEmpty) return;
    final maxW =
        verlauf.expand((p) => [p.pv, p.ev, p.ac]).fold<double>(1.0, math.max);
    final n = verlauf.length;
    double x(int i) => n <= 1 ? size.width : i / (n - 1) * size.width;
    double y(double v) =>
        size.height - (v / maxW).clamp(0.0, 1.0) * size.height;

    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1;
    for (var g = 1; g <= 3; g++) {
      final gy = size.height * g / 4;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gitter);
    }

    void zeichneLinie(double Function(EvmTagesPunkt) w, Color farbe,
        {bool flaeche = false}) {
      final pfad = Path();
      final flaechenPfad = Path();
      for (var i = 0; i < n; i++) {
        final px = x(i);
        final py = y(w(verlauf[i]));
        if (i == 0) {
          pfad.moveTo(px, py);
          flaechenPfad.moveTo(px, size.height);
          flaechenPfad.lineTo(px, py);
        } else {
          pfad.lineTo(px, py);
          flaechenPfad.lineTo(px, py);
        }
      }
      if (flaeche) {
        flaechenPfad.lineTo(x(n - 1), size.height);
        flaechenPfad.close();
        canvas.drawPath(
          flaechenPfad,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                farbe.withValues(alpha: 0.22),
                farbe.withValues(alpha: 0.0),
              ],
            ).createShader(Offset.zero & size),
        );
      }
      canvas.drawPath(
        pfad,
        Paint()
          ..color = farbe
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2,
      );
    }

    zeichneLinie((p) => p.pv, Farben.textGedaempft);
    zeichneLinie((p) => p.ac, Farben.gefahr, flaeche: true);
    zeichneLinie((p) => p.ev, Farben.erfolgBalken, flaeche: true);
  }

  @override
  bool shouldRepaint(covariant _EvmMaler old) => old.verlauf != verlauf;
}

class _CpmMaler extends CustomPainter {
  final List<CpmKnoten> knoten;
  final double gesamtDauer;
  _CpmMaler(this.knoten, this.gesamtDauer);

  @override
  void paint(Canvas canvas, Size size) {
    if (knoten.isEmpty || gesamtDauer <= 0) return;
    final zeilenH = size.height / knoten.length;
    for (var i = 0; i < knoten.length; i++) {
      final k = knoten[i];
      final y0 = i * zeilenH + zeilenH * 0.2;
      final h = math.max(4.0, zeilenH * 0.55);
      final xStart = (k.es / gesamtDauer).clamp(0.0, 1.0) * size.width;
      final xEnde = (k.ef / gesamtDauer).clamp(0.0, 1.0) * size.width;
      final xLf = (k.lf / gesamtDauer).clamp(0.0, 1.0) * size.width;

      if (xLf > xEnde + 1) {
        canvas.drawRect(
          Rect.fromLTWH(xEnde, y0 + h * 0.25, xLf - xEnde, h * 0.5),
          Paint()..color = Farben.textGedaempft.withValues(alpha: 0.45),
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(xStart, y0, math.max(4.0, xEnde - xStart), h),
          const Radius.circular(3),
        ),
        Paint()..color = k.istKritisch ? Farben.gefahr : Farben.akzentHell,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CpmMaler old) => old.knoten != knoten;
}

class _WsjfMaler extends CustomPainter {
  final List<WsjfBewertung> bewertungen;
  final Set<String> ausgewaehlt;
  _WsjfMaler(this.bewertungen, this.ausgewaehlt);

  @override
  void paint(Canvas canvas, Size size) {
    if (bewertungen.isEmpty) return;
    final maxWsjf = bewertungen.map((b) => b.wsjf).fold<double>(0.1, math.max);
    final zeilenH = size.height / bewertungen.length;
    for (var i = 0; i < bewertungen.length; i++) {
      final b = bewertungen[i];
      final y0 = i * zeilenH + zeilenH * 0.22;
      final h = math.max(5.0, zeilenH * 0.52);
      final w = (b.wsjf / maxWsjf).clamp(0.05, 1.0) * size.width;
      final gewaehlt = ausgewaehlt.contains(b.id);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, y0, w, h),
          const Radius.circular(3),
        ),
        Paint()
          ..color = gewaehlt
              ? Farben.erfolgBalken
              : Farben.textGedaempft.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WsjfMaler old) =>
      old.bewertungen != bewertungen || old.ausgewaehlt != ausgewaehlt;
}

class _BrooksKingmanMaler extends CustomPainter {
  final List<BrooksPunkt> brooks;
  final List<KingmanFlowPunkt> kingman;
  _BrooksKingmanMaler(this.brooks, this.kingman);

  @override
  void paint(Canvas canvas, Size size) {
    if (brooks.isEmpty || kingman.isEmpty) return;
    final halb = size.width * 0.46;

    final maxVel =
        brooks.map((b) => b.nominalLeistung).fold<double>(1.0, math.max);
    final pNom = Path();
    final pEff = Path();
    for (var i = 0; i < brooks.length; i++) {
      final px = brooks.length <= 1 ? halb : i / (brooks.length - 1) * halb;
      final yNom =
          size.height - (brooks[i].nominalLeistung / maxVel) * size.height;
      final yEff =
          size.height - (brooks[i].effektiveLeistung / maxVel) * size.height;
      if (i == 0) {
        pNom.moveTo(px, yNom);
        pEff.moveTo(px, yEff);
      } else {
        pNom.lineTo(px, yNom);
        pEff.lineTo(px, yEff);
      }
    }
    canvas.drawPath(
      pNom,
      Paint()
        ..color = Farben.textGedaempft.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawPath(
      pEff,
      Paint()
        ..color = Farben.akzentHell
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final rechtsStart = size.width * 0.54;
    final rechtsBreite = size.width - rechtsStart;
    final maxWait =
        kingman.map((k) => k.durchlaufzeitTage).fold<double>(1.0, math.max);
    final pKing = Path();
    for (var i = 0; i < kingman.length; i++) {
      final px = rechtsStart +
          (kingman.length <= 1
              ? rechtsBreite
              : i / (kingman.length - 1) * rechtsBreite);
      final py =
          size.height - (kingman[i].durchlaufzeitTage / maxWait) * size.height;
      if (i == 0) {
        pKing.moveTo(px, py);
      } else {
        pKing.lineTo(px, py);
      }
    }
    canvas.drawPath(
      pKing,
      Paint()
        ..color = Farben.warnung
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _BrooksKingmanMaler old) =>
      old.brooks != brooks || old.kingman != kingman;
}
