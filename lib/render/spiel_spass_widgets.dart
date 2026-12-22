// Review 15 — Spielspass-HUD (Momentum, Rivalen-Rennen, Meilenstein) &
// einmalige Effekt-Schicht (PartikelRegen) mit Token-Konformitaet.

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/barrierefreiheit.dart';
import '../core/spiel_spass.dart';
import '../ui/effekte/effekte.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Kompaktes Telemetry-Band im Rollen-Dashboard fuer Serie, Multiplikator,
/// Rivalen-Vergleich und den naechsten Meilenstein (kein Tippen, DSH-06-sicher).
class MomentumStreifen extends StatelessWidget {
  final SpielMomentumSnapshot snapshot;

  const MomentumStreifen({super.key, required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final farbe = switch (snapshot.stufe) {
      MomentumStufe.hochphase => Farben.erfolgText,
      MomentumStufe.lauf => Farben.akzent,
      MomentumStufe.stabil => Farben.textSekundaer,
      MomentumStufe.unterDruck => Farben.warnung,
    };
    final rivalenFarbe =
        snapshot.fuehrtVorRivale ? Farben.erfolgText : Farben.warnung;
    final abstandText =
        formatGeld(snapshot.rivalenAbstand, mitVorzeichen: true);

    return Container(
      key: const Key('momentum-streifen'),
      margin:
          const EdgeInsets.fromLTRB(Abstaende.m, 0, Abstaende.m, Abstaende.xs),
      padding: const EdgeInsets.symmetric(
          horizontal: Abstaende.m, vertical: Abstaende.s),
      decoration: BoxDecoration(
        color: Farben.flaeche1,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: farbe.withValues(alpha: 0.4)),
      ),
      child: Wrap(
        spacing: Abstaende.s,
        runSpacing: Abstaende.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _Kapsel(
            key: const Key('momentum-stufe-badge'),
            farbe: farbe,
            icon: Icons.bolt,
            text: '${snapshot.stufeLabel} · ×${snapshot.multiplikator}',
          ),
          _Kapsel(
            key: const Key('momentum-ci-serie'),
            farbe:
                snapshot.ciGruenSerie > 0 ? Farben.erfolgText : Farben.gefahr,
            icon: Icons.verified_outlined,
            text: 'CI ${snapshot.ciGruenSerie}T',
          ),
          _Kapsel(
            key: const Key('momentum-rivale'),
            farbe: rivalenFarbe,
            icon: Icons.leaderboard_outlined,
            text:
                '#${snapshot.rivalenPlatz} ${snapshot.rivalenName} $abstandText',
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.flag_outlined,
                size: 13,
                color: Farben.textGedaempft,
              ),
              const SizedBox(width: Abstaende.xs),
              Flexible(
                child: Text(
                  snapshot.meilensteinHinweis,
                  key: const Key('momentum-meilenstein'),
                  softWrap: true,
                  style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoMetaFein,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Kapsel extends StatelessWidget {
  final Color farbe;
  final IconData icon;
  final String text;

  const _Kapsel({
    super.key,
    required this.farbe,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.s,
        vertical: Abstaende.xs,
      ),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(KitRadien.kreis),
        border: Border.all(color: farbe.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: farbe),
          const SizedBox(width: Abstaende.xs),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(
                color: farbe,
                fontSize: typoMetaFein,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ueberlagert die Shell einmalig mit [PartikelRegen], sobald [effektSeq]
/// hochgezaehlt wird, und blendet sich nach der Dauer sauber aus.
class SpielEffektSchicht extends StatefulWidget {
  final int effektSeq;
  final PartikelArt art;
  final bool animationenAn;

  const SpielEffektSchicht({
    super.key,
    required this.effektSeq,
    required this.art,
    required this.animationenAn,
  });

  @override
  State<SpielEffektSchicht> createState() => _SpielEffektSchichtState();
}

class _SpielEffektSchichtState extends State<SpielEffektSchicht> {
  late int _gezeigteSeq = widget.effektSeq;
  bool _aktiv = false;
  Timer? _ausblendTimer;

  @override
  void didUpdateWidget(SpielEffektSchicht oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.effektSeq > _gezeigteSeq) {
      _gezeigteSeq = widget.effektSeq;
      if (widget.animationenAn && !bewegungReduzieren.value) {
        _ausblendTimer?.cancel();
        _aktiv = true;
        _ausblendTimer = Timer(
          BewegungsDauer.gross + const Duration(milliseconds: 120),
          () {
            if (!mounted) return;
            setState(() => _aktiv = false);
          },
        );
      }
    }
  }

  @override
  void dispose() {
    _ausblendTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_aktiv || !widget.animationenAn) {
      return const SizedBox.shrink();
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: PartikelRegen(
          key: ValueKey('effekt-$_gezeigteSeq'),
          art: widget.art,
          anzahl: 90,
          dauer: BewegungsDauer.gross,
          animiert: widget.animationenAn,
        ),
      ),
    );
  }
}

/// Einmaliger Kamera-Wackel- und Vignette-Impuls bei schweren Huerden, ohne
/// [child] neu einzubinden oder im Ruhezustand Controller laufen zu lassen.
class KrisenWackelRahmen extends StatefulWidget {
  final int wackelSeq;
  final bool animationenAn;
  final Widget child;

  const KrisenWackelRahmen({
    super.key,
    required this.wackelSeq,
    required this.animationenAn,
    required this.child,
  });

  @override
  State<KrisenWackelRahmen> createState() => _KrisenWackelRahmenState();
}

class _KrisenWackelRahmenState extends State<KrisenWackelRahmen> {
  late int _gezeigteSeq = widget.wackelSeq;
  bool _aktiv = false;
  Timer? _ausTimer;

  @override
  void didUpdateWidget(KrisenWackelRahmen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wackelSeq > _gezeigteSeq) {
      _gezeigteSeq = widget.wackelSeq;
      if (widget.animationenAn && !bewegungReduzieren.value) {
        _ausTimer?.cancel();
        _aktiv = true;
        _ausTimer = Timer(
          wackelDauer + const Duration(milliseconds: 50),
          () {
            if (!mounted) return;
            setState(() => _aktiv = false);
          },
        );
      }
    }
  }

  @override
  void dispose() {
    _ausTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KameraEffekt(
      wackelt: _aktiv,
      vignette: _aktiv,
      vignetteStaerke: 0.25,
      animiert: widget.animationenAn,
      child: widget.child,
    );
  }
}
