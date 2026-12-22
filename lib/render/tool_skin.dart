// Tool-Skins: Jede Prozessphase wird in der Anmutung eines bekannten
// Industriewerkzeugs dargestellt. Kein Markenlogo, aber vertraute Struktur.
import 'package:flutter/material.dart';
import 'dart:math';
import '../core/backlog.dart';
import '../core/economy.dart';
import '../core/finanz_cockpit.dart';
import '../core/firmenakte.dart';
import '../core/firma.dart';
import '../core/git_flow.dart';
import '../core/huerden.dart';
import '../core/investitionen.dart';
import '../core/maschinen_backlog.dart' show BacklogQuelle;
import '../core/projektart.dart';
import '../core/prozess.dart';
import '../core/scrum.dart';
import 'dynamik.dart';
import 'firmenakte_sicht.dart';
import 'finanz_cockpit.dart';
import 'git_flow_ansicht.dart';
import 'graphen.dart';
import 'marke.dart';
import 'pm_workbench_karte.dart';
import 'buchung_zeile.dart';
import '../ui/format.dart';
import '../ui/tokens/tokens.dart';
import '../ui/komponenten/komponenten.dart';
import '../core/werkzeug_untertabs.dart';

part 'tool_skin_teil_finanz.dart';

/// #85: Der gewaehlte Werkzeug-Stil veraendert Werkzeugname und Reiter-Beschriftung.
/// Alle drei Stile bekommen denselben Kern, aber eine andere Anmutung
/// (Badge + Kopfzeilen-Zusatz), damit die Wahl sichtbar wirkt.
///
/// TAB-02: [tabs] traegt jetzt die Untertabs JE PHASE (Schluessel + Titel),
/// nicht mehr vier gleiche Titel fuer alle Phasen. Der Stil darf nur die
/// BESCHRIFTUNG tauschen — nie Schluessel, Anzahl oder Reihenfolge.
class StilAnmutung {
  final String badge;
  final String headerExtra;
  final List<WerkzeugUntertab> tabs;
  const StilAnmutung(this.badge, this.headerExtra, this.tabs);
}

/// TAB-02: Stil-Ueberschreibungen der Beschriftung je Untertab-Schluessel.
///
/// Der Schluessel ist stabil, der Titel darf je Stil anders heissen — z. B.
/// „Pull Requests" im Repo-Stil, „Merge Requests" im Board-Stil. Fehlt ein
/// Schluessel, bleibt der Standard-Titel aus [werkzeugUntertabs].
const Map<ToolStil, Map<String, String>> _stilBeschriftungen = {
  ToolStil.klassisch: {
    'pullRequests': 'Reviews',
  },
  ToolStil.boardOps: {
    'pullRequests': 'Merge Requests',
    'pipeline': 'Pipelines',
  },
  ToolStil.repoNative: {
    'pullRequests': 'Pull Requests',
  },
};

const Map<Projektart, Map<String, String>> _domaenenBeschriftungen = {
  Projektart.maschine: {
    'pullRequests': 'Änderungen',
    'codeReview': 'Konstruktionsprüfung',
    'techDebt': 'Konstruktionsschuld',
    'pipeline': 'Prüfstand',
    'branches': 'Baugruppen',
    'releases': 'Serienfreigabe',
    'incidents': 'Ausfälle',
    'bugs': 'Mängel',
    'deployments': 'Auslieferung',
  },
  Projektart.anlage: {
    'pullRequests': 'Änderungen',
    'codeReview': 'Technik-Review',
    'techDebt': 'Anlagenschuld',
    'pipeline': 'Probelauf',
    'branches': 'Teilsysteme',
    'releases': 'Übergaben',
    'incidents': 'Störfälle',
    'bugs': 'Störungen',
    'deployments': 'Aufstellungen',
  },
  Projektart.medizinprodukt: {
    'pullRequests': 'Änderungsakte',
    'codeReview': 'Design-Review',
    'techDebt': 'Prüf- & Dokuschuld',
    'pipeline': 'Validierung',
    'branches': 'Prüfpfade',
    'releases': 'Zulassungen',
    'incidents': 'Vorkommnisse',
    'bugs': 'CAPA-Befunde',
    'deployments': 'Inverkehrbringung',
  },
};

