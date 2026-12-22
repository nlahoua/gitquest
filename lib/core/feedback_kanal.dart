// FeedbackKanal — Ton und Haptik, ohne Audio-Paket (UI-09).
//
// WARUM ES DIESE DATEI GIBT
//   Bis hierher war das Spiel stumm: kein Ton, keine Haptik. Ein wichtiges
//   Ereignis (Insolvenz, Sterne-Feier, bestaetigte Entscheidung) sah aus
//   wie jedes andere — der Spieler musste es LESEN, um es zu spueren.
//
//   Diese Datei ist eine SCHMALE, INJIZIERBARE Schicht: die Spiellogik ruft
//   nur benannte Methoden auf (situationErschienen(), insolvenz(), ...),
//   NIE direkt `SystemSound` oder `HapticFeedback`. Damit ist sie im Test
//   durch ein Doppel ersetzbar und ohne Plattform pruefbar (SIM-01: die
//   Logik kennt weder Ton noch Betriebssystem).
//
//   NUR Flutter-SDK-Bordmittel (`package:flutter/services.dart`): kein
//   Audio-Paket, kein Asset, kein Download. Ausgeschlossen bleibt Ausgabe,
//   die das Testgeraeat verlangt: die PRODUKTION spielt Ton/Haptik, das
//   TEST-DOPPEL [StillerFeedbackKanal] zaehlt nur die Aufrufe.
//
//   Abschaltbar: [aktivTon] und [aktivHaptik] spiegeln die Einstellungen.
//   Beide Default AN — wer sie abschaltet, bekommt keine Aufrufe mehr.

import 'package:flutter/services.dart';
import 'web_ton_stub.dart' if (dart.library.js_interop) 'web_ton_web.dart';

/// Die Ereignisse, die ein Feedback ausloesen — als ENUM, damit Logik und
/// Test dieselbe Sprache sprechen und niemand einen String erfinden muss.
enum FeedbackEreignis {
  /// Eine Situation wird dem Spieler vorgelegt (Entscheidung erscheint).
  situation,

  /// Die Insolvenz steht an (Rettungswahl oder ehrliche Niederlage).
  insolvenz,

  /// Die Sterne-Feier (Projektabschluss) wird gezeigt.
  sterneFeier,

  /// Der Spieler hat eine Entscheidung bestaetigt.
  entscheidungBestaetigt,

  /// Ein Spieltag ist abgeschlossen (Tag vorgerueckt).
  tagAbgeschlossen,
}

/// Die Haptik-Sprache des Spiels (AAA-AUD-02) — FUENF unterscheidbare Muster.
///
/// WARUM EINE EIGENE SPRACHE UND NICHT DIREKT `HapticFeedback`
///   Im Bestand rufen SIEBEN Stellen `HapticFeedback.*` direkt auf (siehe
///   die Liste unten an [HaptikMuster]). Damit sagen sie allein "es
///   vibriert" — aber nicht WIE. Zwei Ereignisse, die sich anders anfuehlen
///   sollten (Quittung vs. Zaeesur), bekommen so dieselbe schwache
///   Rueckmeldung. Diese Muster benennen die FUENF unterscheidbaren
///   Rueckmeldungen des Spiels, damit spaetere Wellen die direkten Aufrufe
///   hierher ziehen koennen.
///
///   Die Muster sind absichtlich grob: mehr als fuenf kann die Hand nicht
///   unterscheiden, und mehr wuerde nur die Zuordnung erschweren.
enum HaptikMuster {
  /// Weiches Signal: der Spieler soll schauen (Situation erscheint).
  weich,

  /// Sanfte Quittung: eine Aktion wurde angenommen (Tap, Auswahl).
  quittung,

  /// Taegliches Ticken: der Tag ist abgeschlossen.
  takt,

  /// Freundliche Feier: der beste Moment (Sterne, Rekord).
  feier,

  /// Harter Einschnitt: eine Zaeesur (Insolvenz, Fehler).
  zaeesur,
}

/// Der Kanal, ueber den Ton und Haptik laufen.
///
/// Das Spiel ruft nur die benannten Methoden. Wer ein Doppel braucht (Test),
/// implementiert dieses Interface und zaehlt die Aufrufe — kein Ton, keine
/// Plattform.
abstract class FeedbackKanal {
  const FeedbackKanal();

  /// Eine Situation erscheint — weiches Signal (der Spieler soll schauen).
  void situationErschienen();

  /// Die Insolvenz steht an — harter Ton/Haptik (eine Zaeesur).
  void insolvenz();

  /// Die Sterne-Feier — der freundlichste Ausloeser.
  void sterneFeier();

