// Interaktive 2.5D-Branchen-Campus-Ansicht (Stufe 1–3, ADR-009a).
//
// AV-03-Konvention: Nur [CampusVorschauBanner] und [Campus3dAnsicht] sind
// öffentlich; beide werden in `rollen_dashboard.dart` gebaut. Alle übrigen
// Hilfs-Widgets bleiben privat (`_...`).
//
// Token-Regel: ausschließlich Farben.*, GrafikFarben.*, typo*, Radien.*,
// KitRadien.*, Abstaende.* und BewegungsDauer.*. Keine Roh-EUR-Strings.

import 'package:flutter/material.dart';

import '../core/barrierefreiheit.dart';
import '../core/campus_katalog.dart';
import '../core/campus_lagebild.dart';
import '../core/investitionen.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'campus_diegetik_painter.dart';

/// Kompaktes Live-Vorschau-Banner im Rollen-Dashboard-Kopf (Büro-Tab).
class CampusVorschauBanner extends StatelessWidget {
  final CampusSnapshot snapshot;
  final Widget? fallback;

  const CampusVorschauBanner({
    super.key,
    required this.snapshot,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final akzent = campusBranchenAkzent(snapshot.projektart);
    final hatWarnung = snapshot.gestoerteAnzahl > 0;
    final gesamt = snapshot.gewerke.length;

    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: CampusHintergrundPainter(projektart: snapshot.projektart),
        ),
        Image.asset(
          CampusKatalog.assetPfadFuer(snapshot.projektart),
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) =>
              fallback ??
              CustomPaint(
                painter: CampusFallbackDioramaPainter(snapshot: snapshot),
              ),
        ),
        IgnorePointer(
          child: CustomPaint(
            painter: CampusDiegetikPainter(
              snapshot: snapshot,
              phase: 0.32,
              kompakt: true,
            ),
          ),
        ),
        // Sanfter Verlauf unten für kontrastreiche Lesbarkeit der Badges
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: Abstaende.xxxl,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Farben.flaeche0.withValues(alpha: 0.0),
                    Farben.flaeche0.withValues(alpha: 0.86),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Branchen-Badge oben links
        Positioned(
          left: Abstaende.s,
          top: Abstaende.xs + 2,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Abstaende.s,
                vertical: Abstaende.xs - 1,
              ),
              decoration: BoxDecoration(
                color: Farben.flaeche0.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(KitRadien.chip),
                border: Border.all(color: akzent.withValues(alpha: 0.55)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    campusSymbolFuer(switch (snapshot.projektart.name) {
                      'maschine' => 'precision',
                      'anlage' => 'factory',
                      'medizinprodukt' => 'medical',
                      _ => 'code',
                    }),
                    size: typoMikro,
                    color: akzent,
                  ),
                  const SizedBox(width: Abstaende.xs),
                  Text(
                    snapshot.titel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Interaktions-Pill unten rechts
        Positioned(
          right: Abstaende.s,
          bottom: Abstaende.s,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Abstaende.s + 2,
                vertical: Abstaende.xs,
              ),
              decoration: BoxDecoration(
                color: Farben.flaeche0.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(Radien.voll),
                border: Border.all(
                  color: hatWarnung ? Farben.gefahr : akzent,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (hatWarnung ? Farben.gefahr : akzent)
                        .withValues(alpha: 0.28),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: hatWarnung ? Farben.gefahr : Farben.erfolgText,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: Abstaende.xs + 1),
                  Text(
                    '3D-Campus · ${snapshot.aktiveAnzahl}/$gesamt aktiv',
                    style: const TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: Abstaende.xs),
                  Icon(
                    Icons.open_in_full_rounded,
                    size: typoMikro,
                    color: akzent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Vollständige interaktive 2.5D-Campus-Ansicht mit 3-Stufen-HUD und ESG-Ausbau.
class Campus3dAnsicht extends StatefulWidget {
  final CampusSnapshot snapshot;
  final double verfuegbaresKapital;
  final bool animiert;
  final ValueChanged<CampusZielArt>? onZielGewaehlt;
  final ValueChanged<Investition>? onInvestieren;

  const Campus3dAnsicht({
    super.key = const Key('campus-3d-ansicht'),
    required this.snapshot,
    this.verfuegbaresKapital = 0,
    this.animiert = true,
    this.onZielGewaehlt,
    this.onInvestieren,
  });

  @override
  State<Campus3dAnsicht> createState() => _Campus3dAnsichtState();
}

class _Campus3dAnsichtState extends State<Campus3dAnsicht>
    with SingleTickerProviderStateMixin {
  final TransformationController _transform = TransformationController();
  late final AnimationController _ticker;
  GewerkKategorie? _filter;
  String? _ausgewaehltId;
  double _zoom = 1.0;

  bool get _sollAnimieren => widget.animiert && !bewegungReduzieren.value;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _transform.addListener(_onTransformGeaendert);
    bewegungReduzieren.addListener(_syncAnimation);
    _waehleStandardGewerk();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant Campus3dAnsicht oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshot.projektart != widget.snapshot.projektart) {
      _filter = null;
      _zoomSetzen(1.0);
      _waehleStandardGewerk();
    } else if (_ausgewaehltId != null &&
        !widget.snapshot.gewerke.any((g) => g.gewerk.id == _ausgewaehltId)) {
      _waehleStandardGewerk();
    }
    if (oldWidget.animiert != widget.animiert) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (!mounted) return;
    if (_sollAnimieren) {
      if (!_ticker.isAnimating) _ticker.repeat();
    } else {
      _ticker.stop();
      _ticker.value = 0.35;
    }
  }

  void _waehleStandardGewerk() {
    final list = widget.snapshot.gewerke;
    if (list.isEmpty) {
      _ausgewaehltId = null;
      return;
    }
    final warn = list.where((g) => g.diegetikWarnung).toList();
    if (warn.isNotEmpty) {
      _ausgewaehltId = warn.first.gewerk.id;
      return;
    }
    final kern =
        list.where((g) => g.gewerk.kategorie == GewerkKategorie.kern).toList();
    _ausgewaehltId =
        kern.isNotEmpty ? kern.first.gewerk.id : list.first.gewerk.id;
  }

  void _onTransformGeaendert() {
    final scale = _transform.value.getMaxScaleOnAxis();
    if ((scale - _zoom).abs() > 0.04 && mounted) {
      setState(() => _zoom = scale);
    }
  }

  void _zoomSetzen(double ziel) {
    final clamped = ziel.clamp(1.0, 2.6);
    if (clamped <= 1.01) {
      _transform.value = Matrix4.identity();
    } else {
      final aktuell = _transform.value.getMaxScaleOnAxis();
      final faktor = aktuell > 0 ? clamped / aktuell : clamped;
      final m = _transform.value.clone();
      m.multiply(Matrix4.diagonal3Values(faktor, faktor, 1.0));
      _transform.value = m;
    }
    if (mounted) {
      setState(() => _zoom = clamped);
    }
  }

  @override
  void dispose() {
    bewegungReduzieren.removeListener(_syncAnimation);
    _transform.removeListener(_onTransformGeaendert);
    _transform.dispose();
    _ticker.dispose();
    super.dispose();
  }

  List<GewerkSnapshot> get _gefilterteGewerke {
    final f = _filter;
    if (f == null) return widget.snapshot.gewerke;
    return widget.snapshot.gewerke
        .where((g) => g.gewerk.kategorie == f)
        .toList();
  }

  GewerkSnapshot? get _ausgewaehltesGewerk {
    final id = _ausgewaehltId;
    if (id == null) return null;
    for (final g in widget.snapshot.gewerke) {
      if (g.gewerk.id == id) return g;
    }
    return null;
  }

  void _gewerkWaehlen(String id) {
    setState(() {
      _ausgewaehltId = _ausgewaehltId == id ? null : id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final snap = widget.snapshot;
    final akzent = campusBranchenAkzent(snap.projektart);
    final sichtbar = _gefilterteGewerke;
    final ausgewaehlt = _ausgewaehltesGewerk;

    return LayoutBuilder(
      builder: (context, constraints) {
        final breit = constraints.maxWidth >= 780;
        final sehrSchmal = constraints.maxWidth < 420;

        final buehne = _baueBuehne(
          snap: snap,
          akzent: akzent,
          sichtbar: sichtbar,
        );

        final chipLeiste = _baueSchnellwahlLeiste(
          sichtbar: sichtbar,
          akzent: akzent,
        );

        final kpiKarte = ausgewaehlt == null
            ? null
            : _CampusKpiKarte(
                snapshot: ausgewaehlt,
                akzent: akzent,
                verfuegbaresKapital: widget.verfuegbaresKapital,
                onSchliessen: () => setState(() => _ausgewaehltId = null),
                onZielGewaehlt: widget.onZielGewaehlt,
                onInvestieren: widget.onInvestieren,
              );

        return Container(
          color: Farben.flaeche0,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              sehrSchmal ? Abstaende.s : Abstaende.m,
              Abstaende.s,
              sehrSchmal ? Abstaende.s : Abstaende.m,
              Abstaende.l,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _baueKopfzeile(snap: snap, akzent: akzent),
                const SizedBox(height: Abstaende.s),
                _baueSteuerLeiste(akzent: akzent),
                const SizedBox(height: Abstaende.s),
                if (breit && kpiKarte != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            buehne,
                            const SizedBox(height: Abstaende.s),
                            chipLeiste,
                          ],
                        ),
                      ),
                      const SizedBox(width: Abstaende.m),
                      SizedBox(
                        width: 310,
                        child: kpiKarte,
                      ),
                    ],
                  )
                else ...[
                  buehne,
                  const SizedBox(height: Abstaende.s),
                  chipLeiste,
                  if (kpiKarte != null) ...[
                    const SizedBox(height: Abstaende.s),
                    kpiKarte,
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _baueKopfzeile({
    required CampusSnapshot snap,
    required Color akzent,
  }) {
    final gesamt = snap.gewerke.length;
    return Wrap(
      spacing: Abstaende.s,
      runSpacing: Abstaende.xs,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              snap.titel,
              style: const TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoText,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              snap.untertitel,
              style: const TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoMetaFein,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: Abstaende.xs,
          runSpacing: Abstaende.xs,
          children: [
            _CampusStatusPill(
              icon: Icons.check_circle_outline_rounded,
              text: 'Aktiv ${snap.aktiveAnzahl}/$gesamt',
              farbe: Farben.erfolgText,
            ),
            if (snap.gestoerteAnzahl > 0)
              _CampusStatusPill(
                icon: Icons.warning_amber_rounded,
                text: '${snap.gestoerteAnzahl} Störung',
                farbe: Farben.gefahr,
              ),
            _CampusStatusPill(
              icon: Icons.eco_rounded,
              text: snap.esgAktiv ? 'ESG aktiv' : 'ESG offen',
              farbe: snap.esgAktiv ? Farben.erfolgText : akzent,
            ),
          ],
        ),
      ],
    );
  }

  Widget _baueSteuerLeiste({required Color akzent}) {
    return Wrap(
      spacing: Abstaende.xs,
      runSpacing: Abstaende.xs,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Wrap(
          spacing: Abstaende.xs,
          runSpacing: Abstaende.xs,
          children: [
            _CampusFilterChip(
              key: const Key('campus-filter-alle'),
              label: 'Alle',
              aktiv: _filter == null,
              akzent: akzent,
              onTap: () => setState(() => _filter = null),
            ),
            _CampusFilterChip(
              key: const Key('campus-filter-kern'),
              label: 'Kern',
              aktiv: _filter == GewerkKategorie.kern,
              akzent: akzent,
              onTap: () => setState(() => _filter = GewerkKategorie.kern),
            ),
            _CampusFilterChip(
              key: const Key('campus-filter-rueckgrat'),
              label: 'Rückgrat',
              aktiv: _filter == GewerkKategorie.rueckgrat,
              akzent: akzent,
              onTap: () => setState(() => _filter = GewerkKategorie.rueckgrat),
            ),
            _CampusFilterChip(
              key: const Key('campus-filter-esg'),
              label: 'ESG',
              aktiv: _filter == GewerkKategorie.nachhaltigkeit,
              akzent: Farben.erfolgText,
              onTap: () =>
                  setState(() => _filter = GewerkKategorie.nachhaltigkeit),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CampusZoomKnopf(
              key: const Key('campus-zoom-minus'),
              icon: Icons.remove_rounded,
              tooltip: 'Herauszoomen',
              onTap: _zoom > 1.01 ? () => _zoomSetzen(_zoom - 0.35) : null,
            ),
            const SizedBox(width: Abstaende.xs),
            _CampusZoomKnopf(
              key: const Key('campus-zoom-reset'),
              label: '${(_zoom * 100).round()} %',
              tooltip: 'Zoom zurücksetzen',
              onTap: () => _zoomSetzen(1.0),
            ),
            const SizedBox(width: Abstaende.xs),
            _CampusZoomKnopf(
              key: const Key('campus-zoom-plus'),
              icon: Icons.add_rounded,
              tooltip: 'Hineinzoomen',
              onTap: _zoom < 2.55 ? () => _zoomSetzen(_zoom + 0.35) : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _baueBuehne({
    required CampusSnapshot snap,
    required Color akzent,
    required List<GewerkSnapshot> sichtbar,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Farben.flaeche0,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: akzent.withValues(alpha: 0.35)),
        boxShadow: Tiefe.karte.schattenListe,
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: LayoutBuilder(
          builder: (ctx, box) {
            final kompaktPins = box.maxWidth < 560 && _zoom < 1.35;
            return InteractiveViewer(
              transformationController: _transform,
              minScale: 1.0,
              maxScale: 2.6,
              boundaryMargin: const EdgeInsets.all(Abstaende.xxl),
              child: SizedBox(
                width: box.maxWidth,
                height: box.maxHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: CampusHintergrundPainter(
                              projektart: snap.projektart,
                            ),
                          ),
                          Image.asset(
                            CampusKatalog.assetPfadFuer(snap.projektart),
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                            errorBuilder: (_, __, ___) => CustomPaint(
                              painter: CampusFallbackDioramaPainter(
                                snapshot: snap,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _ticker,
                        builder: (_, __) => CustomPaint(
                          painter: CampusDiegetikPainter(
                            snapshot: snap,
                            ausgewaehltId: _ausgewaehltId,
                            phase: _sollAnimieren ? _ticker.value : 0.35,
                          ),
                        ),
                      ),
                    ),
                    for (final s in sichtbar)
                      Positioned(
                        left: (s.gewerk.ankerU * box.maxWidth -
                                (kompaktPins ? 22.0 : 54.0))
                            .clamp(0.0, (box.maxWidth - 44.0).clamp(0.0, 9999)),
                        top: (s.gewerk.ankerV * box.maxHeight - 22.0).clamp(
                            0.0, (box.maxHeight - 44.0).clamp(0.0, 9999)),
                        child: _CampusPin(
                          key: Key('campus-pin-${s.gewerk.id}'),
                          snapshot: s,
                          akzent: akzent,
                          ausgewaehlt: _ausgewaehltId == s.gewerk.id,
                          kompakt: kompaktPins,
                          onTap: () => _gewerkWaehlen(s.gewerk.id),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _baueSchnellwahlLeiste({
    required List<GewerkSnapshot> sichtbar,
    required Color akzent,
  }) {
    return SizedBox(
      height: 38,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < sichtbar.length; i++) ...[
              if (i > 0) const SizedBox(width: Abstaende.xs),
              Builder(
                builder: (_) {
                  final s = sichtbar[i];
                  final aktiv = _ausgewaehltId == s.gewerk.id;
                  final ampelFarbe = campusAmpelFarbe(s.ampel);
                  return Semantics(
                    button: true,
                    selected: aktiv,
                    label: '${s.gewerk.titel}, ${s.bauStatus.bezeichnung}',
                    child: InkWell(
                      key: Key('campus-chip-${s.gewerk.id}'),
                      borderRadius: BorderRadius.circular(KitRadien.chip),
                      onTap: () => _gewerkWaehlen(s.gewerk.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Abstaende.s,
                          vertical: Abstaende.xs,
                        ),
                        decoration: BoxDecoration(
                          color: aktiv
                              ? akzent.withValues(alpha: 0.20)
                              : Farben.flaeche2,
                          borderRadius: BorderRadius.circular(KitRadien.chip),
                          border: Border.all(
                            color: aktiv ? akzent : Farben.rahmenKarte,
                            width: aktiv ? 1.4 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: ampelFarbe,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: Abstaende.xs),
                            Text(
                              s.gewerk.kurzname,
                              style: TextStyle(
                                color: aktiv
                                    ? Farben.textPrimaer
                                    : Farben.textSekundaer,
                                fontSize: typoMetaFein,
                                fontWeight:
                                    aktiv ? FontWeight.w700 : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CampusPin extends StatelessWidget {
  final GewerkSnapshot snapshot;
  final Color akzent;
  final bool ausgewaehlt;
  final bool kompakt;
  final VoidCallback onTap;

  const _CampusPin({
    super.key,
    required this.snapshot,
    required this.akzent,
    required this.ausgewaehlt,
    required this.kompakt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final g = snapshot.gewerk;
    final ampelFarbe = campusAmpelFarbe(snapshot.ampel);
    final rahmen = ausgewaehlt
        ? akzent
        : snapshot.diegetikWarnung
            ? Farben.gefahr
            : ampelFarbe.withValues(alpha: 0.80);
    final deckkraft =
        snapshot.bauStatus == GewerkBauStatus.geplant && !ausgewaehlt
            ? 0.72
            : 1.0;

    return Semantics(
      button: true,
      selected: ausgewaehlt,
      label: '${g.titel}, Status ${snapshot.bauStatus.bezeichnung}',
      child: Opacity(
        opacity: deckkraft,
        child: Material(
          color: Farben.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(Radien.voll),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Center(
                child: kompakt
                    ? Container(
                        width: ausgewaehlt ? 34 : 30,
                        height: ausgewaehlt ? 34 : 30,
                        decoration: BoxDecoration(
                          color: Farben.flaeche0.withValues(alpha: 0.90),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: rahmen,
                            width: ausgewaehlt ? 2.2 : 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: rahmen.withValues(alpha: 0.45),
                              blurRadius: ausgewaehlt ? 10 : 6,
                            ),
                          ],
                        ),
                        child: Icon(
                          campusSymbolFuer(g.symbolKey),
                          size: typoLabel + 2,
                          color: ausgewaehlt ? akzent : ampelFarbe,
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Abstaende.s,
                          vertical: Abstaende.xs,
                        ),
                        decoration: BoxDecoration(
                          color: Farben.flaeche0.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(Radien.voll),
                          border: Border.all(
                            color: rahmen,
                            width: ausgewaehlt ? 2.0 : 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Farben.flaeche0.withValues(alpha: 0.65),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              campusSymbolFuer(g.symbolKey),
                              size: typoMikro,
                              color: ausgewaehlt ? akzent : ampelFarbe,
                            ),
                            const SizedBox(width: Abstaende.xs),
                            Text(
                              g.kurzname,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Farben.textPrimaer,
                                fontSize: typoMetaFein,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: Abstaende.xs),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: ampelFarbe,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CampusKpiKarte extends StatelessWidget {
  final GewerkSnapshot snapshot;
  final Color akzent;
  final double verfuegbaresKapital;
  final VoidCallback onSchliessen;
  final ValueChanged<CampusZielArt>? onZielGewaehlt;
  final ValueChanged<Investition>? onInvestieren;

  const _CampusKpiKarte({
    required this.snapshot,
    required this.akzent,
    required this.verfuegbaresKapital,
    required this.onSchliessen,
    this.onZielGewaehlt,
    this.onInvestieren,
  });

  @override
  Widget build(BuildContext context) {
    final g = snapshot.gewerk;
    final esgInv = snapshot.esgInvestition;
    final esgBezahlbar = esgInv != null && verfuegbaresKapital >= esgInv.kosten;

    return Container(
      key: const Key('campus-kpi-karte'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Farben.flaeche2, Farben.flaeche1],
        ),
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: akzent.withValues(alpha: 0.45)),
        boxShadow: Tiefe.karte.schattenListe,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(Abstaende.s),
                decoration: BoxDecoration(
                  color: akzent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(KitRadien.klein),
                ),
                child: Icon(
                  campusSymbolFuer(g.symbolKey),
                  size: typoUeberschrift,
                  color: akzent,
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.titel,
                      style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoTextKlein,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: Abstaende.xs),
                    Wrap(
                      spacing: Abstaende.xs,
                      runSpacing: Abstaende.xs,
                      children: [
                        _CampusStatusPill(
                          text: g.kategorie.bezeichnung,
                          farbe: akzent,
                        ),
                        _CampusStatusPill(
                          text: snapshot.bauStatus.bezeichnung,
                          farbe: campusAmpelFarbe(snapshot.ampel),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('campus-kpi-schliessen'),
                tooltip: 'KPI-Karte schließen',
                icon: const Icon(
                  Icons.close_rounded,
                  size: typoUeberschrift,
                  color: Farben.textSekundaer,
                ),
                onPressed: onSchliessen,
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          Row(
            children: [
              Expanded(
                child: Text(
                  g.beschreibung,
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoMetaFein,
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              RisikoAmpelBadge(stufe: snapshot.ampel, kompakt: true),
            ],
          ),
          const SizedBox(height: Abstaende.m),
          const Text(
            'Basis-Kennzahlen',
            style: TextStyle(
              color: Farben.textGedaempft,
              fontSize: typoMetaFein,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Abstaende.xs),
          LayoutBuilder(
            builder: (_, box) {
              final breite = box.maxWidth >= 250
                  ? (box.maxWidth - Abstaende.s) / 2
                  : box.maxWidth;
              return Wrap(
                spacing: Abstaende.s,
                runSpacing: Abstaende.s,
                children: [
                  SizedBox(
                    width: breite,
                    child: _CampusKpiZelle(
                      label: 'Auslastung',
                      wert: '${snapshot.auslastungProzent} %',
                    ),
                  ),
                  SizedBox(
                    width: breite,
                    child: _CampusKpiZelle(
                      label: 'Zeitplan-Delta',
                      wert: snapshot.zeitplanDeltaText,
                    ),
                  ),
                  SizedBox(
                    width: breite,
                    child: _CampusKpiZelle(
                      label: 'Störungen',
                      wert: snapshot.stoerungenText,
                      warnung: snapshot.diegetikWarnung,
                    ),
                  ),
                  SizedBox(
                    width: breite,
                    child: _CampusKpiZelle(
                      label: 'Fluktuation',
                      wert: snapshot.fluktuationText,
                    ),
                  ),
                ],
              );
            },
          ),
          if (snapshot.branchenKpis.isNotEmpty) ...[
            const SizedBox(height: Abstaende.m),
            const Text(
              'Branchen-Kennzahlen',
              style: TextStyle(
                color: Farben.textGedaempft,
                fontSize: typoMetaFein,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: Abstaende.xs),
            for (final z in snapshot.branchenKpis)
              Padding(
                padding: const EdgeInsets.only(bottom: Abstaende.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        z.label,
                        style: const TextStyle(
                          color: Farben.textSekundaer,
                          fontSize: typoMetaFein,
                        ),
                      ),
                    ),
                    const SizedBox(width: Abstaende.s),
                    Text(
                      z.wert,
                      style: TextStyle(
                        color: z.hervorgehoben ? akzent : Farben.textPrimaer,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (esgInv != null) ...[
            const SizedBox(height: Abstaende.s),
            if (snapshot.esgBereitsAktiv)
              Container(
                key: const Key('campus-esg-aktiv-badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: Abstaende.s,
                  vertical: Abstaende.s,
                ),
                decoration: BoxDecoration(
                  color: Farben.erfolg.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(KitRadien.klein),
                  border: Border.all(
                    color: Farben.erfolgText.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.eco_rounded,
                      size: typoTextKlein,
                      color: Farben.erfolgText,
                    ),
                    const SizedBox(width: Abstaende.xs),
                    Expanded(
                      child: Text(
                        'ESG-Gewerk aktiv · ${esgInv.wirkungSatz}',
                        style: const TextStyle(
                          color: Farben.erfolgText,
                          fontSize: typoMetaFein,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (onInvestieren != null)
              SpielKnopf(
                key: const Key('campus-esg-investieren-knopf'),
                beschriftung: esgBezahlbar
                    ? 'ESG ausbauen (${formatGeld(esgInv.kosten)})'
                    : 'Zu wenig Kapital (${formatGeld(esgInv.kosten)})',
                rolle: KnopfRolle.primaer,
                onDruck: esgBezahlbar ? () => onInvestieren!(esgInv) : null,
              ),
          ],
          const SizedBox(height: Abstaende.s),
          SpielKnopf(
            key: const Key('campus-gewerk-ziel-knopf'),
            beschriftung: g.zielLabel,
            rolle: esgInv != null && !snapshot.esgBereitsAktiv
                ? KnopfRolle.sekundaer
                : KnopfRolle.primaer,
            onDruck: onZielGewaehlt == null
                ? null
                : () => onZielGewaehlt!(g.zielArt),
          ),
        ],
      ),
    );
  }
}

class _CampusKpiZelle extends StatelessWidget {
  final String label;
  final String wert;
  final bool warnung;

  const _CampusKpiZelle({
    required this.label,
    required this.wert,
    this.warnung = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Abstaende.s),
      decoration: BoxDecoration(
        color: Farben.flaeche0.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(KitRadien.klein),
        border: Border.all(
          color:
              warnung ? Farben.gefahr.withValues(alpha: 0.65) : Farben.rahmen,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Farben.textGedaempft,
              fontSize: typoMetaFein,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            wert,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: warnung ? Farben.gefahr : Farben.textPrimaer,
              fontSize: typoMikro,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CampusStatusPill extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color farbe;

  const _CampusStatusPill({
    this.icon,
    required this.text,
    required this.farbe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.s,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(KitRadien.chip),
        border: Border.all(color: farbe.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: typoMetaFein, color: farbe),
            const SizedBox(width: Abstaende.xs),
          ],
          Text(
            text,
            style: TextStyle(
              color: farbe,
              fontSize: typoMetaFein,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CampusFilterChip extends StatelessWidget {
  final String label;
  final bool aktiv;
  final Color akzent;
  final VoidCallback onTap;

  const _CampusFilterChip({
    super.key,
    required this.label,
    required this.aktiv,
    required this.akzent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: aktiv,
      label: 'Filter $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(Radien.voll),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Abstaende.s + 2,
            vertical: Abstaende.xs + 1,
          ),
          decoration: BoxDecoration(
            color: aktiv ? akzent.withValues(alpha: 0.20) : Farben.flaeche2,
            borderRadius: BorderRadius.circular(Radien.voll),
            border: Border.all(color: aktiv ? akzent : Farben.rahmenKarte),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: aktiv ? Farben.textPrimaer : Farben.textSekundaer,
              fontSize: typoMetaFein,
              fontWeight: aktiv ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _CampusZoomKnopf extends StatelessWidget {
  final IconData? icon;
  final String? label;
  final String tooltip;
  final VoidCallback? onTap;

  const _CampusZoomKnopf({
    super.key,
    this.icon,
    this.label,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final aktiv = onTap != null;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(KitRadien.chip),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Abstaende.s,
            vertical: Abstaende.xs,
          ),
          decoration: BoxDecoration(
            color: Farben.flaeche2,
            borderRadius: BorderRadius.circular(KitRadien.chip),
            border: Border.all(
              color: aktiv ? Farben.rahmenKarte : Farben.rahmen,
            ),
          ),
          child: icon != null
              ? Icon(
                  icon,
                  size: typoTextKlein,
                  color: aktiv ? Farben.textPrimaer : Farben.textGedaempft,
                )
              : Text(
                  label ?? '',
                  style: TextStyle(
                    color: aktiv ? Farben.textPrimaer : Farben.textGedaempft,
                    fontSize: typoMetaFein,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
