// SpielKnopf — der eigene Knopf des Spiels (AAA-VIS-08, AAA-MOT-03).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel baut seine Knoepfe heute aus Material (`TextButton`,
//   `ElevatedButton`, `IconButton`). Deren Anmutung (Ripple, Hoehe,
//   Standardradius, Schrift) ist Googles Design, nicht das unsere — ein
//   Knopf sieht dann aus wie in einer fremden App. Dieses Kit gibt dem
//   Spiel EIGENE Knoepfe, damit "Commit & Co." durchgaengig gleich wirkt.
//
// WARUM DREI ROLLEN (primaer/sekundaer/gefahr)
//   Der Bestand kennt genau drei Knopf-Absichten: die Hauptaktion (gefuellt,
//   Akzentblau), die Neben-/Abbruchaktion (nur Text/Rahmen) und die
//   gefaehrliche Aktion (Abbruch/Kuendigung, Rot). Drei Rollen decken das
//   ab — mehr waeren nur Schattierungen ohne eigene Bedeutung.
//
// ABC-MOT-03: DRUCK-SKALIERUNG UND HAPTIK
//   Ein Knopf, der beim Druecken nur den Zustand wechselt, fuehlt sich tot
//   an. Er skaliert daher auf 96 % herunter (Dauer: [BewegungsDauer.quittung]
//   = 90 ms, die Quittungsstufe des Systems) und loest die zentrale Haptik
//   aus — ueber [FeedbackKanal], NICHT direkt `HapticFeedback`, damit die
//   Logik nichts von der Plattform weiss und der Test stillpruefbar bleibt.
//
// TIPPZIEL: MINDESTENS 44 dp
//   Eine Fingerspitze trifft rund 44 dp sicher. Der Knopf erzwingt diese
//   Hoehe, egal wie klein der Inhalt ist — ein zu kleiner Knopf ist ein
//   Bedienfehler, kein Stil.
//
// KEINE LITERALE
//   Farben, Abstaende, Radien, Typo und Dauer kommen ausschliesslich aus
//   `lib/ui/tokens/`. Hier steht kein `Color(0x…)`, kein `Colors.*` und
//   keine nackte Schriftgroesse.

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../../core/feedback_kanal.dart';
import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Die Absicht (Rolle) eines [SpielKnopf]es.
enum KnopfRolle {
  /// Gefuellte Hauptaktion (Akzentfarbe).
  primaer,

  /// Neben-/Abbruchaktion (nur Rahmen und Text).
  sekundaer,

  /// Tertiäre Aktion (nur Text, kein Rahmen, transparenter Hintergrund).
  tertiaer,

  /// Gefaehrliche Aktion (Rot).
  gefahr,
}

/// Der eigene Knopf des Spiels.
///
/// [beschriftung] ist Pflicht; [icon] optional links daneben. [onDruck]
/// darf null sein — dann wirkt der Knopf deaktiviert.
///
/// DREI FORMEN (Welle 9, additiv):
///   * Standard  — [SpielKnopf] wie bisher (Mindesthoehe 44, Mindestbreite
///                 ergibt sich aus dem Inhalt, Aussenabstand [Abstaende.l]).
///   * [SpielKnopf.kompakt] — fuer ENGE Slots (AlertDialog-actions,
///                 Zwei-Knopf-Reihen). Erzwingt KEINE Mindestbreite,
///                 ellipsiert den Text und haelt dennoch die 44-dp-Hoehe.
///   * [SpielKnopf.icon] — NUR ein Icon (Zahnrad, Zurueck, Schliessen,
///                 Takt). Die Beschriftung lebt als [beschriftung] nur fuer
///                 den Screenreader (Semantik) — sichtbar ist das Icon.
/// Alle drei Formen halten die Tippziel-Regel von 44 dp Hoehe.
class SpielKnopf extends StatefulWidget {
  /// Der sichtbare Text.
  final String beschriftung;

  /// Ein optionales Icon links vom Text.
  final IconData? icon;

