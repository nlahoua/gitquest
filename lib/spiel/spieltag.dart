// AV-01 — EIN Modul fuer den Spieltag.
//
// DAS PROBLEM
//   Die Tagesschleife war in `_SpielShellState` FUENFFACH kopiert:
//   `_naechsterTag`, `_tagZiehen`, `_vorspulen`, `_bisZumNaechstenEreignis`
//   und `_bisZurNaechstenEntscheidung`. Jede Kopie rief dieselben Schritte
//   in derselben Reihenfolge — Signale, Huerden, Tagesabschluss, Review,
//   Verzug, Kalender-Sync, Anzeige. Eine Aenderung an EINEM Schritt musste
//   in fuenf Stellen nachgezogen werden; wurde eine vergessen, liefen die
//   Pfade auseinander. Genau das ist ein Fehler, den man nicht sieht.
//
// DIE LOESUNG
//   [Spieltag] kapselt die Schritte EINES Tages hinter EINER Funktion
//   [Spieltag.fuehreAus] — der EINEN Stelle, an der ein Tag ausgefuehrt
//   wird. Alle Pfade (manuell, spulen, bis Ereignis, bis Entscheidung)
//   rufen nur noch sie. Was der Aufrufer entscheidet, ist WANN er anhaelt
//   ([SpieltagHalt]) — nicht WIE ein Tag laeuft.
//
// WARUM EINE ABSTRAKTION STATT EINES UMBENANNTEN CODES:
//   Der Tagesablauf ist reine Spielmechanik (Kern + Firma + Zyklus). Er
//   braucht KEIN Widget, kein setState. Deshalb liegt er hier Flutter-frei
//   als Wert: headless pruefbar, deterministisch (SIM-01), und die Shell
//   haelt nur noch den Zustand.

import '../core/economy.dart';
import '../core/huerden.dart';

/// Warum ein Tag/Vorspulen angehalten hat — fuer die Anzeige.
enum SpieltagHalt {
  /// Kein Halt — der Tag lief normal durch.
  keiner,

  /// Ein Sprint-Starttag: das Planning hat Vorrang.
  sprintStart,

  /// Eine offene Entscheidung wurde vorgelegt.
  entscheidung,

  /// Eine noch ungezeigte Huerde des Tages wartet.
  huerde,

  /// Das Kapital ist kritisch (Warnstufe 2).
  kapitalKritisch,

  /// Das Projektende ist erreicht.
  projektende,
}

/// Das Ergebnis EINES ausgefuehrten Spieltages — was der Aufrufer wissen muss.
class SpieltagErgebnis {
  /// Die Huerden des Tages (dieselbe Quelle wie die Buchung, #118).
  final List<Huerde> huerden;

  /// Hat der Tag einen Sprint gestartet, dessen Planning offen ist?
  final bool sprintStartet;

  const SpieltagErgebnis({
    required this.huerden,
    required this.sprintStartet,
  });
}

/// DIE eine Stelle, an der ein Spieltag ausgefuehrt wird.
///
/// Der Aufrufer gibt nur den Kontext (Firma, Zyklus, Tag, Seed) mit; die
/// Reihenfolge der Schritte ist HIER festgelegt und nicht mehr kopierbar.
/// Die Callbacks binden die Schritte, die UI-nahe Rueckmeldung brauchen
/// (Review buchen, Kalender nachziehen, Entscheidungen vorlegen).
class Spieltag {
  /// Wendet die Signale des Tages an (PR-Merges, Bugs, Releases).
  final void Function(int tag) signaleAnwenden;

  /// Wendet die Huerden des Tages an (verlaengert das Release mit).
  final void Function(int tag) huerdenAnwenden;

  /// Bucht das Review eines Sprints, falls an [tag] faellig (genau einmal).
  final void Function(int tag) reviewBuchenWennFaellig;

  /// Zieht den Kalender nach, wenn die Periode gewachsen ist.
  final void Function() zyklusSync;

  /// Legt zu [tag] die offenen Entscheidungen vor (deterministisch).
  final void Function(int tag) entscheidungenVorlegen;

  /// Die ANGEZEIGTEN Huerden des Tages — dieselbe Quelle wie die Buchung.
  final List<Huerde> Function(int tag) huerdenFuerAnzeige;

  /// Ist an [tag] der Starttag eines Sprints mit offenem Planning?
  final bool Function(int tag) sprintStartetHeute;

  const Spieltag({
    required this.signaleAnwenden,
    required this.huerdenAnwenden,
    required this.reviewBuchenWennFaellig,
    required this.zyklusSync,
    required this.entscheidungenVorlegen,
    required this.huerdenFuerAnzeige,
    required this.sprintStartetHeute,
  });

  /// Fuehrt EINEN Spieltag aus: erst hochzaehlen, dann die Schritte in der
  /// festen Reihenfolge. [abschlussWennFertig] und [planungWennFaellig]
  /// laufen bewusst NICHT hier — sie entscheiden, ob das Spiel anhaelt, und
  /// gehoeren zum Aufrufer (der Halt ist Pfad-abhaengig).
  ///
  /// WICHTIG: [tagErhoehen] gibt den NEUEN Tag zurueck. Alle Schritte laufen
  /// mit DIESEM Tag — nicht mit dem uebergebenen (alten). Sonst buchten die
  /// Signale auf den Vortag (GEMESSEN: Tag 1 buchte auf Tag 0).
  SpieltagErgebnis fuehreAus(
    int tag, {
    required int Function() tagErhoehen,
    required void Function() verzugSynchronisieren,
    required void Function(SimEvent ev) signalAnwenden,
    required void Function() tagesAbschluss,
  }) {
    final t = tagErhoehen();
    signaleAnwenden(t);
    huerdenAnwenden(t);
    tagesAbschluss();
    reviewBuchenWennFaellig(t);
    verzugSynchronisieren();
    zyklusSync();
    final huerden = huerdenFuerAnzeige(t);
    entscheidungenVorlegen(t);
    return SpieltagErgebnis(
      huerden: huerden,
      sprintStartet: sprintStartetHeute(t),
    );
  }
}
