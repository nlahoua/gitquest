// ARC-07: Teil der Tool-Skins (`tool_skin.dart`) — FinanzSkin und Investitions-Untertab.
part of 'tool_skin.dart';

/// Finanzen — Anmutung eines ERP/Hauptbuchs.
class FinanzSkin extends StatelessWidget {
  final Firma firma;
  final ToolStil stil;
  final String? untertab;
  final ValueChanged<String>? onUntertabWechsel;
  final int tag;
  final int quartalsTage;

  /// NAV-03: Das Finanz-Cockpit (Kasse, Reichweite, Ergebnis, Forderungen)
  /// ist aus der Kopfzeile in den Finanzen-Bereich gewandert — hier zeigt es
  /// die „Übersicht“ über dem Hauptbuch. `null` = keine Leiste.
  final FinanzCockpit? cockpit;

  /// Tipp auf das Cockpit oeffnet die Firmenakte.
  final VoidCallback? onCockpitTipp;

  /// TAB-06: Investitionen sind kein eigenes Overlay mehr, sondern der
  /// fuenfte Untertab im Finanz-Bereich. Die Aktion bleibt in der Shell,
  /// damit nur die Engine ins Hauptbuch buchen kann.
  final ValueChanged<Investition>? onInvestieren;

  const FinanzSkin({
    super.key,
    required this.firma,
    this.stil = ToolStil.boardOps,
    this.untertab,
    this.onUntertabWechsel,
    this.tag = 0,
    this.quartalsTage = 90,
    this.cockpit,
    this.onCockpitTipp,
    this.onInvestieren,
  });

