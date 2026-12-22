// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Die Ansichten (Kopf, Buero, Werkzeuge) und die Dialoge.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  bool get _kannTastenkuerzelNutzen {
    if (_tutorialOffen ||
        _einstellungenOffen ||
        _abschlussOffen ||
        _planungOffen ||
        _investitionenOffen ||
        _firmenakteOffen ||
        _planungKarteOffen ||
        _sheetOderDialogOffen) {
      return false;
    }
    final fokusWidget = FocusManager.instance.primaryFocus?.context?.widget;
    if (fokusWidget is EditableText) return false;
    return true;
  }

  Widget _tastaturRahmen(Widget child) => CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.space): () {
            if (!_kannTastenkuerzelNutzen) return;
            if (_takt.laeuft) {
              _taktUmschalten();
            } else if (tag < projektTage) {
              _naechsterTag();
            }
          },
          const SingleActivator(LogicalKeyboardKey.keyF): () {
            if (!_kannTastenkuerzelNutzen) return;
            if (!_takt.laeuft && tag < projektTage) {
              _bisZumNaechstenEreignis();
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit1): () {
            if (!_kannTastenkuerzelNutzen) return;
            if (_sichtbareBereiche.isNotEmpty) {
              _bereichWaehlen(_sichtbareBereiche[0]);
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit2): () {
            if (!_kannTastenkuerzelNutzen) return;
            if (_sichtbareBereiche.length > 1) {
              _bereichWaehlen(_sichtbareBereiche[1]);
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit3): () {
            if (!_kannTastenkuerzelNutzen) return;
            if (_sichtbareBereiche.length > 2) {
              _bereichWaehlen(_sichtbareBereiche[2]);
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit4): () {
            if (!_kannTastenkuerzelNutzen) return;
            if (_sichtbareBereiche.length > 3) {
              _bereichWaehlen(_sichtbareBereiche[3]);
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit5): () {
            if (!_kannTastenkuerzelNutzen) return;
            if (_sichtbareBereiche.length > 4) {
              _bereichWaehlen(_sichtbareBereiche[4]);
            }
          },
          const SingleActivator(LogicalKeyboardKey.escape): () {
            final nav = Navigator.of(context);
            if (nav.canPop()) {
              nav.maybePop();
            } else if (_navigation.modal == Modal.abschluss && _beendet) {
              return;
            } else if (_navigation.modal != Modal.keine) {
              _neuZeichnen(() => _zuModal(
                    (_beendet || _abschluss != null)
                        ? Modal.abschluss
                        : Modal.keine,
                  ));
            }
          },
        },
        child: child,
      );

  Widget _spielRahmen(Widget koerper) => _tastaturRahmen(
        KrisenWackelRahmen(
          wackelSeq: _wackelSeq,
          animationenAn: _animationenAn,
          child: _cockpitRahmen(koerper),
        ),
      );

  Widget _cockpitRahmen(Widget koerper) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth <= 960) return koerper;
          return Center(
            child: Container(
              width: 960,
              decoration: BoxDecoration(
                color: Marke.hintergrund,
                border: Border.symmetric(
                  vertical: BorderSide(
                    color: Farben.rahmen.withValues(alpha: 0.65),
                  ),
                ),
              ),
              child: koerper,
            ),
          );
        },
      );

  Widget _kopfzeile() {
    final bogen = _spannungsbogen();
    final lagebild = _aktuellesLagebild();
    return SpielShellKopfzeile(
      tag: tag,
      projektTage: projektTage,
      verzugTage: firma.verzugTage,
      kapital: firma.kapital,
      reichweiteTage: BurnRate.reichweite(firma.kapital, firma.buchungen, tag),
      warnStufe: JuiceTexte.warnStufe(firma.engine.s),
      zielFortschritt: _progression.fortschritt(firma.engine.s, tag),
      zielSiegKurz: _progression.siegKurz,
      spannungsbogen: bogen,
      offeneDinge: _offeneDinge,
      aktiveRolle: aktiveRolle,
      rollenKennzahlText: lagebild.kopfKennzahlText,
      onRolleTippen: () => RollenDashboardAnsicht.zeigeRollenAuswahl(
        context,
        aktiveRolle: aktiveRolle,
        onRolleGewaehlt: _rolleWechseln,
      ),
      onKasse: () => _neuZeichnen(() {
        // NAV-03: Kasse -> Finanzen › Uebersicht; aus Finanzen heraus direkt ins Geldfluss-Hauptbuch.
        final i = aktiveTools.indexWhere((t) => t.phase == ProzessPhase.finanz);
        if (i >= 0) phaseIndex = i;
        final schonInFinanzUebersicht =
            _navigation.bereich == Bereich.finanzen &&
                (_navigation.untertab == null ||
                    _navigation.untertab == 'uebersicht');
        _zuZiel(
          Bereich.finanzen,
          untertab: schonInFinanzUebersicht ? 'geldfluss' : null,
        );
      }),
      onGlocke: _zeigeMeldungenDialog,
      onMenue: _zeigeSpielMenue,
    );
  }

  /// NAV-03: Die Bereichs-Aktionsleiste — die Bedienelemente, die aus der
  /// schlanken Kopfzeile entfernt wurden, je Bereich an ihrem Ort.
  /// VER-05: Team und Firma haben ihre Elemente jetzt als Untertabs; hier
  /// bleibt nur noch die Finanzen-Leiste (Firmenwert + Investitionen).
  Widget _bereichsAktionen() {
    final sichtbar =
        !_tutorialOffen && !_einstellungenOffen && !_abschlussOffen;
    return SpielShellBereichsAktionen(
      bereich: sichtbar ? _navigation.bereich : Bereich.buero,
      firmenwert: firma.firmenwert,
      onFirmenwertTipp: () => KennzahlInfo.fuer('firmenwert')?.zeige(context),
      onInvestitionen: () => _investitionenUmschalten(true),
    );
  }

  /// NAV-03: Die Zahl offener Dinge fuer die Glocke — aus dem Engine-Zustand,
  /// keine zweite Wahrheit (NAV-07). Offen = Entscheidung wartet, Huerde
  /// ungezeigt, Pipeline rot, Bugs offen.
  int get _offeneDinge {
    var n = 0;
    if (_offeneEntscheidung != null) n++;
    if (_huerdenSichtbarkeit.hatUngezeigte(tag, _letzteHuerden)) n++;
    if (!firma.ciGruen) n++;
    n += firma.offeneBugs;
    return n;
  }

  /// DAR-01: Das Finanz-Cockpit aus dem laufenden Hauptbuch.
  FinanzCockpit _finanzCockpit() => FinanzCockpit.aus(
        buchungen: firma.buchungen.toList(),
        kasse: firma.kapital,
        tag: tag,
      );

  /// DAR-01: Die Firmenakte als Vollbild-Overlay — GuV, Bilanz und
  /// Kapitalfluss aus DEMSELBEN Hauptbuch wie das Cockpit.
  Widget _firmenakteOverlay() {
    final cockpit = _finanzCockpit();
    final akte = Firmenakte.aus(
      buchungen: firma.buchungen.toList(),
      kasse: firma.kapital,
      ergebnis: cockpit.ergebnisGesamt,
      startKapital: firma.startKapital,
      schulden: firma.schulden,
    );
    return Positioned.fill(
      child: Container(
        color: Marke.hintergrund,
        child: SafeArea(
          child: Column(
            children: [
              UnterKopf(
                titel: 'Firmenakte',
                // NAV-03: Zurueck kehrt in den Finanzen-Bereich zurueck —
                // dort sitzt das Cockpit, das die Akte geoeffnet hat.
                // `_navigiereZurueck` loescht den Untertab 'geldfluss' und
                // bleibt im Finanzen-Bereich (statt ins Buero zu springen).
                onZurueck: _navigiereZurueck,
              ),
              Expanded(
                child: FirmenakteSicht(
                  akte: akte,
                  cockpit: cockpit,
                  tage: tag,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// SP-03: Baut den Spannungsbogen des laufenden Sprints (null = kein
  /// Sprint heute). Der Chip selbst liegt in [SpielShellSpannungsbogenChip].
  Spannungsbogen? _spannungsbogen() {
    final s = firma.sprint(tag);
    if (s == null) return null;
    return Spannungsbogen(
      sprintStart: s.startTag,
      sprintEnde: s.endTag,
      tag: tag,
      zielPunkte: _sprintZielPunkte(s),
      geschafftePunkte: _sprintGeschafft(s),
      projektart: widget.konfig.projektart,
    );
  }

  /// SP-03: Das messbare Sprintziel (Punkte). Aus der Planung, wenn ein
  /// Entwurf vorliegt; sonst eine aus der Projektart abgeleitete Groesse —
  /// ein Sprint ohne Ziel haette keinen Bogen.
  int _sprintZielPunkte(Sprint s) {
    final plan = _zyklus.entwurf(s.nummer);
    if (plan.gezogen.isNotEmpty) {
      return plan.gezogenePunkte;
    }
    return widget.konfig.projektart.empfohleneTage ~/ 3;
  }

  /// SP-03: Die im Sprint bereits geschafften Punkte. Deterministisch aus
  /// dem Verhaeltnis von verstrichenen Tagen zur Sprintlaenge — solange die
  /// Engine keinen eigenen Punktezaehler fuehrt, ist das die ehrliche
  /// Annaeherung: der Fortschritt folgt dem Kalender.
  int _sprintGeschafft(Sprint s) =>
      (_sprintZielPunkte(s) * s.fortschritt(tag)).round();

  /// UI-06: Die Werkzeugleiste (Buero + Werkzeug-Reiter) und der einzelne
  /// Leisten-Knopf liegen als eigene Widgets in [spiel_shell_kopf.dart]. Hier
  /// steht nur noch die Verdrahtung mit dem State.
  Widget _phasenLeiste(ProzessPhase aktiv) {
    // VER-05: Team und Firma sind keine Overlays mehr — die Werkzeugleiste
    // ist nur noch dann „kein Overlay“, wenn kein Planning offen ist.
    final keinOverlay =
        !_planungOffen && !_einstellungenOffen && !_abschlussOffen;
    return SpielShellPhasenLeiste(
      aktiv: aktiv,
      aktiveTools: aktiveTools,
      bueroAktiv: _bueroSichtbar,
      keinOverlay: keinOverlay,
      onBuero: () => _neuZeichnen(() {
        _zuZiel(Bereich.buero);
        _zuModal(Modal.keine);
      }),
      onWerkzeug: (i) => _neuZeichnen(() {
        final phase = aktiveTools[i].phase;
        phaseIndex = i;
        _letztesWerkzeug = phase;
        // UI-06: Ein Werkzeug-Tipp verlaesst das Buro.
        // TAB-05: dabei den zuletzt gewaehlten Untertab DIESES Werkzeugs
        // wiederherstellen (oder ueber PhaseAnsicht den bevorzugten Untertab
        // der aktiven Rolle zeigen, ohne _navigation.untertab vorab zu setzen).
        _navigation = _navigation.mitWerkzeugUndUntertab(
            phase, _untertabJeWerkzeug[phase]);
        _zuModal(Modal.keine);
      }),
    );
  }

  /// DSH-02 / DSH-04 / DSH-05 / DSH-06 / ROL-02 / ROL-04:
  /// Das Büro als rollenbezogenes Lagebild (Haupt-Dashboard) inkl. 2.5D-Campus.
  CampusSnapshot _aktuellerCampusSnapshot() {
    final plan = _sprintPlan;
    return CampusLagebildRechner.berechne(
      firma: firma,
      tag: tag,
      erledigteStoryIds: _zyklus.erledigt.toSet(),
      gezogeneStoryIds: plan.gezogen.map((a) => a.id).toSet(),
      sprintKapazitaet: plan.kapazitaet,
      sprintGezogenePunkte: plan.gezogenePunkte,
    );
  }

  Widget _bueroAnsicht() {
    final lagebild = _aktuellesLagebild();
    final aufgaben = _aktuelleRollenAufgaben();
    final delta = firma.kapital - _kapitalVorher;
    final campus = _aktuellerCampusSnapshot();
    return RollenDashboardAnsicht(
      firma: firma,
      tag: tag,
      lagebild: lagebild,
      aufgaben: aufgaben,
      kasseDelta: delta,
      tagesMeldungen: [
        ...firma.reviewHinweiseFuerTag(tag),
        for (final s in aufgaben.sichtbar.skip(1)) s.titel,
      ],
      campusSnapshot: campus,
      campusAktualisieren: _aktuellerCampusSnapshot,
      onCampusZiel: _campusZielOeffnen,
      onCampusInvestieren: _campusInvestieren,
      onRolleWechseln: _rolleWechseln,
      onAufgabeTippen: _heuteAktion,
      onKennzahlTippen: _kennzahlAktion,
    );
  }

  void _campusInvestieren(Investition inv) {
    var gebucht = false;
    _neuZeichnen(() {
      gebucht = firma.engine.investiere(inv, investieren: true);
      if (gebucht) {
        _nachZugSichern();
      }
    });
    if (gebucht && mounted) {
      _toastZeigen('ESG-Ausbau aktiviert: ${inv.titel}', Meldestufe.erfolg);
    }
  }

  void _campusZielOeffnen(CampusZielArt ziel) {
    switch (ziel) {
      case CampusZielArt.planungSprint:
        _neuZeichnen(
          () => _zuZiel(
            Bereich.werkzeuge,
            werkzeug: ProzessPhase.planung,
            untertab: 'sprint',
          ),
        );
      case CampusZielArt.entwicklungReview:
        _neuZeichnen(
          () => _zuZiel(
            Bereich.werkzeuge,
            werkzeug: ProzessPhase.entwicklung,
            untertab: 'codeReview',
          ),
        );
      case CampusZielArt.integrationVersionen:
        _neuZeichnen(
          () => _zuZiel(
            Bereich.werkzeuge,
            werkzeug: ProzessPhase.integration,
            untertab: 'versionsverlauf',
          ),
        );
      case CampusZielArt.teamBesetzung:
        _neuZeichnen(() => _zuZiel(Bereich.team, untertab: 'besetzung'));
      case CampusZielArt.teamKalender:
        _neuZeichnen(() => _zuZiel(Bereich.team, untertab: 'kalender'));
      case CampusZielArt.akademie:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AkademieAnsicht(
              initialerFortschritt: _akademieFortschritt,
              onFortschrittGeaendert: (neu) {
                _neuZeichnen(() {
                  _aktualisiereAkademieFortschritt(neu);
                  _nachZugSichern();
                });
              },
            ),
          ),
        );
      case CampusZielArt.finanzInvestitionen:
        _neuZeichnen(() {
          final i = aktiveTools.indexWhere(
            (t) => t.phase == ProzessPhase.finanz,
          );
          if (i >= 0) phaseIndex = i;
          _zuZiel(Bereich.finanzen, untertab: 'investitionen');
        });
      case CampusZielArt.finanzGeldfluss:
        _neuZeichnen(() {
          final i = aktiveTools.indexWhere(
            (t) => t.phase == ProzessPhase.finanz,
          );
          if (i >= 0) phaseIndex = i;
          _zuZiel(Bereich.finanzen, untertab: 'geldfluss');
        });
      case CampusZielArt.firmaAnalyse:
        _neuZeichnen(() => _zuZiel(Bereich.firma, untertab: 'analyse'));
      case CampusZielArt.firmaZiele:
        _neuZeichnen(() => _zuZiel(Bereich.firma, untertab: 'ziele'));
    }
  }

  /// DSH-02 / DSH-04: Berechnet das Lagebild der aktiven Rolle und hält die
  /// Kachel-Reihenfolge innerhalb desselben Spieltags stabil.
  LagebildSnapshot _aktuellesLagebild() {
    final gleicherTagUndRolle = _lagebildReihenfolgeTag == tag &&
        _lagebildReihenfolgeRolle == aktiveRolle;
    final plan = _sprintPlan;
    final snap = LagebildRechner.berechne(
      rolle: aktiveRolle,
      firma: firma,
      tagOverride: tag,
      backlogErledigt: _zyklus.erledigt.length,
      backlogGesamt: _zyklus.erledigt.length + plan.backlog.length,
      sprintErledigt: 0,
      sprintGeplant: plan.gezogen.length.clamp(1, 20),
      aktiveEinarbeitungen: firma.teamFuerAnalyse.inEinarbeitungAm(tag),
      akademieQuizErledigt: _akademieFortschritt.geloesteAufgaben.length,
      lernserieTage: _akademieFortschritt.geloesteTagesAufgaben.length,
      festeReihenfolgeIds: gleicherTagUndRolle ? _lagebildReihenfolgeIds : null,
    );
    _lagebildReihenfolgeTag = tag;
    _lagebildReihenfolgeRolle = aktiveRolle;
    _lagebildReihenfolgeIds = snap.reihenfolgeIds;
    return snap;
  }

  /// AFG-01..AFG-05: Berechnet die rollenbezogene Aufgabenauswahl (<= 3 sichtbar).
  RollenAufgabenAuswahl _aktuelleRollenAufgaben() {
    final plan = _sprintPlan;
    final kap = plan.kapazitaet;
    final auslastung = kap > 0 ? plan.gezogenePunkte / kap : 0.0;
    return aufgabenFuerRolle(
      firma,
      aktiveRolle: aktiveRolle,
      offeneEntscheidung: _offeneEntscheidung != null,
      entscheidungsTitel: _offeneEntscheidung?.titel ?? '',
      beantworteteRaetsel: firma.beantworteteRaetsel.toSet(),
      tag: tag,
      sprintNichtGeplant: _sprintNichtGeplant,
      sprintNummer: _werkzeugSprintNummer,
      sprintAuslastung: auslastung,
      tagesaufgabeOffen: _akademieFortschritt.geloesteTagesAufgaben.isEmpty,
    );
  }

  /// ROL-02 / ROL-04 / ROL-06: Wechselt die aktive Rollen-Perspektive sofort
  /// ohne Bestätigungsdialog, zeigt einen kurzen Toast und öffnet beim ersten
  /// Wechsel in eine neue Rolle deren Rollenkarte.
  void _rolleWechseln(SpielerRolle neu) {
    final warSchonGesehen = _sitzung.geseheneRollenKarten.contains(neu.name);
    final aktuellePhaseVorher = _aktuellePhase;
    _neuZeichnen(() {
      _sitzung.setzeAktiveRolle(neu.name);
      _sitzung.markiereRollenKarteGesehen(neu.name);
      _lagebildReihenfolgeIds = null;
      _lagebildReihenfolgeRolle = neu;
      final neuerIndex =
          aktiveTools.indexWhere((t) => t.phase == aktuellePhaseVorher);
      if (neuerIndex >= 0) {
        phaseIndex = neuerIndex;
      }
    });
    // ignore: discarded_futures
    _einstellungen.schreibBevorzugteRolle(neu.name).catchError((_) {});
    // ignore: discarded_futures
    _einstellungen
        .schreibGeseheneRollenKarten(_sitzung.geseheneRollenKarten.toList())
        .catchError((_) {});
    _nachZugSichern();
    final p = PerspektivenKatalog.fuer(neu);
    _toastZeigen('Ansicht: ${p.kuerzel}', Meldestufe.info);
    if (!warSchonGesehen && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        RollenDashboardAnsicht.zeigeRollenKarte(context, neu);
      });
    }
  }

  /// DSH-02 / VK-01: Tipp auf eine Kennzahl-Kachel öffnet deren Detailansicht.
  void _kennzahlAktion(KennzahlSnapshot k) {
    final bereich = _bereichVonHeute(k.zielBereich);
    _neuZeichnen(() {
      _zuZiel(bereich, werkzeug: k.zielPhase, untertab: k.zielUntertab);
    });
  }

  /// NAV-06/NAV-07/VK-01: Die Hauptaktion der Heute-Karte — springt zum passenden
  /// Bereich/Untertab und Phase, oder geht bei null auf „Weiter" (nächster Tag).
  void _heuteAktion(OffeneSache? sache) {
    if (sache == null) {
      _naechsterTag();
      return;
    }
    final bereich = _bereichVonHeute(sache.bereich);
    final werkzeug = sache.phase ??
        (sache.art == OffeneArt.sprint ? ProzessPhase.planung : null);
    _neuZeichnen(() {
      _zuZiel(bereich, werkzeug: werkzeug, untertab: sache.untertab);
    });
  }

  Widget _phaseAnsicht(ProzessPhase p) => PhaseAnsicht(
        phase: p,
        firma: firma,
        stil: widget.konfig.stil,
        tag: tag,
        seed: widget.konfig.seed,
        onRaetselBeantwortet: _raetselBeantworten,
        onAkademieOeffnen: () {
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => AkademieAnsicht(
              initialerFortschritt: _akademieFortschritt,
              onFortschrittGeaendert: (neu) {
                _neuZeichnen(() {
                  _aktualisiereAkademieFortschritt(neu);
                  _nachZugSichern();
                });
              },
            ),
          ));
        },
        onGitFlowAktion: _gitFlowAktionAusfuehren,
        untertab: (_navigation.werkzeug == p ||
                (_navigation.bereich == Bereich.finanzen &&
                    p == ProzessPhase.finanz) ||
                (_navigation.bereich == Bereich.werkzeuge &&
                    p == ProzessPhase.planung &&
                    _navigation.werkzeug == null))
            ? (_navigation.untertab ??
                (_navigation.bereich == Bereich.werkzeuge
                    ? PerspektivenKatalog.fuer(aktiveRolle)
                        .ersterUntertabJePhase[p]
                    : null))
            : null,
        onUntertabWechsel: (u) => _neuZeichnen(() {
          phaseIndex = aktiveTools.indexWhere((t) => t.phase == p);
          _letztesWerkzeug = p;
          // TAB-05: den Untertab je Werkzeug merken, damit er beim naechsten
          // Besuch dieses Werkzeugs wiederhergestellt wird.
          _untertabJeWerkzeug[p] = u;
          // TAB-01: Werkzeug-Reiter schreiben in denselben Navigationszustand
          // zurueck, aus dem sie gelesen werden. Finanzen bleibt also im
          // Finanzen-Bereich; Prozess-Werkzeuge bleiben im Werkzeuge-Bereich.
          final bereich = _navigation.bereich == Bereich.finanzen &&
                  p == ProzessPhase.finanz
              ? Bereich.finanzen
              : Bereich.werkzeuge;
          _navigation =
              _navigation.imBereich(bereich, werkzeug: p).mitUntertab(u);
        }),
        aktion: _aktionFuer(p),
        planungWerkzeug: _planungAnsicht(untertab: _navigation.untertab),
        // NAV-03: Das Finanz-Cockpit ist aus der Kopfzeile in den Finanzen-
        // Bereich gewandert (siehe FinanzSkin).
        cockpit: _finanzCockpit(),
        onCockpitTipp: _firmenakteOeffnen,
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
      );

  /// GP-LOOP-08: Die phasen-gebundene Aktion eines Werkzeugs.
  ///
  /// Jedes Werkzeug laedt zum Handeln ein. Die Aktion ist an die Phase
  /// gebunden und wird ueber den Werkzeug-Wrapper unten sichtbar; sie
  /// landet ueber [onAktion] im Hauptbuch (SIM-02).
  WerkzeugAktion? _aktionFuer(ProzessPhase p) {
    if (_abschlussOffen || _insolvenzOffen) return null;
    final heuteTermin = firma.termine(tag).isNotEmpty;
    return switch (p) {
      ProzessPhase.planung => WerkzeugAktion(
          label: 'Backlog verfeinern',
          beschreibung: heuteTermin
              ? 'Heute steht eine Zeremonie an — das Refinement priorisiert.'
              : 'Das Team sortiert die dringendsten Stories.',
          verfuegbar: heuteTermin,
          onTap: () => _werkzeugAktionAusfuehren('Refinement'),
        ),
      ProzessPhase.entwicklung => switch (firma.projektart) {
          Projektart.maschine => WerkzeugAktion(
              label: 'Mangel prüfen',
              beschreibung: firma.offeneBugs > 0
                  ? '${firma.offeneBugs == 1 ? "1 offener Mangel" : "${firma.offeneBugs} offene Mängel"} — Konstruktion & Prüfstand priorisieren.'
                  : 'Keine offenen Mängel. Saubere Fertigung.',
              verfuegbar: firma.offeneBugs > 0,
              onTap: () => _werkzeugAktionAusfuehren('Mängelprüfung'),
            ),
          Projektart.anlage => WerkzeugAktion(
              label: 'Störung beheben',
              beschreibung: firma.offeneBugs > 0
                  ? '${firma.offeneBugs == 1 ? "1 offene Störung" : "${firma.offeneBugs} offene Störungen"} — Technik & Leitstand priorisieren.'
                  : 'Keine offenen Störungen. Sauberer Aufbau.',
              verfuegbar: firma.offeneBugs > 0,
              onTap: () => _werkzeugAktionAusfuehren('Störungsprüfung'),
            ),
          Projektart.medizinprodukt => WerkzeugAktion(
              label: 'CAPA prüfen',
              beschreibung: firma.offeneBugs > 0
                  ? '${firma.offeneBugs == 1 ? "1 offener Befund" : "${firma.offeneBugs} offene Befunde"} — Qualität & Zulassung priorisieren.'
                  : 'Keine offenen Befunde. Saubere Akte.',
              verfuegbar: firma.offeneBugs > 0,
              onTap: () => _werkzeugAktionAusfuehren('CAPA-Prüfung'),
            ),
          Projektart.software => WerkzeugAktion(
              label: 'Bug triagieren',
              beschreibung: firma.offeneBugs > 0
                  ? '${firma.offeneBugs} offene Bugs — das Team priorisiert.'
                  : 'Keine offenen Bugs. Saubere Arbeit.',
              verfuegbar: firma.offeneBugs > 0,
              onTap: () => _werkzeugAktionAusfuehren('Bug-Triage'),
            ),
        },
      ProzessPhase.integration => switch (firma.projektart) {
          Projektart.maschine => WerkzeugAktion(
              label: 'Prüfstand prüfen',
              beschreibung: firma.ciGruen
                  ? 'Der Prüfstand ist grün. Kein Handlungsbedarf.'
                  : 'Prüfstand rot — das Team prüft sofort.',
              verfuegbar: !firma.ciGruen,
              onTap: () => _werkzeugAktionAusfuehren('Prüfstand-Check'),
            ),
          Projektart.anlage => WerkzeugAktion(
              label: 'Probelauf prüfen',
              beschreibung: firma.ciGruen
                  ? 'Probelauf & Integration sind grün.'
                  : 'Probelauf gestört — Inbetriebnahme schaut sofort.',
              verfuegbar: !firma.ciGruen,
              onTap: () => _werkzeugAktionAusfuehren('Probelauf-Check'),
            ),
          Projektart.medizinprodukt => WerkzeugAktion(
              label: 'Validierung prüfen',
              beschreibung: firma.ciGruen
                  ? 'Validierung & Prüfprotokoll sind grün.'
                  : 'Validierung rot — Labor & QM prüfen sofort.',
              verfuegbar: !firma.ciGruen,
              onTap: () => _werkzeugAktionAusfuehren('Validierungs-Check'),
            ),
          Projektart.software => WerkzeugAktion(
              label: 'CI prüfen',
              beschreibung: firma.ciGruen
                  ? 'Die Pipeline ist grün. Kein Handlungsbedarf.'
                  : 'Die Pipeline ist rot — das Team schaut sofort.',
              verfuegbar: !firma.ciGruen,
              onTap: () => _werkzeugAktionAusfuehren('CI-Check'),
            ),
        },
      ProzessPhase.finanz => WerkzeugAktion(
          label: 'Hauptbuch prüfen',
          beschreibung: 'Die Finanzlage im Blick behalten.',
          verfuegbar: true,
          onTap: () => _werkzeugAktionAusfuehren('Hauptbuch-Prüfung'),
        ),
      ProzessPhase.betrieb => WerkzeugAktion(
          label: 'Qualitätsrunde',
          beschreibung: firma.qualitaet < 60
              ? 'Die Qualität ist niedrig — eine Sichtung hilft.'
              : 'Die Qualität ist stabil.',
          verfuegbar: firma.qualitaet < 60,
          onTap: () => _werkzeugAktionAusfuehren('Qualitätsrunde'),
        ),
      ProzessPhase.kommunikation => WerkzeugAktion(
          label: 'Standup halten',
          beschreibung: 'Kurz syncen, was heute liegt.',
          verfuegbar: true,
          onTap: () => _werkzeugAktionAusfuehren('Standup'),
        ),
    };
  }

  /// VER-01: Eine beantwortete Raetsel-Anfrage an die Engine melden.
  ///
  /// Die Engine bucht den Bonus bei richtiger Antwort genau einmal
  /// ([LedgerArt.reviewBonus]) und verschiebt die Schwierigkeits-Stufe.
  /// Bei falscher Antwort passiert nichts — die Aufloesung steht im Sheet.
  void _raetselBeantworten(
      String raetselId, int gewaehlt, int richtig, double bonus) {
    _neuZeichnen(() {
      final offeneAnfrage = ermittleOffeneReviewAnfrage(
        gemergtePrs: firma.gemergtePrs,
        aktuellerTag: tag,
        sprintTage: widget.konfig.sprintTage > 0
            ? widget.konfig.sprintTage
            : firma.sprintLaenge,
        seed: widget.konfig.seed,
        stufe: firma.raetselStufe,
        tagesPersonalkosten: firma.tagesPersonalkosten,
        beantworteteRaetsel: firma.beantworteteRaetsel.toSet(),
        erledigteAnfrageTage: firma.erledigteReviewTage.toSet(),
      );
      final anfrageTag = offeneAnfrage?.anfrageTag ?? tag;
      final titel = offeneAnfrage?.prTitel ??
          (firma.gemergtePrs.isEmpty
              ? 'Auth-Flow'
              : firma.gemergtePrs.last.title);
      firma.engine.beantworteRaetsel(
        raetselId: raetselId,
        gewaehlt: gewaehlt,
        richtig: richtig,
        bonus: bonus,
        tag: tag,
        titel: titel,
        anfrageTag: anfrageTag,
        sprintTage: firma.sprintLaenge,
      );
      if (gewaehlt == richtig && _animationenAn) {
        _effektArt = PartikelArt.muenzen;
        _effektSeq++;
      }
    });
    _nachZugSichern();
  }

  /// VER-03: Eine Git-Flow-Aktion ausfuehren und den Verlauf fortschreiben.
  ///
  /// Die Engine haengt das passende Ereignis an [repoVerlauf] und bucht die
  /// Teamzeit; die UI baut den Graphen daraus neu.
  void _gitFlowAktionAusfuehren(GitFlowAktion aktion) {
    _neuZeichnen(() {
      firma.engine.fuehreGitFlowAktion(
        aktion: aktion,
        tag: tag,
        titel: aktion.name,
      );
      if (aktion == GitFlowAktion.releaseAbschliessen && _animationenAn) {
        _effektArt = PartikelArt.konfetti;
        _effektSeq++;
      }
    });
    _nachZugSichern();
  }

  /// GP-LOOP-08: Eine Werkzeug-Aktion buchen. Sie ist eine kleine,
  /// kostenlose Handlung (kein Geld), die aber KENNZAHLEN bewegt — und
  /// im Hauptbuch als Entscheidung sichtbar wird. Der Nutzen ist gedeckelt:
  /// eine Aktion allein loest kein Spiel.
  void _werkzeugAktionAusfuehren(String was) {
    _neuZeichnen(() {
      switch (was) {
        case 'Refinement':
          firma.engine.s.setzeFuerEngine(
            quality: (firma.engine.s.quality + 0.5).clamp(0, 100),
          );
        case 'Bug-Triage':
          firma.engine.s.setzeFuerEngine(
            reputation: (firma.engine.s.reputation + 0.3).clamp(0, 100),
          );
        case 'CI-Check':
          firma.engine.s.setzeFuerEngine(
            ciGreen: true,
          );
        case 'Qualitätsrunde':
          firma.engine.s.setzeFuerEngine(
            quality: (firma.engine.s.quality + 0.8).clamp(0, 100),
          );
        default:
          break;
      }
      firma.engine.buche(
        tag,
        'Werkzeug: $was',
        'Team-Aktion (keine Kosten)',
        0,
        LedgerArt.entscheidung,
      );
    });
    _nachZugSichern();
  }

  /// Die ECHTE Planungsansicht als Werkzeug-Inhalt. Sie zeigt Product- und
  /// Sprint-Backlog und ist immer erreichbar — unabhaengig vom Sprint-Takt.
  Widget _planungAnsicht({
    VoidCallback? onUeberspringen,
    String? untertab,
  }) =>
      PlanungWerkzeug(
        plan: _sprintPlan,
        sprintNummer: _werkzeugSprintNummer,
        abgeschlossen: _planungFertig,
        belegPunkte: _belegPunkte,
        pokerPunkte: _pokerPunkte,
        beratung: _planungsBeratung(),
        onUeberspringen: onUeberspringen,
        standardUeberspringen: _planungUeberspringen,
        onZiehen: _storyZiehen,
        onZuruecklegen: _storyZuruecklegen,
        onUebernehmen: _planungAbschliessen,
        onPoker: _pokerOeffnen,
        onBearbeiten: _anforderungBearbeiten,
        onNeu: _anforderungNeu,
        onRang: _rangVerschieben,
        onVorschlag: _vorschlagUebernehmen,
        untertab: untertab,
      );

  /// Strategie 3: Oeffnet die offene Entscheidung als MODALEN Dialog UEBER
  /// dem aktuellen Screen. Wird aus [build]/Post-Frame gezeigt, sobald eine
  /// Entscheidung offen ist ODER ein Ereignis eintritt (siehe Punkt 3).
  Future<void> _entscheidungAlsDialog({String? hinweisZaehler}) async {
    // REIHENFOLGE (2026-10-03, Fall A): Solange das Planning am Starttag
    // Vorrang hat, darf sich kein Entscheidungs-Dialog davorschieben —
    // sonst verdraengt "Review: PR #1" das Planning (genau der gemeldete
    // Fehler). Der Dialog kommt nach Abschluss/UEberspringen.
    if (_planungVorEreignissen) return;
    if (_beendet ||
        _abschlussOffen ||
        _insolvenzOffen ||
        _tutorialOffen ||
        _einstellungenOffen) {
      return;
    }
    final e = _offeneEntscheidung;
    if (e == null || _entscheidungDialogId == e.id) return;
    if (_kartenDialogOffen) return;
    _kartenDialogOffen = true;
    _entscheidungDialogId = e.id;
    try {
      // UI-03: Entscheidungen erscheinen als eingeflogene Karte (kein
      // AlertDialog). Die Optionen tragen Wirkungs-Chips; onWaehlen bleibt
      // unveraendert (identische Rueckgabe/Logik wie zuvor).
      await ereignisKarteZeigen<void>(
        context: context,
        karte: EreignisKarte(
          hinweisZaehler: hinweisZaehler,
          thema: _themaEntscheidung(e),
          titel: e.titel,
          text: e.kontext,
          optionen: [
            for (final o in e.optionen)
              EreignisOption(
                optionKey: Key('entscheidung-option-${o.id}'),
                titel: o.titel,
                handel: o.handel,
                chips: wirkungsChips(o.wirkung),
                onTap: () {
                  Navigator.of(context).pop();
                  _waehleOption(o.id);
                },
              ),
          ],
          // AN-03 (Einbauort 3): Vor einer SITUATION MIT CHANCE steht die
          // Beratung direkt in der Karte. Sie rechnet den AKTUELLEN Plan
          // (inkl. KI-Abo und Team) und zeigt, was Sieg und Endkapitalband
          // sagen — so wird „riskant" eine Zahl, keine Behauptung.
          zusatz: _situationsBeratung(e),
        ),
      );
    } finally {
      _kartenDialogOffen = false;
      // GEMESSEN (2026-10-03): Ein blosses `= false` nach dem `await` war
      // zu frueh — `Navigator.pop()` loest das `await` auf, BEVOR der
      // Rebuild-State konsistent ist. Der Post-Frame-Hook sah dieselbe,
      // noch offene Entscheidung und oeffnete sie SOFORT erneut (zweite
      // Dialog-Route ueber der ersten, deren AbsorbPointer den Options-
      // Knopf blockierte: „Nächster Tag" blieb gesperrt). Mit der
      // ID-Bindung endet der Dialog, wenn die Entscheidung beantwortet ist
      // ODER eine ANDERE ansteht — beides ist ein neuer Grund zu oeffnen.
      if (_offeneEntscheidung?.id != _entscheidungDialogId) {
        _entscheidungDialogId = null;
      }
      _dialogHook();
    }
  }

  /// UI-03: Das Thema einer Entscheidung fuer das Piktogramm. Die
  /// Entscheidungsart ist die stabilste Quelle; der Titel hilft nur, wenn
  /// die Art zu grob ist.
  String _themaEntscheidung(Entscheidung e) => switch (e.art) {
        EntscheidungsArt.bugfix => 'bug',
        EntscheidungsArt.merge => 'architektur',
        _ => e.titel.toLowerCase(),
      };

  /// AN-03 (Einbauort 3): Die Beratung fuer eine Situation mit Chance.
  ///
  /// WARUM NUR BEI CHANCE: Die Beratung rechnet den GANZEN Plan und ist
  /// damit der teuerste der drei Einbauorte. Sie gehoert nur dorthin, wo
  /// wirklich etwas auf dem Spiel steht — vor einer Wahl mit echter
  /// Unsicherheit. Eine reine Ja/Nein-Entscheidung ohne Chance braucht sie
  /// nicht; dort waere die Zahl nur Dekoration.
  Widget? _situationsBeratung(Entscheidung e) {
    final chance = _chanceDerSituation(e.id);
    if (chance == null) return null;
    final basis = _aktuellesSimSzenario;
    final schluessel =
        '${basis.startTag}-${e.id}-${_szenarioSchluessel(basis)}';
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: _SituationsBeratungKasten(
        entscheidung: e,
        chance: chance,
        basisSzenario: basis,
        schluessel: schluessel,
      ),
    );
  }

  /// AN-03: Die hoechste Chance einer Situations-Entscheidung — null, wenn
  /// die Entscheidung keine Situations-Chance traegt (dann entfaellt die
  /// Beratung).
  ///
  /// WARUM UEBER DEN SPRINT-KATALOG: Die Situationen werden je Sprint
  /// deterministisch erzeugt (SIM-01). Der Dialog kennt nur die
  /// [Entscheidung] mit ihrer ID; die Chance steckt im Katalog. Wir
  /// suchen die ID in den Situationen des laufenden Sprints — dieselbe
  /// Quelle, derselbe Seed.
  double? _chanceDerSituation(String id) {
    final sprint = _planungsSprint ?? firma.sprint(tag);
    if (sprint == null) return null;
    final situationen = SituationsKatalog.fuerSprint(
      sprint: sprint.nummer,
      seed: _seedAlsInt(widget.konfig.seed),
      proSprint: SprintEntscheidungsBudget.proSprint,
    );
    for (final s in situationen) {
      if (s.id != id) continue;
      var hoechste = 0.0;
      for (final o in s.optionen) {
        if (o.chance > hoechste) hoechste = o.chance;
      }
      // Eine Situation mit Chance < 1 hat eine echte Unsicherheit — genau
      // dort hilft die Beratung. Eine reine Gewissheit (chance == 1)
      // braucht sie nicht.
      return hoechste < 1.0 ? hoechste : null;
    }
    return null;
  }

  /// Punkt 3: Ein Ereignis (z.B. eine Huerde) als MODALEN Dialog zeigen.
  /// Die bestehenden Juice-/Ereignis-Daten werden wiederverwendet, nur die
  /// Darstellung ist ein Dialog. Der optionale System-Hinweis laeuft ueber
  /// [Benachrichtigung] — bei Einstellung "aus" bleibt nur der Dialog.
  Future<void> _ereignisAlsDialog(Huerde h, {String? hinweisZaehler}) async {
    // REIHENFOLGE (2026-10-03, Fall A): Auch eine Huerde wartet, solange
    // das Planning am Starttag Vorrang hat. Sie ist kein Planungsinhalt.
    if (_planungVorEreignissen) return;
    if (_ereignisDialogTag == tag) return;
    if (_kartenDialogOffen) return;
    _kartenDialogOffen = true;
    _ereignisDialogTag = tag;
    // Optionaler System-Hinweis (Setting, Default AN). Der Dialog in der App
    // kommt unabhaengig davon — der Hinweis ist der optionale Teil.
    final benachrichtigungenAn =
        (await _einstellungen.liesBenachrichtigungen()) ?? true;
    if (benachrichtigungenAn && mounted) {
      _benachrichtigung.zeigen('Ereignis: ${h.titel}', h.beschreibung);
    }
    if (!mounted) {
      _kartenDialogOffen = false;
      _ereignisDialogTag = null;
      return;
    }
    try {
      final reaktionen = HuerdenReaktionen.fuer(h);
      // UI-03: Huerden erscheinen als eingeflogene Karte (kein AlertDialog).
      // Die Options-Logik und der Rueckgabewert bleiben identisch: der
      // Dialog liefert die gewaehlte [HuerdenReaktion] (oder null).
      final gewaehlt = await ereignisKarteZeigen<HuerdenReaktion>(
        context: context,
        karte: EreignisKarte(
          hinweisZaehler: hinweisZaehler,
          thema: h.art.name,
          titel: h.titel,
          text: h.beschreibung,
          optionen: [
            for (final r in reaktionen)
              EreignisOption(
                optionKey: Key('huerde-option-${r.id}'),
                titel: r.titel,
                handel: r.beschreibung,
                chips: reaktionsChips(r),
                onTap: () => Navigator.of(context).pop(r),
              ),
          ],
        ),
      );
      // GP-LOOP-02: Die gewaehlte Reaktion wird ZUSAETZLICH zur Huerde
      // gebucht. Die Stoerung ist eingetreten — der Spieler waehlt nur, wie
      // er reagiert.
      if (gewaehlt != null && mounted) {
        _neuZeichnen(() {
          firma.engine.wendeReaktionAn(h, gewaehlt);
          firma.synchronisiereVerzug();
          _zyklusSync();
        });
      }
    } finally {
      _kartenDialogOffen = false;
      _ereignisDialogTag = null;
      _huerdenSichtbarkeit.alsGesehen(tag);
      _dialogHook();
    }
    // War die Huerde der Auto-Pause-Grund und ist sie als Dialog bestaetigt,
    // faellt der Grund weg: der Takt darf weiterlaufen — unter denselben
    // Bedingungen wie nach einer Entscheidung (nur, wenn er vorher lief).
    _takt.ereignisErledigt();
    _takt.weiterNachEreignis();
    if (_takt.laeuft) {
      _taktStarten();
    } else {
      // Manuelle Pause / Tempo "Pause": bleibt aus, Puls sicher aus.
      _taktPuls?.cancel();
      _taktPuls = null;
    }
    _pruefeAutoPause();
  }
}