  /// Eine Entscheidung wurde bestaetigt — kurzes, leises Quittieren.
  void entscheidungBestaetigt();

  /// Ein Tag ist abgeschlossen — das taegliche Ticken des Spiels.
  void tagAbgeschlossen();

  /// Die Haptik-Sprache (AAA-AUD-02): spielt ein benanntes [HaptikMuster].
  ///
  /// WARUM ALS INTERFACE-MITGLIED MIT DEFAULT
  ///   Welle 1 legte die fuenf Muster nur im [SystemFeedbackKanal] an. Damit
  ///   die Spiellogik an ECHTEN Ereignissen ein Muster ausloesen kann, ohne
  ///   den Produktions-Kanal zu kennen, gehoert [haptik] in den Vertrag.
  ///   Der Default ist bewusst leer: ein stummes Doppel, das (noch) keine
  ///   Sprache kennt, soll NICHT brechen — es ignoriert das Muster.
  void haptik(HaptikMuster muster) {}
}

/// Loest das Feedback fuer ein [FeedbackEreignis] aus.
///
/// Bewusst eine EXTENSION und kein Interface-Mitglied: so muss jede
/// Implementierung nur die fuenf Ereignis-Methoden bauen und erbt die
/// bequeme Kurzform geschenkt.
extension FeedbackAusloeser on FeedbackKanal {
  void ausloesen(FeedbackEreignis ereignis) {
    switch (ereignis) {
      case FeedbackEreignis.situation:
        situationErschienen();
      case FeedbackEreignis.insolvenz:
        insolvenz();
      case FeedbackEreignis.sterneFeier:
        sterneFeier();
      case FeedbackEreignis.entscheidungBestaetigt:
        entscheidungBestaetigt();
      case FeedbackEreignis.tagAbgeschlossen:
        tagAbgeschlossen();
    }
  }
}

/// Die PRODUKTIONS-Implementierung: Ton und Haptik ueber Flutter-Bordmittel.
///
/// Die Zuordnung ist bewusst unterschiedlich je Ereignis — ein Tag klingt
/// anders als eine Insolvenz. Alles ueber `SystemSound.play` und
/// `HapticFeedback.*`: keine Zufallswerte, keine Zeitabhaengigkeit, kein
/// Paket.
///
/// HAPTIK-SPRACHE (AAA-AUD-02)
///   Neben den ereignisgebundenen Methoden gibt es [haptik] als zentralen
///   Einstiegspunkt fuer ein [HaptikMuster]. Damit hat jede gewuenschte
///   Rueckmeldung EINEN Namen statt eines rohen `HapticFeedback`-Aufrufs.
///
///   DIE SIEBEN HAEPTIK-AUFRUFE IM BESTAND (Stand HEAD 6b8a01a)
///   Die Aufgabe nennt "7 direkte `HapticFeedback`-Aufrufe". Im Baum von
///   HEAD stehen sieben `HapticFeedback`-Aufrufe — alle IN dieser Datei
///   (keiner in einem Skin/Widget):
///     * lib/core/feedback_kanal.dart:124  selectionClick  (situationErschienen)
///     * lib/core/feedback_kanal.dart:131  heavyImpact     (insolvenz)
///     * lib/core/feedback_kanal.dart:138  mediumImpact    (sterneFeier)
///     * lib/core/feedback_kanal.dart:145  selectionClick  (entscheidungBestaetigt)
///     * lib/core/feedback_kanal.dart:151  selectionClick  (tagAbgeschlossen)
///     * lib/core/feedback_kanal.dart:173  selectionClick  (haptik -> weich)
///     * lib/core/feedback_kanal.dart:175  lightImpact     (haptik -> quittung)
///   Es gibt also KEINE Streuung ueber die Ansichten: der zentrale Kanal
///   war schon die einzige Stelle. Diese Welle stellt die fuenf
///   ereignisgebundenen Aufrufe ABSICHTLICH NICHT auf [haptik] um (additiv);
///   die Liste bereitet die Migration vor.
class SystemFeedbackKanal implements FeedbackKanal {
  /// Ton an/aus (aus den Einstellungen). Default AN.
  final bool tonAktiv;

  /// Haptik an/aus (aus den Einstellungen). Default AN.
  final bool haptikAktiv;

  const SystemFeedbackKanal({this.tonAktiv = true, this.haptikAktiv = true});

  void _ton(SystemSoundTyp typ) {
    if (!tonAktiv) return;
    if (spieleWebTon(hinweis: typ == SystemSoundTyp.hinweis)) return;
    switch (typ) {
      // Ein "Aufmerksamkeitston" — Windows/Android ordnen ihn dem System zu.
      case SystemSoundTyp.hinweis:
        SystemSound.play(SystemSoundType.alert);
      case SystemSoundTyp.klick:
        SystemSound.play(SystemSoundType.click);
    }
  }

