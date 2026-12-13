// NAV-01: Ein Navigationszustand statt zwoelf boolescher Flags.
//
// WARUM: Die Shell hielt acht Vollbild-Overlays und vier modale Zustaende
// als getrennte `bool`-Felder (`_kalenderOffen`, `_zieleOffen`, ...). Jeder
// Oeffner musste die anderen per Hand schliessen; eine gemeinsame
// Zurueck-Logik gab es nicht, und die Reihenfolge der Flags war reine
// Konvention. Dieser Wert ist EINE Quelle der Wahrheit: Bereich, Werkzeug,
// Untertab und Modal. Die Shell fragt nur noch ihn ab.
//
// REINER KERN: keine Flutter-Imports, kein `Random`, kein `DateTime.now()`.
// `Bereich`/`Modal` sind reine Enums; `SpielNavigation` ist unveraenderlich.

import '../core/prozess.dart';

/// Die fuenf Bereiche der unteren Hauptnavigation (NAV-02).
enum Bereich { buero, werkzeuge, finanzen, team, firma }

/// Die modalen Zustaende, die ueber allem liegen (NAV-01).
///
/// `keine` = kein Modal offen. Tutorial, Einstellungen, Abschluss und
/// Insolvenz ersetzen die frueheren Felder `_tutorialOffen`,
/// `_einstellungenOffen`, `_abschlussOffen` und `_insolvenzOffen`.
enum Modal { keine, tutorial, einstellungen, abschluss, insolvenz }

/// NAV-05: Die acht frueheren Vollbild-Overlays als benannte Ziele.
///
/// Jedes Ziel hat genau einen festen Platz (Bereich + Werkzeug + Untertab).
/// Die Shell leitet ihre abgeleiteten Getter aus [zielNavigation] ab — die
/// Tabelle ist die EINE Quelle der Wahrheit, nicht acht getrennte Flags.
enum NavigationsZiel {
  kalender,
  team,
  ziele,
  analyse,
  simulation,
  investitionen,
  firmenakte,
  planung
}

/// NAV-05: Die verbindliche Zuordnung Ziel -> (Bereich, Werkzeug, Untertab).
///
/// | Ziel | Bereich | Werkzeug | Untertab |
/// |---|---|---|---|
/// | kalender | team | — | kalender |
/// | team | team | — | besetzung |
/// | ziele | firma | — | ziele |
/// | analyse | firma | — | analyse |
/// | simulation | firma | — | prognose |
/// | investitionen | finanzen | — | investitionen |
/// | firmenakte | finanzen | — | geldfluss |
/// | planung | werkzeuge | planung | sprint |
SpielNavigation zielNavigation(NavigationsZiel ziel) {
  switch (ziel) {
    case NavigationsZiel.kalender:
      return const SpielNavigation(bereich: Bereich.team, untertab: 'kalender');
    case NavigationsZiel.team:
      return const SpielNavigation(
          bereich: Bereich.team, untertab: 'besetzung');
    case NavigationsZiel.ziele:
      return const SpielNavigation(bereich: Bereich.firma, untertab: 'ziele');
    case NavigationsZiel.analyse:
      return const SpielNavigation(bereich: Bereich.firma, untertab: 'analyse');
    case NavigationsZiel.simulation:
      return const SpielNavigation(
          bereich: Bereich.firma, untertab: 'prognose');
    case NavigationsZiel.investitionen:
      return const SpielNavigation(
          bereich: Bereich.finanzen, untertab: 'investitionen');
    case NavigationsZiel.firmenakte:
      return const SpielNavigation(
          bereich: Bereich.finanzen, untertab: 'geldfluss');
    case NavigationsZiel.planung:
      return const SpielNavigation(
        bereich: Bereich.werkzeuge,
        werkzeug: ProzessPhase.planung,
        untertab: 'sprint',
      );
  }
}

/// Ein unveraenderlicher Navigationszustand.
///
/// [bereich] sagt, welcher der fuenf Bereiche aktiv ist. [werkzeug] traegt
/// die Prozessphase, aber NUR, wenn [bereich] == [Bereich.werkzeuge] —
/// sonst ist es null. [untertab] ist der gewaehlte Untertab je Bereich bzw.
/// Werkzeug (null = Standard-Untertab). [modal] ist der modale Zustand.
///
/// Die Shell haelt genau EINE Instanz und ersetzt sie ganz, statt acht
/// Flags einzeln umzukippen (copy-with).
class SpielNavigation {
  final Bereich bereich;
  final ProzessPhase? werkzeug;
  final String? untertab;
  final Modal modal;

