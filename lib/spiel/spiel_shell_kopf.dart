// R4-SON-02 (Variante b): Der KOPF der Spiel-Shell — schlanke Kopfzeile,
// Bereichs-Aktionsleiste, Team-Regel-Chip und die Werkzeug-/Phasenleiste.
//
// NAV-03: Die Kopfzeile wurde auf vier Elemente reduziert — (1) Tag x von y,
// (2) Kasse als EINE Zahl (eingefaerbt nach Warnstufe), (3) Ziel-Fortschritt
// als duenner Balken, (4) eine Glocke mit der Zahl offener Dinge. Alles, was
// nicht in jeder Sekunde gebraucht wird, wanderte in die Bereiche: Die
// [SpielShellBereichsAktionen] zeigt je Bereich die passenden Aktionen
// (Firmenwert/Cockpit/Investitionen in Finanzen, Team-Regeln/Kalender in
// Team, Analyse/Einstellungen/Ziele in Firma). Der Spannungsbogen faerbt
// jetzt den Fortschrittsbalken statt eine eigene Zeile zu belegen.
//
// WARUM AUSGELAGERT:
//   spiel_shell.dart ist die State-Datei; die Ansichten werden bewusst getrennt
//   (Weg b: „Ansichten ausgelagert, State-Datei bewusst gross"). Diese Klassen
//   sind REINE StatelessWidgets mit einer expliziten Wert-/Callback-API: sie
//   bekommen nur die Werte als Konstruktor-Parameter und die Aktionen als
//   Callbacks. Die setState-Logik bleibt im _SpielShellState.

import 'package:flutter/material.dart';

import 'navigation.dart';
import '../core/firma.dart';
import '../core/perspektive.dart';
import '../core/prozess.dart';
import '../core/spannungsbogen.dart';
import '../core/team_regeln.dart';
import '../render/marke.dart';
import '../render/phasen_icons.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// START-03: Farbe des „reicht X Tage"-Chips in der Kopfzeile.
/// Grün ab 15 Tagen, gelb ab 5, rot darunter.
Color reichweiteFarbe(int tage) {
  if (tage >= 15) return Farben.erfolg;
  if (tage >= 5) return Farben.warnung;
  return Farben.gefahr;
}

/// Die schlanke Kopfzeile — NAV-03: vier Elemente.
///
///   (1) Tag x von y, (2) Kasse als EINE Zahl (eingefaerbt nach Warnstufe),
///   (3) Ziel-Fortschritt als duenner Balken, (4) eine Glocke mit der Zahl
///   offener Dinge.
///
/// Nur WERTE und CALLBACKS — keine Referenz auf den State.
class SpielShellKopfzeile extends StatefulWidget {
  final int tag;
  final int projektTage;

  /// KLAR-01: Verzug in Tagen (0 = im Plan). Fehlt er, zeigt die Kopfzeile
  /// den noetigen Hinweis „+N Tage Verzug" an.
  final int verzugTage;

  /// Kasse als eine Zahl (NAV-03).
  final double kapital;

  /// START-03: Reichweite in Tagen (null = kein Verbrauch). Neben der Kasse
  /// als Chip „reicht X Tage" angezeigt.
  final int? reichweiteTage;

  /// Strategie 3: Warnstufe des Kapitals (0 = keine). Faerbt die Kasse.
  final int warnStufe;

  /// Projektziel-Fortschritt (0..1) fuer den duennen Balken.
  final double zielFortschritt;
  final String zielSiegKurz;

  /// Spannungsbogen — faerbt den Fortschrittsbalken (NAV-03).
  final Spannungsbogen? spannungsbogen;

  /// Zahl offener Dinge (Glocke).
  final int offeneDinge;

  /// Tipp auf die Kasse oeffnet Finanzen › Uebersicht.
  final VoidCallback onKasse;

  /// Tipp auf die Glocke oeffnet das Buero.
  final VoidCallback onGlocke;

  /// BUG-02: Sichtbarer Weg ins Menue direkt aus der Kopfzeile.
  final VoidCallback? onMenue;

