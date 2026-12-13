// AN-01: Der Analyse-Bereich — zeigt ALLE zwoelf Graphen aus `dynamik.dart`.
//
// WARUM ES DIESE SEITE GIBT:
//   In `lib/render/dynamik.dart` standen zwoelf Graph-Widgets; sieben davon
//   wurden von KEINER Ansicht gebaut (ZielFortschrittGraph, MomentumCockpit,
//   TradeoffPlot, EreignisKapitalGraph, BurndownGraph, HeatmapGraph,
//   VorNachBalken). Gebaut, nie gezeigt. Diese Seite holt sie ins Licht —
//   aus dem MENUE und aus dem SPIEL erreichbar — in drei Gruppen:
//
//     Geld          : Budget, Burn-Rate, Ereignis-Kapital, Vor/Nach
//     Arbeit        : Burndown, Heatmap, Ziel-Fortschritt
//     Entscheidungen: Timeline, Trade-off, Momentum, KI
//
// Ohne laufende Partie (Aufruf aus dem Menue) zeigt jeder Graph seinen
// NULLZUSTAND — kein erfundener Wert. Nur Markenfarben, kein Chart-Paket.

import 'package:flutter/material.dart';

import '../core/code_review.dart';
import '../core/perspektive.dart';
import 'analyse_daten.dart';
import 'dynamik.dart';
import 'graphen.dart';
import 'marke.dart';
import 'pm_workbench_karte.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Die Analyse-Seite. [daten] traegt die echten Spielwerte (oder den
/// Nullzustand) — die Seite selbst rechnet nichts, sie ordnet nur an.
class AnalyseSeite extends StatelessWidget {
  final AnalyseDaten daten;
  final VoidCallback? onZurueck;

  /// DSH-08: Ist [aktiveRolle] gesetzt, erscheinen zuerst die primären
  /// Diagramme dieser Rolle; die übrigen liegen eingeklappt darunter.
  final SpielerRolle? aktiveRolle;

  const AnalyseSeite({
    super.key,
    required this.daten,
    this.onZurueck,
    this.aktiveRolle,
  });

