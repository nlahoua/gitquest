// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Zustand und Lebenszyklus: Sichern, Erfolge, Rueckkehr.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  /// Die Erfahrungswerte der Schaetzgenauigkeit — aus dem Zyklus.
  List<SchaetzPunkt> get _belegPunkte => _zyklus.beleg;

  /// Der Sprint, dessen Planning an [tag] beginnt (null, wenn heute kein
  /// Sprint-Starttag ist). Ein Planning gehoert an den STARTTAG eines
  /// Sprints — nicht an einen festen Tag 1 wie im alten Tutorial.
  Sprint? get _planungsSprint => _zyklus.sprintMitStarttag(tag);

  /// REIHENFOLGE (2026-10-03, Fall A): Beginnt HEUTE ein Sprint, dessen
  /// Planning noch offen ist? Dann hat das Planning Vorrang vor jedem
  /// Tagesereignis — auch in den Sprung-Pfaden ([_vorspulen],
  /// [_bisZumNaechstenEreignis]), die sonst eine Entscheidung vorlegen
  /// wuerden, bevor _planungWennFaellig() das Planning oeffnet.
  bool get _sprintStartetHeute =>
      _planungsSprint != null && !_zyklus.fertig(_planungsSprint!.nummer);

  /// Ist das Planning des laufenden Sprints abgeschlossen? Ausserhalb eines
  /// Planningtages gibt es nichts zu planen — dann gilt es als "fertig".
  /// FIX-04: Solange der aktuelle Sprint noch offen ist, ist das Planning
  /// nicht abgeschlossen (auch an Tag 0).
  bool get _planungFertig => _zyklus.fertig(_werkzeugSprintNummer);

  /// START-02: Ist der aktuelle (bzw. naechste) Sprint noch NICHT geplant?
  ///
  /// [ _werkzeugSprintNummer] faellt ausserhalb eines Sprints auf Sprint 1
  /// zurueck (Tag 0) — so meldet die Heute-Karte schon an Tag 0
  /// „Sprint 1 planen", bevor der erste Sprint beginnt.
  bool get _sprintNichtGeplant => !_zyklus.fertig(_werkzeugSprintNummer);

  /// Der Entwurf des aktuellen Sprints. Ausserhalb eines Planningtages
  /// liefert er den Entwurf des Sprints, zu dem [tag] gehoert — damit der
  /// Kalender auch mitten im Sprint den geltenden Plan zeigen kann.
  SprintPlan get _sprintPlan {
    final s = _werkzeugSprint();
    if (s == null) return SprintPlan(art: widget.konfig.projektart);
    return _zyklus.entwurf(s.nummer);
  }

  /// Die Sprint-Nummer, die das WERKZEUG anzeigt: der laufende Sprint am
  /// heutigen Tag. Das Werkzeug ist immer erreichbar — auch ausserhalb eines
  /// Starttags — und zeigt dann den Sprint, zu dem [tag] gehoert. Ist das
  /// Quartal durchgeplant (kein Sprint), faellt es auf Sprint 1 zurueck.
  int get _werkzeugSprintNummer =>
      (_planungsSprint ?? firma.sprint(tag))?.nummer ?? 1;

  // ---- Spaß-Strategie 1-5 -------------------------------------------------

  /// Strategie 1: Die noch offene Entscheidung (null = keine).
  Entscheidung? get _offeneEntscheidung {
    if (_entscheidungen.isEmpty) return null;
    return _entscheidungen.first;
  }

  /// Strategie 2: Die Quartalsziele und der Ausgang des Spiels.
  Progression get _progression => Progression.fuerQuartal(
        _progressionStichtag,
        startKapital: firma.startKapital,
      );

  int get _progressionStichtag => projektTage;

  /// SD-06: Oeffnet/schliesst den Investitions-Zug und schliesst die anderen
  /// Overlays — EIN Overlay zur Zeit, wie ueberall in der Shell.
  void _investitionenUmschalten(bool offen) {
    _neuZeichnen(() {
      _zuZiel(
        offen ? Bereich.finanzen : Bereich.buero,
        untertab: offen ? 'investitionen' : null,
      );
    });
  }

  /// Setzt das Simulations-Overlay — die einzige Stelle, die das Feld
  /// veraendert (sonst waere es 'final' und nicht bedienbar).
  ///
  /// AN-03: Der Weg in den Modus fuehrt jetzt ueber das Menue
  /// ([_simulationOeffnenAusMenue]). Dieser Helfer schliesst die uebrigen
  /// Overlays, wenn der Modus geoeffnet wird — EIN Overlay zur Zeit.
  void _simulationSchliessenOderOeffnen(bool offen) {
    _neuZeichnen(() {
      _zuZiel(
        offen ? Bereich.firma : Bereich.buero,
        untertab: offen ? 'prognose' : null,
      );
    });
  }

  /// DAR-01: Oeffnet die Firmenakte und schliesst die anderen Overlays.
  void _firmenakteOeffnen() {
    _neuZeichnen(() {
      _zuZiel(Bereich.finanzen, untertab: 'geldfluss');
    });
  }

  /// #96: Projektperiode aus der Konfiguration statt hart kodierter 90.
  /// Ab jetzt heisst sie „geplant": Huerden koennen sie verlaengern.
  int get geplanteTage => widget.konfig.projektTage;

  /// UI-02: Liest die Animations-Einstellung (Default AN).
  Future<void> _ladeAnimationen() async {
    final an = (await _einstellungen.liesAnimationen()) ?? true;
    final ton = (await _einstellungen.liesTon()) ?? true;
    final haptik = (await _einstellungen.liesHaptik()) ?? true;
    final url = (await _einstellungen.liesBaseUrl()) ?? '';
    final modell = (await _einstellungen.liesModell()) ?? '';
    final token = (await _tokenSpeicher.lies()) ?? '';
    if (!mounted) return;
    _neuZeichnen(() {
      _animationenAn = an;
      _tonAn = ton;
      _haptikAn = haptik;
      if (url.trim().isNotEmpty && token.trim().isNotEmpty) {
        _berater = LlmBerater(
          baseUrl: url.trim(),
          modell: modell.trim(),
          token: token.trim(),
          transport: _llmTransport,
        );
      }
      _feedbackAktualisieren();
    });
  }

  /// UI-09: Bindet die Schalter (Ton/Haptik) an den echten Kanal. Nur der
  /// [SystemFeedbackKanal] kennt Schalter — ein hereingereichtes Doppel
  /// bleibt unangetastet, damit ein Test genau seine Aufrufe sieht.
  void _feedbackAktualisieren() {
    final f = _feedback;
    if (f is SystemFeedbackKanal) {
      _feedback = f.mitSchaltern(ton: _tonAn, haptik: _haptikAn);
    }
  }

  /// #121: Beim Wiederaufnehmen eines Standes sicherstellen, dass der
  /// "gesehen"-Zaehler des wiederhergestellten Tages leer startet. Der
  /// gesicherte Zustand traegt den Zaehler nicht mit — und die Huerde des
  /// Tages ist deterministisch, also kann sie einen frischen Dialog
  /// ausloesen (genau wie vor dem App-Tod).
  void _huerdenGesehenZuruecksetzen() {
    _huerdenSichtbarkeit.zuruecksetzen(tag);
  }

  /// GP-RET-03: Beim Zurueck in den Vordergrund pruefen, ob ein
  /// Rueckkehr-Hinweis faellig ist (opt-in, Default an). Es ist nur eine
  /// Erinnerung — der Spielzustand bleibt unberuehrt.
  Future<void> _rueckkehrHinweisPruefen() async {
    final an = (await _einstellungen.liesBenachrichtigungen()) ?? true;
    final hinweis = RueckkehrHinweise.faellig(
      aktiv: an,
      aktuellerTag: tag,
      letzterTag: _zuletztGesehenerTag,
      insOffen: _insolvenzOffen,
      planningOffen: _planungVorEreignissen,
      firmenname: widget.konfig.firmenname,
    );
    if (hinweis == null) return;
    await _benachrichtigung.zeigen(hinweis.titel, hinweis.text);
  }

  /// Baut die dem Spieler vorgelegten Entscheidungen aus den gespeicherten
  /// IDs neu. Die TEXTE sind deterministisch aus dem Katalog ableitbar
  /// (Tag + Art) — gespeichert wird nur, welche ID offen war.
  List<Entscheidung> _entscheidungenAusIds(List<String> ids) {
    final out = <Entscheidung>[];
    for (final id in ids) {
      // Die IDs sind 'merge-<tag>-<feature>' | 'bug-<tag>-<bug>' |
      // 'review-<tag>-<feature>'. Der Katalog baut sie so zurueck.
      final teile = id.split('-');
      if (teile.length < 2) continue;
      final tagAusId = int.tryParse(teile[1]);
      if (tagAusId == null) continue;
      final rest = teile.skip(2).join('-');
      out.add(switch (teile.first) {
        'merge' => EntscheidungsKatalog.featureOderRefactoring(tagAusId, rest),
        'bug' => EntscheidungsKatalog.bugOderAussitzen(tagAusId, rest),
        'review' => EntscheidungsKatalog.reviewQualitaet(tagAusId, rest),
        _ => EntscheidungsKatalog.reviewQualitaet(tagAusId, rest),
      });
    }
    return out;
  }

  /// Die IDs der dem Spieler aktuell vorgelegten Entscheidungen.
  List<String> get _offeneEntscheidungsIds =>
      [for (final e in _entscheidungen) e.id];

  /// Sichert die laufende Partie. Wird nach JEDEM Zug (Tag vorruecken,
  /// Entscheidung, Zeremonie) und beim Wechsel in den Hintergrund gerufen.
  /// Ohne Speicher (Tests) ist der Aufruf wirkungslos.
  Future<void> _spielstandSichern() async {
    final speicher = widget.spielstandSpeicher;
    if (speicher == null) return;
    final stand = _sitzung.zuSpielstand(
      phaseIndex: phaseIndex,
      offeneEntscheidungen: _offeneEntscheidungsIds,
      verlieheneAchievements: _achievements.verliehen.toList(),
      teamRegelnAktiv: _teamRegelnAktiv,
      abgeschlossen: _beendet || _abschluss != null,
      aktivePhasen: [for (final p in widget.konfig.aktivePhasen) p.name],
    );
    await speicher.schreib(stand.toJsonString());
  }

  /// Sichert NACH einem Zug. Die UI ruft das am Ende jeder veraendernden
  /// Aktion (Tag vorruecken, Entscheidung, Zeremonie, Planning). Ohne
  /// Speicher (Tests) wirkungslos; Fehler beim Schreiben werden geschluckt
  /// — ein fehlgeschlagenes Sichern darf das Spiel nicht anhalten.
  void _nachZugSichern() {
    // GP-RET-05: Nach jedem Zug pruefen, ob neue Auszeichnungen faellig
    // sind. Der Aufruf ist idempotent — bereits verliehene kommen nicht
    // wieder. Die Meldung zeigt nur die NEUEN.
    _achievementsPruefen();
    if (widget.spielstandSpeicher == null) return;
    // ignore: discarded_futures
    _spielstandSichern().catchError((_) {});
  }

  /// GP-RET-05: Der aktuelle Zustand fuer die Achievement-Pruefung.
  AchievementZustand _achievementZustand() => AchievementZustand(
        verkaufteLieferungen: firma.gemergtePrs.length,
        gemergtePrs: firma.gemergtePrs.length,
        erledigteTickets: firma.erledigteTickets.length,
        abgeschlosseneSprints: _abgeschlosseneSprints,
        kapital: firma.engine.s.capital,
        reputation: firma.engine.s.reputation,
        uebersprungeneZeremonien: firma.zeremonienUebersprungen,
        behobeneBugs: firma.erledigteTickets.length,
        projektErreicht: tag >= projektTage,
        tag: tag,
      );

  /// GP-RET-05: Wie viele Sprints sind bereits regulär abgeschlossen?
  int get _abgeschlosseneSprints {
    var n = 0;
    for (final s in firma.scrum.sprints) {
      if (s.endTag <= tag) n++;
    }
    return n;
  }

  /// GP-RET-05: Prueft und zeigt neue Auszeichnungen. Es gibt genau EINE
  /// Meldung fuer alle in diesem Zug neu verliehenen (kein Dialog-Sturm).
  void _achievementsPruefen() {
    final neu = _achievements.pruefe(_achievementZustand());
    if (neu.isEmpty || !mounted) return;
    _neuZeichnen(() {
      if (_animationenAn) {
        _effektArt = PartikelArt.konfetti;
        _effektSeq++;
      }
    });
    final namen = neu.map((a) => a.titel).join(', ');
    _feedback.haptik(HaptikMuster.feier);
    // UX-02: Mehrere Auszeichnungen in einer Meldung zusammenfassen, max 3 Sekunden
    final text = neu.length == 1
        ? 'Auszeichnung freigeschaltet: ${neu.first.titel}'
        : '${neu.length} Auszeichnungen freigeschaltet: $namen';
    _toastZeigen(
      text,
      Meldestufe.erfolg,
      dauer: const Duration(seconds: 3),
      grafik: MedailleGrafik(
        key: const Key('medaille-freigeschaltet-toast'),
        abzeichenId: neu.first.id,
        titel: neu.first.titel,
        aktiv: true,
        groesse: 28,
      ),
    );
  }

  /// FIX-08 / UX-02: Prüft, ob aktuell ein modaler Dialog, eine Karte oder Insolvenz aktiv ist.
  bool get _sheetOderDialogOffen {
    if (!mounted) return false;
    if (_kartenDialogOffen) return true;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return true;
    if (_insolvenzOffen) return true;
    if (_offeneEntscheidung != null) return true;
    return false;
  }

  void _starteToastPruefTimer() {
    _toastPruefTimer ??=
        Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        _toastPruefTimer = null;
        return;
      }
      if (_wartendeToasts.isEmpty) {
        timer.cancel();
        _toastPruefTimer = null;
        return;
      }
      if (!_sheetOderDialogOffen && _aktiverToastEntry == null) {
        timer.cancel();
        _toastPruefTimer = null;
        _flusheWartendeToasts();
      }
    });
  }

  void _flusheWartendeToasts() {
    if (!mounted ||
        _sheetOderDialogOffen ||
        _aktiverToastEntry != null ||
        _wartendeToasts.isEmpty) {
      return;
    }
    final naechster = _wartendeToasts.removeAt(0);
    _toastZeigen(naechster.text, naechster.stufe,
        dauer: naechster.dauer, grafik: naechster.grafik);
  }

  /// Zeigt einen flüchtigen [Toast] der Kit-Meldestufe (AAA-HUD-02 / UX-02).
  ///
  /// UX-02: Genau einer zur Zeit, nie über unterer Navigation oder „Weiter"
  /// (Position: bottom 110), höchstens 3 Sekunden Standzeit.
  void _toastZeigen(String text, Meldestufe stufe,
      {Duration dauer = const Duration(milliseconds: 2600), Widget? grafik}) {
    if (_sheetOderDialogOffen || _aktiverToastEntry != null) {
      _wartendeToasts
          .add((text: text, stufe: stufe, dauer: dauer, grafik: grafik));
      _starteToastPruefTimer();
      return;
    }

    final standzeit =
        dauer > const Duration(seconds: 3) ? const Duration(seconds: 3) : dauer;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    late OverlayEntry eintrag;
    eintrag = OverlayEntry(
      builder: (ctx) {
        double bottomOffset = 230;
        final leisteBox =
            _bereichsLeisteKey.currentContext?.findRenderObject() as RenderBox?;
        final overlayBox = overlay.context.findRenderObject() as RenderBox?;
        if (leisteBox != null &&
            leisteBox.hasSize &&
            overlayBox != null &&
            overlayBox.hasSize) {
          final leisteTopLeft =
              leisteBox.localToGlobal(Offset.zero, ancestor: overlayBox);
          bottomOffset =
              (overlayBox.size.height - leisteTopLeft.dy) + Abstaende.s;
        }
        return Positioned(
          left: Abstaende.l,
          right: Abstaende.l,
          bottom: bottomOffset,
          child: IgnorePointer(
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Toast(
                    text: text,
                    stufe: stufe,
                    dauer: standzeit,
                    grafik: grafik,
                    onAbgelaufen: () {
                      eintrag.remove();
                      if (_aktiverToastEntry == eintrag) {
                        _aktiverToastEntry = null;
                      }
                      _flusheWartendeToasts();
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    _aktiverToastEntry = eintrag;
    overlay.insert(eintrag);
  }

  /// NAV-01: Zurueck-Geste — immer EINE Ebene hoeher.
  void _navigiereZurueck() {
    _neuZeichnen(() {
      if ((_beendet || _abschluss != null) &&
          (_navigation.modal == Modal.einstellungen ||
              _navigation.modal == Modal.tutorial)) {
        _zuModal(Modal.abschluss);
      } else if (_beendet && _navigation.modal == Modal.abschluss) {
        return;
      } else {
        _navigation = _navigation.zurueck();
      }
    });
  }

  /// NAV-01: Die Android-Zurueck-Geste. Geht eine Ebene hoeher; steht das
  /// Spiel schon im Buero (Basis), fragt es nach, ob es verlassen werden soll.
  Future<void> _aufZurueckGeste({bool direktFragen = false}) async {
    if (_planungKarteOffen) {
      _neuZeichnen(() {
        _planungKarteOffen = false;
        _planungWeggelegt = true;
        _planungVorEreignissen = false;
      });
      _ereignisseNachPlanungNachessen();
      return;
    }
    final basis = _navigation.bereich == Bereich.buero &&
        _navigation.untertab == null &&
        _navigation.modal == Modal.keine;
    if (!basis && !direktFragen) {
      _navigiereZurueck();
      return;
    }
    // Im Buero ohne Modal (oder explizit aus Menue gerufen): fragen, ob das Spiel verlassen werden soll.
    final ja = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Spiel verlassen?'),
        content: const Text(
          'Zurück zum Hauptmenü? Der laufende Spielstand bleibt erhalten.',
        ),
        actions: [
          SpielKnopf.kompakt(
            beschriftung: 'Weiterspielen',
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(ctx).pop(false),
          ),
          SpielKnopf.kompakt(
            key: const Key('spiel-verlassen-bestaetigen'),
            beschriftung: 'Verlassen',
            rolle: KnopfRolle.gefahr,
            onDruck: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ja == true && mounted) {
      await _spielstandSichern();
      if (!mounted) return;
      if (widget.onHauptmenue != null) {
        await widget.onHauptmenue!();
      } else {
        final nav = Navigator.of(context);
        if (nav.canPop()) {
          nav.pop();
        }
      }
    }
  }

  /// BUG-02: Bewusstes Verlassen ins Hauptmenue (aus Kopfzeile oder Einstellungen).
  Future<void> _spielVerlassen() => _aufZurueckGeste(direktFragen: true);
}

/// Das Ergebnis des Bearbeiten-/Anlegen-Dialogs: ein bereinigter Titel und
/// die gewaehlte Prioritaet. Ein eigener, kleiner Wert statt eines
/// Positions-Tupels — so bleibt der Aufrufer lesbar.
class _AnforderungEingabe {
  final String titel;
  final Rang rang;
  const _AnforderungEingabe(this.titel, this.rang);
}

/// SD-08: Das Ergebnis einer echten Scope-Kuerzung — welche Stories
/// gestrichen wurden, wie viele Punkte das sind, wie hoch der dauerhafte
/// Fixkosten-Nachlass ist und wie viele Verzugstage wegfallen. Reiner
/// Anzeige-/Buchungswert; die Wirkung selbst steht schon in der Engine.
class _ScopeKuerzung {
  final List<String> stehendeIds;
  final int gestrichen;
  final double nachlass;
  final int verzugTage;
  const _ScopeKuerzung({
    required this.stehendeIds,
    required this.gestrichen,
    required this.nachlass,
    required this.verzugTage,
  });
}