StilAnmutung anmutungFuer(
  ToolStil stil,
  ProzessPhase phase, {
  int? sprintNummer,
  Projektart art = Projektart.software,
}) {
  final basis = werkzeugUntertabs[phase] ?? const <WerkzeugUntertab>[];
  final stilTitel = _stilBeschriftungen[stil] ?? const <String, String>{};
  final domaeneTitel = _domaenenBeschriftungen[art] ?? const <String, String>{};
  final tabs = <WerkzeugUntertab>[
    for (final t in basis)
      WerkzeugUntertab(
        t.schluessel,
        domaeneTitel[t.schluessel] ?? stilTitel[t.schluessel] ?? t.titel,
      ),
  ];
  final sprintText = 'Sprint ${sprintNummer ?? 1}';
  if (stil == ToolStil.repoNative && art != Projektart.software) {
    final badge = switch (art) {
      Projektart.maschine => 'PLM',
      Projektart.anlage => 'Leitstand',
      Projektart.medizinprodukt => 'QM-Akte',
      Projektart.software => 'Repo',
    };
    return StilAnmutung(badge, 'Stamm', tabs);
  }
  return switch (stil) {
    ToolStil.klassisch => StilAnmutung('Board', sprintText, tabs),
    ToolStil.boardOps => StilAnmutung('Board', sprintText, tabs),
    ToolStil.repoNative => StilAnmutung('Repo', 'main', tabs),
  };
}

/// TAB-01: Navigation speichert den stabilen Untertab-Schluessel; die Reiter
/// brauchen daraus einen Index. Unbekannt/null faellt kontrolliert auf den
/// ersten Reiter zurueck, damit alte Spielstaende nicht abstuerzen.
int indexFuerUntertab(List<WerkzeugUntertab> tabs, String? schluessel) {
  if (tabs.isEmpty || schluessel == null) return 0;
  final index = tabs.indexWhere((t) => t.schluessel == schluessel);
  return index < 0 ? 0 : index;
}

int _sichererTabIndex(int index, int laenge) {
  if (laenge <= 0) return 0;
  if (index < 0) return 0;
  if (index >= laenge) return laenge - 1;
  return index;
}

/// GP-LOOP-08: Eine phasen-gebundene Aktion im Werkzeug.
///
/// Jedes Werkzeug bietet mindestens eine Aktion, die zur Phase passt — kein
/// reines Zuschauen. Die Aktion ist an den Tag gebunden: wer sie drueckt,
/// setzt eine Entscheidung des Teams (nicht des Spielers), die im Hauptbuch
/// landet. [verfuegbar] schaltet sie frei, sobald sie ueberhaupt Sinn hat.
class WerkzeugAktion {
  final String label;
  final String beschreibung;
  final bool verfuegbar;
  final VoidCallback? onTap;

  const WerkzeugAktion({
    required this.label,
    required this.beschreibung,
    this.verfuegbar = true,
    this.onTap,
  });
}

/// Gemeinsame Huelle: sieht aus wie ein Werkzeug, nicht wie ein Spielmenue.
class ToolSkin extends StatelessWidget {
  final String werkzeugName;
  final String phaseLabel;
  final Widget child;
  final List<WerkzeugUntertab> tabs;
  final int aktivTab;
  final ValueChanged<int>? onTabWechsel;
  final String? tabKeyPrefix;
  final Map<String, bool> tabDatenVorhanden;
  final Map<String, String> tabLeertexte;
  final ToolStil? stil; // #85: optionaler Stil-Zusatz
  final int? sprintNummer; // VK-05: aktueller Sprint
  final ProzessPhase? phase;
  final Projektart art;

  /// GP-LOOP-08: Die phasen-gebundene Aktion des Werkzeugs. Leer = keine.
  final WerkzeugAktion? aktion;

  const ToolSkin({
    super.key,
    required this.werkzeugName,
    required this.phaseLabel,
    required this.child,
    this.tabs = const [],
    this.aktivTab = 0,
    this.onTabWechsel,
    this.tabKeyPrefix,
    this.tabDatenVorhanden = const {},
    this.tabLeertexte = const {},
    this.stil,
    this.sprintNummer,
    this.phase,
    this.art = Projektart.software,
    this.aktion,
  });