  List<({String id, String gruppe, String was, Widget graph})> _alleKarten() =>
      [
        (
          id: 'dashboard',
          gruppe: 'Geld',
          was:
              'Was zeigt das? Kapitalverlauf mit eingezeichnetem Startbudget — '
                  'fällt die Linie darunter, arbeitet die Firma mit Verlust.',
          graph: VerlaufsGraph(
            titel: 'Budget — Kapitalverlauf',
            einheit: '€',
            punkte: daten.budget,
            farbe: Marke.gruen,
            nullLinie: true,
            hoehe: 130,
          ),
        ),
        (
          id: 'burnrate',
          gruppe: 'Geld',
          was: 'Was zeigt das? Einnahmen gegen Ausgaben je Tag und den '
              'Countdown bis zur Insolvenz (bei aktuellem Netto-Burn).',
          graph: BurnRateGraph(
            reihe: daten.burnReihe,
            kapital: daten.firma?.kapital ?? 0,
            nettoBurn: daten.nettoBurn,
            countdownTage: daten.countdown,
          ),
        ),
        (
          id: 'ereignis-kapital',
          gruppe: 'Geld',
          was: 'Was zeigt das? Die Kapitalkurve MIT Ereignis-Markern (Merge, '
              'Release, Hürde) und der Schattenlinie ohne Entscheidungen.',
          graph: EreignisKapitalGraph(
            kapital: daten.ereignisKapital,
            schatten: daten.schatten,
            marker: daten.marker,
          ),
        ),
        (
          id: 'vor-nach',
          gruppe: 'Geld',
          was: 'Was zeigt das? Die Wirkung der letzten Entscheidung — Kapital, '
              'Qualität und Schulden vorher/nachher.',
          graph: VorNachBalken(wirkung: daten.letzteEntscheidung),
        ),
        (
          id: 'burndown',
          gruppe: 'Arbeit',
          was: 'Was zeigt das? Den Restaufwand im Sprint gegenüber der '
              'Ideal-Linie (gleichmässiger Abbau bis Sprintende).',
          graph: BurndownGraph(
            ist: daten.burndownIst,
            ideal: daten.burndownIdeal,
            umfang: daten.burndownUmfang,
          ),
        ),
        (
          id: 'heatmap',
          gruppe: 'Arbeit',
          was: 'Was zeigt das? Den Kapital-Netto je Woche als Farbband — '
              'grün = Woche mit Plus, rot = Woche mit Minus.',
          graph: HeatmapGraph(zeilen: daten.heatmap),
        ),
        (
          id: 'ziele',
          gruppe: 'Arbeit',
          was: 'Was zeigt das? Den Fortschritt der Quartalsziele — erfüllt, '
              'auf Kurs oder in Gefahr.',
          graph: ZielFortschrittGraph(
            fortschritte: daten.ziele,
            stichtag: daten.firma?.geplanteTage ?? 90,
            tag: daten.tag,
          ),
        ),
        (
          id: 'timeline',
          gruppe: 'Entscheidungen',
          was: 'Was zeigt das? Die getroffenen Entscheidungen als Zeitlinie '
              'mit ihrem Kapital-Effekt.',
          graph: EntscheidungsTimelineGraph(
            marken: daten.timeline,
            bisTag: daten.tag,
          ),
        ),
        (
          id: 'tradeoff',
          gruppe: 'Entscheidungen',
          was: 'Was zeigt das? Den Pfad Qualität gegen Kapital — der '
              'Trade-off, den jede Entscheidung verschiebt.',
          graph: TradeoffPlot(punkte: daten.tradeoff),
        ),
        (
          id: 'momentum',
          gruppe: 'Entscheidungen',
          was: 'Was zeigt das? Die Veränderung des Kapitals gegenüber der '
              'Vorwoche samt Prognose bis zum Stichtag.',
          graph: MomentumCockpit(zeilen: daten.momentum, wochen: 1),
        ),
        (
          id: 'ki',
          gruppe: 'Entscheidungen',
          was:
              'Was zeigt das? Den KI-Beitrag zum Durchsatz über die Projektzeit '
                  '(unten Menschen, oben KI) — ohne Abo der Nullzustand.',
          graph: KiDurchsatzGraph(reihe: daten.kiDurchsatz),
        ),
        (
          id: 'raetsel',
          gruppe: 'Code-Rätsel',
          was: 'Was zeigt das? Wie viele Code-Rätsel versucht und gelöst '
              'wurden, das schwächste Thema und der Bonus gesamt.',
          graph: _raetselStatistik(daten.raetselStatistik),
        ),
        (
          id: 'pm-evm',
          gruppe: 'PM-Algorithmen',
          was: 'Was zeigt das? Earned Value Management: Planwert (PV), '
              'Leistungswert (EV) und Ist-Kosten (AC) samt CPI/SPI/EAC.',
          graph: PmEvmGraph(bericht: daten.evmBericht),
        ),
        (
          id: 'pm-cpm',
          gruppe: 'PM-Algorithmen',
          was: 'Was zeigt das? Den kritischen Pfad (TF = 0) und PERT-Puffer '
              '(P50/P85/P95) des offenen Projekt-DAGs.',
          graph: PmCpmSlackGraph(cpm: daten.cpmErgebnis),
        ),
        (
          id: 'pm-wsjf',
          gruppe: 'PM-Algorithmen',
          was: 'Was zeigt das? WSJF-Priorisierung nach Cost-of-Delay und die '
              'exakte 0/1-Knapsack-Auswahl gegen Heuristiken.',
          graph: PmWsjfParetoGraph(ergebnis: daten.knapsackErgebnis),
        ),
        (
          id: 'pm-brooks',
          gruppe: 'PM-Algorithmen',
          was: 'Was zeigt das? Brooks\'s-Law-Kommunikationsverlust n(n-1)/2 '
              'und die Kingman-VUT-Warteschlangenkurve.',
          graph: PmBrooksKingmanGraph(brooks: daten.brooksAnalyse),
        ),
      ];

  String _wasMitRolle(String basisWas, RollenPerspektive? p) {
    if (p == null) return basisWas;
    return '$basisWas (${p.kuerzel}-Sicht: ${p.kernfrage})';
  }