  /// Die Absicht — steuert Farbe und Fuellung.
  final KnopfRolle rolle;

  /// Der Ausloeser. Null = deaktiviert.
  final VoidCallback? onDruck;

  /// Der Kanal fuer die Haptik. Default: null = kein Feedback (der Test
  /// setzt hier ein zaehlendes Doppel ein, siehe komponenten_kit_test).
  final FeedbackKanal? feedback;

  /// Die Mindesthoehe des Tippziels. Bewusst 44 dp als Untergrenze.
  final double mindestHoehe;

  /// Die Mindestbreite des Tippziels.
  ///
  /// WARUM DAS FELD (Welle 9, additiv): Die Standardform erzwingt 44 dp
  /// Mindestbreite (Tippziel-Regel). Die kompakte Form setzt sie auf 0,
  /// damit sie in einen sehr schmalen Slot passt — die HOEHE bleibt 44.
  final double mindestBreite;

  /// Kuerzt eine zu breite Beschriftung (Ellipse) statt ueberzulaufen.
  ///
  /// WARUM NUR KOMPAKT: Der Standardknopf steht in weiten Behaeltern —
  /// dort ist ein Umbruch/Überlauf ein Zeichen, dass die Ansicht zu eng
  /// ist. Nur die kompakte Form (bewusst fuer enge Slots gebaut) kuerzt.
  final bool kuerzen;

  /// Wahr, wenn NUR das Icon gezeigt wird (Beschriftung nur fuer den
  /// Screenreader). Siehe [SpielKnopf.icon].
  final bool nurIcon;

  /// Ein optionales EIGENES Icon-Widget (statt des reinen [icon]).
  ///
  /// WARUM DAS FELD (Welle 9, additiv): Die Kopfzeilen-Knoepfe tragen
  /// einen kleinen Badge-Punkt UEBER dem Icon (Kalender-Termin). Statt
  /// diese Sonderform bei Material zu lassen, nimmt die Icon-Form hier das
  /// fertige Widget — die Kit-Anmutung und das Tippziel bleiben.
  final Widget? iconWidget;

  const SpielKnopf({
    super.key,
    required this.beschriftung,
    this.icon,
    this.rolle = KnopfRolle.primaer,
    this.onDruck,
    this.feedback,
    this.mindestHoehe = 44,
    this.mindestBreite = 44,
    this.kuerzen = false,
    this.nurIcon = false,
    this.iconWidget,
  });

  /// Die KOMPAKTE Form — fuer enge Slots (AlertDialog-actions, Zwei-Knopf-
  /// Reihen auf 360 dp).
  ///
  /// WARUM ES DIESE FORM GIBT (Welle 9)
  ///   Die Standardform traegt 44 dp Mindestbreite und kann ihren Text
  ///   nicht kuerzen; im engen actions-Slot lief sie um ~100 px ueber. Diese
  ///   Form erzwingt keine Mindestbreite und ellipsiert — die 44-dp-HOEHE
  ///   aber bleibt Pflicht (Tippziel!), die Innenabstaende schrumpfen nur.
  const SpielKnopf.kompakt({
    super.key,
    required this.beschriftung,
    this.icon,
    this.rolle = KnopfRolle.primaer,
    this.onDruck,
    this.feedback,
    this.mindestHoehe = 44,
    this.iconWidget,
  })  : mindestBreite = 0,
        kuerzen = true,
        nurIcon = false;

