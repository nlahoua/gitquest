// R4-SON-02 (Variante b): Die KERN-ANSICHTEN der Spiel-Shell — Buero,
// Phasen-Screen (Werkzeug-Skins), Planung-Werkzeug, der Werkzeug-Wrapper mit
// Aktion und die sichtbare Aktionsleiste.
//
// WARUM AUSGELAGERT:
//   spiel_shell.dart bleibt die State-Datei; die Ansichten werden bewusst
//   getrennt (Weg b). Die Klassen bekommen eine explizite Wert-/Callback-API:
//   nur die Werte als Konstruktor-Parameter und die Aktionen als Callbacks.
//   Die setState-Logik bleibt im _SpielShellState.
//
// VERHALTEN BITGLEICH: derselbe Aufbau, nur als eigene Widgets parametrisiert.

import 'package:flutter/material.dart';

import '../core/backlog.dart';
import '../core/finanz_cockpit.dart';
import '../core/firma.dart';
import '../core/git_flow.dart';
import '../core/investitionen.dart';
import '../core/prozess.dart';
import '../core/schaetzung.dart';
import '../core/sim_beratung.dart';
import '../render/buero_ansicht.dart';
import '../render/marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import '../render/planung_skin.dart';
import '../render/tool_skin.dart';
import '../render/tool_skin_2.dart';

/// UI-06: Das Büro als Startbildschirm IM SPIEL. Es zeigt die gezeichnete
/// Buero-Szene (die Firma als lebenden Ort) mit einer Zustandsleiste —
/// KEIN Diagramm mit Achsen.
///
/// WARUM `animiert: false`: Der eingebettete Buero-Screen laeuft in einer
/// Shell, in der Tests mit `pumpAndSettle` auf einen ruhenden Baum warten.
class BueroAnsichtShell extends StatelessWidget {
  final Firma firma;

  /// KLAR-01: Der echte Spieltag — die Shell hat ihn live, die [Firma]
  /// traegt ihn nicht (dayOf90 bleibt 0). Ohne ihn zeigte das Buero
  /// „Tag 0/90".
  final int tag;

  const BueroAnsichtShell({super.key, required this.firma, this.tag = 0});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: BueroAnsicht(
            firma: firma,
            animiert: false,
            tag: tag,
          ),
        ),
      ],
    );
  }
}

/// Der Phasen-Screen: je Prozessphase der passende Werkzeug-Skin, umhuellt
/// vom Werkzeug-Wrapper ([PlanungMitFeed]) samt phasen-gebundener Aktion.
class PhaseAnsicht extends StatelessWidget {
  final ProzessPhase phase;
  final Firma firma;
  final ToolStil stil;
  final int tag;
  final String? untertab;
  final ValueChanged<String>? onUntertabWechsel;
  final WerkzeugAktion? aktion;

  /// VER-01: Der Spiel-Seed fuer die Raetsel-Auswahl.
  final String seed;

  /// VER-01: Meldet eine beantwortete Raetsel-Anfrage an die Shell.
  final void Function(
          String raetselId, int gewaehlt, int richtig, double bonus)?
      onRaetselBeantwortet;

  /// VER-03: Fuehrt eine Git-Flow-Aktion aus (Branches-Untertab).
  final void Function(GitFlowAktion aktion)? onGitFlowAktion;

  /// Der Planung-Werkzeug-Skin (nur fuer die Planungsphase gebaut).
  final Widget planungWerkzeug;

  /// NAV-03: Das Finanz-Cockpit fuer den Finanzen-Skin (null = ohne Leiste).
  final FinanzCockpit? cockpit;

  /// NAV-03: Tipp auf das Cockpit oeffnet die Firmenakte.
  final VoidCallback? onCockpitTipp;

  /// TAB-06: Investitionen bleiben Engine-Aktionen der Shell, werden aber im
  /// Finanz-Untertab angezeigt.
  final ValueChanged<Investition>? onInvestieren;

  /// FIX-01 / TR-01: Oeffnet die Akademie.
  final VoidCallback? onAkademieOeffnen;

