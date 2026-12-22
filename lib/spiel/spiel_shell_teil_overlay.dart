// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Die Overlays (Kalender, Team, Analyse) und das Menue.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  /// #121: Die erste noch NICHT gezeigte Huerde des aktuellen Tages.
  ///
  /// Bestaetigte Huerden bleiben in [_letzteHuerden] stehen (die Karte im
  /// Screen zeigt sie weiterhin), loesen aber keinen Dialog mehr aus. Nur
  /// eine Huerde, deren Index den bereits gezeigten Umfang des Tages
  /// erreicht oder ueberschreitet, ist "frisch".
  ///
  /// SD-02 (Review 3): Leichte Huerden unterbrechen NICHT. Sie werden hier
  /// stillschweigend uebersprungen (als gesehen markiert) und stattdessen in
  /// den Tages-/Ereignis-Feed gelegt. Nur mittlere und schwere Huerden
  /// kehren als Ereigniskarte zurueck. Die WIRKUNG der leichten Huerde ist
  /// beim Anwenden bereits verbucht — sie geht durch das Ueberspringen hier
  /// nicht verloren.
  Huerde? _ersteUngezeigteHuerde() {
    while (true) {
      final h = _huerdenSichtbarkeit.naechste(tag, _letzteHuerden);
      if (h == null) return null;
      if (h.schwere != HuerdenSchwere.leicht) return h;
      // Leicht: als gesehen markieren und in den Feed legen (einmal je Tag).
      _merkeLeichteHuerde(h);
      _huerdenSichtbarkeit.alsGesehen(tag);
    }
  }

  /// SD-02: Legt eine leichte Huerde ALS ZEILE in den Tages-Feed — ohne
  /// Unterbrechung. Doppelte Eintraege (derselbe Tag/dasselbe Art) werden
  /// vermieden, damit ein erneutes Auswerten des Tages keine Dublette baut.
  void _merkeLeichteHuerde(Huerde h) {
    _sitzung.fuegeLeichteHuerdeHinzu(h);
  }

  /// Oeffnet nach dem Frame den passenden Dialog: zuerst eine offene
  /// Entscheidung, sonst die naechste noch ungezeigte Huerde (Punkt 3).
  ///
  /// #121: Bestaetigte Huerden desselben Tages loesen KEINEN erneuten
  /// Dialog aus — abgeglichen ueber die Huerden-Sichtbarkeit. Wird ein neuer Tag
  /// gezogen, ist der Zaehler leer und eine neue Huerde darf erscheinen.
  void _dialogHook() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_abschlussOffen || _beendet || _einstellungenOffen) return;
      if (_kartenDialogOffen) return;
      if (_kartenHeuteTag != tag) {
        _kartenHeuteTag = tag;
        _kartenHeuteGezeigt = 0;
      }
      // AV-01: Die REIHENFOLGE der Dialoge ist eine Regel und liegt im
      // Controller — nicht mehr verstreut im Widget-Code. Erst die frische
      // Huerde besorgen (auch das Umsetzen leichter Huerden in den Feed),
      // dann die Regel befragen.
      final h = _ersteUngezeigteHuerde();
      final art = _SpielShellState._dialoge.naechster(
        insolvenzOffen: _insolvenzOffen,
        entscheidungId: _offeneEntscheidung?.id,
        entscheidungDialogId: _entscheidungDialogId,
        huerde: _ereignisDialogTag != tag ? h : null,
      );
      if (art == DialogArt.entscheidung || art == DialogArt.ereignis) {
        final nochOffeneEntscheidung = _offeneEntscheidung != null &&
            _entscheidungDialogId != _offeneEntscheidung!.id;
        final nochOffeneHuerde = _ereignisDialogTag != tag && h != null;
        final nochOffen =
            (nochOffeneEntscheidung ? 1 : 0) + (nochOffeneHuerde ? 1 : 0);
        final gesamt = _kartenHeuteGezeigt + nochOffen;
        _kartenHeuteGezeigt++;
        final hinweisZaehler =
            gesamt > 1 ? '$_kartenHeuteGezeigt von $gesamt' : null;
        if (art == DialogArt.entscheidung) {
          _entscheidungAlsDialog(hinweisZaehler: hinweisZaehler);
        } else {
          _ereignisAlsDialog(h!, hinweisZaehler: hinweisZaehler);
        }
        return;
      }
      switch (art) {
        case DialogArt.insolvenz:
          // GP-LOOP-05: Die Insolvenz hat Vorrang vor allem anderen — das
          // Projekt pausiert und der Spieler waehlt eine Rettung.
          _insolvenzRettung();
        case DialogArt.entscheidung:
        case DialogArt.ereignis:
          break;
        case DialogArt.keiner:
          // Kein Dialog mehr offen: ein aufgeschobenes Planning nachessen.
          _planungNachDialogNachessen();
          _flusheWartendeToasts();
      }
    });
  }

  /// SD-06: Der Investitions-Zug als Overlay UEBER dem Spiel.
  ///
  /// Er zeigt die vier Investitionstypen mit Kosten heute und Wirkung — und
  /// den aktuellen Fixkosten-Nachlass, damit der Spieler die DAUERHAFTE
  /// Wirkung frueherer Investitionen sieht. Gebucht wird ueber die Engine
  /// ([InvestitionsAnwendung.investiere] -> [EconomyEngine.entscheide]).
  Widget _investitionenOverlay() => InvestitionenOverlay(
        tag: tag,
        fixkostenNachlass: firma.engine.s.fixkostenNachlass,
        beantworteteEntscheidungen: firma.engine.beantworteteEntscheidungen,
        kapital: firma.kapital,
        onInvestieren: (inv) {
          _neuZeichnen(() {
            firma.engine.investiere(inv, investieren: true);
            if (inv.art == InvestitionsArt.weiterbildung) {
              _aktualisiereAkademieFortschritt(
                  _akademieFortschritt.mitWeiterbildungsEntscheidung());
            }
            _nachZugSichern();
          });
        },
        onZurueck: _overlaysZurueck,
      );

  /// Die Simulations-Szenarien: das laufende Projekt plus die Standardfaelle
  /// (Normal / Knapp / Schulden / Traumstart) — dieselbe Auswahl wie im
  /// Mess-Tool, damit Modus und Messung vergleichbar bleiben.
  List<SimSzenario> get _simSzenarien => [
        _standardSimSzenario,
        const SimSzenario('Knapp',
            startKapital: 8000,
            startQualitaet: 45,
            startReputation: 35,
            startBugs: 3,
            projektTage: 90),
        const SimSzenario('Schuldenlastig',
            startKapital: 60000,
            startQualitaet: 50,
            startReputation: 50,
            startDebt: 50000,
            projektTage: 90),
        const SimSzenario('Traumstart',
            startKapital: 25000,
            startQualitaet: 80,
            startReputation: 70,
            projektTage: 90),
      ];

  /// Das aktuelle Projekt als Simulations-Ausgangspunkt — die ehrlichste
  /// Wahl: der Spieler simuliert seinen EIGENEN Plan.
  ///
  /// KI-03: Der eigene Plan schliesst die KI-Wahl MIT EIN. Sonst zeigte die
  /// Simulation einen anderen Plan als den, den der Spieler spielt — und
  /// genau das war die gemeldete Luecke (KI-Reifung blieb im Sim bei 0).
  /// Uebernommen werden das Abo ([_kiAbo]) und die Rollen der laufenden
  /// Besetzung ([_aktuelleRollen]) als Review-Kapazitaet.
  /// BAL-03: Das aktuelle Projekt mit echtem Live-Spielstand (Tag, Kasse,
  /// Qualitaet, Ruf, Bugs, Schulden, Rollen, KI-Abo).
  SimSzenario get _aktuellesSimSzenario {
    final s = firma.engine.s;
    return SimSzenario(
      'Stand T$tag',
      startKapital: s.capital,
      startQualitaet: s.quality,
      startReputation: s.reputation,
      startBugs: s.openBugs,
      startDebt: s.debt,
      startTag: tag,
      projektTage: widget.konfig.projektTage,
      ki: _kiAbo,
      teamRollen: _aktuelleRollen,
    );
  }

  SimSzenario get _standardSimSzenario => _aktuellesSimSzenario;

  /// AN-03 (Einbauort 1) / PERF-01: Die Beratung zum aktuellen Plan fuer das Planning.
  /// Laeuft asynchron im Isolate / Future, blockiert nie den Frame-Aufbau.
  SimBeratung? _planungsBeratung() {
    final szenario = _aktuellesSimSzenario;
    final schluessel = _szenarioSchluessel(szenario);
    if (_beratungCache != null && _beratungSchluessel == schluessel) {
      return _beratungCache;
    }
    if (_beratungBerechnetSchluessel != schluessel) {
      _beratungBerechnetSchluessel = schluessel;
      SimBeratungsRechner.berechneSimBeratungAsync(szenario).then((res) {
        _beratungCache = res;
        _beratungSchluessel = schluessel;
        if (mounted) _neuZeichnen(() {});
      });
    }
    return _beratungCache;
  }

  /// AN-03: Ein stabiler Schluessel eines Szenarios fuer den Beratungs-Cache.
  /// Nur die Felder, die die Rechnung beeinflussen — dieselbe Eingabe
  /// liefert denselben Schluessel (und damit denselben Cache-Treffer).
  String _szenarioSchluessel(SimSzenario s) => [
        s.name,
        s.startKapital.toStringAsFixed(0),
        s.startQualitaet.toStringAsFixed(0),
        s.startReputation.toStringAsFixed(0),
        s.startBugs,
        s.startDebt.toStringAsFixed(0),
        s.startTag,
        s.projektTage,
        s.ki?.ausrichtung.name ?? '-',
        s.ki?.stufeBegrenzt ?? 0,
        s.teamRollen.map((r) => r.id).join(','),
      ].join('|');

  /// PERF-01 / BAL-03: Der gecachte Beratungswert der Teamwahl (asynchron berechnet).
  SimBeratung? _teamwahlBeratungWert() {
    final basis = _aktuellesSimSzenario;
    final schluessel = _szenarioSchluessel(basis);
    if (_teamBeratungCache != null && _teamBeratungSchluessel == schluessel) {
      return _teamBeratungCache;
    }
    if (_teamBeratungBerechnetSchluessel != schluessel) {
      _teamBeratungBerechnetSchluessel = schluessel;
      SimBeratungsRechner.berechneTeamBeratungAsync(
        basis: basis,
        rollen: _aktuelleRollen,
        ki: _kiAbo,
      ).then((res) {
        _teamBeratungCache = res;
        _teamBeratungSchluessel = schluessel;
        if (mounted) _neuZeichnen(() {});
      });
    }
    return _teamBeratungCache;
  }

  /// TW-BRUECKE: die Tageskapazitaet aus der GEWAEHLTEN Besetzung — oder
  /// null, wenn der Spieler nicht aktiv gewaehlt hat.
  ///
  /// Der null-Fall ist der Kern des Balancing-Schutzes: nur eine echte Wahl
  /// laesst die Kapazitaet mitwandern. Ohne Wahl nutzt jeder Entwurf weiter
  /// den gemessenen Standardwert [SprintPlan.kapazitaetProTag] (3.2), und
  /// die gemessenen Groessen wie die Guards bleiben unberuehrt.
  double? get _kapazitaetProTagAusWahl {
    final rollen = _startTeam;
    if (rollen == null) return null;
    // KI-01: Aus der gewaehlten Besetzung die Tagesleistung ableiten —
    // MITKI, wenn ein Abo gewaehlt wurde. Ohne Abo liefert
    // [kapazitaetMitKi] exakt denselben Wert wie [teamKapazitaetProTag],
    // der Pfad ist also unveraendert.
    return kapazitaetMitKi(
      rollen,
      ki: _kiAbo,
      art: widget.konfig.projektart,
      projektTage: firma.scrum.quartalsTage,
    );
  }

  /// KI-01: Die gewaehlte KI-Achse aus der Konfiguration — oder null.
  ///
  /// Sie uebersetzt die gespeicherte ID in das Core-Enum. Eine unbekannte
  /// ID oder Stufe 0 zaehlt als "kein Abo"; so kann ein alter Spielstand
  /// ohne KI-Feld nie versehentlich ein Abo buchen.
  KiAbo? _kiAboAusKonfig() {
    final id = widget.konfig.kiAusrichtungId;
    final stufe = widget.konfig.kiStufe;
    if (id == null || stufe <= 0) return null;
    final ausrichtung = KiAusrichtung.values
        .where((a) => a.name == id)
        .fold<KiAusrichtung?>(null, (p, a) => p ?? a);
    if (ausrichtung == null) return null;
    return KiAbo(ausrichtung, stufe);
  }

  /// Die Rollen der laufenden Besetzung.
  ///
  /// Basis ist die GEWAEHLTE Startbesetzung; ohne Wahl das uebliche
  /// Startteam der Projektart. Abzueglich der Entlassungen und zuzueglich
  /// der Aufstockungen — so zeigt der Screen, wer HEUTE wirklich da ist.
  List<Rolle> get _aktuelleRollen {
    final basis =
        _startTeam ?? RollenKatalog.startteam(widget.konfig.projektart);
    // MEC-05: Die Regel „Start minus Entlassungen plus Aufstockungen" steht
    // EINMAL im Kern ([TeamAenderungen.wendeAn]) — hier wird sie nur
    // angewandt, nicht nachgebaut.
    return _teamAenderungen.wendeAn(basis);
  }

  /// MEC-05: Die Engine an die WIRKLICHE Besetzung haengen.
  ///
  /// WARUM DIE ENGINE DIE ROLLEN BRAUCHT:
  ///   [EconomyEngine.closeDay] leitet die taeglichen Personalkosten UND
  ///   die Review-Kapazitaet der KI aus `teamRollenFuerKi` ab. Ohne diese
  ///   Verdrahtung bucht das Spiel weiter den alten Pauschalblock
  ///   ([LedgerArt.fixkosten]): der Spieler waehlt ein teures Team — und
  ///   zahlt denselben Tagessatz wie mit dem billigen. Die Teamwahl waere
  ///   reine Anzeige, und die Kernlektion „billig ist teuer" fiele aus.
  ///
  /// BALANCING-SCHUTZ: Ohne eigene Wahl (`_startTeam == null`) bleibt die
  /// Liste LEER — dann bucht [EconomyEngine.closeDay] bitgleich den alten
  /// Pauschalblock weiter. Nur wer aktiv gewaehlt hat, laesst die Besetzung
  /// aufs Geld wirken; der Bestands-/Guard-Pfad verschiebt sich NICHT.
  void _verdrahteBesetzung() {
    firma.engine.teamRollenFuerKi =
        _startTeam == null ? const <Rolle>[] : _aktuelleRollen;
  }

  /// Bucht eine Aufstockung — gedeckelt durch [TeamAenderungen].
  /// Die Engine-Kosten folgen aus dem Tagessatz der neuen Kraft; hier wird
  /// zunaechst nur das BUCH gefuehrt (der Team-Screen zeigt die Wirkung).
  void _teamAufstocken(Aufstockung a) {
    final sprint = tag ~/ widget.konfig.sprintTage;
    if (!_teamAenderungen.darfAendern(sprint, widget.konfig.sprintTage)) return;
    _neuZeichnen(() {
      _teamAenderungen = _teamAenderungen.plusAufstockung(a);
      // MEC-05: Die neue Kraft laeuft ab sofort in den TAGESKOSTEN mit
      // (ihr Tagessatz), auch wenn sie noch in der Einarbeitung ist.
      _verdrahteBesetzung();
    });
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    final ctrl = messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        content: Text(
            '${a.rolle.bezeichnung} aufgestockt (Tagessatz ${a.tagessatz.toStringAsFixed(0)} €)'),
        action: SnackBarAction(
          label: 'Rückgängig',
          onPressed: () {
            _neuZeichnen(() {
              _teamAenderungen = _teamAenderungen.ohneLetzteAufstockung();
              _verdrahteBesetzung();
            });
          },
        ),
      ),
    );
    Timer(const Duration(seconds: 4), () {
      if (mounted) ctrl.close();
    });
  }

  /// Bucht eine Entlassung — ebenfalls gedeckelt mit VK-09 Bestaetigung.
  Future<void> _teamEntlassen(Entlassung e) async {
    final sprint = tag ~/ widget.konfig.sprintTage;
    if (!_teamAenderungen.darfAendern(sprint, widget.konfig.sprintTage)) return;
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('entlassen-bestaetigen-dialog'),
        title: Text('${e.rolle.bezeichnung} entlassen?'),
        content: Text(
          'Die Entlassung kostet sofort ${formatGeld(e.abfindung)} Abfindung. '
          'Ab morgen entfällt der Tagessatz von ${formatGeld(e.rolle.stundensatz * 8)}.',
        ),
        actions: [
          SpielKnopf.kompakt(
            key: const Key('entlassen-abbrechen'),
            beschriftung: 'Abbrechen',
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(ctx).pop(false),
          ),
          SpielKnopf.kompakt(
            key: const Key('entlassen-bestaetigen'),
            beschriftung: 'Entlassen (${e.abfindung.toStringAsFixed(0)} €)',
            rolle: KnopfRolle.gefahr,
            onDruck: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (bestaetigt != true || !mounted) return;

    _neuZeichnen(() {
      _teamAenderungen = _teamAenderungen.plusEntlassung(e);
      // MEC-05: Ab morgen zahlt die Engine ihren Tagessatz nicht mehr — die
      // Kraft steht nicht mehr in der Besetzung.
      _verdrahteBesetzung();
    });
    // MEC-05: Die Abfindung ist eine ECHTE Buchung. Die Team-Karte nennt sie
    // („Abfindung X EUR"), also muss sie das Hauptbuch bewegen — sonst waere
    // die Entlassung gratis. Eine Entlassung wird damit ein Handel: heute
    // kostet sie die Abfindung, ab morgen spart sie den Tagessatz.
    // Personalkosten, Geld mit Erfolgswirkung (dieselbe Regel wie Gehaelter).
    firma.engine.buche(
      tag,
      'Abfindung ${e.rolle.bezeichnung}',
      'Abfindung = 20 Tagessätze a ${(e.rolle.stundensatz * 8).toStringAsFixed(0)} EUR',
      -e.abfindung,
      LedgerArt.personal,
    );
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    final ctrl = messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        content: Text(
            '${e.rolle.bezeichnung} entlassen (${e.abfindung.toStringAsFixed(0)} € Abfindung)'),
        action: SnackBarAction(
          label: 'Rückgängig',
          onPressed: () {
            _neuZeichnen(() {
              _teamAenderungen = _teamAenderungen.ohneLetzteEntlassung();
              _verdrahteBesetzung();
            });
            firma.engine.buche(
              tag,
              'Rücknahme Abfindung ${e.rolle.bezeichnung}',
              'Entlassung rückgängig gemacht',
              e.abfindung,
              LedgerArt.personal,
            );
          },
        ),
      ),
    );
    Timer(const Duration(seconds: 4), () {
      if (mounted) ctrl.close();
    });
  }

  /// #114: Die Einstellungen als eigene Ansicht. Der Berater wird (falls
  /// konfiguriert) an den Abschluss weitergereicht.
  Widget _einstellungenAnsicht() => SpielShellEinstellungenAnsicht(
        tokenSpeicher: _tokenSpeicher,
        einstellungen: _einstellungen,
        berater: _berater,
        llmTransport: _llmTransport,
        mitNeuesSpiel: widget.onNeuesSpiel != null,
        onBeraterGeaendert: (b) => _neuZeichnen(() => _berater = b),
        onZurueck: () => _neuZeichnen(() {
          if (_beendet || _abschluss != null) {
            _zuModal(Modal.abschluss);
          } else {
            _zuModal(Modal.keine);
          }
        }),
        onNeuesSpiel: _neuesSpielBestaetigen,
        onHauptmenue: _spielVerlassen,
        onSimulationModusOeffnen: _simulationOeffnenAusMenue,
      );

  /// AN-03: Der Simulations-MODUS ist aus der Kopfzeile ins Menue gewandert.
  ///
  /// WARUM EIGENER WEG UND NICHT `_simulationSchliessenOderOeffnen` direkt: aus den
  /// Einstellungen heraus ist das Simulations-Overlay NICHT sichtbar — es
  /// liegt HINTER den Einstellungen. Der Einstellungen-Zustand ist kein
  /// Overlay-Flag, sondern ein eigener Screen ([_einstellungenOffen]).
  /// Deshalb: erst die Einstellungen schliessen, DANN den Modus oeffnen.
  void _simulationOeffnenAusMenue() {
    // Erst die Einstellungen zu, dann den Modus auf — _simulationSchliessen-
    // OderOeffnen raeumt zusaetzlich die uebrigen Vollbild-Overlays ab.
    _neuZeichnen(() => _zuModal(Modal.keine));
    _simulationSchliessenOderOeffnen(true);
  }

  /// Fragt vor dem Verwerfen nach — ein laufendes Spiel ist zu wertvoll,
  /// um es versehentlich zu loeschen.
  Future<void> _neuesSpielBestaetigen() async {
    final ja = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Neues Spiel?'),
        content: const Text(
          'Der laufende Spielstand wird verworfen. Das kann nicht '
          'rückgängig gemacht werden.',
        ),
        actions: [
          // Welle 9 (AAA-VIS-08): migriert auf die KOMPAKTE Kit-Form
          // (enger actions-Slot; kompakt kuerzt statt ueberzulaufen).
          SpielKnopf.kompakt(
            beschriftung: 'Abbrechen',
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(ctx).pop(false),
          ),
          SpielKnopf.kompakt(
            key: const Key('neues-spiel-bestaetigen'),
            beschriftung: 'Verwerfen',
            rolle: KnopfRolle.gefahr,
            onDruck: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ja != true || !mounted) return;
    await widget.onNeuesSpiel!();
  }

  /// Schliesst die Overlays (Kalender/Ziele) und kehrt auf den aktuellen
  /// Phasen-Screen zurueck. Fuer den Zurueck-Knopf der Overlays.
  ///
  /// Das Planning hat einen EIGENEN Zurueck-Knopf ([_planungBeiseite]): es
  /// wird beiseitegelegt, nicht bloß geschlossen — sonst draengt es sich
  /// beim naechsten Tageswechsel wieder auf.
  void _overlaysZurueck() => _neuZeichnen(() {
        _zuZiel(Bereich.buero);
      });

  /// VK-08: Zeigt das Planning als Karte/Overlay ueber dem aktuellen Bereich,
  /// ohne dass der Bereich still wechselt.
  Widget _planungKarteOverlay() {
    final s = _planungsSprint;
    final nr = s?.nummer ?? 1;
    return Stack(
      children: [
        PlanungOverlay(
          sprintPlan: _sprintPlan,
          sprintNummer: nr,
          abgeschlossen: _zyklus.fertig(nr),
          belegPunkte: _belegPunkte,
          pokerPunkte: _pokerPunkte,
          beratung: _planungsBeratung(),
          onZiehen: _storyZiehen,
          onZuruecklegen: _storyZuruecklegen,
          onUebernehmen: _planungAbschliessen,
          onUeberspringen: _planungUeberspringen,
          onPoker: _pokerOeffnen,
          onBearbeiten: _anforderungBearbeiten,
          onNeu: _anforderungNeu,
          onRang: _rangVerschieben,
          onZurueck: () {
            _neuZeichnen(() {
              _planungKarteOffen = false;
              _planungWeggelegt = true;
              _planungVorEreignissen = false;
            });
            _ereignisseNachPlanungNachessen();
          },
          onVorschlag: _vorschlagUebernehmen,
        ),
      ],
    );
  }
}
