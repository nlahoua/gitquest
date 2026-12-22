// Skins fuer die Phasen Entwicklung, Betrieb und Kommunikation.
// Anmutung: PR-Liste (GitHub), Monitoring-Dashboard, Chat (Slack-artig).
import 'package:flutter/material.dart';
import '../core/bug_jagd.dart';
import '../core/code_raetsel.dart';
import '../core/code_raetsel_katalog.dart';
import '../core/code_review.dart';
import '../core/economy.dart';
import '../core/firma.dart';
import '../core/hackathon.dart';
import '../core/investitionen.dart';
import '../core/prozess.dart';
import 'bug_jagd_sheet.dart';
import 'code_review_sheet.dart';
import 'dynamik.dart';
import 'graphen.dart';
import 'hackathon_sheet.dart';
import 'tool_skin.dart';
import 'marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Entwicklung — Anmutung einer PR-Liste (GitHub-artig).
class EntwicklungSkin extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final String? untertab;
  final ValueChanged<String>? onUntertabWechsel;

  /// VER-01: Der Spiel-Seed fuer die deterministische Raetsel-Auswahl.
  final String seed;

  /// VER-01: Der aktuelle Spieltag — fuer die Buchung des Raetsel-Bonus.
  final int tag;

  /// VER-01: Meldet eine beantwortete Raetsel-Anfrage an die Shell, damit sie
  /// [EconomyEngine.beantworteRaetsel] mit echten Werten aufruft.
  final void Function(
          String raetselId, int gewaehlt, int richtig, double bonus)?
      onRaetselBeantwortet;

  /// FIX-01 / TR-01: Oeffnet die Akademie aus dem Leerzustand.
  final VoidCallback? onAkademieOeffnen;

  /// SP-04: Investitionsentscheidungen (z.B. Weiterbildung) aus dem Entwicklungsbereich buchen.
  final void Function(Investition)? onInvestieren;

  const EntwicklungSkin({
    super.key,
    required this.firma,
    this.stil = ToolStil.boardOps,
    this.untertab,
    this.onUntertabWechsel,
    this.seed = '',
    this.tag = 0,
    this.onRaetselBeantwortet,
    this.onAkademieOeffnen,
    this.onInvestieren,
  });

  @override
  Widget build(BuildContext context) {
    // #95: PR-Liste aus dem echten Spielverlauf. Gemergte PRs kommen aus
    // featureMerged; offene aus noch nicht behobenen Bug-Tickets.
    final merges = firma.gemergtePrs;
    final anmutung =
        anmutungFuer(stil, ProzessPhase.entwicklung, art: firma.projektart);
    final tabs = anmutung.tabs;
    final prs = <_Pr>[
      // Zuletzt gemergte zuerst (GitHub zeigt Neuestes oben).
      for (int i = merges.length - 1; i >= 0; i--)
        _Pr(
          '#${1000 + i}',
          merges[i].title,
          _PrStatus.gemergt,
          merges[i].size,
          merges[i].size,
          false,
        ),
      for (final t in firma.offeneTickets)
        _Pr('#${900 + t.day}', t.title, _PrStatus.offen, t.size, 0, true),
    ];
    // CR-04/CR-09: Im Untertab Code-Review liegt eine Review-Anfrage — ein
    // Code-Raetsel mit Bonus. Deterministisch aus dem Spielverlauf gewaehlt.
    assert(
      untertab == null || tabs.any((t) => t.schluessel == untertab),
      'Ungültiger Untertab $untertab in Phase entwicklung. Erlaubt: ${tabs.map((t) => t.schluessel)}',
    );
    final aktivIndex = indexFuerUntertab(tabs, untertab);
    final aktiverSchluessel = tabs[aktivIndex].schluessel;

    final inhalt = switch (aktiverSchluessel) {
      'codeReview' => _codeReview(context),
      'techDebt' => ListView(
          padding: const EdgeInsets.all(Abstaende.m),
          children: [
            _baueHackathonKarte(context),
            const SizedBox(height: Abstaende.m),
            _baueWeiterbildungsKarte(context),
            const SizedBox(height: Abstaende.m),
            firma.schulden > 0
                ? Container(
                    padding: const EdgeInsets.all(Abstaende.m),
                    decoration: BoxDecoration(
                      color: Marke.kartenFlaeche,
                      borderRadius: BorderRadius.circular(Radien.klein),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Technische Schulden im Projekt',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: typoLabel,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Offene Tech-Debt: ${firma.schulden.toStringAsFixed(0)} € Zinslast. '
                          'Nutze Refactorings und Hackathons zum Schuldenabbau.',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: typoMikro,
                          ),
                        ),
                      ],
                    ),
                  )
                : const LeerZustand(
                    icon: Icons.architecture_rounded,
                    titel: 'Keine technischen Schulden',
                    nachricht:
                        'Die Codebasis ist sauber. Keine aufgelaufenen technischen Schulden.',
                  ),
          ],
        ),
      'board' => prs.isEmpty
          ? const LeerZustand(
              icon: Icons.view_kanban_outlined,
              titel: 'Board ist leer',
              nachricht:
                  'Sobald Stories aus dem Sprint gestartet werden, erscheinen sie hier auf dem Board.',
            )
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                const SizedBox(height: Abstaende.m),
                _bugLastGraph(),
                const SizedBox(height: Abstaende.m),
                for (final p in prs) _zeile(p),
              ],
            ),
      _ => merges.isEmpty
          ? LeerZustand(
              icon: Icons.merge_type_rounded,
              titel: stil == ToolStil.klassisch
                  ? 'Noch keine Merge Requests'
                  : 'Noch keine Pull Requests',
              nachricht:
                  'Sobald Entwickler Features oder Bugfixes fertigstellen, erscheinen hier Anfragen zur Prüfung.',
            )
          : ListView(
              padding: const EdgeInsets.all(10),
              children: [
                const SizedBox(height: Abstaende.m),
                _bugLastGraph(),
                const SizedBox(height: Abstaende.m),
                for (final p in prs) _zeile(p),
              ],
            ),
    };
    return ToolSkin(
      werkzeugName: anmutung.badge,
      phaseLabel: 'Entwicklung',
      stil: stil,
      sprintNummer: firma.sprint(tag)?.nummer ?? 1,
      phase: ProzessPhase.entwicklung,
      art: firma.projektart,
      tabs: tabs,
      aktivTab: aktivIndex,
      onTabWechsel: onUntertabWechsel == null
          ? null
          : (i) => onUntertabWechsel!(tabs[i].schluessel),
      tabKeyPrefix: 'entwicklung',
      tabDatenVorhanden: {
        'board': prs.isNotEmpty,
        'pullRequests': merges.isNotEmpty,
        'codeReview': ermittleOffeneReviewAnfrage(
              gemergtePrs: firma.gemergtePrs,
              aktuellerTag: tag,
              sprintTage: firma.sprintLaenge,
              seed: seed,
              stufe: firma.raetselStufe,
              tagesPersonalkosten: firma.tagesPersonalkosten,
              beantworteteRaetsel: firma.beantworteteRaetsel.toSet(),
              erledigteAnfrageTage: firma.erledigteReviewTage.toSet(),
            ) !=
            null,
        'techDebt': firma.ereignisse.any((e) =>
            e.type == EventType.techDebt || e.type == EventType.refactoring),
      },
      child: inhalt,
    );
  }

  /// CR-04/CR-09 / FIX-01: Die Code-Review-Anfrage — getaktet nach [reviewAnfrageTage].
  ///
  /// Entsteht nur nach einem Merge, max 1 pro Tag, max 3 pro Sprint, verfällt
  /// nach 3 Tagen. Ohne offene Anfrage erscheint der Leerzustand mit Weg
  /// in die Akademie.
  Widget _codeReview(BuildContext context) {
    final offeneAnfrage = ermittleOffeneReviewAnfrage(
      gemergtePrs: firma.gemergtePrs,
      aktuellerTag: tag,
      sprintTage: firma.sprintLaenge,
      seed: seed,
      stufe: firma.raetselStufe,
      tagesPersonalkosten: firma.tagesPersonalkosten,
      beantworteteRaetsel: firma.beantworteteRaetsel.toSet(),
      erledigteAnfrageTage: firma.erledigteReviewTage.toSet(),
    );

    if (offeneAnfrage == null) {
      final alleGeloest =
          firma.beantworteteRaetsel.length >= CodeRaetselKatalog.alle.length;
      final meldung = alleGeloest
          ? 'Alle Review-Aufgaben gelöst'
          : 'Nächste Review-Anfrage nach dem nächsten Merge';
      final subtext = alleGeloest
          ? 'Du hast alle Aufgaben im Katalog bearbeitet! In der Akademie kannst du jederzeit frei weiterüben.'
          : 'Sobald ein Pull Request gemergt wird, erscheint hier eine Review-Aufgabe. In der Akademie kannst du jederzeit frei üben.';

      return ListView(
        padding: const EdgeInsets.all(Abstaende.l),
        children: [
          const SizedBox(height: Abstaende.xl),
          Center(
            child: Container(
              padding: const EdgeInsets.all(Abstaende.l),
              decoration: BoxDecoration(
                color: Marke.karteHoch,
                borderRadius: BorderRadius.circular(Radien.klein),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    alleGeloest ? Icons.military_tech_outlined : Icons.code,
                    color: Farben.akzent,
                    size: 40,
                  ),
                  const SizedBox(height: Abstaende.m),
                  Text(
                    meldung,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: Abstaende.s),
                  Text(
                    subtext,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: typoMikro,
                    ),
                  ),
                  const SizedBox(height: Abstaende.l),
                  SpielKnopf(
                    key: const Key('code-review-akademie-knopf'),
                    rolle: KnopfRolle.primaer,
                    icon: Icons.school,
                    beschriftung: 'Zur Akademie',
                    onDruck: () {
                      if (onAkademieOeffnen != null) {
                        onAkademieOeffnen!();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Akademie öffnet...')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Abstaende.m),
          _baueWeiterbildungsKarte(context),
          const SizedBox(height: Abstaende.m),
          _baueHackathonKarte(context),
          const SizedBox(height: Abstaende.m),
          _baueBugJagdKarte(context),
        ],
      );
    }

    final raetsel = offeneAnfrage.raetsel;
    final katalogIndex =
        CodeRaetselKatalog.alle.indexWhere((r) => r.id == raetsel.id);
    final gemischt = raetsel.gemischt(
      seed: seed,
      zielPosition: katalogIndex < 0 ? 0 : katalogIndex % 4,
    );
    final bonus = offeneAnfrage.bonus;
    final prTitel = offeneAnfrage.prTitel;
    return ListView(
      padding: const EdgeInsets.all(Abstaende.m),
      children: [
        Container(
          key: const Key('code-review-anfrage'),
          padding: const EdgeInsets.all(Abstaende.m),
          decoration: BoxDecoration(
            color: Marke.karteHoch,
            borderRadius: BorderRadius.circular(Radien.klein_),
            border: Border.all(color: Farben.akzent.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Portraet(
                    key: Key('review-autor-avatar'),
                    groesse: 28,
                    farbe: Farben.akzent,
                  ),
                  const SizedBox(width: Abstaende.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              offeneAnfrage.autorName,
                              key: const Key('review-autor-name'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: typoLabel,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '(${offeneAnfrage.autorRolle})',
                              key: const Key('review-autor-rolle'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: typoMikro,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Review-Anfrage: $prTitel',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: typoTextKlein,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SpielKnopf.kompakt(
                    beschriftung: 'Öffnen',
                    rolle: KnopfRolle.sekundaer,
                    onDruck: () => _oeffneRaetsel(
                      context,
                      gemischt,
                      bonus,
                      prTitel,
                      autorName: offeneAnfrage.autorName,
                      autorRolle: offeneAnfrage.autorRolle,
                      autorAvatar: offeneAnfrage.autorAvatar,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                firma.engine.b.reviewBargeldBonus && bonus > 0
                    ? 'Bonus bis +$bonus €'
                    : 'Qualität + · Verhindert PR-Bug',
                style:
                    const TextStyle(color: Farben.erfolg, fontSize: typoMikro),
              ),
            ],
          ),
        ),
        const SizedBox(height: Abstaende.m),
        _baueWeiterbildungsKarte(context),
        const SizedBox(height: Abstaende.m),
        _baueHackathonKarte(context),
        const SizedBox(height: Abstaende.m),
        _baueBugJagdKarte(context),
      ],
    );
  }

  Widget _baueWeiterbildungsKarte(BuildContext context) {
    final schonGebucht = firma.engine.beantworteteEntscheidungen
        .contains('invest-weiterbildung-$tag');
    return Container(
      key: const Key('weiterbildung-entscheidung-karte'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.karteHoch,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border.all(
          color: Farben.akzent.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology_rounded, color: Farben.akzent, size: 20),
              SizedBox(width: Abstaende.s),
              Expanded(
                child: Text(
                  'Team-Weiterbildung als Spielzug',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Schule das Team in Code-Qualität und Git-Workflows: Hebt Qualität (+12) und Reputation (+6) und tilgt technische Schulden.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: typoMikro,
            ),
          ),
          const SizedBox(height: Abstaende.m),
          SpielKnopf(
            key: const Key('code-review-weiterbildung-knopf'),
            rolle: KnopfRolle.sekundaer,
            icon: schonGebucht ? Icons.check_circle : Icons.school,
            beschriftung: schonGebucht
                ? 'Weiterbildung heute gebucht'
                : 'Weiterbildung buchen (1.800 €)',
            onDruck: schonGebucht || onInvestieren == null
                ? null
                : () {
                    onInvestieren!(InvestitionsKatalog.weiterbildung(tag));
                  },
          ),
        ],
      ),
    );
  }

  /// LO-02: Hackathon-Wochenende — spielerische Prototypen und Wissensaufbau.
  Widget _baueHackathonKarte(BuildContext context) {
    final vorschlaege = HackathonKatalog.vorschlaegeFuerSprint(
      sprint: firma.sprint(tag)?.nummer ?? 1,
      seed: seed,
    );

    final sprintNummer = firma.sprint(tag)?.nummer ?? 1;
    // VK-05 / VK-06: Hackathon nur am Wochenende und nur einmal je Sprint
    final istWochenende = tag % 7 == 5 || tag % 7 == 6;
    final schonDiesenSprint = firma.letzterHackathonSprint == sprintNummer;
    final verfuegbar = istWochenende && !schonDiesenSprint;

    final knopfBeschriftung = !istWochenende
        ? 'Nur am Wochenende'
        : schonDiesenSprint
            ? 'Sprint $sprintNummer beendet'
            : 'Hackathon planen';

    return Container(
      key: const Key('hackathon-karte'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.karteHoch,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border.all(
          color: Colors.deepPurpleAccent.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.rocket_launch_rounded, size: 20, color: Farben.akzent),
              SizedBox(width: Abstaende.s),
              Expanded(
                child: Text(
                  'Hackathon-Wochenende',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Lass das Team am Wochenende spielerisch Prototypen erforschen: Hebt Qualität und tilgt technische Schulden.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: typoMikro,
            ),
          ),
          const SizedBox(height: Abstaende.s),
          Align(
            alignment: Alignment.centerRight,
            child: SpielKnopf.kompakt(
              key: const Key('hackathon-oeffnen-knopf'),
              rolle: KnopfRolle.sekundaer,
              icon: Icons.bolt,
              beschriftung: knopfBeschriftung,
              onDruck: verfuegbar
                  ? () {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => HackathonSheet(
                          projekte: vorschlaege,
                          onHackathonAbgeschlossen: (projekt) {
                            firma.letzterHackathonSprint = sprintNummer;
                            // VK-06: Hebt Qualität und tilgt Tech-Debt über Refactoring — KEIN Merge, KEIN Geld
                            firma.engine.apply(
                              SimEvent(
                                tag,
                                EventType.refactoring,
                                'Hackathon: ${projekt.titel}',
                                projekt.punkteErtrag,
                              ),
                            );
                          },
                        ),
                      );
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  /// LO-03: Bug-Jagd — Mini-Event zur gemeinsamen Fehlersuche im Team.
  Widget _baueBugJagdKarte(BuildContext context) {
    final aufgaben = BugJagdKatalog.waehleFuerSession(
      tag: tag,
      seed: seed,
    );

    return Container(
      key: const Key('bug-jagd-karte'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.karteHoch,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border.all(
          color: Farben.warnung.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bug_report_rounded, size: 20, color: Farben.gefahr),
              SizedBox(width: Abstaende.s),
              Expanded(
                child: Text(
                  'Gemeinsame Bug-Jagd',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Finde 3 Bugs im Code am Stück: Senkt offene Fehlertickets (${firma.offeneBugs} offen) und steigert die Code-Qualität.',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: typoMikro,
            ),
          ),
          const SizedBox(height: Abstaende.s),
          Align(
            alignment: Alignment.centerRight,
            child: SpielKnopf.kompakt(
              key: const Key('bug-jagd-starten-knopf'),
              rolle: KnopfRolle.sekundaer,
              icon: Icons.search,
              beschriftung: 'Bug-Jagd starten',
              onDruck: () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (ctx) => BugJagdSheet(
                    aufgaben: aufgaben,
                    offeneProjektBugs: firma.offeneBugs,
                    onBeendet: (ergebnis) {
                      for (var i = 0; i < ergebnis.projektBugsAbgebaut; i++) {
                        firma.engine.apply(
                          SimEvent(
                            tag,
                            EventType.bugFixed,
                            'Bug-Jagd Treffer #${i + 1}',
                            1,
                          ),
                        );
                      }
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _oeffneRaetsel(
    BuildContext context,
    CodeRaetsel raetsel,
    int bonus,
    String prTitel, {
    String? autorName,
    String? autorRolle,
    String? autorAvatar,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => RaetselSheet(
        raetsel: raetsel,
        bonusBetrag: bonus,
        prTitel: prTitel,
        autorName: autorName,
        autorRolle: autorRolle,
        autorAvatar: autorAvatar,
        onAntwort: (antwort) {
          // VER-01: Die Antwort fliegt zur Shell — sie bucht den Bonus ueber
          // [beantworteRaetsel]. Das Sheet bleibt bei falscher Antwort offen
          // (Aufloesung), die Buchung passiert nur bei richtiger Antwort.
          onRaetselBeantwortet?.call(
              raetsel.id, antwort.gewaehlt, raetsel.richtig, bonus.toDouble());
        },
      ),
    );
  }

  /// Entwicklung: offene Bugs ueber Zeit — die REVIEW-Last.
  ///
  /// Gewaehlt statt einer reinen kumulierten Merge-Linie: die offene
  /// Bug-Last (bugAged vs. bugFixed) zeigt, ob Fixes dem Zulauf hinterher
  /// laufen — genau das ist die Durchlaufzeit-/Review-Belastung des Teams.
  /// Eine monotone Merge-Kurve waechst immer und sagt wenig aus.
  Widget _bugLastGraph() {
    final bv = BugVerlauf.offene(firma.ereignisse, _letzterTag);
    return VerlaufsGraph(
      titel: 'Offene Bugs (Review-Last)',
      einheit: '',
      punkte: [for (final p in bv) VerlaufsPunkt(p.tag, p.offen)],
      farbe: Farben.warnung,
      nullLinie: true,
      hoehe: 130,
    );
  }

  /// Letzter Tag mit Ereignis — die Zeitachse fuer die Graphen.
  int get _letzterTag {
    var tag = 0;
    for (final e in firma.ereignisse) {
      if (e.day > tag) tag = e.day;
    }
    return tag;
  }

  Widget _zeile(_Pr p) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: const BoxDecoration(
          // WARUM Marke.rahmen: alter fast-schwarzer Trennton (0xFF232733) —
          // auf den angehobenen Leisten wäre er praktisch unsichtbar.
          border: Border(bottom: BorderSide(color: Marke.rahmen)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              p.gemergt ? Icons.merge : Icons.call_merge,
              color: p.gemergt ? const Color(0xFF8957E5) : Farben.erfolg,
              size: 16,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.titel,
                    style: const TextStyle(
                        color: Colors.white, fontSize: typoBestandFliess),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${p.nr}  ·  ${p.gemergt ? "gemergt" : "offen"}  ·  +${p.plus} −${p.minus}',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: typoMikro),
                  ),
                ],
              ),
            ),
            if (p.checks)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Farben.erfolg.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text(
                  'Checks ✓',
                  style:
                      TextStyle(color: Farben.erfolg, fontSize: typoMetaFein),
                ),
              ),
          ],
        ),
      );
}

class _Pr {
  final String nr, titel;
  final int plus, minus;
  final bool checks;
  final _PrStatus status;
  bool get gemergt => status == _PrStatus.gemergt;
  _Pr(this.nr, this.titel, this.status, this.plus, this.minus, this.checks);
}

/// #102: Status als Enum statt String.
enum _PrStatus {
  offen,
  gemergt,
}

/// Betrieb — Anmutung eines Monitoring-Dashboards (Grafana-artig).
class BetriebSkin extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final String? untertab;
  final ValueChanged<String>? onUntertabWechsel;
  const BetriebSkin({
    super.key,
    required this.firma,
    this.stil = ToolStil.boardOps,
    this.untertab,
    this.onUntertabWechsel,
  });

  @override
  Widget build(BuildContext context) {
    final uptime = (98 + firma.qualitaet / 100).clamp(0, 99.99);
    final anmutung =
        anmutungFuer(stil, ProzessPhase.betrieb, art: firma.projektart);
    final tabs = anmutung.tabs;
    return ToolSkin(
      werkzeugName: anmutung.badge,
      phaseLabel: 'Betrieb',
      stil: stil,
      sprintNummer: firma.sprintAnzahl > 0 ? firma.sprintAnzahl : 1,
      phase: ProzessPhase.betrieb,
      art: firma.projektart,
      tabs: tabs,
      aktivTab: indexFuerUntertab(tabs, untertab),
      onTabWechsel: onUntertabWechsel == null
          ? null
          : (i) => onUntertabWechsel!(tabs[i].schluessel),
      tabKeyPrefix: 'betrieb',
      tabDatenVorhanden: {
        'status': true,
        'incidents': firma.ereignisse.any((e) =>
            e.type == EventType.reverted ||
            e.type == EventType.securityAlarm ||
            e.type == EventType.ciRed),
        'bugs':
            firma.offeneTickets.isNotEmpty || firma.erledigteTickets.isNotEmpty,
        'deployments': firma.ereignisse.any((e) => e.type == EventType.release),
      },
      child: ListView(
        padding: const EdgeInsets.all(Abstaende.m),
        children: [
          _qualitaetsGraph(),
          const SizedBox(height: Abstaende.m),
          Row(
            children: [
              Expanded(
                child: _kachel(
                  'Uptime',
                  '${uptime.toStringAsFixed(2)} %',
                  Farben.erfolg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _kachel(
                  'Offene Bugs',
                  '${firma.offeneBugs}',
                  Farben.warnung,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _kachel(
                  'Latenz p95',
                  '${(400 - firma.qualitaet * 2).clamp(80, 900).toStringAsFixed(0)} ms',
                  Farben.akzent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _kachel(
                  'Fehlerrate',
                  '${(firma.offeneBugs * 0.3).toStringAsFixed(1)} %',
                  Farben.gefahr,
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.l),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Marke.kartenFlaeche,
              borderRadius: BorderRadius.circular(Radien.klein),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SLO: Verfügbarkeit 99,5 %',
                  style: TextStyle(color: Colors.white70, fontSize: typoMikro),
                ),
                const SizedBox(height: Abstaende.s),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (uptime / 100).clamp(0, 1),
                    minHeight: 10,
                    backgroundColor: Marke.rahmen,
                    valueColor: AlwaysStoppedAnimation(
                      uptime >= 99.5 ? Farben.erfolg : Farben.warnung,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Betrieb: Qualität über Zeit gegen das SLO-Ziel 80.
  ///
  /// Der Ledger führt KEINEN tagesgenauen Qualitätsstand — nur den
  /// AKTUELLEN Wert der Engine. Darum zeigt der Graph ehrlich den einen
  /// heutigen Punkt plus die gestrichelte SLO-Ziellinie; keine erfundene
  /// Historie. Tag 0 = kein Verlauf, dann bleibt der Graph leer.
  Widget _qualitaetsGraph() => VerlaufsGraph(
        titel: 'Qualität (0–100) — SLO-Ziel 80',
        einheit: '/100',
        punkte: [
          for (final p
              in QualitaetsVerlauf.punkte(firma.qualitaet, _letzterTag))
            VerlaufsPunkt(p.tag, p.wert),
        ],
        farbe: Farben.akzent,
        zielwert: 80,
        zielLabel: 'SLO 80',
        hoehe: 130,
      );

  /// Letzter Tag mit Ereignis — die Zeitachse fuer den Graph.
  int get _letzterTag {
    var tag = 0;
    for (final e in firma.ereignisse) {
      if (e.day > tag) tag = e.day;
    }
    return tag;
  }

  Widget _kachel(String label, String wert, Color farbe) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: Border(left: BorderSide(color: farbe, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                  color: Colors.white54, fontSize: typoMetaFein),
            ),
            const SizedBox(height: Abstaende.xs),
            Text(
              wert,
              style: TextStyle(
                color: farbe,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
}

/// Kommunikation — Anmutung eines Team-Chats (Slack-artig).
class KommunikationSkin extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final String? untertab;
  final ValueChanged<String>? onUntertabWechsel;
  const KommunikationSkin({
    super.key,
    required this.firma,
    this.stil = ToolStil.boardOps,
    this.untertab,
    this.onUntertabWechsel,
  });

  @override
  Widget build(BuildContext context) {
    // #95: Nachrichten aus dem echten Spielverlauf, OHNE Personenbezug
    // (DAT-05): Autor ist immer das Team, der Text beschreibt das Ereignis.
    final nachrichten = <_Msg>[];
    for (final e in firma.ereignisse) {
      switch (e.type) {
        case EventType.ciRed:
          nachrichten.add(_Msg(
            '#standup',
            'Team',
            'CI ist rot: ${e.title}. Fix muss vor dem nächsten Merge rein.',
            'T${e.day}',
          ));
        case EventType.release:
          nachrichten.add(_Msg(
            '#releases',
            'Team',
            'Release steht: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.featureMerged:
          nachrichten.add(_Msg(
            '#entwicklung',
            'Team',
            'Gemergt: ${e.title} (Groesse ${e.size}).',
            'T${e.day}',
          ));
        case EventType.bugAged:
          nachrichten.add(_Msg(
            '#bugs',
            'Team',
            'Neues Ticket: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.bugFixed:
          nachrichten.add(_Msg(
            '#bugs',
            'Team',
            'Ticket geschlossen: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.refactoring:
          nachrichten.add(_Msg(
            '#entscheidungen',
            'Team',
            'Technische Schulden abgebaut: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.reviewDone:
          nachrichten.add(_Msg(
            '#standup',
            'Team',
            'Review erledigt: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.techDebt:
          nachrichten.add(_Msg(
            '#entscheidungen',
            'Team',
            'Tech-Debt aufgenommen: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.reverted:
          nachrichten.add(_Msg(
            '#incidents',
            'Team',
            'Rückruf: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.securityAlarm:
          nachrichten.add(_Msg(
            '#incidents',
            'Team',
            'Sicherheitsalarm: ${e.title}.',
            'T${e.day}',
          ));
        case EventType.bigOrder:
          nachrichten.add(_Msg(
            '#vertrieb',
            'Team',
            'Grossauftrag: ${e.title}.',
            'T${e.day}',
          ));
      }
    }
    final gefiltert = switch (untertab) {
      'kunde' => nachrichten
          .where((m) => m.kanal == '#vertrieb' || m.kanal == '#kunde')
          .toList(),
      'team' => nachrichten
          .where((m) =>
              m.kanal == '#standup' ||
              m.kanal == '#entwicklung' ||
              m.kanal == '#entscheidungen' ||
              m.kanal == '#bugs' ||
              m.kanal == '#incidents')
          .toList(),
      'markt' => nachrichten
          .where((m) => m.kanal == '#releases' || m.kanal == '#markt')
          .toList(),
      _ => nachrichten,
    };
    // Neueste zuerst, auf die letzten 12 begrenzt.
    final sichtbar = gefiltert.length > 12
        ? gefiltert.sublist(gefiltert.length - 12)
        : gefiltert;
    final anmutung =
        anmutungFuer(stil, ProzessPhase.kommunikation, art: firma.projektart);
    final tabs = anmutung.tabs;
    assert(
      untertab == null || tabs.any((t) => t.schluessel == untertab),
      'Ungültiger Untertab $untertab in Kommunikation. Erlaubt: ${tabs.map((t) => t.schluessel)}',
    );
    final aktivTab = indexFuerUntertab(tabs, untertab);
    final aktiverSchluessel = tabs[aktivTab].schluessel;
    return ToolSkin(
      werkzeugName: anmutung.badge,
      phaseLabel: 'Kommunikation',
      stil: stil,
      sprintNummer: firma.sprintAnzahl > 0 ? firma.sprintAnzahl : 1,
      phase: ProzessPhase.kommunikation,
      art: firma.projektart,
      tabs: tabs,
      aktivTab: aktivTab,
      onTabWechsel: onUntertabWechsel == null
          ? null
          : (i) => onUntertabWechsel!(tabs[i].schluessel),
      tabKeyPrefix: 'kommunikation',
      tabDatenVorhanden: {
        'posteingang': nachrichten.isNotEmpty,
        'kunde': nachrichten
            .any((m) => m.kanal == '#vertrieb' || m.kanal == '#kunde'),
        'team': nachrichten.any((m) =>
            m.kanal == '#standup' ||
            m.kanal == '#entwicklung' ||
            m.kanal == '#entscheidungen' ||
            m.kanal == '#bugs' ||
            m.kanal == '#incidents'),
        'markt': nachrichten
            .any((m) => m.kanal == '#releases' || m.kanal == '#markt'),
      },
      child: sichtbar.isEmpty
          ? switch (aktiverSchluessel) {
              'kunde' => const LeerZustand(
                  icon: Icons.support_agent_rounded,
                  titel: 'Keine Kundennachrichten',
                  nachricht:
                      'Anfragen von Kunden und externes Feedback erscheinen hier.',
                ),
              'team' => const LeerZustand(
                  icon: Icons.groups_rounded,
                  titel: 'Keine internen Notizen',
                  nachricht:
                      'Standup-Notizen und interne Absprachen des Teams erscheinen hier.',
                ),
              'markt' => const LeerZustand(
                  icon: Icons.trending_up_rounded,
                  titel: 'Keine Marktmeldungen',
                  nachricht:
                      'Neuigkeiten zu Releases und Wettbewerbern erscheinen hier.',
                ),
              _ => const LeerZustand(
                  icon: Icons.all_inbox_rounded,
                  titel: 'Posteingang leer',
                  nachricht:
                      'Das Team meldet sich hier täglich zu Standups, Ereignissen und Kundenwünschen.',
                ),
            }
          : ListView(
              padding: const EdgeInsets.all(Abstaende.m),
              children: [
                _aufkommenGraph(),
                const SizedBox(height: Abstaende.m),
                for (final m in sichtbar.reversed) _nachricht(m),
              ],
            ),
    );
  }

  /// Kommunikation: Ereignis-Aufkommen je Kanal als Balken.
  ///
  /// Quelle sind die echten SimEvents (firma.ereignisse), gruppiert ueber die
  /// Kanal-Zuordnung in [KanalAufkommen] — dieselbe #standup/#bugs/#releases/
  /// #incidents-Logik wie die Nachrichtenliste darunter. So sieht man auf einen
  /// Blick, welcher Kanal das Geschehen dominiert.
  Widget _aufkommenGraph() {
    final jeKanal = KanalAufkommen.jeKanal(firma.ereignisse);
    const farben = <String, Color>{
      '#standup': Farben.akzent,
      '#bugs': Farben.warnung,
      '#releases': Farben.erfolgBalken,
      '#incidents': Farben.gefahr,
      '#entwicklung': Color(0xFF8957E5),
      '#entscheidungen': Farben.violett,
      '#vertrieb': Color(0xFFE3B341),
    };
    return BalkenGraph(
      titel: 'Ereignis-Aufkommen je Kanal',
      einheit: '',
      balken: [
        for (final k in jeKanal)
          (
            label: k.kanal,
            wert: k.anzahl,
            farbe: farben[k.kanal] ?? Farben.neutral,
          ),
      ],
    );
  }

  Widget _nachricht(_Msg m) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Farben.akzentHell.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(Radien.klein_),
              ),
              alignment: Alignment.center,
              child: Text(
                m.autor.characters.first,
                style: const TextStyle(
                  color: Farben.akzent,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        m.autor,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        m.zeit,
                        style: const TextStyle(
                          color: Colors.white24,
                          fontSize: typoMetaFein,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        m.kanal,
                        style: const TextStyle(
                          color: Colors.white24,
                          fontSize: typoMetaFein,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    m.text,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: typoBestandFliess),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Msg {
  final String kanal, autor, text, zeit;
  _Msg(this.kanal, this.autor, this.text, this.zeit);
}