/// PERF-01 / BAL-03: Kasten fuer Situationsberatung in Entscheidungskarten.
/// Fuehrt die Monte-Carlo-Simulation asynchron aus (Isolate/Future) und
/// cacht das Ergebnis stabil je (Tag, ID, Szenario).
class _SituationsBeratungKasten extends StatefulWidget {
  final Entscheidung entscheidung;
  final double chance;
  final SimSzenario basisSzenario;
  final String schluessel;

  const _SituationsBeratungKasten({
    required this.entscheidung,
    required this.chance,
    required this.basisSzenario,
    required this.schluessel,
  });

  @override
  State<_SituationsBeratungKasten> createState() =>
      _SituationsBeratungKastenState();
}

class _SituationsBeratungKastenState extends State<_SituationsBeratungKasten> {
  static final Map<String, SituationsBeratungErgebnis> _situationsCache = {};
  static final Set<String> _inBerechnung = {};

  SituationsBeratungErgebnis? _ergebnis;

  @override
  void initState() {
    super.initState();
    _initialisiere();
  }

  @override
  void didUpdateWidget(_SituationsBeratungKasten oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.schluessel != widget.schluessel) {
      _initialisiere();
    }
  }

  void _initialisiere() {
    final schluessel = widget.schluessel;
    if (_situationsCache.containsKey(schluessel)) {
      _ergebnis = _situationsCache[schluessel];
      return;
    }
    _ergebnis = null;
    if (!_inBerechnung.contains(schluessel)) {
      _inBerechnung.add(schluessel);
      SimBeratungsRechner.berechneSituationsBeratungAsync(
        basis: widget.basisSzenario,
        optionen: widget.entscheidung.optionen,
      ).then((res) {
        _situationsCache[schluessel] = res;
        _inBerechnung.remove(schluessel);
        if (mounted) {
          setState(() {
            _ergebnis = res;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ueberschrift =
        'Vor dieser Wahl (Chance ${(widget.chance * 100).round()} %)';
    if (_ergebnis == null) {
      return SimBeratungKarte.ladend(
        ueberschrift: ueberschrift,
      );
    }
    return SimBeratungKarte(
      beratung: _ergebnis!.basis,
      optionsBeratung: _ergebnis!.optionen,
      ueberschrift: ueberschrift,
      eingeklappt: true,
    );
  }
}

extension _SpielShellNavigationTeilExtension on _SpielShellState {
  /// VK-05 / UX-15: Die Glocke öffnet eine Meldungsliste aller offenen Dinge.
  /// Einträge liegen auf einer eigenen Material-Fläche (ohne ListTile über
  /// einem farbigen Container), sind scrollbar und haben eine Höhenbegrenzung.
  void _zeigeMeldungenDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final offene = _aktuelleOffeneSachen;
        final maxHoehe = MediaQuery.sizeOf(ctx).height * 0.65;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHoehe),
          child: Material(
            key: const Key('meldungen-dialog'),
            color: Marke.kartenFlaeche,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Radien.mittel),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(Abstaende.m),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Offene Meldungen',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: typoTitel,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SpielKnopf.kompakt(
                        beschriftung: 'Schließen',
                        rolle: KnopfRolle.sekundaer,
                        onDruck: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: Abstaende.m),
                  if (offene.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: Abstaende.l),
                      child: Center(
                        child: Text(
                          'Keine neuen Meldungen',
                          style: TextStyle(
                              color: Colors.white70, fontSize: typoTextKlein),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < offene.length; i++)
                              InkWell(
                                key: Key('meldung-eintrag-$i'),
                                borderRadius:
                                    BorderRadius.circular(Radien.klein),
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  _heuteAktion(offene[i]);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: Abstaende.s,
                                    horizontal: Abstaende.xs,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              offene[i].titel,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                                fontSize: typoTextKlein,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              offene[i].aktion,
                                              style: const TextStyle(
                                                color: Colors.white54,
                                                fontSize: typoMetaFein,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: Abstaende.s),
                                      const Icon(
                                        Icons.arrow_forward_ios,
                                        size: 14,
                                        color: Colors.white38,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// VK-05: Menü-Symbol (☰) öffnet ein Auswahlmenü.
  void _zeigeSpielMenue() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        key: const Key('spiel-menue-sheet'),
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: const BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(Radien.mittel)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Menü',
              style: TextStyle(
                color: Colors.white,
                fontSize: typoTitel,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: Abstaende.m),
            SpielKnopf(
              key: const Key('menue-einstellungen'),
              beschriftung: 'Einstellungen',
              icon: Icons.settings,
              rolle: KnopfRolle.sekundaer,
              onDruck: () {
                Navigator.of(ctx).pop();
                _neuZeichnen(() => _zuModal(Modal.einstellungen));
              },
            ),
            const SizedBox(height: Abstaende.s),
            SpielKnopf(
              key: const Key('menue-hilfe'),
              beschriftung: 'Hilfe & Tutorial',
              icon: Icons.help_outline,
              rolle: KnopfRolle.sekundaer,
              onDruck: () {
                Navigator.of(ctx).pop();
                _neuZeichnen(() => _zuModal(Modal.tutorial));
              },
            ),
            const SizedBox(height: Abstaende.s),
            SpielKnopf(
              key: const Key('menue-verlassen'),
              beschriftung: 'Spiel verlassen',
              icon: Icons.logout,
              rolle: KnopfRolle.gefahr,
              onDruck: () {
                Navigator.of(ctx).pop();
                _spielVerlassen();
              },
            ),
            const SizedBox(height: Abstaende.s),
            SpielKnopf(
              key: const Key('menue-weiterspielen'),
              beschriftung: 'Weiterspielen',
              rolle: KnopfRolle.sekundaer,
              onDruck: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  /// NAV-07: Die Liste der offenen Sachen.
  List<OffeneSache> get _aktuelleOffeneSachen => offeneSachen(
        firma,
        offeneEntscheidung: _offeneEntscheidung != null,
        entscheidungsTitel: _offeneEntscheidung?.titel ?? '',
        beantworteteRaetsel: firma.beantworteteRaetsel.toSet(),
        tag: tag,
        sprintNichtGeplant: _sprintNichtGeplant,
        sprintNummer: _werkzeugSprintNummer,
      );

  /// NAV-07 / DSH-07: Die Badge-Zahlen je Bereich — für die aktive Rolle plus globale Warnsignale.
  Map<Bereich, int> get _badgeZahlen {
    final zahlen = badgeZahlenFuerRolle(
      firma,
      aktiveRolle: aktiveRolle,
      offeneEntscheidung: _offeneEntscheidung != null,
      entscheidungsTitel: _offeneEntscheidung?.titel ?? '',
      beantworteteRaetsel: firma.beantworteteRaetsel.toSet(),
      tag: tag,
      sprintNichtGeplant: _sprintNichtGeplant,
      sprintNummer: _werkzeugSprintNummer,
    );
    return {
      for (final e in zahlen.entries) _bereichVonHeute(e.key): e.value,
    };
  }

  Bereich _bereichVonHeute(HeuteBereich h) => switch (h) {
        HeuteBereich.buero => Bereich.buero,
        HeuteBereich.werkzeuge => Bereich.werkzeuge,
        HeuteBereich.finanzen => Bereich.finanzen,
        HeuteBereich.team => Bereich.team,
        HeuteBereich.firma => Bereich.firma,
      };

  /// NAV-08: Die sichtbaren Bereiche.
  List<Bereich> get _sichtbareBereiche {
    if (!widget.konfig.schrittweiseFreischaltung) {
      return const [
        Bereich.buero,
        Bereich.werkzeuge,
        Bereich.finanzen,
        Bereich.team,
        Bereich.firma,
      ];
    }
    final sprint =
        tag ~/ (widget.konfig.sprintTage == 0 ? 10 : widget.konfig.sprintTage);
    return [
      Bereich.buero,
      Bereich.werkzeuge,
      if (sprint >= 1) Bereich.team,
      if (sprint >= 2) Bereich.firma,
      if (sprint >= 3) Bereich.finanzen,
    ];
  }

  /// VK-01: Der Tipp auf ein Bereich-Badge (z. B. „1“ an Werkzeuge) öffnet den
  /// Ort der ersten offenen Sache.
  void _badgeAntippen(Bereich b) {
    _neuZeichnen(() {
      final offene = _aktuelleOffeneSachen
          .where((s) => _bereichVonHeute(s.bereich) == b)
          .toList();
      if (offene.isNotEmpty) {
        final erste = offene.first;
        if (b == Bereich.werkzeuge) {
          final phase = erste.phase ?? ProzessPhase.planung;
          final i = aktiveTools.indexWhere((t) => t.phase == phase);
          if (i >= 0) phaseIndex = i;
          _zuZiel(Bereich.werkzeuge, werkzeug: phase, untertab: erste.untertab);
        } else if (b == Bereich.finanzen) {
          final i =
              aktiveTools.indexWhere((t) => t.phase == ProzessPhase.finanz);
          if (i >= 0) phaseIndex = i;
          _zuZiel(Bereich.finanzen, untertab: erste.untertab);
        } else {
          _zuZiel(b, untertab: erste.untertab);
        }
      } else {
        _bereichWaehlen(b);
      }
    });
  }
}