  @override
  Widget build(BuildContext context) {
    final karten = _alleKarten();
    final p =
        aktiveRolle != null ? PerspektivenKatalog.fuer(aktiveRolle!) : null;

    return Scaffold(
      backgroundColor: Marke.hintergrund,
      appBar: onZurueck == null
          ? null
          : AppBar(
              backgroundColor: Marke.kartenFlaeche,
              leading: SpielKnopf.icon(
                key: const Key('analyse-zurueck'),
                beschriftung: 'Zurück',
                iconData: Icons.arrow_back,
                rolle: KnopfRolle.sekundaer,
                onDruck: onZurueck,
              ),
              title: const Text('Analyse'),
            ),
      body: ListView(
        key: const Key('analyse-liste'),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          if (!daten.hatLaufendePartie) _leerHinweis(),
          if (p == null) ...[
            _gruppe('Geld'),
            for (final k in karten.where((e) => e.gruppe == 'Geld'))
              _karte(k.id, k.was, k.graph),
            const SizedBox(height: Abstaende.s),
            _gruppe('Arbeit'),
            for (final k in karten.where((e) => e.gruppe == 'Arbeit'))
              _karte(k.id, k.was, k.graph),
            const SizedBox(height: Abstaende.s),
            _gruppe('Entscheidungen'),
            for (final k in karten.where((e) => e.gruppe == 'Entscheidungen'))
              _karte(k.id, k.was, k.graph),
            _gruppe('Code-Rätsel'),
            for (final k in karten.where((e) => e.gruppe == 'Code-Rätsel'))
              _karte(k.id, k.was, k.graph),
            const SizedBox(height: Abstaende.s),
            _gruppe('PM-Algorithmen'),
            for (final k in karten.where((e) => e.gruppe == 'PM-Algorithmen'))
              _karte(k.id, k.was, k.graph),
          ] else ...[
            KeyedSubtree(
              key: const Key('analyse-rollen-hinweis'),
              child: _gruppe('Fokus: ${p.name} (${p.kuerzel})'),
            ),
            for (final id in p.analyseDiagrammIds)
              for (final k in karten.where((e) => e.id == id))
                _karte(k.id, _wasMitRolle(k.was, p), k.graph),
            const SizedBox(height: Abstaende.s),
            ExpansionTile(
              key: const Key('analyse-weitere-diagramme'),
              tilePadding: const EdgeInsets.symmetric(horizontal: 4),
              collapsedIconColor: Farben.textSekundaer,
              iconColor: Farben.akzent,
              title: Text(
                'Weitere Diagramme (${karten.where((k) => !p.analyseDiagrammIds.contains(k.id)).length})',
                style: const TextStyle(
                  color: Farben.textSekundaer,
                  fontSize: typoTextKlein,
                  fontWeight: FontWeight.w700,
                ),
              ),
              children: [
                for (final k in karten
                    .where((e) => !p.analyseDiagrammIds.contains(e.id)))
                  _karte(k.id, _wasMitRolle(k.was, p), k.graph),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// CR-10: Die Raetsel-Statistik als kompakte Karte.
  Widget _raetselStatistik(RaetselStatistik s) {
    final quoteText =
        s.versucht == 0 ? '—' : '${(s.geloest / s.versucht * 100).round()} %';
    return Column(
      key: const Key('analyse-raetsel-statistik'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Gelöst ${s.geloest} von ${s.versucht} · Quote $quoteText',
          style: const TextStyle(color: Colors.white, fontSize: typoTextKlein),
        ),
        const SizedBox(height: Abstaende.xs),
        Text(
          s.schwaichstesThema == null
              ? 'Noch kein Thema beantwortet.'
              : 'Schwächstes Thema: ${s.schwaichstesThema}',
          style: const TextStyle(color: Colors.white54, fontSize: typoMikro),
        ),
        const SizedBox(height: Abstaende.xs),
        Text(
          'Bonus gesamt: +${s.bonusGesamt.round()} €',
          style: const TextStyle(color: Farben.erfolg, fontSize: typoMikro),
        ),
      ],
    );
  }

  /// Eine Gruppe (Geld/Arbeit/Entscheidungen).
  Widget _gruppe(String titel) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
        child: Text(
          titel,
          style: const TextStyle(
            color: Marke.blau,
            fontSize: typoTextKlein,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      );

  /// Eine Graph-Karte mit dem verlangten Satz „Was zeigt das?".
  /// AV-07: Die Karte traegt ein Semantics-Label mit dem Titel des Graphen und
  /// dem Erklaersatz — eine reine CustomPaint-Grafik ist fuer Screenreader
  /// sonst stumm (kein Text, keine Achsen).
  Widget _karte(String id, String was, Widget graph) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Semantics(
          container: true,
          label: was,
          child: Column(
            key: Key('analyse-$id'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: graph),
              const SizedBox(height: Abstaende.xs),
              Text(
                was,
                style:
                    const TextStyle(color: Colors.white54, fontSize: typoMikro),
              ),
            ],
          ),
        ),
      );

  Widget _leerHinweis() => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: LeerZustand(
          icon: Icons.analytics_outlined,
          titel: 'Keine laufende Partie',
          nachricht:
              'Die Graphen zeigen ihren Nullzustand. Startet ein Spiel, um echte Verläufe zu sehen.',
        ),
      );
}
