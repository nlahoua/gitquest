// Auto-Takt — REINES Dart, KEINE Flutter-Abhaengigkeit.
//
// Der Timer des Spiels: laeuft/pausiert, einstellbares Tempo (ein Spieltag
// pro Intervall) und die deterministische Entscheidung, wann ein Tag faellig
// ist. Alles hier ist headless per `dart run` pruefbar (analog zu
// `lib/core/dynamik.dart`); die Zeit wird HEREINGEREICHT, nie aus
// DateTime.now() gezogen — nur so ist die Logik reproduzierbar.
//
// Die zeigende/treibende Seite liegt im Widget (Timer.periodic) und ruft
// ausschliesslich diese Klasse. Der Kern entscheidet; das Widget tickt nur.
//
// FESTES Verhalten (nicht optional): Liegt eine offene Entscheidung vor ODER
// tritt ein Ereignis ein, pausiert der Takt automatisch, bis der Spieler
// reagiert ([pauseAuto]). Der Spieler kann den Takt jederzeit selbst
// pausieren/fortsetzen.

// ---------------------------------------------------------------------------
// Tempo: wie lange dauert ein Spieltag in echter Zeit?
// ---------------------------------------------------------------------------

/// Die waehlbaren Tempo-Stufen. [tagDauer] ist die Echtzeit je Spieltag.
/// `paused` ist die Sonderstufe "Pause" (kein Takt, nur Sofort-Vorrücken).
class TaktTempo {
  final String id;
  final String titel;
  final Duration tagDauer; // Duration.zero => pausiert
  const TaktTempo(this.id, this.titel, this.tagDauer);

  bool get istPause => tagDauer <= Duration.zero;

  /// Sekunden je Tag als Zahl (fuer die Anzeige / Guard).
  double get sekundenProTag => tagDauer.inMilliseconds / 1000.0;
}

/// Die festen Stufen, langsam → sehr schnell, plus Pause.
/// 10 s/Tag ist die langsamste spielbare Stufe, 0,15 s/Tag die schnellste;
/// Pause ist keine Spielgeschwindigkeit, sondern der Stillstand.
const List<TaktTempo> taktTempi = [
  TaktTempo('pause', 'Pause', Duration.zero),
  TaktTempo('langsam', 'Langsam (10 s/Tag)', Duration(seconds: 10)),
  TaktTempo('normal', 'Normal (3 s/Tag)', Duration(seconds: 3)),
  TaktTempo('schnell', 'Schnell (1 s/Tag)', Duration(seconds: 1)),
  TaktTempo(
      'sehr-schnell', 'Sehr schnell (0,4 s/Tag)', Duration(milliseconds: 400)),
  TaktTempo('turbo', 'Turbo (0,15 s/Tag)', Duration(milliseconds: 150)),
];

/// Das Standardtempo eines neuen Spiels: aus, der Spieler startet per Klick.
const TaktTempo taktStandardTempo = TaktTempo('pause', 'Pause', Duration.zero);

TaktTempo taktTempoMitId(String? id) {
  for (final t in taktTempi) {
    if (t.id == id) return t;
  }
  return taktStandardTempo;
}

// ---------------------------------------------------------------------------
// Der Takt-Zustand
// ---------------------------------------------------------------------------

/// Haelt den Auto-Takt. Zeit wird HEREINGEREICHT (verstrichene Millisekunden
/// bzw. ein absoluter Zeitstempel), damit die Faelligkeit deterministisch
/// ist und ohne `DateTime.now()` geprueft werden kann.
class Takt {
  /// Das aktuelle Tempo. `pause` bedeutet: kein Auto-Vorrücken.
  TaktTempo tempo;

  /// Laeuft der Auto-Takt? Bei `tempo.istPause` immer false — ein pausiertes
  /// Tempo und ein laufender Takt schliessen sich aus.
  bool _laeuft;

  /// Millisekunden, die seit dem letzten faelligen Tag aufgelaufen sind.
  int _seitLetztemTagMs = 0;

  /// Wahr, wenn der Takt wegen eines Ereignisses/offener Entscheidung
  /// automatisch angehalten wurde. Der Spieler muss reagieren; erst danach
  /// darf [weiter] den Takt wieder starten.
  bool _autoPausiert = false;

  /// Hat der Takt UNMITTELBAR VOR der Auto-Pause gelaufen? Nur dann darf er
  /// nach der Reaktion des Spielers ([weiterNachEreignis]) von selbst wieder
  /// anlaufen. War er vorher manuell pausiert oder stand das Tempo auf
  /// "Pause", bleibt es aus — ein Auto-Ereignis startet keinen Takt, den der
  /// Spieler bewusst angehalten hatte.
  bool _liefVorAutoPause = false;

  /// Der Grund der Auto-Pause (fuer UI/Hinweis). null, wenn keine anliegt.
  String? autoPauseGrund;

