// Reiter — die Reiterleiste (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Ansichten mit mehreren Unterbereichen (Werkzeug-Tabs, Kategorien) nutzen
//   heute `TabBar`/`Tab` aus Material. Der [Reiter] ist die Spiel-Variante:
//   gleiche Dichte wie die Werkzeug-Tabs im Bestand (Text + Unterstrich
//   fuer den aktiven Reiter), aber ohne Material-Kapselung.
//
// WARUM DER AKTIVE REITER EINEN UNTERSTRICH BEKOMMT
//   Farbe allein ist als Zustandsanzeige zu schwach (auch fuer Farbenblinde).
//   Ein Unterstrich markiert den aktiven Reiter zusaetzlich — redundante
//   Kodierung, die immer lesbar bleibt.
//
// KEINE LITERALE: Farben/Masse/Typo aus den Tokens.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Eine Reiterleiste.
class Reiter extends StatefulWidget {
  /// Die Beschriftungen der Reiter.
  final List<String> beschriftungen;

  /// Der Index des aktiven Reiters.
  final int aktiv;

  /// Wird mit dem Index eines angetippten Reiters gerufen.
  final ValueChanged<int>? onWechsel;

  /// VER-05: Optionaler Praefix fuer einen stabilen Key je Reiter
  /// (`$tabKeyPrefix-$index`) — damit Tests einzelne Reiter ansteuern
  /// koennen. null = kein zusaetzlicher Key (bisheriges Verhalten).
  final String? tabKeyPrefix;

  const Reiter({
    super.key,
    required this.beschriftungen,
    this.aktiv = 0,
    this.onWechsel,
    this.tabKeyPrefix,
  });

  @override
  State<Reiter> createState() => _ReiterState();
}

class _ReiterState extends State<Reiter> {
  late final ScrollController _controller;
  final List<GlobalKey> _keys = [];

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _syncKeys();
    _aktivenReiterNachziehen();
  }

  @override
  void didUpdateWidget(covariant Reiter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (oldWidget.aktiv != widget.aktiv ||
        oldWidget.beschriftungen.length != widget.beschriftungen.length) {
      _aktivenReiterNachziehen();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncKeys() {
    while (_keys.length < widget.beschriftungen.length) {
      _keys.add(GlobalKey());
    }
    if (_keys.length > widget.beschriftungen.length) {
      _keys.removeRange(widget.beschriftungen.length, _keys.length);
    }
  }

  void _aktivenReiterNachziehen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.aktiv < 0 || widget.aktiv >= _keys.length) return;
      final context = _keys[widget.aktiv].currentContext;
      if (context == null) return;
      // TAB-04: Bei schmalen 360-dp-Breiten bleiben fuenf Reiter horizontal
      // scrollbar; der aktive Reiter wird nach einem Programmwechsel sichtbar
      // nachgezogen statt irgendwo rechts ausserhalb zu stehen.
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: Duration.zero,
        curve: Curves.linear,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Farben.flaeche3,
        border: Border(
          bottom: BorderSide(color: Farben.rahmen.withValues(alpha: 0.75)),
        ),
      ),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Abstaende.xs),
        child: Row(
          children: [
            for (var i = 0; i < widget.beschriftungen.length; i++)
              _einzelReiter(i),
          ],
        ),
      ),
    );
  }

  Widget _einzelReiter(int i) {
    final istAktiv = i == widget.aktiv;
    final text = Text(
      widget.beschriftungen[i],
      style: TextStyle(
        color: istAktiv ? Farben.textPrimaer : Farben.textGedaempft,
        fontSize: Typo.mikro.groesse,
        fontWeight: istAktiv ? FontWeight.w700 : FontWeight.w500,
      ),
    );
    final inhalt = Container(
      key: _keys[i],
      margin: const EdgeInsets.symmetric(
        horizontal: Abstaende.xs / 2,
        vertical: Abstaende.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: istAktiv
            ? Farben.akzent.withValues(alpha: 0.14)
            : KitFarben.unsichtbar,
        borderRadius: BorderRadius.circular(KitRadien.chip),
        border: Border.all(
          color: istAktiv
              ? Farben.akzent.withValues(alpha: 0.55)
              : KitFarben.unsichtbar,
        ),
      ),
      child: text,
    );
    if (widget.onWechsel == null) return inhalt;
    final tipp = Semantics(
      button: true,
      selected: istAktiv,
      label: widget.beschriftungen[i],
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onWechsel!(i),
        child: inhalt,
      ),
    );
    // VER-05: Ein stabiler Key je Reiter, damit Tests einzelne Tabs
    // ansteuern koennen.
    if (widget.tabKeyPrefix == null) return tipp;
    return KeyedSubtree(
      key: Key('${widget.tabKeyPrefix}-$i'),
      child: tipp,
    );
  }
}