  @override
  Widget build(BuildContext context) {
    // #102: ueber die Fassade statt direkt auf engine.ledger.
    final buchungen = firma.buchungen;
    final letzte = buchungen.length > 12
        ? buchungen.sublist(buchungen.length - 12)
        : buchungen;
    final akte = Firmenakte.aus(
      buchungen: firma.buchungen.toList(),
      kasse: firma.kapital,
      ergebnis: cockpit?.ergebnisGesamt ??
          firma.buchungen.fold<double>(0, (summe, b) => summe + b.amount),
      startKapital: firma.startKapital,
      schulden: firma.schulden,
    );

    // Die Hauptbuch-Kinder (Kacheln, Graphen, Buchungen) — einmal definiert,
    // damit sie mit und ohne Cockpit identisch sind.
    List<Widget> hauptbuch() => [
          _bilanzKacheln(),
          const SizedBox(height: Abstaende.m),
          _budgetGraph(),
          const SizedBox(height: Abstaende.m),
          _burnRateGraph(),
          const SizedBox(height: Abstaende.m),
          _gesundheitsRadar(),
          const SizedBox(height: Abstaende.m),
          _kiWirkungKarte(),
          const SizedBox(height: Abstaende.m),
          _kiDurchsatzGraph(),
          const SizedBox(height: Abstaende.m),
          _entscheidungsTimeline(),
          const SizedBox(height: Abstaende.m),
          BalkenGraph(
            titel: 'Wohin das Geld fließt',
            balken: Verlauf.kostenAnteile(buchungen),
          ),
          const SizedBox(height: Abstaende.l),
          const Text(
            'Hauptbuch (letzte 12 Buchungen)',
            style: TextStyle(
              color: Colors.white54,
              fontSize: typoMetaFein,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          for (final l in letzte.reversed) BuchungsZeile(buchung: l),
        ];

    final anmutung =
        anmutungFuer(stil, ProzessPhase.finanz, art: firma.projektart);
    final tabs = anmutung.tabs;
    final aktiverTab = tabs[_sichererTabIndex(
      indexFuerUntertab(tabs, untertab),
      tabs.length,
    )]
        .schluessel;

    // TAB-06: Finanzen ist EIN Bereich mit fuenf Untertabs. Cockpit,
    // Hauptbuch, Firmenakte/GuV/Bilanz/Geldfluss und Investitionen teilen
    // dieselben Quelldaten ([firma.buchungen] -> [Firmenakte]/[FinanzCockpit]);
    // es gibt keine zweite Berechnung in einem Overlay mehr.
    final Widget inhalt = switch (aktiverTab) {
      'guv' || 'bilanz' || 'geldfluss' => FirmenakteSicht(
          akte: akte,
          abschnitt: aktiverTab,
          cockpit: cockpit ??
              FinanzCockpit.aus(
                buchungen: firma.buchungen.toList(),
                kasse: firma.kapital,
                tag: tag,
              ),
          tage: tag,
        ),
      'investitionen' => _FinanzInvestitionenInhalt(
          tag: tag,
          projektart: firma.projektart,
          fixkostenNachlass: firma.engine.s.fixkostenNachlass,
          beantworteteEntscheidungen: firma.engine.beantworteteEntscheidungen,
          kapital: firma.kapital,
          onInvestieren: onInvestieren,
        ),
      _ => ListView(
          key: const Key('finanz-hauptbuch'),
          padding: const EdgeInsets.all(Abstaende.m),
          children: [
            if (cockpit != null)
              Padding(
                padding: const EdgeInsets.only(bottom: Abstaende.m),
                child: FinanzCockpitLeiste(
                  cockpit: cockpit!,
                  onTipp: onCockpitTipp ?? () {},
                ),
              ),
            if (letzte.isEmpty)
              const LeerZustand(
                icon: Icons.receipt_long_rounded,
                titel: 'Noch keine Buchungen',
                nachricht:
                    'Tägliche Einnahmen, Gehälter und Projektkosten werden hier chronologisch aufgeführt.',
              )
            else
              ...hauptbuch(),
          ],
        ),
    };
    return ToolSkin(
      werkzeugName: anmutung.badge,
      phaseLabel: 'Finanzen',
      stil: stil,
      sprintNummer: firma.sprint(tag)?.nummer ?? 1,
      phase: ProzessPhase.finanz,
      art: firma.projektart,
      tabs: tabs,
      aktivTab: indexFuerUntertab(tabs, untertab),
      onTabWechsel: onUntertabWechsel == null
          ? null
          : (i) => onUntertabWechsel!(tabs[i].schluessel),
      tabKeyPrefix: 'finanz',
      tabDatenVorhanden: {
        'uebersicht': true,
        'guv': firma.buchungen.isNotEmpty,
        'bilanz': true,
        'geldfluss': firma.buchungen.isNotEmpty,
        'investitionen':
            firma.buchungen.any((b) => b.art == LedgerArt.aktivierung),
      },
      child: inhalt,
    );
  }

  /// Kennzahlen-Kacheln: Kapital, Schulden, Eigenkapital.
  /// Das Eigenkapital ist der ehrliche Wert — negativ heisst insolvent.
  Widget _bilanzKacheln() {
    final ek = firma.eigenkapital;
    return Row(
      children: [
        Expanded(
          child: _kachel(
            'Kapital',
            formatGeld(firma.kapital),
            Farben.erfolg,
          ),
        ),
        const SizedBox(width: Abstaende.s),
        Expanded(
          child: _kachel(
            'Schulden',
            formatGeld(firma.schulden),
            Farben.warnung,
          ),
        ),
        const SizedBox(width: Abstaende.s),
        Expanded(
          child: _kachel(
            'Eigenkapital',
            formatGeld(ek),
            ek <= 0 ? Farben.rotDunkel : Farben.akzent,
          ),
        ),
      ],
    );
  }

  Widget _kachel(String label, String wert, Color farbe) => Container(
        padding: const EdgeInsets.all(Abstaende.m),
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
              style:
                  const TextStyle(color: Colors.white54, fontSize: typoMikro),
            ),
            const SizedBox(height: Abstaende.xs),
            Text(
              wert,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: farbe,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  /// Budget-Chart: Kapitalverlauf mit eingezeichnetem Startbudget.
  /// Faellt die Linie unter das Startbudget, arbeitet die Firma mit Verlust.
  Widget _budgetGraph() => VerlaufsGraph(
        titel: 'Budget — Kapitalverlauf',
        einheit: '€',
        punkte: Verlauf.kapital(firma.buchungen, tag),
        farbe: Farben.erfolg,
        nullLinie: true,
        zielwert: _startKapital,
        hoehe: 130,
      );

  /// Dynamik: Burn-Rate mit Insolvenz-Countdown.
  Widget _burnRateGraph() {
    final buchungen = firma.buchungen;
    return BurnRateGraph(
      reihe: BurnRate.reihe(buchungen, tag),
      kapital: firma.kapital,
      // START-03: Der Graph erwartet den BURN (positiv = verbrennt Geld).
      nettoBurn: BurnRate.burnProTag(buchungen, tag),
      countdownTage: BurnRate.reichweite(firma.kapital, buchungen, tag),
    );
  }

  /// Dynamik: Firmengesundheit als Radar.
  Widget _gesundheitsRadar() =>
      GesundheitsRadar(profil: GesundheitsProfil.ausEngine(firma.engine.s));

  /// KI-02: die KI-WIRKUNG als Kennzahlen-Karte (Reifegrad, Tempo,
  /// Nacharbeit, Kosten). Ohne Abo der klare Nullzustand.
  Widget _kiWirkungKarte() => KiWirkungKarte(wirkung: firma.kiWirkung);

  /// KI-02: der GESCHWINDIGKEITS-Graph — Tagesdurchsatz Menschen vs. KI.
  Widget _kiDurchsatzGraph() =>
      KiDurchsatzGraph(reihe: firma.kiDurchsatz(bisTag: tag));

  /// Dynamik: Entscheidungs-Timeline.
  Widget _entscheidungsTimeline() => EntscheidungsTimelineGraph(
        marken: EntscheidungsTimeline.marken(firma.buchungen),
        bisTag: tag,
      );

  /// Das Startbudget ist der erste Kapitalstand im Hauptbuch.
  double get _startKapital =>
      firma.buchungen.isEmpty ? 0 : firma.buchungen.first.capitalAfter;

  /// #87/#DAR-04: Die Hauptbuch-Zeile liegt in `render/buchung_zeile.dart` —
  /// sie zeigt auf Tippen die Ursachenkette und braucht dafuer eigenen
  /// Zustand.
}

/// TAB-06: Der Investitions-Untertab im Finanz-Bereich.
///
/// WARUM hier statt Overlay: Investitionen veraendern das Hauptbuch und
/// gehoeren damit neben Uebersicht, GuV, Bilanz und Geldfluss. Die Karte ist
/// bewusst klein gehalten, nutzt aber dieselben Investitionsdaten und Keys wie
/// das fruehere Overlay, damit bestehende Tests und Spieler-Muskelerinnerung
/// nicht brechen.
class _FinanzInvestitionenInhalt extends StatelessWidget {
  final int tag;
  final Projektart projektart;
  final double fixkostenNachlass;
  final List<String> beantworteteEntscheidungen;
  final double kapital;
  final ValueChanged<Investition>? onInvestieren;

  const _FinanzInvestitionenInhalt({
    required this.tag,
    required this.projektart,
    required this.fixkostenNachlass,
    required this.beantworteteEntscheidungen,
    required this.kapital,
    required this.onInvestieren,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('investitionen-liste'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        const Text(
          'Kapital gezielt einsetzen — Kosten heute, Wirkung später. Der '
          'Fixkosten-Nachlass läuft jeden Tag weiter:',
          style: TextStyle(color: Colors.white70, fontSize: typoBestandFliess),
        ),
        const SizedBox(height: 6),
        Text(
          'Aktueller Nachlass: ${formatGeld(fixkostenNachlass)}/Tag',
          key: const Key('investitionen-nachlass'),
          style: const TextStyle(color: Marke.gruen, fontSize: typoMikro),
        ),
        const SizedBox(height: Abstaende.m),
        for (final inv in InvestitionsKatalog.alleFuer(tag, projektart))
          _FinanzInvestitionsKarte(
            investition: inv,
            schonGewaehlt: _istInvestitionGewaehlt(
              inv,
              beantworteteEntscheidungen,
            ),
            kapital: kapital,
            onInvestieren:
                onInvestieren == null ? null : () => onInvestieren!(inv),
          ),
      ],
    );
  }
}

bool _istInvestitionGewaehlt(
  Investition inv,
  List<String> beantwortete,
) {
  final trenner = inv.id.lastIndexOf('-');
  final praefix = trenner > 0 ? inv.id.substring(0, trenner + 1) : inv.id;
  return beantwortete.any((id) => id == inv.id || id.startsWith(praefix));
}

class _FinanzInvestitionsKarte extends StatelessWidget {
  final Investition investition;
  final bool schonGewaehlt;
  final double kapital;
  final VoidCallback? onInvestieren;

  const _FinanzInvestitionsKarte({
    required this.investition,
    required this.schonGewaehlt,
    required this.kapital,
    required this.onInvestieren,
  });

  @override
  Widget build(BuildContext context) {
    final inv = investition;
    final bezahlbar = kapital >= inv.kosten;
    final waehlbar = !schonGewaehlt && bezahlbar && onInvestieren != null;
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
