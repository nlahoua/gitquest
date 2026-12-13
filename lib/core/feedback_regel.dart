// GP-DATA-05: Feedback- und Store-Aufforderungen — zurueckhaltend.
//
// Ein Spiel, das um Bewertungen bettelt, nervt. Diese Regel entscheidet
// WANN eine Aufforderung hoeflich ist: fruehestens nach ein paar guten
// Erlebnissen, nie im ersten Projekt, nie nach einem Aerger, und nicht
// oefter als in einem Mindestabstand. Flutter-frei und deterministisch.
//
// Der NATIVE Store-Prompt (In-App-Review) braucht `in_app_review` und ist
// ein externer Schritt; hier steht nur die REGEL, die ihn ausloest.

/// Wann ein Feedback-/Store-Prompt gezeigt werden darf.
class FeedbackRegel {
  /// Mindestabstand in Spieltagen zwischen zwei Aufforderungen.
  static const int mindestAbstandTage = 30;

  /// Fruehestens so viele abgeschlossene Projekte.
  static const int mindestProjekte = 1;

  /// Kein Prompt, wenn die letzte Stimmung schlecht ist (Frust-Prompt
  /// waere unanstaendig).
  static bool _stimmungGut(String stimmung) =>
      stimmung == 'Aufbruchstimmung' || stimmung == 'Stabil';

  /// Ist ein Prompt JETZT faellig?
  ///
  /// [letzterPromptTag] ist -1, wenn noch nie gefragt wurde.
  static bool faellig({
    required int tag,
    required int abgeschlosseneProjekte,
    required String stimmung,
    required bool bereitsBewertet,
    int letzterPromptTag = -1,
  }) {
    if (bereitsBewertet) return false;
    if (abgeschlosseneProjekte < mindestProjekte) return false;
    if (!_stimmungGut(stimmung)) return false;
    if (letzterPromptTag >= 0 && tag - letzterPromptTag < mindestAbstandTage) {
      return false;
    }
    return true;
  }

  /// Der Text des One-Tap-Feedback-Prompts.
  static String promptText() =>
      'Wie läuft es für dich? Ein kurzes Feedback hilft uns — '
      'und wenn es dir gefällt, freuen wir uns über eine Bewertung.';

  /// Ein einladender Text fuer ehrliches Feedback (keine Belohnung, keine
  /// Nötigung — nur die Bitte).
  static String feedbackBitte() =>
      'Sag uns, was fehlt oder was stört. Wir lesen es.';

  /// Der Text NACH einer Bewertung — kein zweites Betteln.
  static String dankText() => 'Danke — das hilft uns wirklich.';
}
