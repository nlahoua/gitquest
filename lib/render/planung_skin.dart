// Das interaktive Planning — die sichtbare Seite der Planungs-Entscheidung.
//
// Ein Planning ist kein Formular, sondern eine Wahl unter Druck: der
// Backlog ist fast dreimal so gross wie der Sprint. Diese Ansicht macht
// die drei Entscheidungen greifbar:
//
//   * ZIEHEN — ein Item wandert in den Sprint. Die Punkte laufen gegen
//     den Kapazitaetsbalken und faerben ihn rot, wenn es zu viel wird.
//   * GRUNDLAGE — eine Story ohne Voraussetzung ist ziehbar, aber das
//     Spiel sagt VORHER, was ihr fehlt. Der Spieler darf es trotzdem.
//   * LIEGEN LASSEN — was nicht gezogen wird, bleibt im Backlog. Bei
//     3-facher Ueberdeckung ist das der Normalfall, nicht der Fehler.
//
// Diese Ansicht zeigt seit dem Backlog-Umbau ZWEI Reiter:
//   * PRODUCT BACKLOG — der Vorrat: alle Anforderungen der Projektart,
//     priorisiert, mit Story Points und Voraussetzungen. Hier laeuft das
//     Planning Poker.
//   * SPRINT BACKLOG — der Auftrag des laufenden Sprints: die gezogenen
//     Stories mit Status/Fortschritt. Hier wird abgeschlossen.
//
// Nichts friert ein: Stories lassen sich jederzeit ziehen und zuruecklegen,
// und JEDE Anforderung laesst sich bearbeiten (Titel, Prioritaet) — auch
// mitten im Sprint. Die Ansicht haengt NICHT am Sprint-Starttag.
//
// Die Ansicht bucht nichts. Sie meldet die fertige Auswahl ueber
// [onUebernehmen]; die Shell bucht (Planning-Aufwand) und uebernimmt den
// Plan. So bleibt die Trennung: UI entscheidet, Engine rechnet.

import 'package:flutter/material.dart';
import '../core/backlog.dart';
import '../core/pm_algorithmen.dart';
import '../core/schaetzung.dart';
import '../core/sim_beratung.dart';
import 'pm_workbench_karte.dart';
import 'schaetz_graph.dart';
import 'marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'sim_beratung_skin.dart';

/// Farbe je Rangstufe. Muss/Soll auffaellig, Spaeter blass.
Color rangFarbe(Rang r) => switch (r) {
      Rang.muss => Farben.fehlerHell,
      Rang.soll => Farben.warnung,
      Rang.kann => Farben.akzent,
      Rang.spaeter => Farben.neutral,
    };

/// Die Planungsansicht: Product Backlog und Sprint Backlog.
///
/// Zwei Reiter statt zweier Spalten — ein Telefon traegt keine zwei
/// Spalten. Der Product-Backlog-Reiter ist der Vorrat, der Sprint-Reiter
/// der Auftrag des laufenden Sprints.
class PlanningAnsicht extends StatefulWidget {
  /// Der aktuelle Entwurf (was schon im Sprint liegt).
  final SprintPlan plan;

  /// Die Nummer des Sprints, der hier geplant wird. Die Ansicht ist fuer
  /// JEDEN Sprint dieselbe — nur die Nummer und die Erfahrungswerte
  /// unterscheiden sich.
  final int sprintNummer;

  /// Callback: Item ziehen bzw. zuruecklegen. Die Shell haelt den Plan.
  final void Function(Anforderung) onZiehen;
  final void Function(String id) onZuruecklegen;

  /// Callback: Plan abschliessen. Die Shell bucht und schliesst das Planning.
  final VoidCallback onUebernehmen;

  /// Callback: Planning ueberspringen. Keine Buchung, kein Urteil — der
  /// Sprint laeuft unveraendert, als waere an seinem Starttag nichts geplant.
  final VoidCallback onUeberspringen;

  /// Ist das Planning schon abgeschlossen? Dann nur noch Anzeige.
  final bool abgeschlossen;

