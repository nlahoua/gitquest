// DSH-03 / DSH-09 / AFG-03 / AFG-04: Wiederverwendbare Dashboard-Bausteine
// im Design-System (`lib/ui/komponenten/`).
//
// Alle Bausteine nutzen ausschließlich Tokens aus `lib/ui/tokens/tokens.dart`
// (keine Roh-Hexfarben, keine numerischen fontSize- oder Radius-Literale).
// Barrierefreiheit (DSH-09):
// - Ampelstatus wird immer durch Farbe + Icon + Textlabel codiert.
// - Alle Kacheln besitzen vollständige `Semantics`-Labels.
// - Layouts sind mit `Flexible`/`Wrap` überlaufsicher bis 360×640 @ 130 % Text.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/heute.dart';
import '../../core/kennzahlen.dart';
import '../../core/lagebild.dart';
import '../../core/perspektive.dart';
import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// DSH-03 / DSH-09: Risiko-Ampel mit Farbe + Icon + Textlabel (nie Farbe allein).
class RisikoAmpelBadge extends StatelessWidget {
  final AmpelStufe stufe;
  final bool kompakt;

  const RisikoAmpelBadge({
    super.key,
    required this.stufe,
    this.kompakt = false,
  });

  static Color farbeFuer(AmpelStufe stufe) {
    switch (stufe) {
      case AmpelStufe.gut:
        return Farben.erfolgText;
      case AmpelStufe.warnung:
        return Farben.warnung;
      case AmpelStufe.kritisch:
        return Farben.gefahr;
    }
  }

  static Color hintergrundFuer(AmpelStufe stufe) {
    switch (stufe) {
      case AmpelStufe.gut:
        return Farben.erfolg.withValues(alpha: 0.18);
      case AmpelStufe.warnung:
        return Farben.warnung.withValues(alpha: 0.18);
      case AmpelStufe.kritisch:
        return Farben.gefahr.withValues(alpha: 0.20);
    }
  }

