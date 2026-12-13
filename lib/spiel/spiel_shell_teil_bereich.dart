// VER-05: Team und Firma als ECHTE Bereiche mit Untertabs.
//
// WARUM DIESE DATEI
//   Team und Firma waren Vollbild-Overlays mit Zurück-Pfeil. Ein Bereich
//   soll aber wie die Werkzeuge funktionieren: eine Reiterleiste oben, der
//   Inhalt darunter — und auf Bereichsebene KEIN Zurück-Pfeil (die untere
//   Bereichsleiste ist bereits der Weg zurück). Diese Datei baut die beiden
//   Bereiche aus denselben Skins, die vorher hinter den Overlays lagen.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  // ---- Team: Besetzung, Regeln, Kalender, Zeremonien --------------------

  Widget _teamBereich() {
    const schluessel = ['besetzung', 'regeln', 'kalender', 'zeremonien'];
    const titel = ['Besetzung', 'Regeln', 'Kalender', 'Zeremonien'];
    assert(
      _navigation.untertab == null || schluessel.contains(_navigation.untertab),
      'Ungültiger Untertab ${_navigation.untertab} in Bereich team. Erlaubt: $schluessel',
    );
    final String effektiverSchluessel;
    if (_navigation.untertab != null &&
        schluessel.contains(_navigation.untertab)) {
      effektiverSchluessel = _navigation.untertab!;
    } else {
      if (_navigation.untertab != null) {
        debugPrint(
            'Ungültiger Untertab ${_navigation.untertab} in Bereich team, falle auf besetzung zurück');
      }
      effektiverSchluessel = 'besetzung';
    }
    final aktiv = schluessel.indexOf(effektiverSchluessel);
    return Column(
      children: [
        Reiter(
          tabKeyPrefix: 'team-untertab',
          beschriftungen: titel,
          aktiv: aktiv,
          onWechsel: (i) => _neuZeichnen(
              () => _zuZiel(Bereich.team, untertab: schluessel[i])),
        ),
        Expanded(child: _teamInhalt(effektiverSchluessel)),
      ],
    );
  }

  Widget _teamInhalt(String untertab) => switch (untertab) {
        'regeln' => _teamRegelnInhalt(),
        'kalender' => _kalenderInhalt(),
        'zeremonien' => _zeremonienInhalt(),
        _ => _besetzungInhalt(),
      };

  /// Team › Besetzung — die laufende Besetzung und ihre Aenderungen.
  Widget _besetzungInhalt() => SingleChildScrollView(
        padding: const EdgeInsets.all(Abstaende.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SimBeratungKarte(
              beratung: _teamwahlBeratungWert(),
              ueberschrift: 'Diese Besetzung',
            ),
            const SizedBox(height: Abstaende.m),
            TeamAenderungsKarte(
              rollen: _aktuelleRollen,
              art: widget.konfig.projektart,
              aenderungen: _teamAenderungen,
              sprint: tag ~/ widget.konfig.sprintTage,
              sprintTage: widget.konfig.sprintTage,
              tag: tag,
              onAufstocken: _teamAufstocken,
              onEntlassen: _teamEntlassen,
            ),
          ],
        ),
      );

  /// Team › Regeln — die drei Team-Regeln mit Titel, Handel und Chip.
  Widget _teamRegelnInhalt() => ListView(
        key: const Key('team-regel-leiste'),
        padding: const EdgeInsets.all(Abstaende.l),
        children: [
          for (final r in firma.teamRegeln.regeln)
            Container(
              margin: const EdgeInsets.only(bottom: Abstaende.s),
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
                          r.titel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: typoLabel,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SpielShellTeamRegelChip(
                        regel: r,
                        onUmschalten: () => _teamRegelUmschalten(r.art),
                      ),
                    ],
                  ),
                  const SizedBox(height: Abstaende.xs),
                  Text(
                    r.handel,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: typoMikro,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );

  /// Team › Kalender — der Scrum-Kalender mit Sprints und Terminen.
  Widget _kalenderInhalt() => KalenderSkin(
        firma: firma,
        stil: widget.konfig.stil,
        tag: tag,
        sprintPlan: _sprintPlan,
        planningAbgeschlossen: _planungFertig,
        planungsSprintNummer: _planungsSprint?.nummer ?? 1,
        belegPunkte: _belegPunkte,
        pokerPunkte: _pokerPunkte,
        reviewUrteile: _zyklus.urteile,
        reviewErgebnisse: _zyklus.ergebnisse,
        onHalten: _zeremonieHalten,
        onAuslassen: _zeremonieAuslassen,
        onZiehen: _storyZiehen,
        onZuruecklegen: _storyZuruecklegen,
        onPlanningUebernehmen: _planungAbschliessen,
        onPlanningUeberspringen: _planungUeberspringen,
        onPoker: _pokerOeffnen,
        onSprintReport: _zeigeSprintReport,
      );

  /// Team › Zeremonien — die kommenden Termine mit Wirkung.
  Widget _zeremonienInhalt() {
    final kommend = [
      for (final z in firma.scrum.zeremonien)
        if (z.tag >= tag) z,
    ];
    return ListView(
      padding: const EdgeInsets.all(Abstaende.l),
      children: [
        if (kommend.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Keine Termine mehr — das Quartal ist durch.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: typoMikro),
            ),
          )
        else
          for (final z in kommend.take(12)) _zeremonieZeile(z),
      ],
    );
  }

  Widget _zeremonieZeile(Zeremonie z) {
    final wirkung = ZeremonieWirkung.fuer(z.art);
    final farbe = zeremonieFarbe(z.art);
    return Container(
      key: Key('zeremonie-${z.titel}'),
      margin: const EdgeInsets.only(bottom: Abstaende.s),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.karteHoch,
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border(left: BorderSide(color: farbe, width: 3)),
      ),
      child: Row(
        children: [
          Icon(zeremonieIcon(z.art), color: farbe, size: 15),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  z.titel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'T${z.tag} · ${z.uhrzeit} · ${z.stunden} h · ${wirkung.wirkung}',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: typoMikro,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Firma: Ziele, Analyse, Prognose, Einstellungen -------------------

  Widget _firmaBereich() {
    const schluessel = ['ziele', 'analyse', 'prognose', 'einstellungen'];
    const titel = ['Ziele', 'Analyse', 'Prognose', 'Einstellungen'];
    assert(
      _navigation.untertab == null || schluessel.contains(_navigation.untertab),
      'Ungültiger Untertab ${_navigation.untertab} in Bereich firma. Erlaubt: $schluessel',
    );
    final String effektiverSchluessel;
    if (_navigation.untertab != null &&
        schluessel.contains(_navigation.untertab)) {
      effektiverSchluessel = _navigation.untertab!;
    } else {
      if (_navigation.untertab != null) {
        debugPrint(
            'Ungültiger Untertab ${_navigation.untertab} in Bereich firma, falle auf ziele zurück');
      }
      effektiverSchluessel = 'ziele';
    }
    final aktiv = schluessel.indexOf(effektiverSchluessel);
    return Column(
      children: [
        Reiter(
          tabKeyPrefix: 'firma-untertab',
          beschriftungen: titel,
          aktiv: aktiv,
          onWechsel: (i) => _neuZeichnen(
              () => _zuZiel(Bereich.firma, untertab: schluessel[i])),
        ),
        Expanded(child: _firmaInhalt(effektiverSchluessel)),
      ],
    );
  }

  Widget _firmaInhalt(String untertab) => switch (untertab) {
        'analyse' => _analyseInhalt(),
        'prognose' => _prognoseInhalt(),
        'einstellungen' => _einstellungenInhalt(),
        _ => _zieleInhalt(),
      };

  /// Firma › Ziele — Quartalsziele, Ausgang und der Ereignis-Feed.
  Widget _zieleInhalt() {
    final zusammenfassung = TagesZusammenfassung.aus(firma.buchungen, tag);
    return Column(
      children: [
        Expanded(
          child: ZielSkin(
            progression: _progression,
            stand: firma.engine.s,
            tag: tag,
            verlieheneAchievements: _achievements.verliehen,
          ),
        ),
        if (!zusammenfassung.leer)
          TagesZusammenfassungChip(zusammenfassung: zusammenfassung),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: EreignisFeedListe(buchungen: firma.buchungen),
            ),
          ),
        ),
      ],
    );
  }

  /// Firma › Analyse — die zwölf Graphen der laufenden Partie (DSH-08: nach Rolle gefiltert).
  Widget _analyseInhalt() => AnalyseSeite(
        daten: AnalyseDaten(firma: firma, tag: tag),
        aktiveRolle: aktiveRolle,
      );

  /// Firma › Prognose — der Monte-Carlo-Simulationsmodus.
  Widget _prognoseInhalt() => SimulationSkin(
        szenarien: _simSzenarien,
        standardSzenario: _standardSimSzenario,
      );

  /// Firma › Einstellungen — die Einstellungen, inline statt als Modal.
  Widget _einstellungenInhalt() => Column(
        children: [
          Expanded(
            child: SettingsSkin(
              speicher: _tokenSpeicher,
              einstellungen: _einstellungen,
              berater: _berater,
              transport: _llmTransport,
              onBeraterGeaendert: (b) => _neuZeichnen(() => _berater = b),
              nurSpielEinstellungen: true,
              zusatzKarten: [
                const BarrierefreiheitKarte(),
                const DatenschutzKarte(),
                SimulationModusKarte(onOeffnen: _simulationOeffnenAusMenue),
              ],
            ),
          ),
          // BUG-02: Sichtbarer Weg ins Hauptmenue und bewusster Weg fuer "Neues Spiel".
          Container(
            width: double.infinity,
            color: Marke.kartenFlaeche,
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SpielKnopf(
                  key: const Key('hauptmenue-knopf'),
                  beschriftung: 'Hauptmenü (Spielstand bleibt erhalten)',
                  icon: Icons.home,
                  rolle: KnopfRolle.sekundaer,
                  onDruck: _spielVerlassen,
                ),
                if (widget.onNeuesSpiel != null) ...[
                  const SizedBox(height: 8),
                  SpielKnopf(
                    key: const Key('neues-spiel'),
                    beschriftung: 'Neues Spiel (Spielstand verwerfen)',
                    icon: Icons.restart_alt,
                    rolle: KnopfRolle.gefahr,
                    onDruck: _neuesSpielBestaetigen,
                  ),
                ],
              ],
            ),
          ),
        ],
      );
}
