// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Der Spieltag: Tag vorruecken, spulen, Ereignisse, Entscheidungen.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  void _naechsterTag() {
    _neuZeichnen(() {
      _sitzung.leereLeichteHuerdenFeed();
      _sprungZusammenfassung = null;
      _kapitalVorher = firma.kapital;
      final ergebnis = _spieltag().fuehreAus(
        tag,
        tagErhoehen: () => ++tag,
        verzugSynchronisieren: firma.synchronisiereVerzug,
        signalAnwenden: (ev) {},
        tagesAbschluss: () {
          firma.engine.closeDay(tag);
          firma.engine.huerdenTagAbschluss();
        },
      );
      // AV-01: Die ANGEZEIGTEN Huerden kommen aus DEMSELBEN Lauf wie die
      // Buchung — die eine Stelle gibt sie zurueck (#118).
      _letzteHuerden = ergebnis.huerden;
      if (_animationenAn &&
          _letzteHuerden.any((h) => h.schwere == HuerdenSchwere.schwer)) {
        _wackelSeq++;
      }
      // UI-09: Der Tag ist abgeschlossen — das taegliche Ticken.
      _feedback.tagAbgeschlossen();
      // #114: Projektende -> Abschluss-Report oeffnen.
      _abschlussWennFertig();
      // A: Startet heute ein Sprint und ist sein Planning noch offen, oeffnet
      // sich das Planning als eigenes Overlay — nicht mehr im Kalender.
      _planungWennFaellig();
    });
    // Nach dem Zug sichern: ein App-Tod darf hoechstens diesen einen Tag
    // kosten, nie die ganze Partie.
    _nachZugSichern();
  }

  /// AV-01: Die eine Stelle, an der die Schritte EINES Spieltages gebunden
  /// werden. Alle Pfade (manuell, spulen, bis Ereignis, bis Entscheidung)
  /// nutzen sie ueber [_spieltag.]. So laeuft ein Tag IMMER gleich.
  Spieltag _spieltag() => Spieltag(
        signaleAnwenden: (t) {
          if (t == 1 && widget.konfig.anzahlung > 0) {
            firma.engine.abnahme(
              1,
              'Vertragsanzahlung',
              widget.konfig.anzahlung,
              formel: 'Anzahlung bei Projektstart',
            );
          }
          for (final sig in demoTag(t, projektTage: projektTage)) {
            final ev = toEvent(sig);
            if (ev != null) firma.engine.apply(ev);
          }
        },
        huerdenAnwenden: _huerdenAnwenden,
        reviewBuchenWennFaellig: _reviewBuchenWennFaellig,
        zyklusSync: _zyklusSync,
        entscheidungenVorlegen: _entscheidungenVorlegen,
        huerdenFuerAnzeige: (t) => HuerdenGenerator.fuer(
          t,
          projektTage: projektTage,
          geplanteTage: firma.geplanteTage,
          seed: widget.konfig.seed,
        ),
        sprintStartetHeute: (t) => _sprintStartetHeute,
      );

  /// A: Oeffnet das Sprint-Planning-Overlay, wenn heute der Starttag eines
  /// Sprints ist und dessen Planning weder abgeschlossen noch uebersprungen
  /// wurde. Deterministisch an den Sprint-Starttag gebunden (SIM-01).
  ///
  /// Hat der Projektabschluss Vorrang (Projektende erreicht), oeffnet sich
  /// das Planning NICHT — der Abschluss ist die letzte Station des Spiels
  /// und darf nicht von einem ueberdeckenden Planning verdeckt werden.
  void _planungWennFaellig() {
    if (_abschlussOffen || _beendet) return;
    // REIHENFOLGE (2026-10-03, Fall A): Am Sprint-Starttag hat das Planning
    // VORRANG. Es oeffnet sich, BEVOR Tagesereignisse zum Zug kommen.
    // Solange es offen ist, werden Entscheidungen und Ereignis-Dialoge
    // aufgeschoben ([_entscheide] prueft [_planungVorEreignissen]); so kann
    // kein "Review: PR #1" das Planning verdecken. Ist das Planning schon
    // abgeschlossen/uebersprungen, laeuft der alte Pfad: ein offener Dialog
    // oder eine frische Huerde schiebt ein NOCH faelliges Planning auf.
    final sprint = _planungsSprint;
    final planningFaellig =
        sprint != null && !_zyklus.fertig(sprint.nummer) && !_planungWeggelegt;
    if (planningFaellig) {
      if (_kartenDialogOffen) {
        _planungNachDialog = true;
        return;
      }
      _planungVorEreignissen = true;
      if (_navigation.bereich == Bereich.werkzeuge) {
        _zuZiel(Bereich.werkzeuge,
            werkzeug: ProzessPhase.planung, untertab: 'sprint');
      } else {
        // VK-08: Beginnt ein Sprint in Büro, Finanzen, Team oder Firma,
        // erscheint das Planning als Karte über dem aktuellen Bereich,
        // ohne dass der Bereich still wechselt.
        _neuZeichnen(() => _planungKarteOffen = true);
      }
      return;
    }
    // (a) Das Planning oeffnet sich am Sprint-Starttag AUTOMATISCH — aber es
    // draengt sich nicht auf: hat der Spieler es in diesem Durchlauf schon
    // einmal weggelegt, bleibt es zu, bis er es selbst wieder aufruft.
    if (_planungWeggelegt) return;
    final s = _planungsSprint;
    if (s != null && !_zyklus.fertig(s.nummer)) {
      if (_navigation.bereich == Bereich.werkzeuge) {
        _zuZiel(Bereich.werkzeuge,
            werkzeug: ProzessPhase.planung, untertab: 'sprint');
      } else {
        _neuZeichnen(() => _planungKarteOffen = true);
      }
    }
  }

  /// Holt das aufgeschobene Planning nach, sobald kein Dialog mehr offen ist.
  /// Wird vom Dialog-Hook nach dem Schliessen einer Entscheidung/eines
  /// Ereignisses gerufen.
  void _planungNachDialogNachessen() {
    if (!_planungNachDialog) return;
    if (_offeneEntscheidung != null || _ersteUngezeigteHuerde() != null) return;
    _planungNachDialog = false;
    if (_planungWeggelegt || _abschlussOffen) return;
    final s = _planungsSprint;
    if (s != null && !_zyklus.fertig(s.nummer)) {
      if (_navigation.bereich == Bereich.werkzeuge) {
        _neuZeichnen(() => _zuZiel(Bereich.werkzeuge,
            werkzeug: ProzessPhase.planung, untertab: 'sprint'));
      } else {
        _neuZeichnen(() => _planungKarteOffen = true);
      }
    }
  }

  /// REIHENFOLGE (2026-10-03, Fall A): Holt die Tagesereignisse nach, die
  /// wegen eines offenen Plannings aufgeschoben wurden. Wird vom Abschluss,
  /// vom Ueberspringen und vom Beiseitelegen des Plannings gerufen.
  ///
  /// Hier laeuft NUR [_entscheidungenVorlegen]; die Huerden-Dialoge holt der
  /// Dialog-Hook ueber die normale Sichtbarkeitspruefung nach.
  void _ereignisseNachPlanungNachessen() {
    if (!_ereignisNachPlanung) return;
    if (_planungVorEreignissen) return; // Planning doch noch offen
    _ereignisNachPlanung = false;
    _entscheidungenVorlegen(tag);
  }

  /// Strategie 1: Legt zu einem Tag genau eine offene Entscheidung an.
  ///
  /// Die Entscheidung folgt einem festen Tagesrhythmus (deterministisch,
  /// SIM-01): Tag 2, 5, 8 ... abwechselnd Merge/Bug/Review. So ist die
  /// erste echte Wahl binnen weniger Klicks da.
  void _entscheidungenVorlegen(int t) {
    if (_entscheidungen.isNotEmpty) return; // erst beantworten
    if (t == 0) return;
    // REIHENFOLGE (gemeldeter Fehler 2026-10-03, Fall A): Am STARTTAG
    // eines Sprints hat das Planning VORRANG vor jedem Tagesereignis.
    // Sonst legte der Rhythmus an Tag 1 einen Dialog "Review: PR #1"
    // vor - einen PR, den es noch gar nicht gibt - und verdeckte das
    // Planning. Tagesereignisse kommen erst nach Abschluss/UEberspringen
    // des Plannings; bis dahin werden sie aufgeschoben (siehe
    // [_ereignisseNachPlanungNachessen]).
    if (_planungVorEreignissen) {
      _ereignisNachPlanung = true;
      return;
    }
    // SP-01/SP-02: Die kleinen TAGESFRAGEN (Merge/Bug/Review) sind zu
    // dauerhaften TEAM-REGELN geworden (siehe firma.teamRegeln) und
    // loesen hier KEINE Entscheidung mehr aus. Was bleibt, sind die
    // wenigen GROSSEN Situations-Entscheidungen — hoechstens
    // SprintEntscheidungsBudget.proSprint (2) je Sprint, aus dem
    // SITUATIONSKATALOG (SP-02). Planning und Review zaehlen nicht mit.
    final sprint = _planungsSprint;
    if (sprint == null) return;
    if (!firma.entscheidungsBudget.hatPlatz(sprint.nummer)) return;
    // Nur am STARTTAG eines Sprints werden die Situations-Entscheidungen
    // des Sprints vorgelegt (deterministisch, SIM-01) — nicht taeglich.
    if (t != sprint.startTag) return;
    final situationen = SituationsKatalog.fuerSprint(
      sprint: sprint.nummer,
      seed: _seedAlsInt(widget.konfig.seed),
      proSprint: SprintEntscheidungsBudget.proSprint,
    );
    if (situationen.isEmpty) return;
    _neuZeichnen(() {
      for (final s in situationen) {
        if (!firma.entscheidungsBudget.verbuche(sprint.nummer)) break;
        _entscheidungen = [..._entscheidungen, _alsEntscheidung(s, t)];
      }
    });
    // UI-09: Eine Situation erscheint — weiches Signal, damit der Spieler
    // hinsieht. NACH dem setState, damit erst der Dialog-Frame steht.
    if (_entscheidungen.isNotEmpty) _feedback.situationErschienen();
  }

  /// SP-02/SIM-01: Der Spiel-Seed ist eine ZEICHENKETTE (der Spieler darf
  /// frei tippen). Fuer den Katalog braucht er eine ZAHL — die Ableitung ist
  /// stabil: derselbe Text ergibt immer dieselbe Zahl (kein `hashCode`, der
  /// sich zwischen Laeufen nicht aendern darf, sondern eine feste Summe).
  int _seedAlsInt(String seed) {
    var h = 0;
    for (final c in seed.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  /// SP-02: Uebersetzt eine [Situation] in eine vorgelegte [Entscheidung].
  /// Die Engine bucht die Wahl ueber [EconomyEngine.entscheide] — dieselbe
  /// Buchung wie bisher, nur aus dem Situations-Katalog.
  Entscheidung _alsEntscheidung(Situation s, int tag) => Entscheidung(
        id: s.id,
        tag: tag,
        art: EntscheidungsArt.merge,
        titel: s.titel,
        kontext: s.szene,
        optionen: [
          for (final o in s.optionen)
            EntscheidungsOption(
              id: o.id,
              titel: o.titel,
              handel: o.handel,
              wirkung: o.wirkung,
              buchungCause: o.buchungCause,
              formel: o.formel,
            ),
        ],
      );

  /// Strategie 1: Bucht die Wahl des Spielers in die Engine (SIM-02).
  /// Der Guard gegen Mehrfachauswahl sitzt in [EconomyEngine.entscheide].
  void _waehleOption(String optionsId) {
    final e = _offeneEntscheidung;
    if (e == null) return;
    var gebucht = false;
    _neuZeichnen(() {
      _kapitalVorher = firma.kapital;
      gebucht = firma.engine.entscheide(e, optionsId);
      if (gebucht) {
        _entscheidungen = const [];
        // Die Entscheidung kann die Projektzeit verlaengert haben.
        firma.synchronisiereVerzug();
        _zyklusSync();
      }
    });
    if (gebucht) {
      if (e.id.contains('weiterbildung') ||
          optionsId.contains('schulung') ||
          optionsId.contains('weiterbildung') ||
          (e.titel.toLowerCase().contains('schulung') &&
              optionsId.endsWith('-gruendlich'))) {
        _aktualisiereAkademieFortschritt(
            _akademieFortschritt.mitWeiterbildungsEntscheidung());
      }
      // UI-09: Die bestaetigte Entscheidung quittieren (leise).
      _feedback.entscheidungBestaetigt();
      // AAA-AUD-02: Der AUSGANG der Entscheidung faerbt die Haptik. Eine
      // Wahl mit negativer Eigenkapital-Wirkung ist ein Einschnitt
      // ([HaptikMuster.zaeesur]); eine gute Wahl eine sanfte Quittung
      // ([HaptikMuster.quittung]). Die Wirkung ist deterministisch aus der
      // Buchung ablesbar (kein Random, kein Datum).
      _feedback.haptik(
        firma.kapital >= _kapitalVorher
            ? HaptikMuster.quittung
            : HaptikMuster.zaeesur,
      );
      // Ist die Entscheidung beantwortet, darf der Auto-Takt weiterlaufen —
      // ABER nur, wenn er vor dem Ereignis wirklich lief (kein Auto-Start
      // nach manueller Pause / Tempo "Pause", siehe Takt.weiterNachEreignis).
      _takt.ereignisErledigt();
      _takt.weiterNachEreignis();
      if (_takt.laeuft) _taktStarten();
      _taktPulsAuswerten(0);
      _pruefeAutoPause();
    }
    _nachZugSichern();
  }

  /// Die TATSAECHLICHE Projektperiode — geplant plus Verzug durch Huerden.
  /// Das Release ist erst fertig, wenn dieser Tag erreicht ist.
  int get projektTage => firma.projektTage;

  /// Wendet alle Huerden des Tages an und merkt sie fuer die Anzeige.
  ///
  /// Schlaegt eine Huerde zu, waechst die Projektperiode (A+B) sofort mit.
  /// Die DICHTE der Huerden bleibt aber die der geplanten Periode: der
  /// Verzug verschiebt das Release und erhoeht den Druck, er erzeugt sich
  /// aber nicht selbst. GEMESSEN (2026-09-27): mit der gewachsenen Periode
  /// als Dichte wurden aus 90 geplanten Tagen 303, und die Firma war
  /// insolvent. Der geplante Kalender ist die Struktur, die Sprints und
  /// Tutorial tragen — er darf sich nicht waehrend des Spiels aendern.
  void _huerdenAnwenden(int t) {
    final neue = HuerdenGenerator.fuer(
      t,
      projektTage: projektTage,
      geplanteTage: firma.geplanteTage,
      seed: widget.konfig.seed,
    );
    for (final h in neue) {
      firma.engine.wendeHuerdeAn(h);
      firma.engine.verlaengereRelease(h);
    }
    firma.synchronisiereVerzug();
    _zyklusSync();
  }

  /// Haelt den Planungs-Zyklus synchron, nachdem der Kalender gewachsen ist.
  /// Die Sprints selbst bleiben; nur der Rahmen wird nachgezogen.
  void _zyklusSync() => _zyklus.uebernimmKalender(firma.scrum);

  void _vorspulen() {
    final startTag = tag;
    final kapitalVorher = firma.kapital;
    final ende = (tag + 5).clamp(0, projektTage);
    _neuZeichnen(() {
      _sitzung.leereLeichteHuerdenFeed();
      _kapitalVorher = kapitalVorher;
      while (tag < ende) {
        // AV-01: EIN Modul fuer den Spieltag — dieselbe Reihenfolge.
        final ergebnis = _spieltag().fuehreAus(
          tag,
          tagErhoehen: () => ++tag,
          verzugSynchronisieren: firma.synchronisiereVerzug,
          signalAnwenden: (ev) {},
          tagesAbschluss: () {
            firma.engine.closeDay(tag);
            firma.engine.huerdenTagAbschluss();
          },
        );
        _letzteHuerden = ergebnis.huerden;
        // REIHENFOLGE (2026-10-03, Fall A): Landet der Sprung auf einem
        // Sprint-Starttag, hat dessen Planning Vorrang — der Sprung haelt
        // hier an, es wird KEINE Entscheidung vorgelegt. Erst planen.
        if (ergebnis.sprintStartet) {
          _ereignisNachPlanung = true;
          break;
        }
        // Strategie 4: Beim Vorspulen wird hoechstens einmal eine
        // Entscheidung vorgelegt — der Spieler soll nicht 5 auf einmal
        // beantworten muessen. Die erste offene pausiert den Sprung.
        if (_entscheidungen.isNotEmpty) break;
      }
      // #121: Der Sprung landet auf einem neuen Tag — der "gesehen"-Zaehler
      // wird nur fuer ihn geleert, damit seine Huerde wieder erscheint.
      if (_animationenAn &&
          _letzteHuerden.any((h) => h.schwere == HuerdenSchwere.schwer)) {
        _wackelSeq++;
      }
      _huerdenSichtbarkeit.zuruecksetzen(tag);
      // #114: Projektende -> Abschluss-Report oeffnen.
      _abschlussWennFertig();
      // REIHENFOLGE (2026-10-03, Fall A): Auch das Vorspulen kann auf einem
      // Sprint-Starttag landen. Das Planning hat dort Vorrang.
      _planungWennFaellig();
      final kapitalJetzt = firma.kapital;
      final gewonneneTage = tag - startTag;
      final grund = _sprungGrund();
      _sprungZusammenfassung = (gewonneneTage <= 0)
          ? null
          : SprungZusammenfassung(
              tage: gewonneneTage,
              kapitalDelta: kapitalJetzt - kapitalVorher,
              grund: grund,
            );
    });
    _nachZugSichern();
  }

  /// Strategie 4: Springt bis zum naechsten Ereignis (naechste faellige
  /// Entscheidung oder Projektende), ohne jeden Zwischentag zu klicken.
  void _bisZumNaechstenEreignis() {
    const maximalerSprung = 40;
    final startTag = tag;
    final kapitalVorher = firma.kapital;
    _neuZeichnen(() {
      _sitzung.leereLeichteHuerdenFeed();
      _kapitalVorher = kapitalVorher;
      var schritte = 0;
      while (tag < projektTage && schritte < maximalerSprung) {
        // AV-01: EIN Modul fuer den Spieltag — dieselbe Reihenfolge.
        final ergebnis = _spieltag().fuehreAus(
          tag,
          tagErhoehen: () => ++tag,
          verzugSynchronisieren: firma.synchronisiereVerzug,
          signalAnwenden: (ev) {},
          tagesAbschluss: () {
            firma.engine.closeDay(tag);
            firma.engine.huerdenTagAbschluss();
          },
        );
        _letzteHuerden = ergebnis.huerden;
        schritte++;
        // REIHENFOLGE (2026-10-03, Fall A): Am Sprint-Starttag haelt der
        // Sprung an, damit das Planning zuerst kommt (kein "Review: PR #1"
        // ohne PR). _planungWennFaellig() unten oeffnet es dann.
        if (ergebnis.sprintStartet) {
          _ereignisNachPlanung = true;
          break;
        }
        if (_entscheidungen.isNotEmpty) break;
      }
      // #121: Auch der Sprung zu einem Ereignis landet auf einem neuen Tag.
      if (_animationenAn &&
          _letzteHuerden.any((h) => h.schwere == HuerdenSchwere.schwer)) {
        _wackelSeq++;
      }
      _huerdenSichtbarkeit.zuruecksetzen(tag);
      _abschlussWennFertig();
      // A: Auch beim Sprung kann ein Sprint-Starttag getroffen werden.
      _planungWennFaellig();
      final kapitalJetzt = firma.kapital;
      final gewonneneTage = tag - startTag;
      final grund = _sprungGrund();
      _sprungZusammenfassung = (gewonneneTage <= 0)
          ? null
          : SprungZusammenfassung(
              tage: gewonneneTage,
              kapitalDelta: kapitalJetzt - kapitalVorher,
              grund: grund,
            );
    });
    _nachZugSichern();
  }

  /// GP-ONB-03: „Bis zur nächsten Entscheidung". Springt Tag für Tag vor,
  /// bis etwas den Spieler braucht: ein Sprint-Planning, eine offene
  /// Entscheidung, eine ungesehene Hürde, ein niedriges Kapital oder das
  /// Projektende. Danach steht die Zusammenfassung des Sprungs bereit.
  void _bisZurNaechstenEntscheidung() {
    const maximalerSprung = 90;
    final startTag = tag;
    final kapitalVorher = firma.kapital;
    _neuZeichnen(() {
      _sitzung.leereLeichteHuerdenFeed();
      _kapitalVorher = kapitalVorher;
      var schritte = 0;
      while (tag < projektTage && schritte < maximalerSprung) {
        // AV-01: EIN Modul fuer den Spieltag — dieselbe Reihenfolge.
        final ergebnis = _spieltag().fuehreAus(
          tag,
          tagErhoehen: () => ++tag,
          verzugSynchronisieren: firma.synchronisiereVerzug,
          signalAnwenden: (ev) {},
          tagesAbschluss: () {
            firma.engine.closeDay(tag);
            firma.engine.huerdenTagAbschluss();
          },
        );
        _letzteHuerden = ergebnis.huerden;
        schritte++;
        // Planning am Sprint-Starttag hat Vorrang — hier anhalten.
        if (ergebnis.sprintStartet) {
          _ereignisNachPlanung = true;
          break;
        }
        // Entscheidung vorlegen: die erste offene pausiert den Sprung.
        if (_entscheidungen.isNotEmpty) break;
        // Ungesehene Hürde des neuen Tages pausiert ebenfalls.
        if (_ersteUngezeigteHuerde() != null) break;
        // Niedriges Kapital: der Spieler soll eingreifen können.
        if (JuiceTexte.warnStufe(firma.engine.s) == 2) break;
      }
      _huerdenSichtbarkeit.zuruecksetzen(tag);
      _abschlussWennFertig();
      _planungWennFaellig();
      // GP-ONB-03: Die Zusammenfassung zeigt, was der Sprung bewirkt hat.
      final kapitalJetzt = firma.kapital;
      final gewonneneTage = tag - startTag;
      final grund = _sprungGrund();
      _sprungZusammenfassung = (gewonneneTage <= 0)
          ? null
          : SprungZusammenfassung(
              tage: gewonneneTage,
              kapitalDelta: kapitalJetzt - kapitalVorher,
              grund: grund,
            );
    });
    _nachZugSichern();
  }

  /// Warum der Sprung angehalten hat — ein kurzer, ehrlicher Grund.
  String _sprungGrund() {
    if (tag >= projektTage) return 'Projektende erreicht';
    if (_sprungGrundPlanung) return 'Sprint-Planning steht an';
    if (_offeneEntscheidung != null) return 'Entscheidung wartet';
    if (_ersteUngezeigteHuerde() != null) return 'Hürde eingetreten';
    if (JuiceTexte.warnStufe(firma.engine.s) == 2) return 'Kapital kritisch';
    return 'Nächster Halt';
  }

  bool get _sprungGrundPlanung =>
      _planungsSprint != null && !_zyklus.fertig(_planungsSprint!.nummer);

  // #86 / DSH-07: Nur die aktiven Phasen, geordnet nach der bevorzugten
  // Phasen-Reihenfolge der aktiven Rolle.
  List<ProzessTool> get aktiveTools {
    final aktiv = prozessTools
        .where((t) => widget.konfig.aktivePhasen.contains(t.phase))
        .toList();
    final reihenfolge = PerspektivenKatalog.fuer(aktiveRolle).bevorzugtePhasen;
    aktiv.sort((a, b) {
      final ia = reihenfolge.indexOf(a.phase);
      final ib = reihenfolge.indexOf(b.phase);
      final pa = ia < 0 ? 99 : ia;
      final pb = ib < 0 ? 99 : ib;
      return pa.compareTo(pb);
    });
    return aktiv;
  }
}
