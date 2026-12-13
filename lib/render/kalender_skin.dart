// Kalender und Zeremonien — die sichtbare Seite von Scrum.
//
// Der Kalender zeigt das Quartal als Gitter aus Sprints. Jeder Sprint hat
// seine Zeremonien an festen Tagen. Zwei Dinge muessen dabei stimmen:
//
//   1. Der Nutzer sieht, WANN ein Termin ist (Planung).
//   2. Der Nutzer sieht, WAS er gekostet oder gebracht hat (Wirkung).
//
// Deshalb liegt unter dem Kalender die Terminliste mit Wirkung und — fuer
// auslassbare Termine — einem Knopf. Ein Kalender, der nichts aendert,
// waere Poster.

import 'package:flutter/material.dart';
import '../core/backlog.dart';
import '../core/economy.dart';
import '../core/firma.dart';
import '../core/planung.dart';
import '../core/prozess.dart';
import '../core/scrum.dart';
import 'graphen.dart';
import 'schaetz_graph.dart';
import 'tool_skin.dart';
import 'marke.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Farbe je Zeremonie-Art. Einheitlich in Kalender und Liste.
Color zeremonieFarbe(ZeremonieArt a) => switch (a) {
      ZeremonieArt.planning => Farben.akzentHell,
      ZeremonieArt.daily => Farben.akzent,
      ZeremonieArt.review => Farben.erfolg,
      ZeremonieArt.retro => Farben.violett,
      ZeremonieArt.refinement => Farben.warnung,
    };

IconData zeremonieIcon(ZeremonieArt a) => switch (a) {
      ZeremonieArt.planning => Icons.flag,
      ZeremonieArt.daily => Icons.forum,
      ZeremonieArt.review => Icons.present_to_all,
      ZeremonieArt.retro => Icons.psychology,
      ZeremonieArt.refinement => Icons.tune,
    };

