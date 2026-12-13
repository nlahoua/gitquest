// Ticker — die Meldestufe (AAA-VIS-08, AAA-HUD-02).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel meldet staendig etwas: eine neue Nachricht, ein eingehender
//   Auftrag, ein erledigter Tag. Ohne eine gemeinsame MELDESTUFE wirkt jede
//   Meldung anders — mal gross, mal klein, mal farbig, mal nicht. Der
//   [Ticker] ist die ruhige, immer gleich gebaute Zeile fuer "es gibt Neues".
//
// AAA-HUD-02: MELDESTUFEN
//   Eine Meldung hat eine STUFE (info/erfolg/warnung/gefahr). Die Stufe
//   bestimmt den Farbpunkt und die Akzentfarbe — nicht der Zufall. So lernt
//   der Spieler: gruen = gut, amber = achtgeben, rot = handeln.
//
// WARUM EIN LAUFENDER PUNKT ALS OPTION
//   Ein Live-Ticker ("laeuft gerade") braucht ein kleines Signal. [laufend]
//   blendet einen pulsierenden Punkt ein, der ueber den Bewegungs-Schalter
//   gesteuert wird.
//
// KEINE LITERALE: Farben aus [Farben], Abstaende/Typo aus den Tokens.

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Die Meldestufe eines [Ticker]s / [Toast]s.
enum Meldestufe {
  /// Neutrale Information (Akzent).
  info,

  /// Etwas ist gelungen (Erfolg).
  erfolg,

  /// Achtgeben (Warnung).
  warnung,

  /// Handeln noetig (Gefahr).
  gefahr,
}

/// Bildet eine [Meldestufe] auf ihre Rollenfarbe ab.
Color meldestufenFarbe(Meldestufe stufe) {
  switch (stufe) {
    case Meldestufe.info:
      return Farben.akzent;
    case Meldestufe.erfolg:
      return Farben.erfolg;
    case Meldestufe.warnung:
      return Farben.warnung;
    case Meldestufe.gefahr:
      return Farben.gefahr;
  }
}

/// Eine Meldestufen-Zeile.
class Ticker extends StatelessWidget {
  /// Der Meldetext.
  final String text;

  /// Die Stufe (steuert Farbe).
  final Meldestufe stufe;

  /// Ein optionales Icon rechts.
  final IconData? icon;

  /// Zeigt einen laufenden (pulsierenden) Punkt, wenn true.
  final bool laufend;

  /// Optionaler Tap.
  final VoidCallback? onTap;

  const Ticker({
    super.key,
    required this.text,
    this.stufe = Meldestufe.info,
    this.icon,
    this.laufend = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final farbe = meldestufenFarbe(stufe);
    final zeile = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(KitRadien.klein),
        border: Border(left: BorderSide(color: farbe, width: 3)),
      ),
      child: Row(
        children: [
          _Punkt(farbe: farbe, laufend: laufend),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: Typo.label.groesse,
              ),
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: Abstaende.s),
            Icon(icon, size: Typo.text.groesse, color: farbe),
          ],
        ],
      ),
    );
    if (onTap == null) return zeile;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: zeile,
    );
  }
}

/// Der kleine Punk[kt] links — optional pulsierend.
class _Punkt extends StatelessWidget {
  final Color farbe;
  final bool laufend;

  const _Punkt({required this.farbe, required this.laufend});

  @override
  Widget build(BuildContext context) {
    final punkt = Container(
      width: Abstaende.s,
      height: Abstaende.s,
      decoration: BoxDecoration(color: farbe, shape: BoxShape.circle),
    );
    if (!laufend) return punkt;
    // Bei reduzierter Bewegung bleibt der Punkt ruhig (kein Pulsieren).
    if (bewegungReduzieren.value) {
      return Container(
        width: Abstaende.s,
        height: Abstaende.s,
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1.0),
      duration: BewegungsDauer.gross,
      curve: BewegungsKurve.standard,
      builder: (context, wert, _) => Container(
        width: Abstaende.s,
        height: Abstaende.s,
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: wert),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