  Takt({TaktTempo? tempo, bool laeuft = false})
      : tempo = tempo ?? taktStandardTempo,
        _laeuft = (tempo ?? taktStandardTempo).istPause ? false : laeuft;

  bool get laeuft => _laeuft && !tempo.istPause;
  bool get pausiert => !laeuft;
  bool get autoPausiert => _autoPausiert;
  bool get liefVorAutoPause => _liefVorAutoPause;
  int get seitLetztemTagMs => _seitLetztemTagMs;

  /// Wie viel Echtzeit fehlt noch bis zum naechsten Tag (Anzeige/Spielgefuehl).
  Duration get restBisNaechstemTag {
    if (tempo.istPause) return Duration.zero;
    final rest = tempo.tagDauer.inMilliseconds - _seitLetztemTagMs;
    return Duration(milliseconds: rest < 0 ? 0 : rest);
  }

  /// Nimmt das Tempo an. `pause` haelt den Takt an; andernfalls laeuft er
  /// weiter, WENN er vorher lief (Tempo-Wechsel startet den Takt nicht
  /// von selbst).
  void setzeTempo(TaktTempo neu) {
    tempo = neu;
    if (neu.istPause) {
      _laeuft = false;
    }
  }

  /// Spieler startet den Takt. Bei einem pausierten Tempo bleibt er aus —
  /// erst ein Tempo != Pause macht Start sinnvoll.
  void start() {
    if (tempo.istPause) return;
    _laeuft = true;
    _autoPausiert = false;
    autoPauseGrund = null;
  }

  /// Spieler pausiert den Takt (manuell). Kein Auto-Grund.
  void pause() {
    _laeuft = false;
  }

  /// Forsetzt nach einer Auto-Pause. Nur moeglich, wenn kein Grund mehr
  /// anliegt ([autoPauseGrund] wurde geleert) und das Tempo spielbar ist.
  void weiter() {
    if (_autoPausiert) return; // erst reagieren
    if (tempo.istPause) return;
    _laeuft = true;
  }

  /// HARTES Verhalten: Es liegt ein blockierendes Ereignis oder eine offene
  /// Entscheidung vor. Der Takt haelt automatisch an — unabhaengig davon, ob
  /// er lief. Reagiert der Spieler ([ereignisErledigt]), darf es weitergehen.
  ///
  /// Merkt sich VOR dem Anhalten, ob der Takt lief: nur dann laeuft er nach
  /// der Reaktion ([weiterNachEreignis]) wieder los. Eine manuelle Pause oder
  /// ein pausiertes Tempo wird nicht durch das Ereignis aufgehoben.
  void pauseAuto(String grund) {
    _liefVorAutoPause = laeuft;
    _autoPausiert = true;
    autoPauseGrund = grund;
    _laeuft = false;
  }

  /// Der Spieler hat auf das Ereignis reagiert. Die Auto-Pause faellt weg; ob
  /// der Takt danach weiterlaeuft, entscheidet [weiterNachEreignis] anhand des
  /// gemerkten Vorher-Zustands. [start] erzwingt einen Neustart unabhaengig
  /// davon (expliziter Spielerwunsch).
  void ereignisErledigt() {
    _autoPausiert = false;
    autoPauseGrund = null;
  }

  /// Setzt den Takt nach einer beantworteten Entscheidung / bestaetigten
  /// Huerde fort — ABER nur, wenn er unmittelbar vor der Auto-Pause lief und
  /// das Tempo spielbar ist. War der Takt vorher manuell pausiert oder stand
  /// das Tempo auf "Pause", bleibt er aus (kein Auto-Start).
  void weiterNachEreignis() {
    if (tempo.istPause) {
      _liefVorAutoPause = false;
      _autoPausiert = false;
      autoPauseGrund = null;
      return;
    }
    if (!_liefVorAutoPause) {
      _autoPausiert = false;
      autoPauseGrund = null;
      return;
    }
    _autoPausiert = false;
    autoPauseGrund = null;
    _laeuft = true;
    _liefVorAutoPause = false;
  }

  /// Reicht [ms] verstrichene Echtzeit herein und liefert, WIE VIELE
  /// Spieltage dadurch faellig sind. Ohne laufenden Takt passiert nichts.
  ///
  /// Die Entscheidung ist rein aus Zustand + hereingereichter Zeit
  /// abgeleitet — kein DateTime.now(), kein Zufall.
  int tageFaellig(int ms) {
    if (!laeuft) return 0;
    if (ms <= 0) return 0;
    _seitLetztemTagMs += ms;
    final dauer = tempo.tagDauer.inMilliseconds;
    if (dauer <= 0) return 0;
    final faellig = _seitLetztemTagMs ~/ dauer;
    _seitLetztemTagMs -= faellig * dauer;
    return faellig;
  }

  /// Bequemer Absolut-Zeitstempel: verstrichene Zeit seit [letzterMs].
  int tageFaelligSeit(int letzterMs, int jetztMs) =>
      tageFaellig(jetztMs - letzterMs);
}
