// SpielTooltip — der eigene Hinweis (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Fachbegriffe (Sprint, Burndown, Tech-Debt) brauchen eine kurze Erklaerung
//   direkt am Wort — heute liefert das Material-`Tooltip` (System-Blase mit
//   fremder Anmutung). Der [SpielTooltip] zeigt dieselbe Information in der
//   Sprache des Spiels: dunkle Karte, feiner Rahmen, Akzentkante.
//
// WARUM EIN TAP-RUECKMELDUNGSPUNKT UND KEIN HOVER
//   Das Spiel laeuft auf Touch. Ein reines Hover-Tooltip waere auf dem Handy
//   unsichtbar. Der [SpielTooltip] oeffnet sich daher per Tippen — und
//   zusaetzlich per langem Druck, wie es Touch-Nutzer erwarten.
//
// KEINE LITERALE: Flaechen/Farben/Masse/Typo aus den Tokens.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Ein Hinweis, der sich per Tippen oeffnet.
class SpielTooltip extends StatefulWidget {
  /// Der sichtbare Inhalt (oft nur ein Icon).
  final Widget child;

  /// Der Hinweistext.
  final String hinweis;

  const SpielTooltip({super.key, required this.child, required this.hinweis});

  @override
  State<SpielTooltip> createState() => _SpielTooltipState();
}

class _SpielTooltipState extends State<SpielTooltip> {
  OverlayEntry? _eintrag;

  void _zeigen() {
    if (_eintrag != null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final position = box.localToGlobal(Offset.zero);
    final breite = box.size.width;

    _eintrag = OverlayEntry(
      builder: (context) => Positioned(
        left: position.dx,
        top: position.dy - Abstaende.xxl,
        child: Material(
          color: KitFarben.unsichtbar,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 220),
            transform: Matrix4.translationValues(
              -breite / 2,
              0,
              0,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: Abstaende.m,
              vertical: Abstaende.s,
            ),
            decoration: BoxDecoration(
              color: Farben.flaeche2,
              borderRadius: BorderRadius.circular(KitRadien.klein),
              border: Border.all(color: Farben.rahmenHoch),
              boxShadow: Tiefe.schwebend.schattenListe,
            ),
            child: Text(
              widget.hinweis,
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: Typo.mikro.groesse,
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_eintrag!);
    setState(() {});
  }

  void _verbergen() {
    _eintrag?.remove();
    _eintrag = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _eintrag?.remove();
    _eintrag = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _eintrag == null ? _zeigen() : _verbergen(),
      onLongPress: _zeigen,
      child: widget.child,
    );
  }
}