  void _haptik(void Function() f) {
    if (!haptikAktiv) return;
    f();
  }

  /// Die Haptik-Sprache (AAA-AUD-02): bildet ein [HaptikMuster] auf die
  /// Flutter-Bordmittel ab. Zentraler Einstiegspunkt — spaetere Wellen
  /// rufen NUR noch diese Methode, nicht `HapticFeedback` direkt.
  @override
  void haptik(HaptikMuster muster) {
    switch (muster) {
      case HaptikMuster.weich:
        _haptik(HapticFeedback.selectionClick);
      case HaptikMuster.quittung:
        _haptik(HapticFeedback.lightImpact);
      case HaptikMuster.takt:
        _haptik(HapticFeedback.selectionClick);
      case HaptikMuster.feier:
        _haptik(HapticFeedback.mediumImpact);
      case HaptikMuster.zaeesur:
        _haptik(HapticFeedback.heavyImpact);
    }
  }

  @override
  void situationErschienen() {
    // Weich: der Spieler wird geholt, nicht erschreckt.
    _ton(SystemSoundTyp.hinweis);
    _haptik(HapticFeedback.selectionClick);
  }

  @override
  void insolvenz() {
    // Hart: eine Zaeesur. Deutlichster Ton und staerkste Haptik.
    _ton(SystemSoundTyp.hinweis);
    _haptik(HapticFeedback.heavyImpact);
  }

  @override
  void sterneFeier() {
    // Freundlich: der beste Moment im Spiel.
    _ton(SystemSoundTyp.hinweis);
    _haptik(HapticFeedback.mediumImpact);
  }

  @override
  void entscheidungBestaetigt() {
    // Leise: nur ein Quittieren, kein zweites Ereignis.
    _ton(SystemSoundTyp.klick);
    _haptik(HapticFeedback.selectionClick);
  }

  @override
  void tagAbgeschlossen() {
    // Das taegliche Ticken: nur Haptik, kein Ton (sonst wird es laut).
    _haptik(HapticFeedback.selectionClick);
  }

  /// Schaltet Ton/Haptik anhand der Einstellungen um — liefert einen neuen
  /// Kanal, statt den bestehenden zu veraendern (unveraenderlich).
  SystemFeedbackKanal mitSchaltern({bool? ton, bool? haptik}) =>
      SystemFeedbackKanal(
        tonAktiv: ton ?? tonAktiv,
        haptikAktiv: haptik ?? haptikAktiv,
      );
}

/// Die zwei Tonarten, die das Spiel braucht — als eigenes Enum, damit die
/// Zuordnung im [SystemFeedbackKanal] lesbar bleibt und kein roher
/// `SystemSoundType` durch den Rest des Codes wandert.
enum SystemSoundTyp {
  /// Ein Aufmerksamkeits-/Alert-Ton.
  hinweis,

  /// Ein kurzer Klick.
  klick,
}

/// Ein stilles Doppel, das NICHTS tut — der Standard im Test und ein
/// Notnagel, wenn kein Feedback gewuenscht ist. Es zaehlt optional die
/// Aufrufe, damit ein Test belegen kann, DASS ein Ausloeser gefeuert hat.
class StillerFeedbackKanal implements FeedbackKanal {
  /// Die tatsaechlich ausgeloesten Ereignisse, in Reihenfolge.
  final List<FeedbackEreignis> aufrufe = [];

  /// Die tatsaechlich ausgeloesten Haptik-MUSTER, in Reihenfolge (AAA-AUD-02).
  ///
  /// WARUM GETRENNT: Ein Muster ist feiner als ein [FeedbackEreignis] — nur
  /// so kann ein Test belegen, dass z. B. ein Misserfolg [HaptikMuster.zaeesur]
  /// ausloest und nicht das weiche Signal.
  final List<HaptikMuster> haptikAufrufe = [];

  void _merke(FeedbackEreignis e) => aufrufe.add(e);

  @override
  void haptik(HaptikMuster muster) => haptikAufrufe.add(muster);

  @override
  void situationErschienen() => _merke(FeedbackEreignis.situation);

  @override
  void insolvenz() => _merke(FeedbackEreignis.insolvenz);

  @override
  void sterneFeier() => _merke(FeedbackEreignis.sterneFeier);

  @override
  void entscheidungBestaetigt() =>
      _merke(FeedbackEreignis.entscheidungBestaetigt);

  @override
  void tagAbgeschlossen() => _merke(FeedbackEreignis.tagAbgeschlossen);
}