  /// Callback: eine Anforderung BEARBEITEN. Die Shell oeffnet den Dialog
  /// und schreibt die Aenderung ueber den Plan zurueck. Bleibt er der
  /// No-Op, ist die Ansicht wie vorher — nur ohne Bearbeiten-Knopf.
  final void Function(Anforderung) onBearbeiten;

  /// Callback: eine NEUE Anforderung anlegen. Die Shell oeffnet den Dialog
  /// und fuegt sie dem Plan hinzu. Bleibt er der No-Op, entfaellt der Knopf.
  final VoidCallback onNeu;

  /// Callback: die Prioritaet einer Anforderung um eine Stufe heben/senken.
  /// [hoch] = true hebt (naeher an Muss), false senkt.
  final void Function(Anforderung, bool) onRang;

  /// Die Erfahrungswerte fuer die Schaetzgenauigkeit: (Umfang, Punkte).
  ///
  /// Sie kommen von aussen herein, nicht aus dem Plan — wer schon
  /// geliefert hat, weiss wie gross eine 3er-Story wirklich ist. Beim
  /// ersten Sprint ist die Liste leer, und genau das zeigt der Graph:
  /// ohne Vergleichswert gibt es kein Intervall.
  final List<SchaetzPunkt> belegPunkte;

  /// Die gepokerten Story Points je Story-ID (Planning Poker). Sie
  /// ersetzen den stillen Richtwert fuer die Anzeige und den Sprint —
  /// fehlt eine Story hier, gilt weiterhin [Anforderung.punkte].
  final Map<String, int> pokerPunkte;

  /// Callback: Poker fuer eine Story oeffnen. Die Shell zeigt den Dialog
  /// und meldet das Ergebnis zurueck in den Plan. Bleibt er der No-Op,
  /// verhaelt sich die Ansicht wie vorher (kein Bruch des Flows).
  final void Function(Anforderung) onPoker;

  /// AN-03 (Einbauort 1): Die Monte-Carlo-BERATUNG zum aktuellen Plan —
  /// Siegchance plus Endkapitalband (p10/p90). Sie wird von aussen
  /// gerechnet (lib/core/sim_beratung.dart) und hier nur GEZEIGT; bleibt
  /// sie null, sieht die Ansicht aus wie zuvor.
  final SimBeratung? beratung;

  /// START-04: Den Vorschlag uebernehmen — der Sprint wird automatisch
  /// auf ~85 % der Kapazitaet gefuellt ([SprintPlan.vorschlag]). Die Shell
  /// ersetzt den Entwurf; bleibt er der No-Op, entfaellt der Knopf.
  final VoidCallback onVorschlag;

  /// UX-06: 0 = Product Backlog, 1 = Sprint Backlog.
  final int? initialerTab;

  const PlanningAnsicht({
    super.key,
    required this.plan,
    this.sprintNummer = 1,
    required this.onZiehen,
    required this.onZuruecklegen,
    required this.onUebernehmen,
    this.onUeberspringen = _noop,
    this.abgeschlossen = false,
    this.belegPunkte = const [],
    this.pokerPunkte = const {},
    this.onPoker = _noopItem,
    this.onBearbeiten = _noopItem,
    this.onNeu = _noop,
    this.onRang = _noopRang,
    this.beratung,
    this.onVorschlag = _noop,
    this.initialerTab,
  });

  static void _noop() {}
  static void _noopItem(Anforderung _) {}
  static void _noopRang(Anforderung _, bool __) {}

  /// Der gueltige Punktewert einer Story: das Poker-Ergebnis, wenn es
  /// eines gibt, sonst der Richtwert aus der Diff-Groesse.
  int punkteFuer(Anforderung a) => pokerPunkte[a.id] ?? a.punkte;

  /// Die Summe der gezogenen Punkte MIT Poker-Ergebnissen. Sie ist die
  /// Zahl, mit der der Plan wirklich rechnet — nicht mehr der stille
  /// Richtwert.
  int get gezogenePunkteMitPoker =>
      plan.gezogen.fold(0, (s, a) => s + punkteFuer(a));