  /// ROL-02 / DSH-06: Aktive Rollen-Perspektive, eine rollenrelevante
  /// Kennzahl und Callback zum Öffnen des Rollen-Umschalters.
  final SpielerRolle aktiveRolle;
  final String? rollenKennzahlText;
  final VoidCallback? onRolleTippen;

  const SpielShellKopfzeile({
    super.key,
    required this.tag,
    required this.projektTage,
    required this.kapital,
    this.reichweiteTage,
    required this.warnStufe,
    required this.zielFortschritt,
    required this.zielSiegKurz,
    required this.spannungsbogen,
    required this.offeneDinge,
    required this.onKasse,
    required this.onGlocke,
    this.onMenue,
    this.verzugTage = 0,
    this.aktiveRolle = SpielerRolle.ceo,
    this.rollenKennzahlText,
    this.onRolleTippen,
  });

  @override
  State<SpielShellKopfzeile> createState() => _SpielShellKopfzeileState();
}

class _SpielShellKopfzeileState extends State<SpielShellKopfzeile> {
  bool _zielOffen = false;

  @override
  Widget build(BuildContext context) {
    // NAV-03: Der Spannungsbogen faerbt den Fortschrittsbalken.
    final bogenFarbe = switch (widget.spannungsbogen?.akt) {
      SprintAkt.krise => Farben.warnung,
      SprintAkt.endspurt => Farben.gefahr,
      _ => Farben.akzent,
    };
    // NAV-03: Die Kasse ist EINE Zahl, eingefaerbt nach Warnstufe.
    final kasseFarbe = switch (widget.warnStufe) {
      2 => Farben.gefahr,
      1 => Farben.warnung,
      _ => Farben.textPrimaer,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        border: Border(
          bottom: BorderSide(color: Farben.rahmen.withValues(alpha: 0.85)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // AV-07: Zusammenfassendes Semantics-Label (Kasse + Tag + offene
          // Dinge) — der Screenreader hoert die Bedeutung, nicht Zahlen-Salat.
          Semantics(
            container: true,
            liveRegion: true,
            label: 'Kasse ${widget.kapital.toStringAsFixed(0)} Euro, '
                '${Firma.zeitanzeige(widget.tag, widget.projektTage, widget.verzugTage)}'
                '${widget.offeneDinge > 0 ? ', ${widget.offeneDinge} offene Dinge' : ''}',
            child: Row(
              children: [
                // (1) Tag x von y (UX-14: mindestens 12 pt, zweizeilig statt verkleinert).
                Expanded(
                  child: Text(
                    Firma.zeitanzeige(
                      widget.tag,
                      widget.projektTage,
                      widget.verzugTage,
                    ),
                    key: const Key('kopf-tag-text'),
                    maxLines: 2,
                    style: const TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoTextKlein,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: Abstaende.xs),
                // (2) Kasse als EINE Zahl.
                Flexible(
                  child: Semantics(
                    button: true,
                    label: 'Kasse ${formatGeld(widget.kapital)}',
                    child: InkWell(
                      key: const Key('kopf-kasse'),
                      onTap: widget.onKasse,
                      borderRadius: BorderRadius.circular(Radien.voll),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Abstaende.s,
                          vertical: Abstaende.xs / 2,
                        ),
                        decoration: BoxDecoration(
                          color: Farben.flaeche3,
                          borderRadius: BorderRadius.circular(Radien.voll),
                          border: Border.all(
                            color: Farben.rahmenKarte.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.account_balance_wallet_rounded,
                                size: 14, color: kasseFarbe),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                formatGeld(widget.kapital),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: kasseFarbe,
                                  fontSize: typoTextKlein,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // START-03 / UX-14 / UX-16 / VK-10: Chip „reicht X Tage" bzw. bei <= 360 dp „X T" neben der Kasse.
                if (widget.reichweiteTage != null) ...[
                  const SizedBox(width: Abstaende.xs),
                  Flexible(
                    child: Container(
                      key: const Key('kopf-reichweite'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: reichweiteFarbe(widget.reichweiteTage!),
                        borderRadius: BorderRadius.circular(Radien.voll),
                      ),
                      child: Builder(
                        builder: (ctx) {
                          final schmal = MediaQuery.sizeOf(ctx).width <= 360;
                          final tage = widget.reichweiteTage!;
                          final text = schmal
                              ? (tage > 99 ? '>99 T' : '$tage T')
                              : (tage > 99
                                  ? 'über 99 Tage'
                                  : 'reicht $tage Tage');
                          return Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Farben.textPrimaer,
                              fontSize: typoMetaFein,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: Abstaende.s),
                // (4) Glocke mit der Zahl offener Dinge.
                Semantics(
                  button: true,
                  label: 'Meldungen (${widget.offeneDinge} offen)',
                  child: InkWell(
                    key: const Key('kopf-glocke'),
                    onTap: widget.onGlocke,
                    borderRadius: BorderRadius.circular(Radien.voll),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.notifications_rounded,
                            color: Farben.textSekundaer, size: 20),
                        if (widget.offeneDinge > 0)
                          Positioned(
                            right: -5,
                            top: -5,
                            child: Container(
                              key: const Key('kopf-glocke-badge'),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: Farben.gefahr,
                                borderRadius:
                                    BorderRadius.circular(Radien.voll),
                              ),
                              child: Text(
                                '${widget.offeneDinge}',
                                style: const TextStyle(
                                    color: Farben.textPrimaer,
                                    fontSize: typoMikro,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: Abstaende.xs),
                // Ziel-Toggle: Klappt die Detail-Leiste ein oder aus (UX-04).
                Semantics(
                  button: true,
                  label: 'Projektziel ${_zielOffen ? "schließen" : "öffnen"}',
                  child: InkWell(
                    key: const Key('kopf-ziel-toggle'),
                    onTap: () => setState(() => _zielOffen = !_zielOffen),
                    borderRadius: BorderRadius.circular(Radien.voll),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        _zielOffen ? Icons.flag_rounded : Icons.flag_outlined,
                        color:
                            _zielOffen ? Farben.akzent : Farben.textSekundaer,
                        size: 16,
                      ),
                    ),
                  ),
                ),
                if (widget.onMenue != null) ...[
                  const SizedBox(width: Abstaende.xs),
                  Semantics(
                    button: true,
                    label: 'Spielmenü',
                    child: InkWell(
                      key: const Key('kopf-menue'),
                      onTap: widget.onMenue,
                      borderRadius: BorderRadius.circular(Radien.voll),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.menu_rounded,
                          color: Farben.textSekundaer,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // (3) Ziel-Fortschritt als duenner Balken — auf Klick ausklappbar (UX-04).
          const SizedBox(height: 2),
          Semantics(
            button: true,
            label: 'Zielfortschritt ${_zielOffen ? "schließen" : "öffnen"}',
            child: InkWell(
              onTap: () => setState(() => _zielOffen = !_zielOffen),
              child: Meter(
                key: const Key('ziel-fortschritt'),
                wert: widget.zielFortschritt,
                farbe: bogenFarbe,
                hoehe: 3,
              ),
            ),
          ),
          // ROL-02 / DSH-06: Kompakte Perspektiven-Leiste mit Rollen-Chip und
          // einer rollenrelevanten Kennzahl.
          const SizedBox(height: 2),
          Row(
            children: [
              Semantics(
                button: true,
                label:
                    'Rolle ${PerspektivenKatalog.fuer(widget.aktiveRolle).kuerzel} wechseln',
                child: InkWell(
                  key: const Key('kopf-rolle-chip'),
                  borderRadius: BorderRadius.circular(Radien.klein_),
                  onTap: widget.onRolleTippen,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Abstaende.xs,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Farben.flaeche3,
                      borderRadius: BorderRadius.circular(Radien.klein_),
                      border: Border.all(
                        color: Farben.akzent.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.badge_outlined,
                          size: typoMikro,
                          color: Farben.akzent,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          PerspektivenKatalog.fuer(widget.aktiveRolle).kuerzel,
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
              if (widget.rollenKennzahlText != null) ...[
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Text(
                    widget.rollenKennzahlText!,
                    key: const Key('kopf-rollen-kennzahl'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Farben.textSekundaer,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_zielOffen) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.zielSiegKurz,
                      style: const TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMetaFein,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// NAV-03: Die Bereichs-Aktionsleiste — die Bedienelemente, die aus der
/// schlanken Kopfzeile entfernt wurden, je Bereich an ihrem Ort.
///
/// Finanzen traegt Firmenwert, Finanz-Cockpit und Investitionen; Team traegt
/// die Regel-Chips und den Kalender; Firma traegt Ziele, Analyse und
/// Einstellungen. Buero und Werkzeuge brauchen nichts: das Buero ist die
/// ruhige Startansicht, die Werkzeuge haben ihre Phasenleiste.
class SpielShellBereichsAktionen extends StatelessWidget {
  final Bereich bereich;
  final double firmenwert;

  final VoidCallback onFirmenwertTipp;
  final VoidCallback onInvestitionen;

  const SpielShellBereichsAktionen({
    super.key,
    required this.bereich,
    required this.firmenwert,
    required this.onFirmenwertTipp,
    required this.onInvestitionen,
  });

  Widget _knopf({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Widget? iconChild,
  }) =>
      SpielKnopf.icon(
        key: key,
        beschriftung: tooltip,
        iconData: icon,
        iconWidget: iconChild,
        rolle: KnopfRolle.sekundaer,
        mindestBreite: 36,
        onDruck: onPressed,
      );

  @override
  Widget build(BuildContext context) {
    // VER-05: Team und Firma tragen ihre Bedienelemente jetzt als Untertabs
    // (Reiterleiste) — die Symbolknoepfe (Fahne, Analyse, Zahnrad, Kalender)
    // entfallen. Nur Finanzen behaelt Firmenwert + Investitionen.
    return switch (bereich) {
      Bereich.finanzen => _finanzen(),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _finanzen() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: Marke.kartenFlaeche,
      child: Row(
        children: [
          // KLAR-06: Jede Geldzahl traegt ein Label — der Firmenwert ist
          // kein nacktes „33735 EUR" mehr.
          Flexible(
            child: InkWell(
              onTap: onFirmenwertTipp,
              borderRadius: BorderRadius.circular(Radien.klein_),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Firmenwert',
                    style: TextStyle(
                        color: Farben.textGedaempft, fontSize: typoMikro),
                  ),
                  Text(
                    formatGeld(firmenwert),
                    key: const Key('kopf-firmenwert'),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: const TextStyle(
                        color: Farben.auszeichnung,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          _knopf(
            key: const Key('investitionen'),
            icon: Icons.savings_rounded,
            tooltip: 'Investitionen',
            onPressed: onInvestitionen,
          ),
        ],
      ),
    );
  }
}

/// Der feste Block der vier/sechs Kopfzeilen-Knoepfe.
///
/// Bewusst als eine Klasse: der feste Block rechts ist zusammen der breiteste
/// Teil der Kopfzeile. Als eigener Row bleibt er kompakt, und die feste Groesse
/// je Knopf (32 px) steht an einem Ort.
class SpielShellKopfKnoepfe extends StatelessWidget {
  final int heuteTermine;
  final VoidCallback onKalender;
  final VoidCallback onZiele;
  final VoidCallback onAnalyse;
  final VoidCallback onTeam;
  final VoidCallback onInvestitionen;
  final VoidCallback onEinstellungen;

  const SpielShellKopfKnoepfe({
    super.key,
    required this.heuteTermine,
    required this.onKalender,
    required this.onZiele,
    required this.onAnalyse,
    required this.onTeam,
    required this.onInvestitionen,
    required this.onEinstellungen,
  });

  Widget _knopf({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Widget? iconChild,
  }) =>
      // Welle 9 (AAA-VIS-08): IconButton -> SpielKnopf.icon.
      // WARUM: Die Kopfzeilen-Knoepfe (Kalender, Ziele, Analyse, Team,
      // Investitionen, Einstellungen) sind icon-only. Die Icon-Form liefert
      // die Kit-Anmutung mit Semantik-Label statt tooltip.
      // WARUM DIE BREITE HIER 36 IST: Sechs Symbole in EINER Zeile passen auf
      // 332 dp nicht mit je 44 dp Breite (gemessen: 67 px Overflow auf
      // 360 dp). Die Tippziel-Regel ist eine HOEHE — die bleibt 44 dp. Die
      // Breite wird auf 36 dp gesetzt, damit die Kopfzeile nicht ueberlaeuft.
      SpielKnopf.icon(
        key: key,
        beschriftung: tooltip,
        iconData: icon,
        iconWidget: iconChild,
        rolle: KnopfRolle.sekundaer,
        mindestBreite: 36,
        onDruck: onPressed,
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Kalender als Overlay UEBER dem aktuellen Screen. Der Punkt zeigt an,
        // dass heute im Kalender etwas ansteht.
        _knopf(
          key: const Key('kalender'),
          icon: Icons.calendar_month_rounded,
          tooltip: 'Kalender',
          onPressed: onKalender,
          iconChild: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.calendar_month_rounded,
                  color: Colors.white54, size: 18),
              if (heuteTermine > 0)
                Positioned(
                  right: -1,
                  top: -1,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Farben.warnung,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Strategie 2: Ziele/Sieg/Niederlage als Overlay.
        _knopf(
          key: const Key('ziele'),
          icon: Icons.flag_rounded,
          tooltip: 'Ziele',
          onPressed: onZiele,
        ),
        // AN-01: Der Analyse-Bereich — aus dem SPIEL erreichbar. Er zeigt alle
        // zwoelf Graphen mit den echten Daten der Partie.
        _knopf(
          key: const Key('analyse-knopf'),
          icon: Icons.query_stats_rounded,
          tooltip: 'Analyse',
          onPressed: onAnalyse,
        ),
        // TW-03: Der Team-Screen — Aufstockung/Entlassung. Er zeigt die
        // gewaehlte Besetzung und macht sie im Spiel aenderbar.
        _knopf(
          key: const Key('team'),
          icon: Icons.groups_rounded,
          tooltip: 'Team',
          onPressed: onTeam,
        ),
        // AN-03: Der Simulations-MODUS ist aus der Kopfzeile ins Menue
        // gewandert (siehe [SpielMenue] und _simulationOeffnenAusMenue).
        // #114: Einstellungen erreichbar machen (Zahnrad in der Kopfzeile).
        // SD-06: Der Investitions-Zug steht direkt davor — er ist ein Spielzug,
        // kein Hilfsdialog, und in JEDER Ansicht erreichbar.
        _knopf(
          key: const Key('investitionen'),
          icon: Icons.savings_rounded,
          tooltip: 'Investitionen',
          onPressed: onInvestitionen,
        ),
        _knopf(
          key: const Key('einstellungen'),
          icon: Icons.settings_rounded,
          tooltip: 'Einstellungen',
          onPressed: onEinstellungen,
        ),
      ],
    );
  }
}

/// SD-01: Ein einzelner Regel-Chip in der Kopfzeile. Farbe nach Haltung
/// (schnell = Ruf kostet -> Hinweis-Akzent; gruendlich = Marken-Erfolgs-
/// gruen). Das Tipp-Ziel bleibt mindestens 44 pt hoch (UI-05) — die
/// Kopfzeile ist hoch genug, um das ohne Platzkosten aufzunehmen.
class SpielShellTeamRegelChip extends StatelessWidget {
  final TeamRegel regel;
  final VoidCallback onUmschalten;

  const SpielShellTeamRegelChip({
    super.key,
    required this.regel,
    required this.onUmschalten,
  });

  @override
  Widget build(BuildContext context) {
    final gruendlich = regel.haltung == RegelHaltung.gruendlich;
    final farbe = gruendlich ? Marke.gruen : Marke.hinweis;
    return Material(
      key: Key('team-regel-${regel.art.name}'),
      color: Marke.chip,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onUmschalten,
        child: Tooltip(
          message: regel.handel,
          child: Container(
            // UI-05: Das Tipp-Ziel ist mindestens 44 pt hoch und breit.
            // Die BESCHRIFTUNG ist kurz gehalten, damit die drei Chips in
            // der Kopfzeile quer passen (sonst Overflow auf schmalen Geraeten).
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: farbe.withValues(alpha: 0.7)),
            ),
            child: Text(
              regel.kurz,
              style: TextStyle(
                color: farbe,
                fontSize: typoMetaFein,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// UI-06: Die Werkzeugleiste. Ganz links steht das BUERO als Startbildschirm
/// IM SPIEL — ein Tipp fuehrt zurueck zur Szene. Danach folgen alle sechs
/// Werkzeuge, jedes mit EINEM Tipp erreichbar. Die Buero-Sicht und die
/// Werkzeug-Sicht schliessen einander aus.
class SpielShellPhasenLeiste extends StatelessWidget {
  final ProzessPhase aktiv;
  final List<ProzessTool> aktiveTools;

  /// Ist die Buero-Sicht aktiv (und kein Overlay offen)?
  final bool bueroAktiv;

  /// Ist KEIN Overlay offen? Bestimmt die Aktiv-Markierung der Werkzeug-Reiter.
  final bool keinOverlay;

  final VoidCallback onBuero;
  final void Function(int index) onWerkzeug;

  const SpielShellPhasenLeiste({
    super.key,
    required this.aktiv,
    required this.aktiveTools,
    required this.bueroAktiv,
    required this.keinOverlay,
    required this.onBuero,
    required this.onWerkzeug,
  });

  @override
  Widget build(BuildContext context) {
    final werkzeuge =
        aktiveTools.where((t) => t.phase != ProzessPhase.finanz).toList();
    bool istAktiv(ProzessTool t) => t.phase == aktiv && !bueroAktiv;
    return Container(
      height: 46,
      color: Marke.kartenFlaeche,
      child: Row(
        children: [
          // UX-03: Buro und Finanzen entfallen aus der Phasenleiste (beide
          // stehen schon in der unteren Navigation). Die verbleibenden fuenf
          // Phasen teilen sich die Leiste.
          for (int i = 0; i < werkzeuge.length; i++)
            Expanded(
              child: Semantics(
                label: 'Werkzeug ${werkzeuge[i].titel}',
                button: true,
                selected: istAktiv(werkzeuge[i]) && keinOverlay,
                child: GestureDetector(
                  onTap: () {
                    final originalIndex = aktiveTools.indexOf(werkzeuge[i]);
                    onWerkzeug(originalIndex >= 0 ? originalIndex : i);
                  },
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: istAktiv(werkzeuge[i]) && keinOverlay
                              ? Farben.akzent
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              phaseIcon(werkzeuge[i].phase),
                              size: 15,
                              color: istAktiv(werkzeuge[i]) && keinOverlay
                                  ? Colors.white
                                  : Colors.white38,
                            ),
                          ),
                          const SizedBox(width: Abstaende.xs),
                          Text(
                            werkzeuge[i].titel,
                            style: TextStyle(
                              color: istAktiv(werkzeuge[i]) && keinOverlay
                                  ? Colors.white
                                  : Colors.white38,
                              fontSize: typoBestandFliess,
                              fontWeight: istAktiv(werkzeuge[i]) && keinOverlay
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// UI-06: Ein einzelner Leisten-Knopf (Icon + Titel) fuer das Buro. Er
/// spiegelt bewusst den Werkzeug-Reitern, damit die Leiste EIN Muster
/// bleibt — nur der erste Eintrag ist der Ort, die anderen die Werkzeuge.
class SpielShellLeistenKnopf extends StatelessWidget {
  final IconData icon;
  final String titel;
  final bool aktiv;
  final VoidCallback onTap;

  const SpielShellLeistenKnopf({
    super.key,
    required this.icon,
    required this.titel,
    required this.aktiv,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      // AV-07: Der Buero-Knopf ist ein Funktionsbild (Icon + Titel). Das
      // Semantics-Label nennt ihn beim Namen und markiert den Zustand.
      child: Semantics(
        label: 'Büro',
        button: true,
        selected: aktiv,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: aktiv ? Colors.amber : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      icon,
                      size: 15,
                      color: aktiv ? Colors.white : Colors.white38,
                    ),
                  ),
                  const SizedBox(width: Abstaende.xs),
                  Text(
                    titel,
                    style: TextStyle(
                      color: aktiv ? Colors.white : Colors.white38,
                      fontSize: typoBestandFliess,
                      fontWeight: aktiv ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
