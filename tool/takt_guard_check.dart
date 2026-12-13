// Takt-Guard — headless-Grenzfallpruefung der Takt-Logik (lib/core/takt.dart)
// UND der Huerden-Sichtbarkeit (lib/core/huerden.dart: HuerdenSichtbarkeit).
//
// Warum eigene Datei: die bestehenden Guards decken Takt nur am Rand ab. Die
// kritische Pruefung verlangt die RAENDER: weiterNachEreignis() in allen
// Kombinationen (lief/vorher/manuell pausiert/Tempo Pause), pauseAuto, start,
// setzeTempo, tageFaellig bei 0/negativ/riesig. Zusaetzlich wird das
// #121-Regelwerk (Huerde nur einmal je Tag) isoliert nachgestellt.
//
// Reines Dart, keine Flutter-Abhaengigkeit -> `dart run`.
// Aufruf: dart run tool/takt_guard_check.dart

import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/takt.dart';

int _ok = 0;
int _fehler = 0;

void pruefe(String name, bool bedingung, [String? detail]) {
  if (bedingung) {
    _ok++;
  } else {
    _fehler++;
    print('FEHLER: $name${detail == null ? '' : ' ($detail)'}');
  }
}

/// Invariante: ein TakT kann NIEMALS gleichzeitig laufen und pausiert sein.
void invariant(Takt t, String wo) {
  pruefe('invariante: laeuft exklusiv zu pausiert ($wo)',
      t.laeuft != t.pausiert, 'laeuft=${t.laeuft} pausiert=${t.pausiert}');
  pruefe('invariante: bei Tempo Pause laeuft der Takt nie ($wo)',
      !(t.laeuft && t.tempo.istPause), 'tempo=${t.tempo.id}');
  pruefe(
      'invariante: autoPauseGrund nur bei autoPausiert ($wo)',
      t.autoPausiert || t.autoPauseGrund == null,
      'autoPausiert=${t.autoPausiert} grund=${t.autoPauseGrund}');
}

TaktTempo tempo(String id) => taktTempoMitId(id);