  static IconData iconFuer(AmpelStufe stufe) {
    switch (stufe) {
      case AmpelStufe.gut:
        return Icons.check_circle_outline;
      case AmpelStufe.warnung:
        return Icons.warning_amber_rounded;
      case AmpelStufe.kritisch:
        return Icons.error_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final farbe = farbeFuer(stufe);
    return Semantics(
      label: 'Status: ${stufe.label}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: kompakt ? Abstaende.xs : Abstaende.s,
          vertical: Abstaende.xs / 2,
        ),
        decoration: BoxDecoration(
          color: hintergrundFuer(stufe),
          borderRadius: BorderRadius.circular(KitRadien.kreis),
          border: Border.all(color: farbe.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              iconFuer(stufe),
              size: kompakt ? typoMikro : typoLabel,
              color: farbe,
            ),
            const SizedBox(width: Abstaende.xs),
            Flexible(
              child: Text(
                stufe.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: farbe,
                  fontSize: kompakt ? typoMetaFein : typoMikro,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// DSH-03: Fortschrittsbalken für Ziele, Reifegrade und Kapazität.
class DashboardFortschrittsBalken extends StatelessWidget {
  final double fortschritt;
  final AmpelStufe stufe;

  const DashboardFortschrittsBalken({
    super.key,
    required this.fortschritt,
    this.stufe = AmpelStufe.gut,
  });

  @override
  Widget build(BuildContext context) {
    final farbe = RisikoAmpelBadge.farbeFuer(stufe);
    final wert = fortschritt.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(KitRadien.chip),
      child: SizedBox(
        height: Abstaende.xs + 2,
        child: LinearProgressIndicator(
          value: wert,
          backgroundColor: Farben.flaeche3,
          valueColor: AlwaysStoppedAnimation<Color>(farbe),
        ),
      ),
    );
  }
}

/// DSH-03: Kompakte 14-Tage-Sparkline für Kennzahl-Kacheln.
class DashboardMiniVerlauf extends StatelessWidget {
  final List<double> werte;
  final AmpelStufe stufe;
  final double hoehe;

  const DashboardMiniVerlauf({
    super.key,
    required this.werte,
    this.stufe = AmpelStufe.gut,
    this.hoehe = Abstaende.l,
  });

  @override
  Widget build(BuildContext context) {
    if (werte.length < 2) {
      return SizedBox(height: hoehe);
    }
    return SizedBox(
      height: hoehe,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparklinePainter(
          werte: werte,
          farbe: RisikoAmpelBadge.farbeFuer(stufe),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> werte;
  final Color farbe;

  const _SparklinePainter({required this.werte, required this.farbe});

  @override
  void paint(Canvas canvas, Size size) {
    if (werte.length < 2 || size.width <= 0 || size.height <= 0) return;
    final minW = werte.reduce(math.min);
    final maxW = werte.reduce(math.max);
    final spanne = (maxW - minW).abs() < 0.001 ? 1.0 : (maxW - minW);

    final pfad = Path();
    final flaeche = Path();
    Offset? letzterPunkt;
    for (var i = 0; i < werte.length; i++) {
      final x = (i / (werte.length - 1)) * size.width;
      final norm = (werte[i] - minW) / spanne;
      final y = size.height - (norm * (size.height - 4)) - 2;
      final p = Offset(x, y);
      letzterPunkt = p;
      if (i == 0) {
        pfad.moveTo(x, y);
        flaeche.moveTo(x, size.height);
        flaeche.lineTo(x, y);
      } else {
        pfad.lineTo(x, y);
        flaeche.lineTo(x, y);
      }
    }
    flaeche.lineTo(size.width, size.height);
    flaeche.close();

    canvas.drawPath(
      flaeche,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            farbe.withValues(alpha: 0.28),
            farbe.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    final stift = Paint()
      ..color = farbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(pfad, stift);

    if (letzterPunkt != null) {
      canvas.drawCircle(letzterPunkt, 2.5, Paint()..color = farbe);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.farbe != farbe || oldDelegate.werte != werte;
}

/// DSH-03: Kompakte Top-3-Liste für Risiken, Blocker oder Stories.
class DashboardTop3Liste extends StatelessWidget {
  final String titel;
  final List<({String name, String hinweis, AmpelStufe stufe})> eintraege;

  const DashboardTop3Liste({
    super.key,
    required this.titel,
    required this.eintraege,
  });

  @override
  Widget build(BuildContext context) {
    final sichtbar = eintraege.take(3).toList();
    return Container(
      padding: const EdgeInsets.all(Abstaende.s),
      decoration: BoxDecoration(
        color: Farben.flaeche1,
        borderRadius: BorderRadius.circular(KitRadien.klein),
        border: Border.all(color: Farben.rahmen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            titel,
            style: const TextStyle(
              color: Farben.textSekundaer,
              fontSize: typoMikro,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Abstaende.xs),
          for (final e in sichtbar)
            Padding(
              padding: const EdgeInsets.only(bottom: Abstaende.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${e.name} · ${e.hinweis}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoMikro,
                      ),
                    ),
                  ),
                  const SizedBox(width: Abstaende.xs),
                  RisikoAmpelBadge(stufe: e.stufe, kompakt: true),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// DSH-03 / DSH-05 / DSH-09: Interaktive Kennzahl-Kachel im Rollen-Dashboard.
class DashboardKennzahlKachel extends StatelessWidget {
  final KennzahlSnapshot snapshot;
  final VoidCallback onTippen;
  final VoidCallback? onInfoTippen;

  const DashboardKennzahlKachel({
    super.key,
    required this.snapshot,
    required this.onTippen,
    this.onInfoTippen,
  });

  IconData _trendIcon(int trend) {
    if (trend > 0) return Icons.trending_up;
    if (trend < 0) return Icons.trending_down;
    return Icons.trending_flat;
  }

  String _trendPfeil(int trend) {
    if (trend > 0) return '↑';
    if (trend < 0) return '↓';
    return '→';
  }

  @override
  Widget build(BuildContext context) {
    final ampelFarbe = RisikoAmpelBadge.farbeFuer(snapshot.ampel);
    final rahmenFarbe = snapshot.ampel == AmpelStufe.kritisch
        ? Farben.gefahr.withValues(alpha: 0.65)
        : (snapshot.ampel == AmpelStufe.warnung
            ? Farben.warnung.withValues(alpha: 0.5)
            : Farben.rahmenKarte);

    return Semantics(
      button: true,
      label: snapshot.semantikLabel,
      child: Material(
        color: Farben.flaeche1,
        borderRadius: BorderRadius.circular(KitRadien.klein),
        child: InkWell(
          key: Key('dashboard-kennzahl-${snapshot.id}'),
          borderRadius: BorderRadius.circular(KitRadien.klein),
          onTap: onTippen,
          onLongPress: onInfoTippen,
          child: Container(
            padding: const EdgeInsets.all(Abstaende.s),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Farben.flaeche2, Farben.flaeche1],
              ),
              borderRadius: BorderRadius.circular(KitRadien.klein),
              border: Border.all(color: rahmenFarbe),
              boxShadow: Tiefe.karte.schattenListe,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        snapshot.definition.kurzname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Farben.textSekundaer,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: Abstaende.xs),
                    Flexible(
                      child: RisikoAmpelBadge(
                        stufe: snapshot.ampel,
                        kompakt: true,
                      ),
                    ),
                    if (onInfoTippen != null) ...[
                      const SizedBox(width: Abstaende.xs),
                      const Icon(
                        Icons.info_outline,
                        size: typoTextKlein,
                        color: Farben.textGedaempft,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        snapshot.wertText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoText,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: Abstaende.xs),
                    Icon(
                      _trendIcon(snapshot.trend),
                      size: typoTextKlein,
                      color: ampelFarbe,
                    ),
                    Text(
                      _trendPfeil(snapshot.trend),
                      style: TextStyle(
                        color: ampelFarbe,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                if (snapshot.fortschritt != null)
                  DashboardFortschrittsBalken(
                    fortschritt: snapshot.fortschritt!,
                    stufe: snapshot.ampel,
                  )
                else if (snapshot.verlauf14Tage.length >= 2)
                  DashboardMiniVerlauf(
                    werte: snapshot.verlauf14Tage,
                    stufe: snapshot.ampel,
                    hoehe: Abstaende.m,
                  ),
                const SizedBox(height: Abstaende.xs),
                Text(
                  snapshot.zielText.startsWith('Ziel') ||
                          snapshot.zielText.startsWith('Limit') ||
                          snapshot.zielText.startsWith('Optimal') ||
                          snapshot.zielText.startsWith('Sicher')
                      ? snapshot.zielText
                      : 'Ziel: ${snapshot.zielText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Farben.textGedaempft,
                    fontSize: typoMetaFein,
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

/// AFG-03 / AFG-04: Situative Aufgabenkarte mit Ursache, Frist, Folge und Eskalation.
class DashboardAufgabenKarte extends StatelessWidget {
  final OffeneSache aufgabe;
  final VoidCallback onTippen;
  final Key? aktionsKey;

  const DashboardAufgabenKarte({
    super.key,
    required this.aufgabe,
    required this.onTippen,
    this.aktionsKey,
  });

  AmpelStufe get _ampel {
    switch (aufgabe.dringlichkeit) {
      case AufgabenDringlichkeit.kritisch:
        return AmpelStufe.kritisch;
      case AufgabenDringlichkeit.wichtig:
        return AmpelStufe.warnung;
      case AufgabenDringlichkeit.info:
        return AmpelStufe.gut;
    }
  }

  @override
  Widget build(BuildContext context) {
    final farbe = RisikoAmpelBadge.farbeFuer(_ampel);
    final eskalationsRolle = aufgabe.ursprungsRolle != null
        ? PerspektivenKatalog.fuer(aufgabe.ursprungsRolle!).kuerzel
        : null;

    return Semantics(
      button: true,
      label: '${aufgabe.titel}. ${aufgabe.ursache} '
          'Folge bei Ignorieren: ${aufgabe.folgeBeimIgnorieren}',
      child: Material(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.klein),
        child: InkWell(
          key: aktionsKey,
          borderRadius: BorderRadius.circular(KitRadien.klein),
          onTap: onTippen,
          child: Container(
            padding: const EdgeInsets.all(Abstaende.s),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(KitRadien.klein),
              border: Border.all(color: farbe.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: Abstaende.xs,
                  runSpacing: Abstaende.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RisikoAmpelBadge(stufe: _ampel, kompakt: true),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Abstaende.xs,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Farben.flaeche4,
                        borderRadius: BorderRadius.circular(KitRadien.chip),
                      ),
                      child: Text(
                        aufgabe.fristTage <= 0
                            ? 'Heute fällig'
                            : 'Frist: ${aufgabe.fristTage}d',
                        style: const TextStyle(
                          color: Farben.textSekundaer,
                          fontSize: typoMetaFein,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (aufgabe.eskaliert)
                      Container(
                        key: const Key('aufgabe-eskaliert-badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Abstaende.xs,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Farben.gefahr.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(KitRadien.chip),
                        ),
                        child: Text(
                          eskalationsRolle != null
                              ? 'Eskaliert ($eskalationsRolle)'
                              : 'Eskaliert',
                          style: const TextStyle(
                            color: Farben.gefahr,
                            fontSize: typoMetaFein,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        aufgabe.titel,
                        style: const TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoLabel,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      size: typoMikro,
                      color: Farben.akzent,
                    ),
                  ],
                ),
                if (aufgabe.ursache.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    aufgabe.ursache,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Farben.textSekundaer,
                      fontSize: typoMetaFein,
                    ),
                  ),
                ],
                if (aufgabe.folgeBeimIgnorieren.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Folge bei Ignorieren: ${aufgabe.folgeBeimIgnorieren}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Farben.textGedaempft,
                      fontSize: typoMetaFein,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