  @override
  Widget build(BuildContext context) {
    final aktiverTab =
        tabs.isEmpty ? 0 : _sichererTabIndex(aktivTab, tabs.length);
    final tabInhalt = tabKeyPrefix == null || tabs.isEmpty
        ? child
        : KeyedSubtree(
            key: Key('$tabKeyPrefix-${tabs[aktiverTab].schluessel}'),
            child: child,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Werkzeug-Kopfzeile
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          color: Marke.kopfzeile,
          child: Row(
            children: [
              // #85/Robustheit: Badge, Phase und Stil-Zusatz muessen auch auf
              // Handybreite passen. Badge und Phase flexibel mit Ellipsis.
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Marke.chip,
                    borderRadius: BorderRadius.circular(Radien.klein_),
                  ),
                  child: Text(
                    werkzeugName,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                flex: 3,
                child: Text(
                  phaseLabel,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: const TextStyle(
                      color: Farben.textGedaempft, fontSize: typoMetaFein),
                ),
              ),
              // #85: Stil-Zusatz in der Kopfzeile ("Sprint 7" / "main").
              if (stil != null) ...[
                const SizedBox(width: Abstaende.s),
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.lightBlueAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(Radien.klein_),
                    ),
                    child: Text(
                      anmutungFuer(
                        stil!,
                        phase ?? ProzessPhase.planung,
                        sprintNummer: sprintNummer,
                        art: art,
                      ).headerExtra,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.lightBlueAccent,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // TAB-01: Die Werkzeug-Untertabs sind echte Reiter aus dem UI-Kit.
        // Der aktive Reiter kommt aus dem Navigationszustand, ein Tipp meldet
        // den stabilen Untertab-Schluessel zurueck an die Shell. #95 ist damit
        // geloest: keine dekorativen, gedaempften Nicht-Buttons mehr.
        if (tabs.isNotEmpty)
          Reiter(
            beschriftungen: [for (final t in tabs) t.titel],
            aktiv: aktiverTab,
            onWechsel: onTabWechsel,
          ),
        if (tabs.isNotEmpty && tabKeyPrefix != null)
          _untertabStatus(tabs[aktiverTab]),
        Expanded(child: tabInhalt),
      ],
    );
  }

  Widget _untertabStatus(WerkzeugUntertab tab) {
    final hatDaten = tabDatenVorhanden[tab.schluessel] ?? true;
    if (hatDaten) {
      return SizedBox(
        key: Key('$tabKeyPrefix-${tab.schluessel}-daten'),
        width: 0,
        height: 0,
      );
    }
    final leerText = tabLeertexte[tab.schluessel];
    final statusKey = Key('$tabKeyPrefix-${tab.schluessel}-leer');
    if (leerText == null) {
      return SizedBox(key: statusKey, width: 0, height: 0);
    }
    return Container(
      key: statusKey,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.s,
      ),
      decoration: const BoxDecoration(
        color: Marke.kopfzeile,
        border: Border(top: BorderSide(color: Marke.rahmenKarte)),
      ),
      child: Text(
        leerText,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Farben.textGedaempft,
          fontSize: typoMikro,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}

/// Planung — Anmutung eines Ticket-Boards (Jira-artig).
class PlanungSkin extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final String? untertab;
  final ValueChanged<String>? onUntertabWechsel;
  final int tag;
  final int quartalsTage;
  final List<Huerde> letzteHuerden;
  const PlanungSkin({
    super.key,
    required this.firma,
    this.stil = ToolStil.boardOps,
    this.untertab,
    this.onUntertabWechsel,
    this.tag = 0,
    this.quartalsTage = 90,
    this.letzteHuerden = const [],
  });

  @override
  Widget build(BuildContext context) {
    final sprintAktuell = firma.sprint(tag);
    final termineHeute = firma.termine(tag);
    // #95: Tickets aus dem echten Spielverlauf statt hartcodierter Demo-Daten.
    // Offene Tickets = bugAged; fertige = bugFixed.
    final spalten = <String, List<_Ticket>>{
      'Backlog': [
        for (final t in firma.offeneTickets)
          _Ticket(t.title, 3 + t.size, 'Bug', Farben.gefahr),
      ],
      'In Arbeit': [
        for (final t in firma.gemergtePrs.take(2))
          _Ticket(t.title, 2 + t.size, 'Story', Farben.akzentHell),
      ],
      'Review': [
        for (final t in firma.ereignisse
            .where((e) => e.type == EventType.reviewDone)
            .take(2))
          _Ticket(t.title, 3, 'Story', Farben.akzentHell),
      ],
      'Fertig': [
        for (final t in firma.erledigteTickets)
          _Ticket(t.title, 2, 'Bug', Farben.gefahr),
        for (final t in firma.gemergtePrs.skip(2))
          _Ticket(t.title, 2 + t.size, 'Story', Farben.akzentHell),
      ],
    };
    // #95: Ohne Spielverlauf ist das Board sichtbar leer, nicht gefaked.
    // Die Spalten bleiben trotzdem sichtbar, damit der Nutzer jederzeit
    // erkennt, WELCHE Zustaende es gibt (offen / in Arbeit / Review / fertig)
    // und wie viel jeweils drin steckt — auch wenn eine Spalte (noch) leer ist.
    final gesamt = spalten.values.fold<int>(0, (a, v) => a + v.length);
    final anmutung =
        anmutungFuer(stil, ProzessPhase.planung, art: firma.projektart);
    final tabs = anmutung.tabs;
    return ToolSkin(
      werkzeugName: anmutung.badge,
      phaseLabel: 'Planung',
      stil: stil,
      sprintNummer: sprintAktuell?.nummer ?? 1,
      phase: ProzessPhase.planung,
      art: firma.projektart,
      tabs: tabs,
      aktivTab: indexFuerUntertab(tabs, untertab),
      onTabWechsel: onUntertabWechsel == null
          ? null
          : (i) => onUntertabWechsel!(tabs[i].schluessel),
      tabKeyPrefix: 'planung',
      tabDatenVorhanden: {
        'backlog':
            firma.offeneTickets.isNotEmpty || firma.gemergtePrs.isNotEmpty,
        'sprint': sprintAktuell != null,
        'schaetzung': firma.gemergtePrs.isNotEmpty,
        'roadmap': firma.sprintAnzahl > 0,
      },
      child: switch (untertab) {
        'sprint' => ListView(
            padding: const EdgeInsets.all(10),
            children: [
              _sprintLeiste(sprintAktuell, termineHeute),
              const SizedBox(height: 10),
              _burndown(sprintAktuell),
              const SizedBox(height: Abstaende.m),
              if (sprintAktuell == null)
                const _LeerHinweis(
                  text:
                      'Kein aktiver Sprint — Sprint beginnt am nächsten Sprint-Tag oder über Weiter.',
                )
              else
                Container(
                  padding: const EdgeInsets.all(Abstaende.m),
                  decoration: BoxDecoration(
                    color: Marke.kartenFlaeche,
                    borderRadius: BorderRadius.circular(Radien.klein),
                  ),
                  child: Text(
                    'Aktiver Sprint ${sprintAktuell.nummer}: Tag ${sprintAktuell.startTag + 1} bis ${sprintAktuell.endTag}.',
                    style: const TextStyle(
                        color: Farben.textPrimaer, fontSize: typoTextKlein),
                  ),
                ),
            ],
          ),
        'schaetzung' => ListView(
            padding: const EdgeInsets.all(10),
            children: [
              Container(
                padding: const EdgeInsets.all(Abstaende.m),
                decoration: BoxDecoration(
                  color: Marke.kartenFlaeche,
                  borderRadius: BorderRadius.circular(Radien.klein),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Story-Point-Schätzung & Velocity',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: typoLabel,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Erledigte Stories: ${firma.gemergtePrs.length} · Offene Tickets: ${firma.offeneTickets.length}',
                      style: const TextStyle(
                          color: Farben.textSekundaer, fontSize: typoMetaFein),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Abstaende.m),
              if (firma.gemergtePrs.isEmpty)
                const _LeerHinweis(
                  text:
                      'Noch keine Schätzdaten vorhanden — nach den ersten Sprints wird hier die Team-Velocity berechnet.',
                )
              else
                Container(
                  padding: const EdgeInsets.all(Abstaende.m),
                  decoration: BoxDecoration(
                    color: Marke.kartenFlaeche,
                    borderRadius: BorderRadius.circular(Radien.klein),
                  ),
                  child: const Text(
                    'Planning Poker & Richtwerte sind aktiv für neue Anforderungen.',
                    style: TextStyle(
                        color: Farben.textPrimaer, fontSize: typoMetaFein),
                  ),
                ),
            ],
          ),
        'roadmap' => ListView(
            padding: const EdgeInsets.all(10),
            children: [
              Container(
                padding: const EdgeInsets.all(Abstaende.m),
                decoration: BoxDecoration(
                  color: Marke.kartenFlaeche,
                  borderRadius: BorderRadius.circular(Radien.klein),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Projekt-Roadmap & Meilensteine',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: typoLabel,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      () {
                        final gesamtTage = firma.geplanteTage > 0
                            ? firma.geplanteTage
                            : quartalsTage;
                        final geplanteSprints = firma.scrum.sprints.isNotEmpty
                            ? firma.scrum.sprints.length
                            : (gesamtTage / 14).ceil();
                        return 'Projektlaufzeit: Tag $tag von $gesamtTage · Geplante Sprints: $geplanteSprints';
                      }(),
                      style: const TextStyle(
                          color: Farben.textSekundaer, fontSize: typoMetaFein),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Abstaende.m),
              if (tag == 0 && firma.sprintAnzahl == 0)
                const _LeerHinweis(
                  text:
                      'Die Roadmap visualisiert den Projektfortschritt über alle Sprints hinweg.',
                )
              else
                Container(
                  padding: const EdgeInsets.all(Abstaende.m),
                  decoration: BoxDecoration(
                    color: Marke.kartenFlaeche,
                    borderRadius: BorderRadius.circular(Radien.klein),
                  ),
                  child: Text(
                    () {
                      final gesamtTage = firma.geplanteTage > 0
                          ? firma.geplanteTage
                          : quartalsTage;
                      final geplanteSprints = firma.scrum.sprints.isNotEmpty
                          ? firma.scrum.sprints.length
                          : (gesamtTage / 14).ceil();
                      final akt =
                          firma.sprint(tag)?.nummer ?? ((tag ~/ 10) + 1);
                      return 'Sprint $akt von $geplanteSprints in Arbeit.';
                    }(),
                    style: const TextStyle(
                        color: Farben.textPrimaer, fontSize: typoMetaFein),
                  ),
                ),
              const SizedBox(height: Abstaende.m),
              PmRoadmapCpmKarte(
                backlog: BacklogQuelle.fuer(firma.projektart),
                velocityProTag: firma.kiRollen.isEmpty
                    ? SprintPlan.kapazitaetProTag
                    : firma.teamFuerAnalyse
                        .leistungAmTag(tag)
                        .clamp(0.25, 100.0),
                zielTage:
                    firma.geplanteTage > 0 ? firma.geplanteTage : quartalsTage,
              ),
            ],
          ),
        _ => ListView(
            padding: const EdgeInsets.all(10),
            children: [
              if (letzteHuerden.isNotEmpty) ...[
                _huerdenHinweis(letzteHuerden),
                const SizedBox(height: Abstaende.m),
              ],
              if (gesamt == 0)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: _LeerHinweis(
                    text: 'Noch kein Spielverlauf — das Board ist leer. '
                        'Tag für Tag weiterspielen, dann füllen sich die Spalten.',
                  ),
                ),
              // Status-Spalten immer zeigen: offen / in Arbeit / Review / fertig.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in spalten.entries)
                      Container(
                        width: 170,
                        margin: const EdgeInsets.only(right: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      e.key,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: typoMetaHalbfein,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: Abstaende.xs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: Marke.rahmenKarte,
                                      borderRadius:
                                          BorderRadius.circular(Radien.klein),
                                    ),
                                    child: Text(
                                      '${e.value.length}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: typoMikro,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (e.value.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  '— leer —',
                                  style: TextStyle(
                                    color: Colors.white24,
                                    fontSize: typoMikro,
                                  ),
                                ),
                              ),
                            for (final t in e.value) _ticketKarte(t),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
      },
    );
  }

  /// Sprint-Leiste: Sprint-Nummer, Zeitraum, Fortschritt und die heutigen
  /// Zeremonien. Damit sieht der Nutzer den Scrum-Takt ohne die Ansicht
  /// zu wechseln.
  Widget _sprintLeiste(Sprint? s, List<Zeremonie> heute) {
    if (s == null) {
      return Container(
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
        ),
        child: Text(
          tag == 0
              ? 'Sprint 1 beginnt nach dem Planning.'
              : 'Kein Sprint aktiv — das Quartal ist durchgeplant.',
          style: const TextStyle(color: Colors.white54, fontSize: typoMikro),
        ),
      );
    }
    final rest = s.endTag - tag;
    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: const Border(
          left: BorderSide(color: Farben.akzent, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Auf schmalen Geraeten passen die drei Texte nicht mehr in eine
          // Zeile (gemessen: 27 px Overflow bei 360 px Breite). Die linke
          // Gruppe darf schrumpfen (Ellipsis), der Rest rechts umbrechen.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  'Sprint ${s.nummer}/${firma.sprintAnzahl}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Flexible(
                child: Text(
                  'Tag ${s.startTag}–${s.endTag}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Farben.textGedaempft, fontSize: typoMikro),
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  rest == 0 ? 'Letzter Tag' : 'noch $rest Tage',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: rest <= 2 ? Farben.warnung : Colors.white54,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Ziel: ${s.ziel}',
            style:
                const TextStyle(color: Colors.white54, fontSize: typoMetaFein),
          ),
          const SizedBox(height: Abstaende.s),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: s.fortschritt(tag),
              minHeight: 6,
              backgroundColor: Farben.aktionsSockel,
              valueColor: const AlwaysStoppedAnimation(Farben.akzent),
            ),
          ),
          if (heute.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Heute im Kalender',
              style: TextStyle(
                color: Colors.white70,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Abstaende.xs),
            for (final z in heute)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${z.uhrzeit}  ${z.titel}',
                  style: const TextStyle(
                    color: Farben.akzent,
                    fontSize: typoMetaFein,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  /// Burndown: "Erledigt" gegen "Geplant" ueber die Quartalsdauer.
  ///
  /// Der Graph beantwortet die Frage, die ein Team im Sprint stellt:
  /// Reicht die Zeit noch? Verlorene Huerden-Tage verschieben die
  /// Ist-Linie nach unten — der Rueckstand wird sichtbar.
  Widget _burndown(Sprint? s) {
    // Ist-Stand: erledigte Arbeit abzueglich blockierter Tage.
    // Basis ist die Zahl der bisherigen Abschluesse (Merges + Bugfixes)
    // gegen den geplanten Umfang von rund einem Abschluss je zwei Tage.
    final geplantBisJetzt = max(1.0, tag / 2.0);
    final geschafft = firma.merges +
        firma.ereignisse.where((e) => e.type == EventType.bugFixed).length;
    // Verlorene Huerden-Tage zaehlen als nicht geleistete Arbeit — sie
    // druecken den Ist-Stand nach unten, statt unsichtbar zu bleiben.
    final verbleibend =
        (100 * (1 - (geschafft - firma.verloreneTage) / geplantBisJetzt))
            .clamp(0.0, 130.0)
            .toDouble();
    final ist = <VerlaufsPunkt>[
      for (int t = 0; t <= tag; t++) VerlaufsPunkt(t, verbleibend),
    ];

    return VerlaufsGraph(
      titel: s == null
          ? 'Burndown — verbleibende Arbeit (%)'
          : 'Burndown Sprint ${s.nummer} — verbleibende Arbeit (%)',
      einheit: '%',
      punkte: ist,
      farbe: Farben.akzentHell,
      zielwert: 0,
      zielLabel: 'Ziel',
      hoehe: 120,
    );
  }

  /// Sichtbarer Hinweis auf die Huerden des letzten Tages samt Lektion.
  Widget _huerdenHinweis(List<Huerde> huerden) => Container(
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: const Color(0xFF2A1B1B),
          borderRadius: BorderRadius.circular(Radien.klein),
          border: const Border(
            left: BorderSide(color: Farben.gefahr, width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber,
                    color: Farben.warnung, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Hürde (${huerden.length})',
                  style: const TextStyle(
                    color: Farben.warnung,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Abstaende.s),
            for (final h in huerden) ...[
              Text(
                h.titel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: typoBestandFliess,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Warum: ${h.warum}',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: typoMetaFein,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Lektion: ${h.lektion}',
                style: const TextStyle(
                  color: Farben.akzent,
                  fontSize: typoMetaFein,
                ),
              ),
            ],
          ],
        ),
      );

  Widget _ticketKarte(_Ticket t) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Marke.karteHoch,
          borderRadius: BorderRadius.circular(Radien.klein_),
          border: Border(left: BorderSide(color: t.farbe, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.titel,
              style: const TextStyle(color: Colors.white, fontSize: typoMikro),
            ),
            const SizedBox(height: Abstaende.s),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: t.farbe.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    t.typ,
                    style: TextStyle(
                      color: t.farbe,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Marke.rahmenKarte,
                    borderRadius: BorderRadius.circular(Radien.klein),
                  ),
                  child: Text(
                    '${t.punkte}',
                    style: const TextStyle(
                        color: Colors.white70, fontSize: typoMetaFein),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _Ticket {
  final String titel;
  final int punkte;
  final String typ;
  final Color farbe;
  _Ticket(this.titel, this.punkte, this.typ, this.farbe);
}

/// #95: Sichtbarer Hinweis statt gefakter Demo-Daten, wenn noch nichts passiert ist.
class _LeerHinweis extends StatelessWidget {
  final String text;
  const _LeerHinweis({required this.text});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Abstaende.xl),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoBestandFliess),
          ),
        ),
      );
}

/// Integration — Anmutung einer CI-Pipeline. GF-04/GF-05/GF-06: die
/// Pipeline zeigt echte Laeufe je Zweig, der Versionsverlauf den Git-Flow-
/// Graphen mit waehlbaren Sichten.
class IntegrationSkin extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final String? untertab;
  final ValueChanged<String>? onUntertabWechsel;

  /// Der heutige Tag (fuer die stabile Anzeige).
  final int tag;

  /// VER-03: Fuehrt eine Git-Flow-Aktion aus (Branches-Untertab).
  final void Function(GitFlowAktion aktion)? onGitFlowAktion;

  const IntegrationSkin({
    super.key,
    required this.firma,
    this.stil = ToolStil.boardOps,
    this.untertab,
    this.onUntertabWechsel,
    this.tag = 0,
    this.onGitFlowAktion,
  });

  @override
  Widget build(BuildContext context) {
    // GF-02: Der Graph kommt aus dem echten Ereignisprotokoll. Ist es leer
    // (alte Partie ohne Verlauf), wird ein Ersatz aus den Zaehlern gebaut.
    final graph = GitFlow.aus(firma.repoVerlauf.isNotEmpty
        ? firma.repoVerlauf
        : GitFlow.ersatzVerlauf(
            merges: firma.merges,
            reverted: firma.engine.s.reverted,
          ));
    final anmutung =
        anmutungFuer(stil, ProzessPhase.integration, art: firma.projektart);
    final tabs = anmutung.tabs;
    final laeufe = GitFlow.pipelineLaeufe(graph);

    Widget inhalt;
    switch (untertab) {
      case 'pipeline':
        inhalt = _pipeline(laeufe);
      case 'versionsverlauf':
        inhalt = GitFlowAnsicht(firma: firma, graph: graph);
      case 'branches':
        inhalt = _brancheListe(context, graph);
      case 'releases':
        inhalt = _releaseListe(graph);
      default:
        inhalt = _pipeline(laeufe);
    }

    return ToolSkin(
      werkzeugName: anmutung.badge,
      phaseLabel: 'Integration',
      stil: stil,
      sprintNummer: firma.sprint(tag)?.nummer ?? 1,
      phase: ProzessPhase.integration,
      art: firma.projektart,
      tabs: tabs,
      aktivTab: indexFuerUntertab(tabs, untertab),
      onTabWechsel: onUntertabWechsel == null
          ? null
          : (i) => onUntertabWechsel!(tabs[i].schluessel),
      tabKeyPrefix: 'integration',
      tabDatenVorhanden: {
        'pipeline': laeufe.isNotEmpty,
        'versionsverlauf': graph.commits.isNotEmpty,
        'branches': graph.zweige.isNotEmpty,
        'releases': graph.versionen.isNotEmpty,
      },
      child: inhalt,
    );
  }

  /// GF-04: Die letzten fuenf Pipeline-Laeufe mit laufender Nummer, Zweig und
  /// Commit-Hash. Die rote Stufe folgt der Ursache; Deploy nur main/release.
  Widget _pipeline(List<PipelineLauf> laeufe) {
    if (laeufe.isEmpty) {
      return const Center(
        child: Text('Noch kein Pipeline-Lauf',
            style: TextStyle(color: Farben.textGedaempft)),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(Abstaende.m),
      children: [
        for (final l in laeufe) _laufZeile(l),
      ],
    );
  }

  Widget _laufZeile(PipelineLauf l) {
    final rot = l.roteStufe != null;
    const stages = ['Build', 'Test', 'Analyse', 'Deploy'];
    return Container(
      key: Key('pipeline-lauf-${l.nummer}'),
      margin: const EdgeInsets.only(bottom: Abstaende.s),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.karteHoch,
        borderRadius: BorderRadius.circular(Radien.klein_),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  'Run #${l.nummer}  ·  ${l.zweig}',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    color: rot ? Farben.rotDunkel : Farben.erfolg,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l.commit,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Farben.textGedaempft,
                      fontSize: typoMikro,
                      fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.m),
          // GF-04: Die vier Stufen; die rote folgt der Ursache. Deploy
          // laeuft nur fuer main (Produktion) und release/* (Staging).
          Row(
            children: [
              for (int i = 0; i < stages.length; i++) ...[
                Expanded(
                  child: _stufe(
                    stages[i],
                    rot
                        ? stages[i] != l.roteStufe
                        : !(stages[i] == 'Deploy' && !l.deploy),
                  ),
                ),
                if (i < stages.length - 1)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.chevron_right,
                      color: Colors.white24,
                      size: 16,
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _brancheListe(BuildContext context, GitFlowGraph graph) {
    final zweige = graph.zweige;
    final laeufe = GitFlow.pipelineLaeufe(graph);
    return ListView(
      padding: const EdgeInsets.all(Abstaende.m),
      children: [
        // VER-03: Die vier Git-Flow-Aktionen des Spielers.
        for (final aktion in GitFlowAktion.values)
          _aktionsKnopf(context, aktion, graph, laeufe),
        const SizedBox(height: Abstaende.s),
        if (zweige.isEmpty) const Center(child: Text('Keine Zweige')),
        for (final z in zweige)
          Container(
            key: Key('zweig-${z.name}'),
            margin: const EdgeInsets.only(bottom: Abstaende.s),
            padding: const EdgeInsets.all(Abstaende.m),
            decoration: BoxDecoration(
              color: Marke.karteHoch,
              borderRadius: BorderRadius.circular(Radien.klein_),
            ),
            child: Row(
              children: [
                Text(gitSymbol(z.art),
                    style: TextStyle(
                        color: gitFarbe(z.art), fontSize: Typo.mikro.groesse)),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(z.name,
                          style: const TextStyle(
                              color: Colors.white, fontSize: typoLabel)),
                      const SizedBox(height: 2),
                      Text(
                        _zweigStatus(z, laeufe),
                        style: const TextStyle(
                            color: Farben.textGedaempft, fontSize: typoMikro),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// VER-03: Der Status eines Zweigs — offen/gemergt, Alter in Tagen und das
  /// Pipeline-Ergebnis des letzten Laufs auf diesem Zweig.
  String _zweigStatus(Zweig z, List<PipelineLauf> laeufe) {
    final alter = tag - z.tagErstellt;
    final lauf = laeufe.where((l) => l.zweig == z.name).toList();
    final pipeline = lauf.isEmpty
        ? ''
        : lauf.first.roteStufe == null
            ? ' · Pipeline grün'
            : ' · Pipeline rot (${lauf.first.roteStufe})';
    if (z.tagGemergt == null) {
      return 'offen · seit ${alter < 0 ? 0 : alter} Tagen$pipeline';
    }
    return 'gemergt Tag ${z.tagGemergt} · lebte ${alter < 0 ? 0 : alter} Tage$pipeline';
  }

  /// VER-03: Ein Aktions-Knopf im Branches-Untertab. Nur aktiv, wenn
  /// [GitFlow.aktionErlaubt] es zulaesst; deaktiviert nennt er den Grund.
  /// Vor dem Ausfuehren zeigt er eine Vorschau der Wirkung.
  Widget _aktionsKnopf(BuildContext context, GitFlowAktion aktion,
      GitFlowGraph graph, List<PipelineLauf> laeufe) {
    final erlaubt =
        GitFlow.aktionErlaubt(graph, aktion, reverted: firma.reverted);
    final (label, grund) = switch (aktion) {
      GitFlowAktion.releaseErstellen => (
          'Release-Branch erstellen',
          'erst ein Feature nach develop mergen'
        ),
      GitFlowAktion.releaseAbschliessen => (
          'Release abschließen',
          'kein Release offen'
        ),
      GitFlowAktion.hotfixStarten => (
          'Hotfix starten',
          'kein Produktionsvorfall'
        ),
      GitFlowAktion.hotfixAbschliessen => (
          'Hotfix abschließen',
          'kein Hotfix offen'
        ),
    };
    final (kosten, tage, risiko) = firma.engine.gitFlowVorschau(aktion);
    return Container(
      margin: const EdgeInsets.only(bottom: Abstaende.s),
      child: Material(
        color: erlaubt ? Marke.karteHoch : Marke.chip,
        borderRadius: BorderRadius.circular(Radien.klein_),
        child: InkWell(
          key: Key('gitflow-aktion-${aktion.name}'),
          borderRadius: BorderRadius.circular(Radien.klein_),
          onTap: erlaubt
              ? () =>
                  _aktionVorschau(context, aktion, label, kosten, tage, risiko)
              : null,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Abstaende.m, vertical: Abstaende.s),
            child: Row(
              children: [
                Icon(
                  erlaubt ? Icons.play_circle_outline : Icons.lock_outline,
                  size: 18,
                  color: erlaubt ? Farben.akzent : Farben.textGedaempft,
                ),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Text(
                    erlaubt ? label : '$label — $grund',
                    style: TextStyle(
                      color: erlaubt ? Colors.white : Farben.textGedaempft,
                      fontSize: typoLabel,
                      fontWeight: erlaubt ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// VER-03: Die Vorschau vor dem Ausfuehren — Kosten, Zeit, Risiko — und
  /// ein Bestaetigen-Knopf, der die Aktion an die Shell meldet.
  void _aktionVorschau(BuildContext context, GitFlowAktion aktion, String label,
      double kosten, int tage, double risiko) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(Abstaende.l),
        decoration: const BoxDecoration(
          color: Farben.flaeche1,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(KitRadien.sheet),
            topRight: Radius.circular(KitRadien.sheet),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoTextKlein,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: Abstaende.m),
            Text(
              'Kosten: ${kosten.toStringAsFixed(0)} € · Zeit: $tage Tag(e) · '
              'Risiko: ${(risiko * 100).toStringAsFixed(0)} %',
              style: const TextStyle(
                  color: Farben.textGedaempft, fontSize: typoLabel),
            ),
            const SizedBox(height: Abstaende.l),
            SizedBox(
              width: double.infinity,
              child: SpielKnopf(
                key: const Key('gitflow-aktion-bestaetigen'),
                rolle: KnopfRolle.primaer,
                beschriftung: 'Ausführen',
                onDruck: () {
                  Navigator.of(ctx).pop();
                  onGitFlowAktion?.call(aktion);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _releaseListe(GitFlowGraph graph) {
    final versionen = graph.versionen;
    if (versionen.isEmpty) {
      return const Center(child: Text('Noch kein Release'));
    }
    return ListView(
      padding: const EdgeInsets.all(Abstaende.m),
      children: [
        for (final v in versionen.reversed)
          Container(
            key: Key('release-${v.bezeichnung}'),
            margin: const EdgeInsets.only(bottom: Abstaende.s),
            padding: const EdgeInsets.all(Abstaende.m),
            decoration: BoxDecoration(
              color: Marke.karteHoch,
              borderRadius: BorderRadius.circular(Radien.klein_),
            ),
            child: Row(
              children: [
                const Text('●',
                    style: TextStyle(
                        color: Farben.gitMain, fontSize: typoTextKlein)),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Text(v.bezeichnung,
                      style: const TextStyle(
                          color: Colors.white, fontSize: typoLabel)),
                ),
                Text('Tag ${v.tag}',
                    style: const TextStyle(
                        color: Farben.textGedaempft, fontSize: typoMikro)),
              ],
            ),
          ),
      ],
    );
  }

  /// Eine Pipeline-Stufe (gruen oder rot). GF-04.
  Widget _stufe(String name, bool gruen) => Column(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: gruen ? Farben.erfolg : Farben.rotDunkel,
            ),
            child: Icon(
              gruen ? Icons.check : Icons.close,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(height: Abstaende.xs),
          Text(name,
              style: const TextStyle(
                  color: Colors.white54, fontSize: typoMetaFein)),
        ],
      );
}