  const PhaseAnsicht({
    super.key,
    required this.phase,
    required this.firma,
    required this.stil,
    required this.tag,
    this.untertab,
    this.onUntertabWechsel,
    required this.aktion,
    required this.planungWerkzeug,
    this.seed = '',
    this.onRaetselBeantwortet,
    this.onGitFlowAktion,
    this.cockpit,
    this.onCockpitTipp,
    this.onInvestieren,
    this.onAkademieOeffnen,
  });

  @override
  Widget build(BuildContext context) {
    switch (phase) {
      // Das Planung-Werkzeug ist der feste Ort fuer das Backlog: es zeigt
      // IMMER die echten Backlogs (Product + Sprint), nicht die statische
      // Board-Anmutung. Kein Haengen am Sprint-Starttag — auch mitten im
      // Sprint und nach abgeschlossenem/uebersprungenem Planning.
      case ProzessPhase.planung:
        if (untertab == 'schaetzung' || untertab == 'roadmap') {
          return PlanungMitFeed(
            skin: PlanungSkin(
              firma: firma,
              stil: stil,
              untertab: untertab,
              onUntertabWechsel: onUntertabWechsel,
              tag: tag,
            ),
            aktion: aktion,
          );
        }
        final tabs = anmutungFuer(stil, ProzessPhase.planung).tabs;
        return PlanungMitFeed(
          skin: ToolSkin(
            werkzeugName: anmutungFuer(stil, ProzessPhase.planung).badge,
            phaseLabel: 'Planung',
            stil: stil,
            sprintNummer: firma.sprint(tag)?.nummer ?? 1,
            phase: ProzessPhase.planung,
            tabs: tabs,
            aktivTab: indexFuerUntertab(tabs, untertab),
            onTabWechsel: onUntertabWechsel == null
                ? null
                : (i) => onUntertabWechsel!(tabs[i].schluessel),
            tabKeyPrefix: 'planung',
            tabDatenVorhanden: {
              'backlog': firma.offeneTickets.isNotEmpty ||
                  firma.gemergtePrs.isNotEmpty,
              'sprint': firma.sprint(tag) != null,
              'schaetzung': firma.gemergtePrs.isNotEmpty,
              'roadmap': firma.sprintAnzahl > 0,
            },
            child: planungWerkzeug,
          ),
          aktion: aktion,
        );
      case ProzessPhase.integration:
        return PlanungMitFeed(
          skin: IntegrationSkin(
            firma: firma,
            stil: stil,
            tag: tag,
            untertab: untertab,
            onUntertabWechsel: onUntertabWechsel,
            onGitFlowAktion: onGitFlowAktion,
          ),
          aktion: aktion,
        );
      case ProzessPhase.finanz:
        return PlanungMitFeed(
          skin: FinanzSkin(
            firma: firma,
            stil: stil,
            tag: tag,
            untertab: untertab,
            onUntertabWechsel: onUntertabWechsel,
            cockpit: cockpit,
            onCockpitTipp: onCockpitTipp,
            onInvestieren: onInvestieren,
          ),
          aktion: aktion,
        );
      case ProzessPhase.entwicklung:
        return PlanungMitFeed(
          skin: EntwicklungSkin(
            firma: firma,
            stil: stil,
            untertab: untertab,
            onUntertabWechsel: onUntertabWechsel,
            seed: seed,
            tag: tag,
            onRaetselBeantwortet: onRaetselBeantwortet,
            onAkademieOeffnen: onAkademieOeffnen,
            onInvestieren: onInvestieren,
          ),
          aktion: aktion,
        );
      case ProzessPhase.betrieb:
        return PlanungMitFeed(
          skin: BetriebSkin(
            firma: firma,
            stil: stil,
            untertab: untertab,
            onUntertabWechsel: onUntertabWechsel,
          ),
          aktion: aktion,
        );
      case ProzessPhase.kommunikation:
        return PlanungMitFeed(
          skin: KommunikationSkin(
            firma: firma,
            stil: stil,
            untertab: untertab,
            onUntertabWechsel: onUntertabWechsel,
          ),
          aktion: aktion,
        );
    }
  }
}