  /// Die ICON-Form — NUR ein Symbol (Zahnrad, Zurueck, Schliessen, Takt).
  ///
  /// WARUM ES DIESE FORM GIBT (Welle 9)
  ///   Icon-only-Knoepfe verlangten bisher `IconButton` aus Material, weil
  ///   [SpielKnopf] eine Beschriftung voraussetzt. Diese Form zeigt allein
  ///   [iconData]; [beschriftung] ist Pflicht, damit der Screenreader die
  ///   Aktion dennoch vorliest (AAA-QA-01). Das Tippziel von 44 dp bleibt:
  ///   quadratisch erzwungen (44 dp HOEHE, Mindestbreite default 44).
  ///
  /// WARUM [mindestBreite] TROTZDER UEBERGEBEN WERDEN KANN (Welle 9)
  ///   Die Kopfzeile traegt sechs Navigations-Symbole in einer Zeile. Mit je
  ///   44 dp Mindestbreite laeuft sie auf 360 dp um ~67 px ueber (gemessen).
  ///   Die Tippziel-REGEL ist primaer eine HOEHE (44 dp); die BREITE darf
  ///   dort enger sein, wo die Kopfzeile es verlangt — ein symmetrisches
  ///   Tippziel von 44 dp Hoehe bleibt in jedem Fall. Der Default bleibt 44,
  ///   damit ein normaler Icon-Knopf quadratisch gross bleibt.
  const SpielKnopf.icon({
    super.key,
    required this.beschriftung,
    required IconData iconData,
    this.rolle = KnopfRolle.sekundaer,
    this.onDruck,
    this.feedback,
    this.mindestHoehe = 44,
    this.mindestBreite = 44,
    this.iconWidget,
  })  : icon = iconData,
        kuerzen = false,
        nurIcon = true;

  @override
  State<SpielKnopf> createState() => _SpielKnopfState();
}

class _SpielKnopfState extends State<SpielKnopf> {
  /// Wahr, solange gedrueckt — dann ist die Skalierung < 1.
  bool _gedrueckt = false;

  bool get _aktiv => widget.onDruck != null;

  /// Die Fuell-/Textfarbe je Rolle. Deaktiviert = gedaempft.
  Color get _farbe {
    if (!_aktiv) return Farben.textGedaempft;
    switch (widget.rolle) {
      case KnopfRolle.primaer:
        return Farben.akzent;
      case KnopfRolle.sekundaer:
      case KnopfRolle.tertiaer:
        return Farben.textPrimaer;
      case KnopfRolle.gefahr:
        return Farben.gefahr;
    }
  }

  /// Ist die Rolle gefuellt (voller Hintergrund)?
  bool get _gefuellt => widget.rolle == KnopfRolle.primaer && _aktiv;

  void _setzeGedrueckt(bool wert) {
    if (!_aktiv || _gedrueckt == wert) return;
    setState(() => _gedrueckt = wert);
  }

  void _tippen() {
    if (!_aktiv) return;
    // Zentrale Haptik (AAA-MOT-03) — ueber den injizierten Kanal, nicht
    // HapticFeedback direkt. Nur der Produktions-Kanal kennt die
    // Haptik-Sprache (feedback_kanal.dart SystemFeedbackKanal.haptik).
    widget.feedback?.entscheidungBestaetigt();
    widget.onDruck!.call();
  }

