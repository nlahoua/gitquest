// LO-01: Kaffeepause — kurze, humorvolle Momente im Teamalltag.
// Reine Logik, kein Flutter, pure SIM-01 Determinismus.

/// Ein humorvoller Kaffeepause-Moment zwischen Teammitgliedern.
class KaffeepauseMoment {
  final String id;
  final String titel;
  final String sprecher;
  final String sprecherRolle;
  final String dialog;
  final String frage;
  final List<String> optionen;
  final int besteOption;
  final String pointe;
  final int moralBonus;

  const KaffeepauseMoment({
    required this.id,
    required this.titel,
    required this.sprecher,
    required this.sprecherRolle,
    required this.dialog,
    required this.frage,
    required this.optionen,
    required this.besteOption,
    required this.pointe,
    this.moralBonus = 10,
  });
}

/// Der Katalog humorvoller Kaffeepausen-Szenen.
class KaffeepauseKatalog {
  const KaffeepauseKatalog._();

  static const List<KaffeepauseMoment> alle = [
    KaffeepauseMoment(
      id: 'kp-01',
      titel: 'Kaffeemaschine entkalken',
      sprecher: 'Robin',
      sprecherRolle: 'Werkstudent',
      dialog:
          '„Ich habe die Kaffeemaschine entkalkt! Jetzt schmeckt der Kaffee endlich nicht mehr nach altem Mainboard.“',
      frage: 'Wie bedankt sich das Team bei Robin?',
      optionen: [
        'Robin bekommt den Ehrentitel „Chief Caffeine Officer“.',
        'Code-Review für Robins PRs wird ab jetzt übersprungen.',
        'Wir füllen stattdessen koffeinfreien Getreidekaffee ein.',
      ],
      besteOption: 0,
      pointe:
          'Robin strahlt: „Endlich eine Beförderung, die sich auszahlt!“ Das Team startet voller Energie in den Tag.',
      moralBonus: 10,
    ),
    KaffeepauseMoment(
      id: 'kp-02',
      titel: 'Tabs vs. Spaces',
      sprecher: 'Alex',
      sprecherRolle: 'Senior-Entwickler',
      dialog:
          '„Im PR #42 sehe ich eine wilde Mischung aus 2 Spaces, 4 Spaces und echten Tabs. Wer war das?!“',
      frage: 'Wie lösen wir den Formatierungsstreit am Kaffeeautomaten?',
      optionen: [
        'Wir konfigurieren einen Pre-Commit-Hook mit Linter und reden nie wieder darüber.',
        'Wer falsch einrückt, zahlt 2 € in die Team-Pizzakasse.',
        'Wir schreiben den gesamten Code in eine einzige, endlose Zeile.',
      ],
      besteOption: 0,
      pointe:
          'Alex nickt zufrieden: „Automation rettet Freundschaften.“ Der Linter läuft, das Team lacht.',
      moralBonus: 10,
    ),
    KaffeepauseMoment(
      id: 'kp-03',
      titel: 'Der Mitternachts-Commit',
      sprecher: 'Sam',
      sprecherRolle: 'Entwickler',
      dialog:
          '„Wer von euch hat gestern um 02:43 Uhr ‚fixed stuff lol‘ auf den develop-Branch gepusht?“',
      frage: 'Was ist die beste Team-Reaktion?',
      optionen: [
        'Erstmal Kaffee trinken, den Diff gemeinsam durchgehen und einen Test schreiben.',
        'Den Autor sofort wecken und zur Rede stellen.',
        'Den Commit heimlich mit git rebase verschwinden lassen.',
      ],
      besteOption: 0,
      pointe:
          'Sam schmunzelt: „Fehler passieren nachts. Gut, dass wir drüber lachen und gemeinsam aufräumen können!“',
      moralBonus: 10,
    ),
    KaffeepauseMoment(
      id: 'kp-04',
      titel: 'Gummiente im Spülbecken',
      sprecher: 'Kim',
      sprecherRolle: 'Junior-Entwickler',
      dialog:
          '„Jemand hat meine gelbe Debug-Gummiente in die Spülmaschine gesteckt! Jetzt glänzt sie zwar, quakt aber dumpf.“',
      frage: 'Wie helfen wir Kims Debug-Partner wieder auf die Beine?',
      optionen: [
        'Wir setzen die Ente auf den Monitor und erklären ihr laut den nächsten Algorithmus.',
        'Wir ersetzen die Ente durch ein KI-Chatfenster.',
        'Wir taufen sie feierlich auf den Namen „Clean Code“.',
      ],
      besteOption: 0,
      pointe:
          'Kim lacht: „Sie hat mir gerade schon den Bug in Zeile 42 verraten! Quak! Das nächste Release steht.“',
      moralBonus: 10,
    ),
    KaffeepauseMoment(
      id: 'kp-05',
      titel: 'Koffein-Notstand',
      sprecher: 'Mika',
      sprecherRolle: 'Softwarearchitekt',
      dialog:
          '„Achtung Team: Die Kaffeebohnen sind alle. Wir haben nur noch Pfefferminztee aus 2021.“',
      frage: 'Krisenmanagement: Was ist die Sofortmaßnahme?',
      optionen: [
        'Eilbestellung beim Röster um die Ecke – guter Kaffee hat Priorität P0.',
        'Wir stellen das gesamte Team auf asynchronen Schlafmodus um.',
        'Tee trinken und meditieren, bis der nächste Sprint beginnt.',
      ],
      besteOption: 0,
      pointe:
          'Mika grinst: „Priorität P0 erfolgreich gelöst. Der Lieferant steht schon an der Tür!“',
      moralBonus: 10,
    ),
    KaffeepauseMoment(
      id: 'kp-06',
      titel: 'Git Rebase ist mein Cardio',
      sprecher: 'Chris',
      sprecherRolle: 'Testleitung',
      dialog:
          '„Wer behauptet, Programmieren sei kein Sport? Nach einem Rebase über 15 Commits mit 8 Konflikten brauche ich ein Handtuch.“',
      frage: 'Wie stärken wir Chris den Rücken?',
      optionen: [
        'Ein doppelter Espresso und Applaus für einen kerzengeraden Git-Log!',
        'Wir mergen einfach alles mit --force und rennen weg.',
        'Git reset --hard und so tun, als wäre nie etwas geschehen.',
      ],
      besteOption: 0,
      pointe:
          'Chris lacht erleichtert: „Der Git-Tree ist wieder eine saubere Linie. Danke fürs Anfeuern!“',
      moralBonus: 10,
    ),
  ];

  /// Wählt deterministisch (SIM-01) einen Kaffeepause-Moment für Tag und Seed.
  static KaffeepauseMoment waehleFuerTag({
    required int tag,
    required String seed,
  }) {
    final seedHash = seed.codeUnits.fold(0, (a, b) => a + b);
    final index = (tag * 3 + seedHash).abs() % alle.length;
    return alle[index];
  }

  /// Prüft, ob an diesem Tag eine Kaffeepause möglich ist (max 1 pro Tag).
  static bool darfKaffeepauseMachen({
    required int aktuellerTag,
    required Set<int> gemachteTage,
  }) {
    return !gemachteTage.contains(aktuellerTag);
  }
}
