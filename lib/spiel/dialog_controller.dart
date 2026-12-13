// AV-01 — Die Dialog-SPERRLOGIK als eigener, pruefbarer Controller.
//
// DAS PROBLEM
//   In `_SpielShellState` lagen Sperre und Reihenfolge der unterbrechenden
//   Dialoge UEBER den ganzen Bildschirmcode verstreut: die Insolvenz, eine
//   offene Entscheidung, eine frische Huerde und das Projektende. Die
//   Bedingungen standen (sinngemaess) mehrfach im Widget-Code — und beim
//   Umbau musste man sie jedes Mal neu zusammensuchen. Das war fehleranfaellig:
//   die Reihenfolge (Insolvenz > Entscheidung > Huerde > Planning) ist eine
//   REGEL, kein Zufall.
//
// DIE LOESUNG
//   [DialogController] kapselt GENAU diese Regel als reinen Dart-Wert:
//   - welche Art Dialog als Naechstes ansteht (Prioritaet),
//   - ob ein blockierender Dialog den manuellen Vorlauf sperrt,
//   - ob ein Dialog ueberhaupt gezeigt werden darf (der neue Tag/Id).
//   Kein Widget, kein setState — headless per `dart test` pruefbar. Die
//   Shell ruft nur noch `naechster(...)` und `sperrtManuellenVorlauf(...)`.
//
// DETERMINISMUS (SIM-01): Es wird nichts gezogen, nichts mit der Zeit
// gewuerfelt. Same Eingabe -> same Ausgang.

import '../core/huerden.dart';

/// Welcher Dialog als Naechstes gezeigt werden soll. Die Reihenfolge
/// entspricht der Prioritaet — der erste passende Fall gewinnt.
enum DialogArt {
  /// GP-LOOP-05: Die Insolvenz hat VORRANG vor allem anderen.
  insolvenz,

  /// Eine offene Situations-Entscheidung (#121): genau einmal je ID.
  entscheidung,

  /// Eine noch ungezeigte, mittlere/schwere Huerde des Tages.
  ereignis,

  /// Nichts Offenes — normaler Weiterlauf (Planning ggf. nachessen).
  keiner,
}

/// Die Sperr- und Reihenfolge-Regel der unterbrechenden Dialoge.
class DialogController {
  const DialogController();

  /// Welche Dialogart steht an? [entscheidungId] ist die ID der gerade
  /// offenen Entscheidung (null = keine); [entscheidungDialogId] die ID der
  /// zuletzt GEZEIGTEN Entscheidung (verhindert Doppel-Dialoge). [huerde]
  /// ist die naechste ungezeigte mittlere/schwere Huerde des Tages (null =
  /// keine). [insolvenzOffen] hat Vorrang.
  DialogArt naechster({
    required bool insolvenzOffen,
    required String? entscheidungId,
    required String? entscheidungDialogId,
    required Huerde? huerde,
  }) {
    if (insolvenzOffen) return DialogArt.insolvenz;
    if (entscheidungId != null && entscheidungDialogId != entscheidungId) {
      return DialogArt.entscheidung;
    }
    if (huerde != null) return DialogArt.ereignis;
    return DialogArt.keiner;
  }

  /// SE-04: Sperrt ein blockierender Dialog den MANUELLEN Vorlauf? Die
  /// Insolvenz und das Projektende (Abschluss) sperren — sonst liefe das
  /// Spiel hinter dem offenen Dialog weiter und koennte das Ende ueberholen.
  /// Eine Entscheidung und eine Huerde sind NICHT blockierend in diesem
  /// Sinne: sie erscheinen als eigener Dialog und halten den Zug selbst an.
  bool sperrtManuellenVorlauf({
    required bool insolvenzOffen,
    required bool abschlussOffen,
  }) =>
      insolvenzOffen || abschlussOffen;
}
