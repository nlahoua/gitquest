// R4-SON-02 (Variante b): Die VOLLBILD-OVERLAYS der Spiel-Shell — Kalender,
// Planning, Simulation, Investitionen (samt Karte), Analyse, Team (samt
// Beratung) und Ziele; dazu der gemeinsame Zurueck-Kopf [_UnterKopf].
//
// WARUM AUSGELAGERT:
//   spiel_shell.dart bleibt die State-Datei; die Ansichten werden bewusst
//   getrennt (Weg b). Jede Klasse bekommt eine explizite Wert-/Callback-API:
//   nur die Werte als Konstruktor-Parameter und die Aktionen als Callbacks.
//   Die setState-Logik bleibt im _SpielShellState.
//
// VERHALTEN BITGLEICH: derselbe Aufbau, nur als eigene Widgets parametrisiert.

import 'package:flutter/material.dart';

import '../core/backlog.dart';
import '../core/economy.dart';
import '../core/firma.dart';
import '../core/investitionen.dart';
import '../core/juice.dart';
import '../core/monte_carlo.dart';
import '../core/planung.dart';
import '../core/progression.dart';
import '../core/projektart.dart';
import '../core/prozess.dart';
import '../core/schaetzung.dart';
import '../core/scrum.dart';
import '../core/sim_beratung.dart';
import '../core/teamwahl.dart';
import '../core/vertrag.dart';
import '../ui/format.dart';
import '../render/analyse_daten.dart';
import '../render/analyse_seite.dart';
import '../render/juice_skin.dart';
import '../render/kalender_skin.dart';
import '../render/marke.dart';
import '../render/planung_skin.dart';
import '../render/sim_beratung_skin.dart';
import '../render/simulation_skin.dart';
import '../render/team_skin.dart';
import '../render/ziel_skin.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Der gemeinsame Zurueck-Kopf aller Vollbild-Overlays (Pfeil + Titel).
class UnterKopf extends StatelessWidget {
  final String titel;
  final VoidCallback onZurueck;