void main() {
  // ---------------------------------------------------------------------
  // 1. Konstruktor + Tempo-Startzustand
  // ---------------------------------------------------------------------
  final p = Takt(tempo: tempo('pause'));
  pruefe('konstruktor: Pause => nicht am Laufen', !p.laeuft);
  invariant(p, 'konstruktor pause');

  final n = Takt(tempo: tempo('normal'), laeuft: true);
  pruefe('konstruktor: normal+laeuft => laeuft', n.laeuft);
  pruefe(
      'konstruktor: normal => sekundenProTag 3', n.tempo.sekundenProTag == 3.0);
  invariant(n, 'konstruktor normal');

  // Konstruktor mit laeuft=true, aber Pause-Tempo darf NIE laufen.
  final p2 = Takt(tempo: tempo('pause'), laeuft: true);
  pruefe('konstruktor: pause+laufen => geklemmt auf aus', !p2.laeuft);
  invariant(p2, 'konstruktor pause+laeuft');

  // ---------------------------------------------------------------------
  // 2. start() bei Tempo Pause ist wirkungslos (kein Start ohne Tempo)
  // ---------------------------------------------------------------------
  final s1 = Takt(tempo: tempo('pause'));
  s1.start();
  pruefe('start: bei Tempo Pause bleibt aus', !s1.laeuft);
  invariant(s1, 'start bei pause');

  final s2 = Takt(tempo: tempo('normal'));
  s2.start();
  pruefe('start: bei spielbarem Tempo laeuft', s2.laeuft);
  invariant(s2, 'start bei normal');

  // ---------------------------------------------------------------------
  // 3. setzeTempo: Wechsel startet den Takt NICHT von selbst
  // ---------------------------------------------------------------------
  final t1 = Takt(tempo: tempo('normal')); // steht, laeuft nicht
  t1.setzeTempo(tempo('schnell'));
  pruefe('setzeTempo: Wechsel startet nicht von selbst', !t1.laeuft);
  invariant(t1, 'setzeTempo aus Stand');

  final t2 = Takt(tempo: tempo('normal'), laeuft: true);
  t2.setzeTempo(tempo('turbo'));
  pruefe('setzeTempo: laufender Takt laeuft weiter', t2.laeuft);
  pruefe('setzeTempo: neues Tempo uebernommen', t2.tempo.id == 'turbo');
  invariant(t2, 'setzeTempo laufend');

  final t3 = Takt(tempo: tempo('normal'), laeuft: true);
  t3.setzeTempo(tempo('pause'));
  pruefe('setzeTempo: Pause haelt den Takt an', !t3.laeuft);
  invariant(t3, 'setzeTempo auf pause');

  // Nach Pause zurueck auf spielbar: laeuft NICHT von selbst.
  t3.setzeTempo(tempo('normal'));
  pruefe('setzeTempo: Pause->spielbar startet nicht von selbst', !t3.laeuft);
  invariant(t3, 'setzeTempo pause->normal');

  // ---------------------------------------------------------------------
  // 4. pause() (manuell) — kein Auto-Grund
  // ---------------------------------------------------------------------
  final m1 = Takt(tempo: tempo('normal'), laeuft: true);
  m1.pause();
  pruefe('pause: haelt an', !m1.laeuft);
  pruefe('pause: setzt KEINEN Auto-Grund',
      !m1.autoPausiert && m1.autoPauseGrund == null);
  invariant(m1, 'manuelle pause');

  // ---------------------------------------------------------------------
  // 5. pauseAuto + weiterNachEreignis — ALLE Kombinationen
  // ---------------------------------------------------------------------
  // (a) Takt LIEF -> Ereignis pausiert -> nach Reaktion laeuft er wieder.
  final a = Takt(tempo: tempo('normal'), laeuft: true);
  a.pauseAuto('Ereignis: X');
  pruefe('a: Auto-Pause haelt den laufenden Takt an', !a.laeuft);
  pruefe('a: Auto-Pause merkt sich Vorher-lief', a.liefVorAutoPause);
  pruefe(
      'a: Auto-Pause setzt Grund', a.autoPausiert && a.autoPauseGrund != null);
  invariant(a, 'a nach pauseAuto');
  a.ereignisErledigt();
  a.weiterNachEreignis();
  pruefe('a: nach Reaktion laeuft der Takt wieder', a.laeuft);
  pruefe('a: Auto-Pause/Grund/Flag geleert',
      !a.autoPausiert && a.autoPauseGrund == null && !a.liefVorAutoPause);
  invariant(a, 'a nach weiterNachEreignis');

  // (b) Takt war MANUELL pausiert -> Ereignis -> nach Reaktion bleibt er AUS.
  final b = Takt(tempo: tempo('normal'), laeuft: true);
  b.pause(); // manuell
  b.pauseAuto('Ereignis: Y');
  pruefe('b: Auto-Pause ueber manueller Pause merkt Vorher-aus',
      !b.liefVorAutoPause);
  b.ereignisErledigt();
  b.weiterNachEreignis();
  pruefe('b: nach Reaktion bleibt manuelle Pause bestehen', !b.laeuft);
  invariant(b, 'b nach weiterNachEreignis');

  // (c) Tempo war PAUSE (Stillstand) -> Ereignis -> nach Reaktion bleibt aus.
  final c = Takt(tempo: tempo('pause'));
  c.pauseAuto('Ereignis: Z');
  c.ereignisErledigt();
  c.weiterNachEreignis();
  pruefe('c: bei Tempo Pause startet kein Takt', !c.laeuft);
  pruefe('c: bei Tempo Pause werden Flags geleert',
      !c.autoPausiert && !c.liefVorAutoPause && c.autoPauseGrund == null);
  invariant(c, 'c nach weiterNachEreignis');

  // (c2) Tempo war Pause, aber der Takt hatte (frisch) gelaufen-Flag — der
  //      Tempo-Pause-Zweig muss trotzdem hart abschalten.
  final c2 = Takt(tempo: tempo('normal'), laeuft: true);
  c2.pauseAuto('E1');
  c2.setzeTempo(tempo('pause')); // Spieler stellt WAEHREND der Pause auf Pause
  c2.ereignisErledigt();
  c2.weiterNachEreignis();
  pruefe('c2: Wechsel auf Pause waehrend Auto-Pause => bleibt aus', !c2.laeuft);
  invariant(c2, 'c2');

  // (d) weiter() ohne vorherige Auto-Pause und ohne Auto-Grund.
  final d = Takt(tempo: tempo('normal'));
  d.weiter();
  pruefe('d: weiter startet bei spielbarem Tempo', d.laeuft);
  invariant(d, 'd weiter');

  // (e) weiter() blockiert, solange autoPausiert gilt (erst reagieren).
  final e = Takt(tempo: tempo('normal'), laeuft: true);
  e.pauseAuto('Offene Entscheidung');
  e.weiter(); // darf NICHT starten, Auto-Pause noch aktiv
  pruefe('e: weiter blockiert waehrend Auto-Pause', !e.laeuft);
  e.ereignisErledigt();
  e.weiterNachEreignis();
  pruefe('e: erst nach ereignisErledigt laeuft es wieder', e.laeuft);
  invariant(e, 'e');

  // (f) weiter() bei Tempo Pause bleibt aus.
  final f = Takt(tempo: tempo('pause'));
  f.weiter();
  pruefe('f: weiter bei Tempo Pause bleibt aus', !f.laeuft);
  invariant(f, 'f');

  // (g) DOPPELTES pauseAuto (zwei Ereignisse): Vorher-Zustand des ZWEITEN
  //     Aufrufs zaehlt. Lief der Takt vor dem ersten, war er nach dem ersten
  //     aus -> der zweite merkt "aus". Nach der Reaktion bleibt er aus.
  //     (Kritisch: ist das gewuenscht? Ein zweites Ereignis soll den Takt
  //      nicht "wiederbeleben". Wir halten das fest.)
  final g = Takt(tempo: tempo('normal'), laeuft: true);
  g.pauseAuto('E1');
  g.pauseAuto('E2'); // zweites Ereignis waehrend der Pause
  pruefe('g: zweites pauseAuto merkt Vorher-aus', !g.liefVorAutoPause);
  g.ereignisErledigt();
  g.weiterNachEreignis();
  pruefe('g: nach doppeltem Ereignis bleibt der Takt aus', !g.laeuft);
  invariant(g, 'g nach doppeltem Ereignis');

  // ---------------------------------------------------------------------
  // 6. tageFaellig — Raender: 0, negativ, riesig, Tempo Pause
  // ---------------------------------------------------------------------
  final t = Takt(tempo: tempo('normal')); // 3000 ms/Tag
  t.start();
  pruefe('faellig: 0 ms => 0 Tage', t.tageFaellig(0) == 0);
  pruefe('faellig: negativ => 0 Tage', t.tageFaellig(-500) == 0);
  pruefe('faellig: unter einem Tag => 0', t.tageFaellig(2999) == 0);
  pruefe('faellig: genau ein Tag => 1', t.tageFaellig(1) == 1);
  pruefe('faellig: Rest 0 nach genau einem Tag', t.seitLetztemTagMs == 0);
  // 6500 ms => 2 Tage, Rest 500
  final zwei = t.tageFaellig(6500);
  pruefe('faellig: 6500 ms => 2 Tage', zwei == 2, 'ist=$zwei');
  pruefe('faellig: Rest 500 ms', t.seitLetztemTagMs == 500);

  // RIESIG: kein Overflow, korrekte Ganzzahl-Division.
  final riesig = t.tageFaellig(1 << 30); // ~1.07e9 ms
  pruefe('faellig: riesiger Wert ganzzahlig korrekt',
      riesig == ((1 << 30) + 500) ~/ 3000, 'ist=$riesig');
  pruefe('faellig: riesig kein Overflow/kein Fehler', riesig > 0);

  // Ohne laufenden Takt passiert nichts (auch bei riesigem ms).
  final steht = Takt(tempo: tempo('normal'));
  pruefe('faellig: ohne Lauf keine Tage', steht.tageFaellig(1 << 30) == 0);

  // Tempo Pause: dauer bei 0 -> nie faellig (Division-durch-Null-Schutz).
  final pauseTempo = Takt(tempo: tempo('pause'));
  pauseTempo.start(); // wirkungslos
  pruefe(
      'faellig: Tempo Pause => nie faellig', pauseTempo.tageFaellig(5000) == 0);

  // tageFaelligSeit: Absolut-Zeitstempel.
  final seit = Takt(tempo: tempo('schnell')); // 1000 ms/Tag
  seit.start();
  pruefe(
      'tageFaelligSeit: 2500 ms => 2', seit.tageFaelligSeit(1000, 3500) == 2);
  pruefe('tageFaelligSeit: rueckwaerts => 0',
      seit.tageFaelligSeit(3500, 1000) == 0);

  // ---------------------------------------------------------------------
  // 7. restBisNaechstemTag — Raender
  // ---------------------------------------------------------------------
  final r = Takt(tempo: tempo('normal'));
  r.start();
  pruefe('rest: am Anfang volle Dauer',
      r.restBisNaechstemTag.inMilliseconds == 3000);
  r.tageFaellig(1000);
  pruefe('rest: nach 1s noch 2s', r.restBisNaechstemTag.inMilliseconds == 2000);
  final rp = Takt(tempo: tempo('pause'));
  pruefe('rest: bei Pause 0', rp.restBisNaechstemTag == Duration.zero);

  // ---------------------------------------------------------------------
  // 8. HuerdenSichtbarkeit (#121) — Huerde nur einmal je Tag
  // ---------------------------------------------------------------------
  const h1 = Huerde(
      day: 8,
      art: HuerdenArt.umbau,
      schwere: HuerdenSchwere.schwer,
      titel: 'H1',
      beschreibung: '',
      warum: '',
      lektion: '');
  const h2 = Huerde(
      day: 8,
      art: HuerdenArt.datenverlust,
      schwere: HuerdenSchwere.mittel,
      titel: 'H2',
      beschreibung: '',
      warum: '',
      lektion: '');
  final sicht = HuerdenSichtbarkeit();
  final tagHuerden = [h1, h2];
  pruefe('sicht: am Tag nichts gezeigt => erste Huerde',
      sicht.naechste(8, tagHuerden)?.titel == 'H1');
  pruefe(
      'sicht: hatUngezeigte anfangs true', sicht.hatUngezeigte(8, tagHuerden));
  sicht.alsGesehen(8);
  pruefe('sicht: nach 1 gesehen => zweite Huerde',
      sicht.naechste(8, tagHuerden)?.titel == 'H2');
  sicht.alsGesehen(8);
  pruefe('sicht: alle gesehen => KEIN erneuter Dialog',
      sicht.naechste(8, tagHuerden) == null);
  pruefe('sicht: hatUngezeigte false', !sicht.hatUngezeigte(8, tagHuerden));
  // Ein NEUER Tag hat keinen Eintrag und darf wieder einen Dialog.
  pruefe('sicht: neuer Tag => wieder Huerde',
      sicht.naechste(9, tagHuerden)?.titel == 'H1');
  // zuruecksetzen(tag) macht den Tag wieder "frisch".
  sicht.zuruecksetzen(8);
  pruefe('sicht: zuruecksetzen => wieder erste Huerde',
      sicht.naechste(8, tagHuerden)?.titel == 'H1');
  // leere Huerdenliste => nie eine Huerde.
  pruefe(
      'sicht: ohne Huerden keine Huerde', sicht.naechste(8, const []) == null);
  // doppeltes alsGesehen ueberzaehlt nicht.
  sicht.zuruecksetzen(8);
  sicht.alsGesehen(8);
  sicht.alsGesehen(8);
  sicht.alsGesehen(8);
  pruefe(
      'sicht: ueberzaehlen bleibt null', sicht.naechste(8, tagHuerden) == null);
  pruefe('sicht: gezeigtAm zaehlt weiter', sicht.gezeigtAm(8) == 3);

  // ---------------------------------------------------------------------
  // 9. Das #121-Standbild: Takt-Puls wertet denselben Tag mehrfach aus.
  //     Der Dialog darf trotzdem nur EINMAL kommen.
  // ---------------------------------------------------------------------
  final sicht2 = HuerdenSichtbarkeit();
  var dialoge = 0;
  for (var puls = 0; puls < 10; puls++) {
    final h = sicht2.naechste(8, tagHuerden);
    if (h != null) {
      dialoge++;
      sicht2.alsGesehen(8); // Spieler bestaetigt "Verstanden"
    }
  }
  // Zwei Huerden am Tag: je Puls wird die NAECHSTE ungezeigte gezeigt.
  // Nach zwei Bestaetigungen ist Schluss — danach KEIN weiterer Dialog.
  pruefe('standbild: 10 Pulse, 2 Huerden => genau 2 Dialoge', dialoge == 2,
      'dialoge=$dialoge');

  // Der eigentliche #121-Fall: EINE Huerde je Tag. Der Takt-Puls wertet
  // denselben Tag mehrfach aus — der Dialog darf trotzdem nur EINMAL kommen.
  final sicht3 = HuerdenSichtbarkeit();
  var dialoge1 = 0;
  for (var puls = 0; puls < 10; puls++) {
    if (sicht3.naechste(8, [h1]) != null) {
      dialoge1++;
      sicht3.alsGesehen(8);
    }
  }
  pruefe('standbild: 10 Pulse, 1 Huerde => genau 1 Dialog', dialoge1 == 1,
      'dialoge=$dialoge1');

  // Kritischer Fall: der Spieler BESTAETIGT NICHT (kein alsGesehen). Dann
  // liefert naechste() bei JEDEM Puls dieselbe Huerde — der Aufrufer MUSS
  // ueber _ereignisDialogOffen/_autoPausiert vor Mehrfach-Dialogen schuetzen.
  // Das ist im Widget geloest (siehe main.dart), NICHT in HuerdenSichtbarkeit.
  final sicht4 = HuerdenSichtbarkeit();
  var ohneBestaetigung = 0;
  for (var puls = 0; puls < 3; puls++) {
    if (sicht4.naechste(8, [h1]) != null) ohneBestaetigung++;
  }
  pruefe('grenze: ohne Bestaetigung liefert jeder Puls die Huerde',
      ohneBestaetigung == 3, 'anzahl=$ohneBestaetigung');

  // ---------------------------------------------------------------------
  // 10. Kritische Frage: "Takt laeuft, obwohl Tempo Pause?"
  //     Systematische Zustandsfolge durchspielen.
  // ---------------------------------------------------------------------
  print('--- Zustandsfolgen (Takt) ---');
  final folge = <String>[];
  final z = Takt();
  String snap(String label) {
    final s = '$label: laeuft=${z.laeuft} tempo=${z.tempo.id} '
        'auto=${z.autoPausiert} grund=${z.autoPauseGrund}';
    folge.add(s);
    return s;
  }

  snap('init');
  z.setzeTempo(tempo('normal'));
  snap('setzeTempo(normal)');
  z.start();
  snap('start');
  z.pauseAuto('Ereignis: Spieler muss reagieren');
  snap('pauseAuto');
  z.ereignisErledigt();
  z.weiterNachEreignis();
  snap('ereignisErledigt+weiterNachEreignis');
  z.setzeTempo(tempo('pause'));
  snap('setzeTempo(pause)');
  // Kritisch: laeuft der Takt jetzt faelschlich?
  pruefe('folge: nach setzeTempo(pause) laeuft NICHT', !z.laeuft);
  z.start();
  snap('start (bei Tempo Pause)');
  pruefe('folge: start bei Tempo Pause wirkungslos', !z.laeuft);
  invariant(z, 'folge ende');
  for (final s in folge) {
    print('  $s');
  }

  // ---------------------------------------------------------------------
  print('---');
  print('OK: $_ok  FEHLER: $_fehler');
  if (_fehler > 0) {
    throw StateError('Takt-Guard: $_fehler Fehler');
  }
}