  const SpielNavigation({
    this.bereich = Bereich.buero,
    this.werkzeug,
    this.untertab,
    this.modal = Modal.keine,
  });

  /// Startzustand: Buero, kein Werkzeug, kein Untertab, kein Modal.
  static const SpielNavigation start = SpielNavigation(bereich: Bereich.buero);

  SpielNavigation imBereich(Bereich b,
      {ProzessPhase? werkzeug, String? untertab}) {
    final bereichWechsel = b != bereich;
    final phaseWechsel = b == Bereich.werkzeuge &&
        werkzeug != null &&
        this.werkzeug != null &&
        werkzeug != this.werkzeug;
    final zielUntertab = (bereichWechsel || phaseWechsel)
        ? untertab
        : (untertab ?? this.untertab);
    return SpielNavigation(
      bereich: b,
      werkzeug: b == Bereich.werkzeuge ? (werkzeug ?? this.werkzeug) : null,
      untertab: zielUntertab,
      modal: modal,
    );
  }

  SpielNavigation mitWerkzeug(ProzessPhase p) => SpielNavigation(
        bereich: Bereich.werkzeuge,
        werkzeug: p,
        untertab: p == werkzeug ? untertab : null,
        modal: modal,
      );

  /// TAB-05: Wechselt das Werkzeug und stellt dessen zuletzt gewaehlten
  /// Untertab wieder her. [untertab] darf null sein (Standard-Untertab) —
  /// anders als [mitUntertab], das einen echten Wert verlangt.
  SpielNavigation mitWerkzeugUndUntertab(ProzessPhase p, String? untertab) =>
      SpielNavigation(
        bereich: Bereich.werkzeuge,
        werkzeug: p,
        untertab: untertab,
        modal: modal,
      );

  SpielNavigation mitUntertab(String u) => SpielNavigation(
        bereich: bereich,
        werkzeug: werkzeug,
        untertab: u,
        modal: modal,
      );

  SpielNavigation mitModal(Modal m) => SpielNavigation(
        bereich: bereich,
        werkzeug: werkzeug,
        untertab: untertab,
        modal: m,
      );

  /// Ist ein modaler Zustand aktiv? (Tutorial, Einstellungen, Abschluss,
  /// Insolvenz — die vier frueheren `_…Offen`-Modale.)
  bool get modalOffen => modal != Modal.keine;

  /// Zurueck-Geste (NAV-01 / VK-03): Einheitliche Regel für die ganze App:
  ///   1. Zurück schließt zuerst Dialog oder Sheet (über Navigator / PopScope),
  ///   2. dann den Untertab (untertab -> null),
  ///   3. dann den Bereich (ins Büro),
  ///   4. im Büro fragt es „Spiel verlassen?“.
  /// Außerhalb des Spiels gilt:
  ///   - Startauswahl: Zurück führt ins Hauptmenü.
  ///   - Einrichtungsassistent: Jeder Schritt führt zum vorherigen.
  ///   - Abschluss aus dem Menü: Zurück führt ins Hauptmenü.
  SpielNavigation zurueck() {
    if (modal != Modal.keine) {
      return mitModal(Modal.keine);
    }
    if (untertab != null) {
      return SpielNavigation(
        bereich: bereich,
        werkzeug: werkzeug,
        untertab: null,
        modal: modal,
      );
    }
    if (bereich != Bereich.buero) {
      return SpielNavigation(bereich: Bereich.buero, modal: modal);
    }
    return this;
  }

  @override
  bool operator ==(Object other) =>
      other is SpielNavigation &&
      other.bereich == bereich &&
      other.werkzeug == werkzeug &&
      other.untertab == untertab &&
      other.modal == modal;

  @override
  int get hashCode => Object.hash(bereich, werkzeug, untertab, modal);

  @override
  String toString() =>
      'SpielNavigation(bereich: $bereich, werkzeug: $werkzeug, '
      'untertab: $untertab, modal: $modal)';
}
