// GP-RET-03: Rueckkehr-Hinweise (opt-in).
//
// Der Spieler soll wissen, dass es weitergeht — aber NUR, wenn er das
// will. Dieses Modul ist Flutter-frei und entscheidet, OB und WAS ein
// Rueckkehr-Hinweis sagt. Das ANZEIGEN (lokale Notification) liegt bei
// einem [Benachrichtigung]-Adapter; hier steht nur die Regel.
//
// GRENZE, ehrlich: lokale Hinweise wirken nur, solange die App laeuft oder
// im Hintergrund ist. Ein Push bei komplett geschlossener App braeuchte
// einen Server (FCM) und ist bewusst nicht gebaut — die Regel hier bleibt
// davon unberuehrt richtig.

/// Ein Rueckkehr-Hinweis: Titel und Text plus der Tag, an dem er gilt.
class RueckkehrHinweis {
  final String titel;
  final String text;
  final int tag;

  const RueckkehrHinweis({
    required this.titel,
    required this.text,
    required this.tag,
  });
}

/// Die Regel: aus dem Spielzustand und der Einstellung ableiten, ob ein
/// Rueckkehr-Hinweis faellig ist — und welcher.
class RueckkehrHinweise {
  /// Wie viele Tage vergehen muessen, damit ein Hinweis nicht nervt.
  /// Unter dieser Schwelle bleibt es still (der Spieler ist noch dran).
  static const int ruheTage = 1;

  /// Waehlt den passenden Hinweis. Null = kein Hinweis.
  ///
  /// [aktiv] ist die Einstellung (Default an, aber nur bei ausdruecklicher
  /// Zustimmung wird ueberhaupt geplant). [letzterTag] ist der Tag, an dem
  /// zuletzt gespielt wurde; [aktuellerTag] der heutige Spieltag.
  static RueckkehrHinweis? faellig({
    required bool aktiv,
    required int aktuellerTag,
    required int letzterTag,
    required bool insOffen,
    required bool planningOffen,
    String firmenname = 'Deine Firma',
  }) {
    if (!aktiv) return null;
    if (aktuellerTag <= letzterTag) return null;
    if (aktuellerTag - letzterTag < ruheTage) return null;

    // Die Reihenfolge nach Dringlichkeit:
    // 1. Ein Ereignis wartet (der Spieler muss reagieren).
    if (insOffen) {
      return RueckkehrHinweis(
        tag: aktuellerTag,
        titel: 'Es wartet eine Entscheidung',
        text: '$firmenname steht an einer Entscheidung. Tag $aktuellerTag '
            'läuft weiter — die Wahl gehört dir.',
      );
    }
    // 2. Ein neues Planning liegt an.
    if (planningOffen) {
      return RueckkehrHinweis(
        tag: aktuellerTag,
        titel: 'Neuer Sprint, neue Planung',
        text: 'In $firmenname beginnt ein Sprint. Setz die Prioritäten, '
            'bevor die Tage laufen.',
      );
    }
    // 3. Sonst: sanfte Einladung.
    return RueckkehrHinweis(
      tag: aktuellerTag,
      titel: 'Dein Projekt wartet',
      text: '$firmenname hat weitere Tage gut. Spiel die nächste '
          'Entscheidung, wenn du magst.',
    );
  }

  /// Ob die Einstellung einen Hinweis erlaubt. Default AN, aber der Aufrufer
  /// muss ausdruecklich speichern, dass er einverstanden ist.
  static bool erlaubt(bool? gespeichert) => gespeichert ?? true;
}