  @override
  Widget build(BuildContext context) {
    final skalierung = _gedrueckt ? 0.96 : 1.0;
    final dauer = bewegungDauer(BewegungsDauer.quittung);
    final rahmen = (_gefuellt || widget.rolle == KnopfRolle.tertiaer)
        ? KitFarben.unsichtbar
        : _farbe.withValues(alpha: _aktiv ? 0.6 : 0.3);

    // WARUM DIE KOMPAKTE FORM WENIGER INNENABSTAND HAT (Welle 9)
    //   Der enge actions-Slot misst je Knopf oft nur ~90 dp. Der volle
    //   16-dp-Aussenabstand liesse dort keinen Text stehen. Die kompakte
    //   Form nutzt den kleineren [Abstaende.s] — die HOEHE (Tippziel) bleibt
    //   unberuehrt 44 dp.
    // WARUM DER ICON-MODUS AUCH WENIG INNENABSTAND HAT: Ein icon-only Knopf
    //   traegt keinen Text, der Abstand muesste ihn also nur umrahmen. Mit
    //   voller 16-dp-Polsterung wuerde ein 44-dp-Knopf 52 dp breit — sechs
    //   davon sprengen die Kopfzeile (gemessen). Der Icon-Modus nutzt daher
    //   den kleinen Abstand; die 44-dp-HOEHE bleibt unberuehrt.
    final seitenAbstand =
        (widget.kuerzen || widget.nurIcon) ? Abstaende.s : Abstaende.l;
    final inhalt = widget.nurIcon
        // NUR das Icon — die Beschriftung lebt als Semantik-Label weiter
        // (AAA-QA-01: Screenreader liest die Aktion vor). Ein optionales
        // [iconWidget] (z. B. Icon mit Badge-Punkt) hat Vorrang.
        ? (widget.iconWidget ??
            Icon(
              widget.icon,
              size: Typo.label.groesse + 5,
              color: _gefuellt ? Farben.textAufHell : _farbe,
              semanticLabel: widget.beschriftung,
            ))
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: Typo.label.groesse + 3,
                  color: _gefuellt ? Farben.textAufHell : _farbe,
                ),
                const SizedBox(width: Abstaende.s),
              ],
              // Flexible + Ellipse NUR in der kompakten Form: im weiten
              // Behaelter bleibt der Text unveraendert (mainAxisSize.min),
              // im engen Slot KUERZT er statt ueberzulaufen.
              if (widget.kuerzen)
                Flexible(
                  child: Text(
                    widget.beschriftung,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      color: _gefuellt ? Farben.textAufHell : _farbe,
                      fontSize: Typo.label.groesse,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Flexible(
                  child: Text(
                    widget.beschriftung,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _gefuellt ? Farben.textAufHell : _farbe,
                      fontSize: Typo.label.groesse,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          );

    final hatGrad = _gefuellt;
    final boxSchatten = hatGrad
        ? [
            BoxShadow(
              color: Farben.akzent.withValues(alpha: 0.25),
              blurRadius: Abstaende.m,
              offset: const Offset(0, Abstaende.xs),
            ),
          ]
        : null;
    final widgetKnopf = AnimatedScale(
      scale: skalierung,
      duration: dauer,
      curve: BewegungsKurve.standard,
      child: Container(
        // Tippziel-Regel: 44 dp HOEHE immer; die Breite nur dort, wo
        // der Slot breit genug ist (Standard/Icon), nicht kompakt.
        constraints: BoxConstraints(
          minHeight: widget.mindestHoehe,
          minWidth: widget.mindestBreite,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: seitenAbstand,
          vertical: Abstaende.s,
        ),
        decoration: BoxDecoration(
          gradient: hatGrad
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Farben.akzent, Farben.akzentHell],
                )
              : null,
          color: hatGrad
              ? null
              : (widget.rolle == KnopfRolle.tertiaer
                  ? KitFarben.unsichtbar
                  : (widget.rolle == KnopfRolle.gefahr && _aktiv
                      ? Farben.gefahr.withValues(alpha: 0.14)
                      : (_aktiv
                          ? Farben.flaeche3
                          : Farben.flaeche2.withValues(alpha: 0.5)))),
          borderRadius: BorderRadius.circular(KitRadien.klein),
          border: hatGrad || widget.rolle == KnopfRolle.tertiaer
              ? null
              : Border.all(color: rahmen),
          boxShadow: boxSchatten,
        ),
        alignment: Alignment.center,
        child: inhalt,
      ),
    );

    return Semantics(
      button: true,
      enabled: _aktiv,
      excludeSemantics: widget.nurIcon,
      // Das Semantik-Label ist IMMER die Beschriftung — auch im Icon-Modus,
      // wo sie unsichtbar ist. Genau das macht den Icon-Knopf vorlesbar.
      label: widget.beschriftung,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _aktiv ? (_) => _setzeGedrueckt(true) : null,
        onTapUp: _aktiv ? (_) => _setzeGedrueckt(false) : null,
        onTapCancel: _aktiv ? () => _setzeGedrueckt(false) : null,
        onTap: _aktiv ? _tippen : null,
        child: widgetKnopf,
      ),
    );
  }
}
