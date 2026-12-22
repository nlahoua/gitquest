// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Fusszeile und Auto-Takt.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  Widget _fusszeile() {
    return SpielShellFusszeile(
      tag: tag,
      projektTage: projektTage,
      takt: _takt,
      sprungZusammenfassung: _sprungZusammenfassung,
      leichteHuerdenFeed: _leichteHuerdenFeed,
      animationenAn: _animationenAn,
      kapital: firma.kapital,
      kapitalWarnStufe: JuiceTexte.warnStufe(firma.engine.s),
      onNaechsterTag: _naechsterTag,
      onAbschlussOeffnen: () => _neuZeichnen(() {
        _abschluss ??= AbschlussReport.aus(firma, gespielteTage: tag);
        _zuModal(Modal.abschluss);
      }),
      onVorspulen: _vorspulen,
      onBisEreignis: _bisZumNaechstenEreignis,
      onBisEntscheidung: _bisZurNaechstenEntscheidung,
      onTaktUmschalten: _taktUmschalten,
      onTempoWaehlen: (t) {
        _neuZeichnen(() => _takt.setzeTempo(t));
        if (!t.istPause) _taktStarten();
        _taktNeuStarten();
      },
      aktion: _navigation.bereich == Bereich.werkzeuge
          ? _aktionFuer(_aktuellePhase)
          : null,
    );
  }

  // ---- Auto-Takt (Punkt 2) -------------------------------------------------

  /// Startet den Takt neu: laufenden Puls verwerfen, Zeitstempel setzen,
  /// Puls anlegen. Der Puls ruft NUR den Kern; die Faelligkeit liegt dort.
  void _taktStarten() {
    _taktPuls?.cancel();
    _letzterPulsMs = DateTime.now().millisecondsSinceEpoch;
    _taktPuls = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final jetzt = DateTime.now().millisecondsSinceEpoch;
      final ms = jetzt - _letzterPulsMs;
      _letzterPulsMs = jetzt;
      if (mounted) _taktPulsAuswerten(ms);
    });
  }

  void _taktNeuStarten() {
    if (_takt.laeuft) {
      _taktStarten();
    } else {
      _taktPuls?.cancel();
      _taktPuls = null;
    }
  }

  /// Start/Pause des Takts umschalten. Der Takt ist eine Zusatzfunktion.
  void _taktUmschalten() {
    _neuZeichnen(() {
      if (_takt.laeuft) {
        _takt.pause();
        _taktPuls?.cancel();
        _taktPuls = null;
      } else {
        if (_takt.tempo.istPause) {
          _takt.setzeTempo(taktTempoMitId('normal'));
        }
        _takt.ereignisErledigt();
        _takt.start();
        _taktStarten();
      }
    });
  }

  /// Ein Puls: der Kern entscheidet, wie viele Tage faellig sind. Wir fuehren
  /// sie aus — und pruefen danach, ob ein Ereignis den Takt anhalten muss.
  void _taktPulsAuswerten(int ms) {
    if (!_takt.laeuft) return;
    var tage = _takt.tageFaellig(ms);
    if (tage > 0) {
      _neuZeichnen(() {
        while (tage > 0 && tag < projektTage) {
          _tagZiehen();
          tage--;
          _pruefeAutoPause();
          if (_takt.autoPausiert) break;
        }
      });
    }
    _pruefeAutoPause();
  }

  /// FESTES Verhalten: eine offene Entscheidung ODER ein frisches, sichtbares
  /// Ereignis pausiert den Takt automatisch, bis der Spieler reagiert.
  /// (Der Dialog selbst kommt seit Punkt 3 ueber den Post-Frame-Hook.)
  void _pruefeAutoPause() {
    // SE-03/SE-04: Das Insolvenz-Ende ist der staerkste Sperrgrund — es
    // haelt JEDEN Automatismus an (Takt, "bis Ereignis", "bis
    // Entscheidung"), egal welcher sonst noch anliegt.
    if (_insolvenzOffen || _abschlussOffen) {
      if (!_takt.autoPausiert) {
        _neuZeichnen(() => _takt.pauseAuto(
              _insolvenzOffen ? 'Insolvenz' : 'Projektende erreicht',
            ));
      }
      _taktPuls?.cancel();
      _taktPuls = null;
      return;
    }
    if (_offeneEntscheidung != null) {
      if (!_takt.autoPausiert) {
        _neuZeichnen(() => _takt.pauseAuto('Offene Entscheidung: '
            '${_offeneEntscheidung!.titel}'));
      }
      _taktPuls?.cancel();
      _taktPuls = null;
      return;
    }
    // #121: Nur eine NOCH NICHT gezeigte Huerde pausiert den Takt. Eine
    // bereits bestaetigte Huerde des Tages bleibt in der UI sichtbar, ist
    // aber kein Auto-Pause-Grund mehr — sonst pausiert die Pruefung direkt
    // nach der Bestaetigung erneut wegen derselben Huerde (Ping-Pong).
    final frischeHuerde = _ersteUngezeigteHuerde();
    if (frischeHuerde != null) {
      if (!_takt.autoPausiert) {
        _neuZeichnen(() => _takt.pauseAuto('Ereignis: ${frischeHuerde.titel}'));
      }
      _taktPuls?.cancel();
      _taktPuls = null;
      // Der Ereignis-Dialog kommt ueber den Post-Frame-Hook (Punkt 3).
      return;
    }
  }

  /// "Nächster Tag" ohne Timer-Abschaltung: der Klick rueckt einen Tag vor.
  void _tagZiehen() {
    // SE-04: Ein blockierender Dialog (Insolvenz / Projektende) sperrt auch
    // den MANUELLEN Vorlauf — sonst liefe das Spiel hinter dem offenen
    // Dialog weiter und koennte das Ende ueberholen. AV-01: Regel im Controller.
    if (_dialogSperre) return;
    // AV-01: EIN Modul fuer den Spieltag — dieselbe Reihenfolge wie ueberall.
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
    _letzteHuerden = ergebnis.huerden;
    _abschlussWennFertig();
  }

  /// SE-04: Ist ein blockierender Dialog offen, darf KEINE Automatik und
  /// kein manueller Vorlauf weiterlaufen. Die Insolvenz sperrt genauso wie
  /// das Projektende (Abschluss). AV-01: Die Regel liegt im Controller.
  bool get _dialogSperre => _SpielShellState._dialoge.sperrtManuellenVorlauf(
        insolvenzOffen: _insolvenzOffen,
        abschlussOffen: _abschlussOffen,
      );
}