/// Das Planung-Werkzeug (PlanningAnsicht unter dem Schluessel
/// `planung-werkzeug`) — fuer die Planungsphase im Phasen-Screen.
class PlanungWerkzeug extends StatelessWidget {
  final SprintPlan plan;
  final int sprintNummer;
  final bool abgeschlossen;
  final List<SchaetzPunkt> belegPunkte;
  final Map<String, int> pokerPunkte;
  final SimBeratung? beratung;
  final VoidCallback? onUeberspringen;
  final VoidCallback standardUeberspringen;

  final void Function(Anforderung a) onZiehen;
  final void Function(String id) onZuruecklegen;
  final VoidCallback onUebernehmen;
  final void Function(Anforderung a) onPoker;
  final Future<void> Function(Anforderung a) onBearbeiten;
  final Future<void> Function() onNeu;
  final void Function(Anforderung a, bool hoch) onRang;
  final VoidCallback onVorschlag;
  final String? untertab;

  const PlanungWerkzeug({
    super.key,
    required this.plan,
    required this.sprintNummer,
    required this.abgeschlossen,
    required this.belegPunkte,
    required this.pokerPunkte,
    required this.beratung,
    required this.onUeberspringen,
    required this.standardUeberspringen,
    required this.onZiehen,
    required this.onZuruecklegen,
    required this.onUebernehmen,
    required this.onPoker,
    required this.onBearbeiten,
    required this.onNeu,
    required this.onRang,
    required this.onVorschlag,
    this.untertab,
  });

  @override
  Widget build(BuildContext context) {
    return PlanningAnsicht(
      key: const Key('planung-overlay'),
      initialerTab: (untertab == null || untertab == 'backlog') ? 0 : 1,
      plan: plan,
      sprintNummer: sprintNummer,
      onZiehen: onZiehen,
      onZuruecklegen: onZuruecklegen,
      onUebernehmen: onUebernehmen,
      onUeberspringen: onUeberspringen ?? standardUeberspringen,
      abgeschlossen: abgeschlossen,
      belegPunkte: belegPunkte,
      pokerPunkte: pokerPunkte,
      onPoker: onPoker,
      onBearbeiten: onBearbeiten,
      onNeu: onNeu,
      onRang: onRang,
      // AN-03 (Einbauort 1): Die Beratung zu DIESEM Plan.
      beratung: beratung,
      onVorschlag: onVorschlag,
    );
  }
}

/// Strategie 3: Der Werkzeug-Wrapper — der Skin plus die phasen-gebundene
/// Aktionsleiste darunter.
class PlanungMitFeed extends StatelessWidget {
  final Widget skin;
  final WerkzeugAktion? aktion;

  const PlanungMitFeed({super.key, required this.skin, this.aktion});

  @override
  Widget build(BuildContext context) {
    // UX-04: Die Aktionsleiste ist in die SpielShellFusszeile integriert,
    // damit mehr vertikaler Raum fuer den eigentlichen Inhalt bleibt.
    return skin;
  }
}

/// GP-LOOP-08: Die sichtbare Aktionsleiste unter dem Werkzeug.
class WerkzeugAktionLeiste extends StatelessWidget {
  final WerkzeugAktion aktion;

  const WerkzeugAktionLeiste({super.key, required this.aktion});

  @override
  Widget build(BuildContext context) {
    final a = aktion;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Marke.kopfzeile,
        border: Border(top: BorderSide(color: Farben.aktionsSockel)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    color: a.verfuegbar ? Colors.white : Colors.white38,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  a.beschreibung,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: const TextStyle(
                      color: Colors.white38, fontSize: typoMikro),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Welle 5 (Kit-Migration, AAA-VIS-08): Die Werkzeug-Aktion als
          // [SpielKnopf]. Ist sie nicht verfuegbar, bleibt onDruck null und
          // der Kit-Knopf wirkt deaktiviert — der IgnorePointer entfaellt,
          // weil der Kit-Knopf selbst nicht mehr ausloest. Der Key bleibt.
          SpielKnopf(
            key: Key('werkzeug-aktion-${a.label}'),
            beschriftung: a.verfuegbar ? 'Ausführen' : 'wartet',
            rolle: KnopfRolle.sekundaer,
            onDruck: a.verfuegbar ? a.onTap : null,
          ),
        ],
      ),
    );
  }
}