  @override
  State<PlanningAnsicht> createState() => _PlanningAnsichtState();
}

class _PlanningAnsichtState extends State<PlanningAnsicht> {
  /// Welcher Reiter offen ist: 0 = Product Backlog, 1 = Sprint Backlog.
  late int _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialerTab ?? 1;
  }

  PlanningAnsicht get w => widget;
  SprintPlan get plan => widget.plan;

  @override
  void didUpdateWidget(PlanningAnsicht alt) {
    super.didUpdateWidget(alt);
    if (widget.initialerTab != null &&
        widget.initialerTab != alt.initialerTab) {
      _tab = widget.initialerTab!;
    } else if (alt.sprintNummer != widget.sprintNummer) {
      _tab = 1;
    }
  }

  int punkteFuer(Anforderung a) => w.punkteFuer(a);
  int get gezogenePunkteMitPoker => w.gezogenePunkteMitPoker;

  @override
  Widget build(BuildContext context) {
    // Nur der Kopf scrollt nicht — die Listen scrollen einzeln.
    //
    // UI-05: Mit den angehobenen Schriften braucht der Kopf mehr Hoehe. Steht
    // in einem sehr flachen Rahmen (Test/Schmalgeraet) zu wenig Platz bereit,
    // laeuft die Column sonst ueber. Der Kopf darf daher SCHRUMPFEN
    // (Flexible + shrink); die Listen behalten ihren Expanded-Rest.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          fit: FlexFit.loose,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kapazitaetsKopf(),
                _tabLeiste(),
              ],
            ),
          ),
        ),
        Expanded(child: _tab == 0 ? _productBacklog() : _sprintBacklog()),
        if (!w.abgeschlossen) _aktionsLeiste(),
      ],
    );
  }

  /// Die Reiterleiste: Product Backlog (Vorrat) und Sprint Backlog (Auftrag).
  Widget _tabLeiste() => Container(
        color: Marke.leiste,
        child: Row(
          children: [
            _tabKnopf(0, 'Product Backlog', '${_offen().length} offen'),
            _tabKnopf(1, 'Sprint Backlog', '${plan.gezogen.length} im Sprint'),
          ],
        ),
      );

  Widget _tabKnopf(int i, String titel, String unter) => Expanded(
        child: GestureDetector(
          key: ValueKey('tab-$i'),
          onTap: () => setState(() => _tab = i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: _tab == i ? Farben.akzent : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            // UI-05: Mit den groesseren Schriften braucht der Reiter mehr
            // Hoehe. Er wird daher NICHT mehr auf eine feste Hoehe gezwungen,
            // sondern darf wachsen (mainAxisSize.min) — die Leiste waechst
            // mit, statt zu ueberlaufen.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _tab == i ? Colors.white : Farben.textGedaempft,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  unter,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Farben.textGedaempft, fontSize: typoMetaFein),
                ),
              ],
            ),
          ),
        ),
      );

  List<Anforderung> _offen() =>
      plan.backlog.where((a) => !plan.gezogeneIds.contains(a.id)).toList();

  /// Der PRODUCT Backlog: der Vorrat. Priorisiert, mit Story Points und
  /// Voraussetzungen — hier laeuft das Planning Poker. Neue Anforderungen
  /// entstehen hier.
  Widget _productBacklog() {
    final offen = _offen();
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Was zuerst? Erst die Fundamente, dann die Funktionen.',
                style:
                    TextStyle(color: Farben.textGedaempft, fontSize: typoMikro),
              ),
            ),
            SpielKnopf.kompakt(
              key: const Key('anforderung-neu'),
              rolle: KnopfRolle.tertiaer,
              icon: Icons.add,
              beschriftung: 'Neue Anforderung',
              onDruck: w.onNeu,
            ),
          ],
        ),
        if (!w.abgeschlossen) ...[
          const SizedBox(height: Abstaende.s),
          Row(
            children: [
              Expanded(
                child: SpielKnopf.kompakt(
                  key: const Key('vorschlag-uebernehmen'),
                  beschriftung: 'Vorschlag übernehmen',
                  rolle: KnopfRolle.sekundaer,
                  onDruck: w.onVorschlag,
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: SpielKnopf.kompakt(
                  key: const Key('planung-ueberspringen'),
                  beschriftung: 'Planning überspringen',
                  rolle: KnopfRolle.sekundaer,
                  onDruck: w.onUeberspringen,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: Abstaende.xs),
        if (offen.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'Der Vorrat ist leer — alles ist im Sprint.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMetaHalbfein),
            ),
          )
        else
          for (final a in offen) _itemKarte(a, imSprint: false),
        const SizedBox(height: Abstaende.m),
        _urteilKasten(),
      ],
    );
  }

  /// Der SPRINT Backlog: der Auftrag des laufenden Sprints. Hier stehen
  /// Status/Fortschritt, hier wird gepokert, hier wird abgeschlossen.
  /// Stories lassen sich jederzeit wieder entfernen.
  Widget _sprintBacklog() {
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _schaetzKasten(),
        const SizedBox(height: Abstaende.m),
        Row(
          children: [
            Expanded(
              child: SpielKnopf.kompakt(
                key: const Key('vorschlag-uebernehmen'),
                beschriftung: 'Vorschlag übernehmen',
                rolle: KnopfRolle.sekundaer,
                onDruck: w.onVorschlag,
              ),
            ),
            const SizedBox(width: Abstaende.s),
            Expanded(
              child: SpielKnopf.kompakt(
                key: const Key('planung-ueberspringen'),
                beschriftung: 'Planning überspringen',
                rolle: KnopfRolle.sekundaer,
                onDruck: w.onUeberspringen,
              ),
            ),
          ],
        ),
        const SizedBox(height: Abstaende.s),
        PmSprintOptimiererLeiste(
          plan: plan,
          pokerPunkte: w.pokerPunkte,
          abgeschlossen: w.abgeschlossen,
          onOptimiere: w.abgeschlossen ? null : _wsjfKnapsackUebernehmen,
        ),
        const SizedBox(height: Abstaende.m),
        _abschnitt(
          'Im Sprint (${plan.gezogen.length})',
          plan.gezogen.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Noch nichts gezogen — tippe ein Item im Product Backlog an.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMetaHalbfein),
                  ),
                )
              : Column(
                  children: [
                    for (final a in plan.gezogen) _itemKarte(a, imSprint: true),
                  ],
                ),
        ),
        const SizedBox(height: Abstaende.m),
        _urteilKasten(),
      ],
    );
  }

  /// FIX-05 / UX-04: Nur "Sprint starten" bleibt als feste Aktionsleiste.
  /// Die anderen Knöpfe ("Vorschlag übernehmen", "Überspringen") scrollen mit.
  Widget _aktionsLeiste() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: const BoxDecoration(
        color: Farben.flaeche2,
        border: Border(top: BorderSide(color: Farben.rahmen, width: 1)),
      ),
      child: SpielKnopf(
        key: const Key('planung-abschliessen'),
        beschriftung: plan.gezogen.isEmpty
            ? 'Erst Stories ziehen'
            : 'Sprint starten ($gezogenePunkteMitPoker P)',
        rolle: KnopfRolle.primaer,
        onDruck: plan.gezogen.isEmpty ? null : w.onUebernehmen,
      ),
    );
  }

  Widget _itemKarte(Anforderung a, {required bool imSprint}) {
    final fehlt = imSprint
        ? Backlog.fehlendeVoraussetzungen(a, plan.gezogeneIds)
        : const <String>[];
    final hatFehler = fehlt.isNotEmpty;
    final farbe = rangFarbe(a.rang);
    // Der gepokerte Wert, wenn vorhanden — sonst der Richtwert.
    final gepokert = w.pokerPunkte[a.id];
    final punkte = gepokert ?? a.punkte;

    return Container(
      // Stabiler Schluessel je Story und Bereich: Tests und Automation
      // koennen eine Karte eindeutig adressieren, auch wenn eine Story
      // zwischen Sprint und Backlog wandert (die Titel-Texte existieren
      // dann doppelt).
      key: ValueKey('story-${imSprint ? 'sprint' : 'backlog'}-${a.id}'),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: Marke.karteHoch,
        borderRadius: BorderRadius.circular(Radien.klein_),
        border: Border(
          left: BorderSide(
            color: hatFehler ? Farben.fehlerHell : farbe,
            width: 3,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radien.klein_),
          onTap: w.abgeschlossen
              ? null
              : () => imSprint ? w.onZuruecklegen(a.id) : w.onZiehen(a),
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _chip(a.groesse, farbe),
                    const SizedBox(width: 5),
                    // Gepokert: der Wert ist mit Amber hervorgehoben — er
                    // ist eine Team-Entscheidung, keine Ableitung.
                    _chip(
                      '${punkte}P',
                      gepokert != null ? Colors.amber : Colors.white54,
                    ),
                    const SizedBox(width: 5),
                    _chip(a.rang.bezeichnung, farbe),
                    if (a.istBug) ...[
                      const SizedBox(width: 5),
                      _chip('Bug', Farben.fehlerHell),
                    ],
                    if (a.istFundament) ...[
                      const SizedBox(width: 5),
                      _chip('Fundament', Farben.violett),
                    ],
                    if (a.istBallast) ...[
                      const SizedBox(width: 5),
                      _chip('Ballast', Farben.neutral),
                    ],
                    const Spacer(),
                    Icon(
                      imSprint ? Icons.remove_circle_outline : Icons.add_circle,
                      size: 16,
                      color: imSprint ? Farben.warnung : Farben.akzentHell,
                    ),
                  ],
                ),
                const SizedBox(height: Abstaende.xs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.titel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    // Die Poker-Aktion steht NUR im Sprint: gepokert wird,
                    // was wirklich gebaut werden soll — nicht der ganze
                    // Backlog.
                    if (imSprint && !w.abgeschlossen)
                      GestureDetector(
                        onTap: () => w.onPoker(a),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: Colors.amber.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.style,
                                  color: Colors.amber, size: 11),
                              const SizedBox(width: 3),
                              Text(
                                gepokert != null ? 'Erneut' : 'Schätzen',
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontSize: typoMetaFein,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                // Bearbeiten und Prioritaet: jederzeit, in jedem Bereich —
                // auch mitten im Sprint. Die Story Points haengen am Churn
                // und sind daher nicht frei editierbar; Titel und
                // Prioritaet sind es.
                const SizedBox(height: Abstaende.xs),
                Wrap(
                  spacing: Abstaende.xs,
                  runSpacing: 4,
                  children: [
                    _miniAktion(
                      key: ValueKey('rang-hoch-${a.id}'),
                      icon: Icons.keyboard_arrow_up,
                      label: 'Priorität hoch',
                      onTap:
                          a.rang == Rang.muss ? null : () => w.onRang(a, true),
                    ),
                    _miniAktion(
                      key: ValueKey('rang-runter-${a.id}'),
                      icon: Icons.keyboard_arrow_down,
                      label: 'Priorität runter',
                      onTap: a.rang == Rang.spaeter
                          ? null
                          : () => w.onRang(a, false),
                    ),
                    _miniAktion(
                      key: ValueKey('bearbeiten-${a.id}'),
                      icon: Icons.edit,
                      label: 'Bearbeiten',
                      onTap: () => w.onBearbeiten(a),
                    ),
                  ],
                ),
                if (gepokert != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Poker-Konsens: $gepokert P (statt Richtwert ${a.punkte} P)',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (hatFehler) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Fehlt noch: ${fehlt.map((f) => plan.finde(f)?.titel ?? f).join(", ")}',
                    style: const TextStyle(
                      color: Farben.fehlerHell,
                      fontSize: typoMikro,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (a.begruendung != null)
                    Text(
                      a.begruendung!,
                      style: const TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMikro,
                      ),
                    ),
                ] else if (imSprint && a.begruendung != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      a.begruendung!,
                      style: const TextStyle(
                        color: Farben.textGedaempft,
                        fontSize: typoMikro,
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

  /// Eine kleine Text-Aktion (Prioritaet, Bearbeiten) mit stabilem Key.
  Widget _miniAktion({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) =>
      InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: onTap == null ? Colors.white24 : Colors.white60,
              ),
              const SizedBox(width: 2),
              Text(
                label,
                style: TextStyle(
                  color: onTap == null ? Colors.white24 : Colors.white60,
                  fontSize: typoMetaFein,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _chip(String text, Color farbe) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: farbe,
            fontSize: typoMetaFein,
            fontWeight: FontWeight.bold,
          ),
        ),
      );

  /// Kopf: Kapazitaet als Balken. Rot, sobald ueberzogen.
  Widget _kapazitaetsKopf() {
    final p = gezogenePunkteMitPoker;
    final k = plan.kapazitaet;
    final anteil = k == 0 ? 0.0 : (p / k).clamp(0.0, 1.5);
    final ueber = p > k;
    final farbe = ueber ? Farben.fehlerHell : Farben.erfolg;

    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: const BoxDecoration(color: Marke.kartenFlaeche),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag, color: Farben.akzentHell, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Sprint ${w.sprintNummer} · Planning (${plan.art.bezeichnung})',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$p / $k P',
                style: TextStyle(
                  color: farbe,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(
              children: [
                Container(height: 8, color: Farben.aktionsSockel),
                FractionallySizedBox(
                  widthFactor: anteil.clamp(0.0, 1.0),
                  child: Container(height: 8, color: farbe),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            ueber
                ? 'Überzogen um ${plan.ueberladung} P — das wird im Review '
                    'als Ueberstunden gebucht.'
                : 'Auslastung ${plan.auslastungProzent}% · '
                    '${plan.kapazitaet - p} P frei',
            style: TextStyle(
              color: ueber ? Farben.fehlerHell : Colors.white54,
              fontSize: typoMikro,
            ),
          ),
        ],
      ),
    );
  }

  /// Die Schaetzgenauigkeit — die Folie, an der Stelle im Planning, wo
  /// gezogen wird.
  ///
  /// Sie sitzt bewusst HIER, direkt unter dem Kapazitaetskopf und ueber
  /// den Listen: das Intervall ist die Begruendung fuer die Entscheidung
  /// darunter. Wer eine 8er-Story ohne Vergleichswert zieht, sieht
  /// vorher, wie breit seine Schaetzung ist.
  Widget _schaetzKasten() {
    // FIX-05: Das Schätz-Diagramm erscheint erst, wenn es Daten hat.
    if (w.belegPunkte.isEmpty) return const SizedBox.shrink();

    // Die Anfrage ist die zuletzt gezogene Story — an ihr wird die
    // Schaetzung gezeigt. Solange NICHTS gezogen ist, gibt es keine
    // Anfrage: dann darf auch kein Intervall erscheinen (sonst zeigt der
    // Graph "0 P +- ..." fuer eine Story, die es nicht gibt).
    final gezogen = plan.gezogen;
    final anfrageItem = gezogen.isEmpty ? null : gezogen.last;

    // Ohne Anfrage: nur die Vergleichspunkte, ausdruecklich OHNE Zahl.
    // Das ist ein eigener Zustand, keine Rechnung mit 0.
    if (anfrageItem == null) {
      return SchaetzGraph(
        titel: 'Schätzgenauigkeit',
        punkte: w.belegPunkte,
        anfrage: null,
        range: 0,
        schaetzwert: 0,
        bereich: '',
        hatGrundlage: false,
      );
    }

    final fallback = punkteFuer(anfrageItem).toDouble();
    final s = Schaetzgenauigkeit.fuer(
      xNeu: anfrageItem.churn.toDouble(),
      fallbackPunkte: fallback,
      xs: [for (final p in w.belegPunkte) p.x],
      ys: [for (final p in w.belegPunkte) p.y],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SchaetzGraph(
          titel: 'Schätzgenauigkeit: Konfidenzintervall',
          punkte: w.belegPunkte,
          anfrage: anfrageItem.churn.toDouble(),
          range: s.range,
          schaetzwert: fallback,
          bereich: s.text,
          hatGrundlage: s.hatGrundlage,
        ),
        const SizedBox(height: 6),
        _belegZeile(s),
      ],
    );
  }

  /// Die Herkunft der Schaetzung — in Worten. Der Spieler soll wissen,
  /// ob er auf Messung oder auf eine Faustregel baut.
  Widget _belegZeile(Schaetzung s) {
    final farbe = switch (s.beleg) {
      Beleg.gemessen => Farben.erfolg,
      Beleg.geschaetzt => Farben.warnung,
      Beleg.ohneGrundlage => Farben.fehlerHell,
    };
    final text = switch (s.beleg) {
      Beleg.gemessen =>
        'Gemessen aus ${s.stichproben} Vergleichswerten \u2014 das Intervall ist eng.',
      Beleg.geschaetzt =>
        'Aus ${s.stichproben} Vergleichswerten geschätzt. Je weiter die Story von '
            'ihnen weg liegt, desto breiter das Intervall.',
      Beleg.ohneGrundlage =>
        'Ohne Vergleichswert: die Punkte sind eine Faustregel, kein Messwert. '
            'Das Review bucht solche Schätzungen als \u201eohne Grundlage\u201c.',
    };
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(Radien.klein_),
        border: Border(left: BorderSide(color: farbe, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            s.beleg == Beleg.ohneGrundlage
                ? Icons.help_outline
                : Icons.straighten,
            color: farbe,
            size: 14,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: farbe, fontSize: typoMikro),
            ),
          ),
        ],
      ),
    );
  }

  /// Das Urteil des Plans — VOR dem Review. Der Spieler sieht, was er
  /// sich einhandelt, bevor er es abschliesst. Das ist der Unterschied
  /// zwischen einer Entscheidung und einem Versehen.
  Widget _urteilKasten() {
    final fehler = plan.hatFehlendeGrundlage;
    final ballast = plan.ballastPunkte > 0;
    final ueber = plan.ueberladen;
    final farbe = fehler
        ? Farben.fehlerHell
        : (ballast || ueber ? Farben.warnung : Farben.erfolg);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: farbe.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(Radien.klein_),
            border: Border(left: BorderSide(color: farbe, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plan.urteil,
                style: TextStyle(
                  color: farbe,
                  fontSize: typoMetaHalbfein,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                w.abgeschlossen
                    ? 'Das Planning ist abgeschlossen.'
                    : 'So wird dein Sprint im Review bewertet.',
                style:
                    const TextStyle(color: Colors.white54, fontSize: typoMikro),
              ),
            ],
          ),
        ),
        // AN-03 (Einbauort 1): Die Beratung neben dem Urteil — "Mit diesem
        // Plan: 62 % Sieg". Sie rechnet den Plan gegen die echte Engine
        // viele Male und zeigt Siegchance UND Endkapitalband. Nur wenn der
        // Aufrufer eine Beratung hereingereicht hat (die Ansicht bleibt
        // ohne sie wie zuvor — kein Bruch des Flows).
        if (w.beratung != null) ...[
          const SizedBox(height: Abstaende.s),
          SimBeratungKarte(
            beratung: w.beratung!,
            ueberschrift: 'Mit diesem Plan',
          ),
        ],
      ],
    );
  }

  void _wsjfKnapsackUebernehmen() {
    final ergebnis = WsjfKnapsackOptimierer.optimiereSprint(
      plan,
      pokerPunkte: w.pokerPunkte,
    );
    final zielIds = ergebnis.optimalerPlan.gezogeneIds;
    for (final a in [...plan.gezogen]) {
      if (!zielIds.contains(a.id)) {
        w.onZuruecklegen(a.id);
      }
    }
    final aktuellIds = plan.gezogeneIds;
    for (final a in ergebnis.optimalerPlan.gezogen) {
      if (!aktuellIds.contains(a.id)) {
        w.onZiehen(a);
      }
    }
  }

  Widget _abschnitt(String titel, Widget inhalt) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titel,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: typoMetaHalbfein,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          inhalt,
        ],
      );
}