/// Kalender — Anmutung einer Termin-/Sprintansicht.
///
/// Der Nutzer kann hier Termine abhalten oder auslassen. Beides wird ueber
/// die Engine gebucht (SIM-02) und ist damit im Hauptbuch nachpruefbar.
class KalenderSkin extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final int tag;

  /// Die GEPLANTE Projektperiode — fuer die Anzeige des zugesagten Termins.
  /// Die TATSAECHLICHE Periode waechst mit dem Verzug und steht in
  /// [Firma.projektTage].
  int get geplanteTage => firma.geplanteTage;

  /// Die TATSAECHLICHE Projektperiode — geplant plus Verzug.
  int get projektTage => firma.projektTage;

  /// Callback: Termin abhalten bzw. auslassen. Die Shell bucht und
  /// aktualisiert die Ansicht — hier wird nur gemeldet, was gewuenscht ist.
  final void Function(Zeremonie) onHalten;
  final void Function(Zeremonie) onAuslassen;

  /// Die Planung: der Spieler zieht Stories, bis er das Planning
  /// abschliesst. Null heisst: es laeuft gerade kein Planning — dann
  /// zeigt der Kalender nur den Kalender.
  ///
  /// Der Plan gehoert zu dem Sprint, dessen STARTTAG heute ist. Ab
  /// Sprint 2 fliessen die Erfahrungswerte aus [belegPunkte] ein.
  final SprintPlan? sprintPlan;
  final void Function(Anforderung) onZiehen;
  final void Function(String id) onZuruecklegen;
  final VoidCallback onPlanningUebernehmen;
  final VoidCallback onPlanningUeberspringen;
  final bool planningAbgeschlossen;

  /// Die Nummer des Sprints, der gerade geplant wird. Nur fuer die Anzeige
  /// (Kopfzeile der Planning-Ansicht) — die Mechanik haengt am Plan.
  final int planungsSprintNummer;

  /// Die Erfahrungswerte der Schaetzgenauigkeit: (Umfang, Punkte) aus
  /// schon gelieferten Stories. Kommt von aussen — die Ansicht weiss
  /// nicht, was ein abgeschlossener Sprint ist.
  final List<SchaetzPunkt> belegPunkte;

  /// Die gepokerten Story Points je Story-ID (Planning Poker). Reicht die
  /// Shell durch; fehlt eine Story, gilt ihr Richtwert.
  final Map<String, int> pokerPunkte;

  /// Callback: Planning Poker fuer eine Story oeffnen. Die Shell zeigt den
  /// Dialog. Bleibt er der No-Op, verhaelt sich alles wie vorher.
  final void Function(Anforderung) onPoker;

  /// Das Story-fuer-Story-Urteil des jeweils letzten Reviews, je Sprint-
  /// Nummer. Kommt von aussen (der Zyklus kennt den Review-Zustand).
  final Map<int, ReviewUrteil> reviewUrteile;

  /// Die Protokollzeile (inkl. Kundenfeedback) je Sprint-Nummer.
  final Map<int, String> reviewErgebnisse;

  /// AN-02: Callback fuer den Sprint-Report (Retro) des zuletzt gelaufenen
  /// Reviews. Die Shell baut und exportiert den Report — die Ansicht kennt
  /// nur den Knopf. Bleibt er der No-Op, verhaelt sich alles wie vorher.
  final void Function(int sprintNummer)? onSprintReport;

  /// Gezogene Story-Punkte je Sprint-Nummer. Das Sprint-Gitter zeigt sie
  /// zusaetzlich zu den Termin-Punkten — denn ein Sprint ist nicht nur
  /// ein Kalendereintrag, sondern eine Menge Arbeit.
  final Map<int, int> sprintStoryPunkte;

  /// Gesamt-Punkte, die im jeweiligen Sprint ueberhaupt moeglich waeren
  /// (Kapazitaet) — fuer den Teilbalken im Gitter.
  final Map<int, int> sprintKapazitaet;

  const KalenderSkin({
    super.key,
    required this.firma,
    this.stil = ToolStil.boardOps,
    this.tag = 0,
    required this.onHalten,
    required this.onAuslassen,
    this.sprintPlan,
    this.onZiehen = _noopItem,
    this.onZuruecklegen = _noopId,
    this.onPlanningUebernehmen = _noop,
    this.onPlanningUeberspringen = _noop,
    this.planningAbgeschlossen = false,
    this.planungsSprintNummer = 1,
    this.belegPunkte = const [],
    this.pokerPunkte = const {},
    this.onPoker = _noopItem,
    this.reviewUrteile = const {},
    this.reviewErgebnisse = const {},
    this.onSprintReport,
    this.sprintStoryPunkte = const {},
    this.sprintKapazitaet = const {},
  });

  static void _noopItem(Anforderung _) {}
  static void _noopId(String _) {}
  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    final sprintAktuell = firma.sprint(tag);
    final kommend = [
      for (final z in firma.scrum.zeremonien)
        if (z.tag >= tag) z,
    ];
    return ToolSkin(
      werkzeugName: anmutungFuer(stil, ProzessPhase.planung).badge,
      phaseLabel: 'Kalender · Scrum',
      stil: stil,
      tabs: const [],
      aktivTab: 0,
      // Der Kalender bleibt reiner Kalender: Zeitrahmen, Termine, Review,
      // Bilanz. Das Sprint-Planning ist ein eigenes Werkzeug und wird NICHT
      // mehr hier eingeblendet (siehe Shell: eigenes Planning-Overlay).
      child: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          _kopf(sprintAktuell),
          const SizedBox(height: Abstaende.m),
          _sprintGitter(),
          const SizedBox(height: Abstaende.m),
          _reviewGate(),
          const SizedBox(height: Abstaende.m),
          _zeremonienBilanz(),
          const SizedBox(height: Abstaende.m),
          const Text(
            'Nächste Termine',
            style: TextStyle(
              color: Colors.white54,
              fontSize: typoMetaFein,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          if (kommend.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Keine Termine mehr — das Quartal ist durch.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: typoMikro),
              ),
            )
          else
            for (final z in kommend.take(8)) _terminKarte(z),
        ],
      ),
    );
  }

  /// Kopfzeile: aktueller Sprint mit Resttagen.
  Widget _kopf(Sprint? s) {
    if (s == null) {
      return _kasten(
        farbe: Farben.neutral,
        child: Text(
          tag == 0
              ? 'Sprint 1 beginnt nach dem Planning.'
              : 'Kein Sprint aktiv — das Quartal ist durchgeplant.',
          style: const TextStyle(color: Colors.white54, fontSize: typoMikro),
        ),
      );
    }
    final rest = s.endTag - tag;
    return _kasten(
      farbe: Farben.akzentHell,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Beide Texte koennen auf schmalen Geraeten zusammen breiter werden
          // als die Zeile (gemessen: 27 px Overflow bei 360 px Breite). Sie
          // muessen daher schrumpfen koennen; der rechte Text darf umbrechen.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  'Sprint ${s.nummer} von ${firma.sprintAnzahl}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Flexible(
                child: Text(
                  rest == 0 ? 'Letzter Tag' : 'noch $rest Tage',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: rest <= 2 ? Farben.warnung : Colors.white54,
                    fontSize: typoMetaFein,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            'Tag ${s.startTag}–${s.endTag} · ${s.laenge} Tage · Ziel: ${s.ziel}',
            style:
                const TextStyle(color: Colors.white54, fontSize: typoMetaFein),
          ),
        ],
      ),
    );
  }

  /// Das Quartal als Gitter: eine Zeile je Sprint, ein Block je Tag.
  /// Termine sind als farbige Punkte sichtbar, der heutige Tag ist markiert.
  Widget _sprintGitter() => Container(
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quartal im Überblick',
              style: TextStyle(
                color: Colors.white70,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            for (final s in firma.scrum.sprints) _sprintZeile(s),
            const SizedBox(height: 6),
            const _Legende(),
          ],
        ),
      );

  Widget _sprintZeile(Sprint s) {
    final termine = firma.scrum.zeremonienIm(s);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  'S${s.nummer}',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const SizedBox(width: 52),
              Expanded(
                child: Row(
                  children: [
                    for (int t = s.startTag; t <= s.endTag; t++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 0.5),
                          child: _tagesBlock(
                            t,
                            [
                              for (final z in termine)
                                if (z.tag == t) z
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Ein Tag im Gitter. Farbe = wichtigster Termin des Tages.
  Widget _tagesBlock(int tag, List<Zeremonie> termine) {
    final heute = tag == this.tag;
    final vergangen = tag < this.tag;
    final farbe = termine.isEmpty ? null : zeremonieFarbe(termine.first.art);

    Color grund;
    if (farbe != null) {
      grund = farbe.withValues(alpha: vergangen ? 0.25 : 0.85);
    } else {
      // WARUM Marke.*: leere Kalendertage waren die letzten Reste der alten,
      // fast-schwarzen Grundpalette (0xFF232733/0xFF2A2E3A) und würden sonst
      // als dunkle Flecken aus dem jetzt helleren Gitter herausfallen.
      grund =
          vergangen ? Marke.hintergrund.withValues(alpha: 0.6) : Marke.rahmen;
    }

    return Tooltip(
      message: termine.isEmpty
          ? 'Tag $tag'
          : 'Tag $tag: ${termine.map((z) => z.titel).join(", ")}',
      child: Container(
        height: 20,
        decoration: BoxDecoration(
          color: grund,
          borderRadius: BorderRadius.circular(3),
          border: heute ? Border.all(color: Colors.amber, width: 1.4) : null,
        ),
      ),
    );
  }

  /// Das Review als GATE: je gezogener Story FERTIG/NICHT FERTIG, dazu
  /// das deterministische Kundenfeedback. Sichtbar fuer den Sprint, dessen
  /// Review schon gelaufen ist (aussen: reviewUrteile/reviewErgebnisse).
  Widget _reviewGate() {
    if (reviewUrteile.isEmpty && reviewErgebnisse.isEmpty) {
      return const SizedBox.shrink();
    }
    // Der zuletzt durchgelaufene Sprint — die Karte gehoert nach oben.
    final nummern = reviewUrteile.keys.toList()..sort();
    final letzte = nummern.isNotEmpty
        ? nummern.last
        : (reviewErgebnisse.keys.toList()..sort()).last;
    final u = reviewUrteile[letzte];
    final zeile = reviewErgebnisse[letzte];

    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: const Border(left: BorderSide(color: Farben.erfolg, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check, color: Farben.erfolg, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Review Sprint $letzte — Gate',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (u != null)
                Text(
                  '${u.fertigeStories.length}/${u.storyUrteile.length} fertig',
                  style: const TextStyle(
                    color: Farben.erfolg,
                    fontSize: typoMetaFein,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          if (u != null) ...[
            const SizedBox(height: Abstaende.s),
            for (final su in u.storyUrteile) _storyUrteil(su),
          ],
          if (zeile != null && zeile.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              zeile,
              style:
                  const TextStyle(color: Colors.white54, fontSize: typoMikro),
            ),
          ],
          // AN-02: Der Sprint-Report fuer die Retro — nach jedem Review.
          if (onSprintReport != null) ...[
            const SizedBox(height: Abstaende.s),
            Align(
              alignment: Alignment.centerLeft,
              child: SpielKnopf.kompakt(
                key: const Key('review-sprint-report'),
                rolle: KnopfRolle.sekundaer,
                icon: Icons.description_outlined,
                beschriftung: 'Sprint-Report (Retro)',
                onDruck: () => onSprintReport!(letzte),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _storyUrteil(StoryUrteil u) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 1),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: u.fertig
                    ? Farben.erfolg.withValues(alpha: 0.18)
                    : Farben.fehlerHell.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                u.fertig ? 'FERTIG' : 'NICHT FERTIG',
                style: TextStyle(
                  color: u.fertig ? Farben.erfolg : Farben.fehlerHell,
                  fontSize: typoMetaFein,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                u.fertig ? u.story.titel : '${u.story.titel} — ${u.grund}',
                style: const TextStyle(
                    color: Colors.white70, fontSize: typoMetaFein),
              ),
            ),
          ],
        ),
      );

  /// Bilanz der Zeremonien: gehalten, uebersprungen, gespart, ausgegeben.
  /// Ausgegeben kommt aus dem Hauptbuch; die Ersparnis aus der eigenen
  /// Kennzahl der Engine (#119) — nicht mehr aus einer Buchung.
  Widget _zeremonienBilanz() {
    final gehalten = firma.zeremonienGehalten;
    final uebersprungen = firma.zeremonienUebersprungen;
    final gespart = firma.gesparteZeremonien;

    // Was die Zeremonien gekostet haben, aus dem Hauptbuch.
    // #121: ueber die Kategorie, nicht ueber den Anzeigetext.
    final ausgegeben = firma.buchungen
        .where((b) => b.art == LedgerArt.zeremonie)
        .fold(0.0, (a, b) => a + -b.amount);

    return Container(
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.klein),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Zeremonien-Bilanz',
            style: TextStyle(
              color: Colors.white70,
              fontSize: typoMikro,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _zahl('Gehalten', '$gehalten', Farben.erfolg),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: _zahl(
                  'Uebersprungen',
                  '$uebersprungen',
                  uebersprungen > 0 ? Farben.warnung : Farben.neutral,
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          Row(
            children: [
              Expanded(
                child: _zahl(
                  'Ausgegeben',
                  formatGeld(ausgegeben),
                  Farben.akzent,
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: _zahl(
                  'Kurzfristig gespart',
                  formatGeld(gespart),
                  Farben.warnung,
                ),
              ),
            ],
          ),
          if (uebersprungen > 0) ...[
            const SizedBox(height: 10),
            const Text(
              'Ausgelassene Zeremonien haben Geld gespart und Qualität '
              'gekostet. Die Rechnung steht im Hauptbuch und im Burndown.',
              style: TextStyle(color: Farben.warnung, fontSize: typoMikro),
            ),
          ],
        ],
      ),
    );
  }

  // Welle 5 (Kit-Migration, AAA-VIS-08): Label + Wert sind genau die Rolle
  // der Kit-[Kennzahl] (kleines Label oben, grosser Wert darunter). Der
  // farbige linke Balken bleibt ueber [SpielKarte] mit randLinks erhalten.
  Widget _zahl(String label, String wert, Color farbe) => SpielKarte(
        flaeche: Marke.karteHoch,
        randLinks: farbe,
        innenabstand: const EdgeInsets.all(10),
        radius: Radien.klein_,
        child: Kennzahl(
          label: label,
          wert: wert,
          farbe: farbe,
          wertStufe: Typo.label,
        ),
      );

  /// Eine Terminkarte mit Wirkung und — falls auslassbar — zwei Knoepfen.
  ///
  /// Der Termin ist nur an seinem eigenen Tag ausfuehrbar. Anders waere es
  /// nicht nachvollziehbar: ein Review kann man nicht vorziehen.
  Widget _terminKarte(Zeremonie z) {
    final heute = z.tag == tag;
    final w = ZeremonieWirkung.fuer(z.art);
    final farbe = zeremonieFarbe(z.art);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.karteHoch,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border(left: BorderSide(color: farbe, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(zeremonieIcon(z.art), color: farbe, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  z.titel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: heute
                      ? Colors.amber.withValues(alpha: 0.18)
                      : Marke.rahmenKarte,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  heute ? 'HEUTE' : 'T${z.tag}',
                  style: TextStyle(
                    color: heute ? Colors.amber : Colors.white54,
                    fontSize: typoMetaFein,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            '${z.uhrzeit} · ${z.stunden} h · ${z.leitung}',
            style: const TextStyle(color: Colors.white38, fontSize: typoMikro),
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            z.zweck,
            style:
                const TextStyle(color: Colors.white54, fontSize: typoMetaFein),
          ),
          const SizedBox(height: 6),
          Text(
            'Wirkung: ${w.wirkung}',
            style: const TextStyle(color: Farben.akzent, fontSize: typoMikro),
          ),
          if (heute && z.auslassbar) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SpielKnopf.kompakt(
                    rolle: KnopfRolle.primaer,
                    beschriftung: 'Abhalten (${formatGeld(w.kosten)})',
                    onDruck: () => onHalten(z),
                  ),
                ),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: SpielKnopf.kompakt(
                    rolle: KnopfRolle.sekundaer,
                    beschriftung: 'Auslassen',
                    onDruck: () => onAuslassen(z),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _kasten({required Color farbe, required Widget child}) => Container(
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: Border(left: BorderSide(color: farbe, width: 3)),
        ),
        child: child,
      );
}

/// Legende fuer das Sprint-Gitter.
class _Legende extends StatelessWidget {
  const _Legende();

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          for (final a in ZeremonieArt.values)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: zeremonieFarbe(a),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: Abstaende.xs),
                Text(
                  _kurz(a),
                  style: const TextStyle(
                      color: Colors.white38, fontSize: typoMetaFein),
                ),
              ],
            ),
        ],
      );

  static String _kurz(ZeremonieArt a) => switch (a) {
        ZeremonieArt.planning => 'Planning',
        ZeremonieArt.daily => 'Daily',
        ZeremonieArt.review => 'Review',
        ZeremonieArt.retro => 'Retro',
        ZeremonieArt.refinement => 'Refinement',
      };
}

/// Burndown ueber SPRINTS statt ueber Tage.
///
/// Der Tages-Burndown sagt nur, wie es heute steht. Die Sprint-Sicht sagt,
/// ob der Umfang grob passt: pro Sprint wird ein Anteil der Arbeit
/// eingeplant. Genau die Frage, die ein Team im Planning stellt.
class SprintBurndown {
  static List<VerlaufsPunkt> punkte(ScrumPlan plan, int bisTag) => [
        for (int t = 1; t <= bisTag; t++)
          VerlaufsPunkt(t, _verbleibend(plan, t, bisTag)),
      ];

  /// Verbleibende Arbeit in Prozent der Gesamtplanung.
  static double _verbleibend(ScrumPlan plan, int tag, int quartalsTage) {
    final s = plan.sprintFuer(tag);
    if (s == null) return 0;
    // Anteil, der bis hier fertig sein SOLLTE.
    final tageImSprint = tag - s.startTag + 1;
    final sollAnteil = (s.nummer - 1) / plan.sprintAnzahl +
        (tageImSprint / s.laenge) / plan.sprintAnzahl;
    return (100 * (1 - sollAnteil)).clamp(0.0, 100.0).toDouble();
  }
}