  const UnterKopf({
    super.key,
    required this.titel,
    required this.onZurueck,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      color: Marke.kartenFlaeche,
      child: Row(
        children: [
          SpielKnopf.icon(
            // Welle 9 (AAA-VIS-08): IconButton -> SpielKnopf.icon.
            // Semantik-Label statt tooltip; Tippziel 44 dp bleibt.
            key: const Key('zurueck'),
            beschriftung: 'Zurück',
            iconData: Icons.arrow_back,
            rolle: KnopfRolle.sekundaer,
            onDruck: onZurueck,
          ),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Text(
              titel,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: typoTextKlein,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Der Kalender als Vollbild-Overlay UEBER dem aktuellen Screen.
class KalenderOverlay extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final int tag;
  final SprintPlan sprintPlan;
  final bool planungFertig;
  final int planungsSprintNummer;
  final List<SchaetzPunkt> belegPunkte;
  final Map<String, int> pokerPunkte;
  final Map<int, ReviewUrteil> reviewUrteile;
  final Map<int, String> reviewErgebnisse;

  final void Function(Zeremonie z) onHalten;
  final void Function(Zeremonie z) onAuslassen;
  final void Function(Anforderung a) onZiehen;
  final void Function(String id) onZuruecklegen;
  final VoidCallback onPlanningUebernehmen;
  final VoidCallback onPlanningUeberspringen;
  final void Function(Anforderung a) onPoker;
  final void Function(int nummer) onSprintReport;
  final VoidCallback onZurueck;

  const KalenderOverlay({
    super.key,
    required this.firma,
    required this.stil,
    required this.tag,
    required this.sprintPlan,
    required this.planungFertig,
    required this.planungsSprintNummer,
    required this.belegPunkte,
    required this.pokerPunkte,
    required this.reviewUrteile,
    required this.reviewErgebnisse,
    required this.onHalten,
    required this.onAuslassen,
    required this.onZiehen,
    required this.onZuruecklegen,
    required this.onPlanningUebernehmen,
    required this.onPlanningUeberspringen,
    required this.onPoker,
    required this.onSprintReport,
    required this.onZurueck,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: Column(
          children: [
            UnterKopf(titel: 'Kalender', onZurueck: onZurueck),
            Expanded(
              child: KalenderSkin(
                firma: firma,
                stil: stil,
                tag: tag,
                onHalten: onHalten,
                onAuslassen: onAuslassen,
                sprintPlan: sprintPlan,
                onZiehen: onZiehen,
                onZuruecklegen: onZuruecklegen,
                onPlanningUebernehmen: onPlanningUebernehmen,
                onPlanningUeberspringen: onPlanningUeberspringen,
                planningAbgeschlossen: planungFertig,
                planungsSprintNummer: planungsSprintNummer,
                belegPunkte: belegPunkte,
                pokerPunkte: pokerPunkte,
                onPoker: onPoker,
                reviewUrteile: reviewUrteile,
                reviewErgebnisse: reviewErgebnisse,
                onSprintReport: onSprintReport,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Das Sprint-Planning als eigenes Vollbild-Overlay — NICHT mehr im Kalender.
class PlanungOverlay extends StatelessWidget {
  final SprintPlan sprintPlan;
  final int sprintNummer;
  final bool abgeschlossen;
  final List<SchaetzPunkt> belegPunkte;
  final Map<String, int> pokerPunkte;
  final SimBeratung? beratung;

  final void Function(Anforderung a) onZiehen;
  final void Function(String id) onZuruecklegen;
  final VoidCallback onUebernehmen;
  final VoidCallback onUeberspringen;
  final void Function(Anforderung a) onPoker;
  final Future<void> Function(Anforderung a) onBearbeiten;
  final Future<void> Function() onNeu;
  final void Function(Anforderung a, bool hoch) onRang;
  final VoidCallback onZurueck;
  final VoidCallback onVorschlag;

  const PlanungOverlay({
    super.key,
    required this.sprintPlan,
    required this.sprintNummer,
    required this.abgeschlossen,
    required this.belegPunkte,
    required this.pokerPunkte,
    required this.beratung,
    required this.onZiehen,
    required this.onZuruecklegen,
    required this.onUebernehmen,
    required this.onUeberspringen,
    required this.onPoker,
    required this.onBearbeiten,
    required this.onNeu,
    required this.onRang,
    required this.onZurueck,
    required this.onVorschlag,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: Column(
          children: [
            // (a) Der Zurueck-Knopf LEGT DAS PLANNING BEISEITE, statt es zu
            // schliessen-und-zu-vergessen: kein Buchen, kein Ueberspringen.
            // So bleibt der Spielverlauf jederzeit spielbar.
            UnterKopf(titel: 'Sprint-Planning', onZurueck: onZurueck),
            Expanded(
              child: PlanningAnsicht(
                key: const Key('planung-overlay'),
                plan: sprintPlan,
                sprintNummer: sprintNummer,
                onZiehen: onZiehen,
                onZuruecklegen: onZuruecklegen,
                onUebernehmen: onUebernehmen,
                onUeberspringen: onUeberspringen,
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// SIM-MC-01: Der Simulationsmodus als Vollbild-Overlay.
class SimulationOverlay extends StatelessWidget {
  final List<SimSzenario> szenarien;
  final SimSzenario standardSzenario;
  final VoidCallback onZurueck;

  const SimulationOverlay({
    super.key,
    required this.szenarien,
    required this.standardSzenario,
    required this.onZurueck,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: Column(
          children: [
            UnterKopf(titel: 'Simulation', onZurueck: onZurueck),
            Expanded(
              child: SimulationSkin(
                szenarien: szenarien,
                standardSzenario: standardSzenario,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// SD-06: Der Investitions-Zug als Overlay UEBER dem Spiel.
class InvestitionenOverlay extends StatelessWidget {
  final int tag;
  final double fixkostenNachlass;
  final List<String> beantworteteEntscheidungen;
  final double kapital;

  final void Function(Investition inv) onInvestieren;
  final VoidCallback onZurueck;

  const InvestitionenOverlay({
    super.key,
    required this.tag,
    required this.fixkostenNachlass,
    required this.beantworteteEntscheidungen,
    required this.kapital,
    required this.onInvestieren,
    required this.onZurueck,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: Column(
          children: [
            UnterKopf(titel: 'Investitionen', onZurueck: onZurueck),
            Expanded(
              child: ListView(
                key: const Key('investitionen-liste'),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  const Text(
                    'Kapital gezielt einsetzen — Kosten heute, Wirkung '
                    'später. Der Fixkosten-Nachlass läuft jeden Tag weiter:',
                    style: TextStyle(
                        color: Colors.white70, fontSize: typoBestandFliess),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Aktueller Nachlass: '
                    '${formatGeld(fixkostenNachlass)}/Tag',
                    key: const Key('investitionen-nachlass'),
                    style: const TextStyle(
                        color: Marke.gruen, fontSize: typoMikro),
                  ),
                  const SizedBox(height: Abstaende.m),
                  for (final inv in InvestitionsKatalog.fuer(tag))
                    InvestitionsKarte(
                      investition: inv,
                      schonGewaehlt:
                          beantworteteEntscheidungen.contains(inv.id),
                      kapital: kapital,
                      onInvestieren: () => onInvestieren(inv),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// SD-06: Eine Investition als Karte mit Kosten, Wirkung und Knopf.
/// Inaktive (zu teure oder schon getroffene) Investitionen bleiben sichtbar,
/// sind aber nicht waehlbar — kein stilles Verstecken.
class InvestitionsKarte extends StatelessWidget {
  final Investition investition;
  final bool schonGewaehlt;
  final double kapital;
  final VoidCallback onInvestieren;

  const InvestitionsKarte({
    super.key,
    required this.investition,
    required this.schonGewaehlt,
    required this.kapital,
    required this.onInvestieren,
  });

  @override
  Widget build(BuildContext context) {
    final inv = investition;
    final bezahlbar = kapital >= inv.kosten;
    final waehlbar = !schonGewaehlt && bezahlbar;
    return Container(
      key: Key('investition-${inv.art.name}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Marke.rahmenKarte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  inv.titel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoTextKlein,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                formatGeld(inv.kosten),
                style: const TextStyle(
                  color: Marke.hinweis,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            inv.handel,
            style: const TextStyle(color: Colors.white60, fontSize: typoMikro),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.trending_up, color: Marke.gruen, size: 14),
              const SizedBox(width: Abstaende.xs),
              Flexible(
                child: Text(
                  inv.wirkungSatz,
                  style:
                      const TextStyle(color: Marke.gruen, fontSize: typoMikro),
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          // Welle 5 (Kit-Migration, AAA-VIS-08): Die Investition ist eine
          // Primaeraktion — als [SpielKnopf]. Nicht waehlbar => onDruck null
          // (der Kit-Knopf wirkt dann deaktiviert). Der Key bleibt erhalten.
          SpielKnopf(
            key: Key('investieren-${inv.art.name}'),
            beschriftung: schonGewaehlt
                ? 'Bereits investiert'
                : bezahlbar
                    ? 'Investieren'
                    : 'Zu wenig Kapital',
            rolle: KnopfRolle.primaer,
            onDruck: waehlbar ? onInvestieren : null,
          ),
        ],
      ),
    );
  }
}

/// AN-01: Der Analyse-Bereich als Overlay UEBER dem Spiel — mit den ECHTEN
/// Daten der laufenden Partie.
class AnalyseOverlay extends StatelessWidget {
  final Firma firma;
  final int tag;
  final VoidCallback onZurueck;

  const AnalyseOverlay({
    super.key,
    required this.firma,
    required this.tag,
    required this.onZurueck,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: Column(
          children: [
            UnterKopf(titel: 'Analyse', onZurueck: onZurueck),
            Expanded(
              child: AnalyseSeite(
                daten: AnalyseDaten(firma: firma, tag: tag),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// TW-03: Der Team-Screen als Vollbild-Overlay UEBER dem aktuellen Screen.
class TeamOverlay extends StatelessWidget {
  final List<Rolle> aktuelleRollen;
  final Projektart projektart;
  final TeamAenderungen teamAenderungen;
  final int sprint;
  final int sprintTage;
  final int tag;
  final SimBeratung? teamwahlBeratung;

  final void Function(Aufstockung a) onAufstocken;
  final void Function(Entlassung e) onEntlassen;
  final VoidCallback onZurueck;

  const TeamOverlay({
    super.key,
    required this.aktuelleRollen,
    required this.projektart,
    required this.teamAenderungen,
    required this.sprint,
    required this.sprintTage,
    required this.tag,
    this.teamwahlBeratung,
    required this.onAufstocken,
    required this.onEntlassen,
    required this.onZurueck,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: Column(
          children: [
            UnterKopf(titel: 'Team', onZurueck: onZurueck),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Abstaende.l),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // AN-03 (Einbauort 2): Die Beratung zur AKTUELLEN
                    // Besetzung — "Diese Besetzung uebersteht in 80 % der
                    // Faelle".
                    SimBeratungKarte(
                      beratung: teamwahlBeratung,
                      ueberschrift: 'Diese Besetzung',
                    ),
                    const SizedBox(height: Abstaende.m),
                    TeamAenderungsKarte(
                      rollen: aktuelleRollen,
                      art: projektart,
                      aenderungen: teamAenderungen,
                      sprint: sprint,
                      sprintTage: sprintTage,
                      tag: tag,
                      onAufstocken: onAufstocken,
                      onEntlassen: onEntlassen,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Die Ziele als Vollbild-Overlay UEBER dem aktuellen Screen (Punkt 1).
class ZieleOverlay extends StatelessWidget {
  final Progression progression;
  final dynamic stand;
  final int tag;
  final Set<String> verliehen;

  /// Alle Buchungen des Hauptbuchs (fuer Tages-Chip und Ereignis-Feed).
  final List<LedgerEntry> buchungen;
  final VoidCallback onZurueck;

  const ZieleOverlay({
    super.key,
    required this.progression,
    required this.stand,
    required this.tag,
    required this.verliehen,
    required this.buchungen,
    required this.onZurueck,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: Column(
          children: [
            UnterKopf(titel: 'Ziele', onZurueck: onZurueck),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: ZielSkin(
                      progression: progression,
                      stand: stand,
                      tag: tag,
                      verlieheneAchievements: verliehen,
                    ),
                  ),
                  // GP-LOOP-10: Der Tages-Chip fasst den letzten Tag
                  // zusammen — Netto, Richtung, Anzahl der Buchungen.
                  if (!TagesZusammenfassung.aus(buchungen, tag).leer)
                    TagesZusammenfassungChip(
                      zusammenfassung: TagesZusammenfassung.aus(buchungen, tag),
                    ),
                  // Der Ereignis-Feed unter den Zielen — das Drama
                  // direkt neben dem Fortschritt. Er darf SCHRUMPFEN, wenn
                  // der Mittelbereich (NAV-03) klein ist — ein fester
                  // 200-px-Block liefe sonst ueber.
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: EreignisFeedListe(buchungen: buchungen),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
