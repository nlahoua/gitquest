// LO-05: Sprüche und Reaktionen im Team.
// Reine Logik, kein Flutter, pure SIM-01 Determinismus.

/// Eine humorvolle Reaktion eines Teammitglieds auf eine Antwort.
class TeamReaktion {
  final String sprecher;
  final String sprecherRolle;
  final String avatar;
  final String spruch;
  final bool istLob;

  const TeamReaktion({
    required this.sprecher,
    required this.sprecherRolle,
    required this.avatar,
    required this.spruch,
    required this.istLob,
  });
}

/// Katalog für dynamische Team-Reaktionen auf Antworten.
class TeamReaktionenKatalog {
  const TeamReaktionenKatalog._();

  static const List<TeamReaktion> lobReaktionen = [
    TeamReaktion(
      sprecher: 'Sam',
      sprecherRolle: 'Entwickler',
      avatar: 'SA',
      spruch:
          'Sauber gelöst! Darauf spendier ich dem Team eine Runde Club-Mate.',
      istLob: true,
    ),
    TeamReaktion(
      sprecher: 'Alex',
      sprecherRolle: 'Senior-Entwickler',
      avatar: 'AL',
      spruch:
          'Stark gesehen! Vier Augen sehen im Code-Review eben doch mehr als zwei.',
      istLob: true,
    ),
    TeamReaktion(
      sprecher: 'Kim',
      sprecherRolle: 'Junior-Entwickler',
      avatar: 'KI',
      spruch:
          'Klasse! Den Trick merke ich mir direkt für meinen nächsten Pull Request.',
      istLob: true,
    ),
    TeamReaktion(
      sprecher: 'Robin',
      sprecherRolle: 'Werkstudent',
      avatar: 'RO',
      spruch:
          'Yes! „git commit -m fix everything“ bleibt uns heute definitiv erspart.',
      istLob: true,
    ),
    TeamReaktion(
      sprecher: 'Mika',
      sprecherRolle: 'Softwarearchitekt',
      avatar: 'MI',
      spruch:
          'Architektonisch makellos analysiert. So macht Peer-Review richtig Laune!',
      istLob: true,
    ),
    TeamReaktion(
      sprecher: 'Chris',
      sprecherRolle: 'Testleitung',
      avatar: 'CH',
      spruch:
          'Alle Test-Cases grün beim ersten Versuch — Entwickler-Herz, was willst du mehr?',
      istLob: true,
    ),
  ];

  static const List<TeamReaktion> trostReaktionen = [
    TeamReaktion(
      sprecher: 'Alex',
      sprecherRolle: 'Senior-Entwickler',
      avatar: 'AL',
      spruch:
          'Kein Ding! Genau dafür machen wir Reviews. Lass uns die Erklärung gemeinsam durchgehen.',
      istLob: false,
    ),
    TeamReaktion(
      sprecher: 'Sam',
      sprecherRolle: 'Entwickler',
      avatar: 'SA',
      spruch:
          'Passiert den Besten! Erstmal einen frischen Kaffee holen, dann erschließt sich die Logik sofort.',
      istLob: false,
    ),
    TeamReaktion(
      sprecher: 'Kim',
      sprecherRolle: 'Junior-Entwickler',
      avatar: 'KI',
      spruch:
          'Genau in diese Falle bin ich neulich auch getappt. Gut, dass wir drüber sprechen!',
      istLob: false,
    ),
    TeamReaktion(
      sprecher: 'Robin',
      sprecherRolle: 'Werkstudent',
      avatar: 'RO',
      spruch:
          'Kopf hoch! Jeder Spitzenentwickler hat mal als professioneller Bug-Produzent angefangen.',
      istLob: false,
    ),
    TeamReaktion(
      sprecher: 'Chris',
      sprecherRolle: 'Testleitung',
      avatar: 'CH',
      spruch:
          'Ein gefundener Denkfehler vor dem Merge ist ein gesparter Hotfix am Wochenende!',
      istLob: false,
    ),
  ];

  /// Wählt deterministisch (SIM-01) eine passende Team-Reaktion.
  static TeamReaktion waehleReaktion({
    required bool richtig,
    required String raetselId,
    String? bevorzugterSprecher,
  }) {
    final pool = richtig ? lobReaktionen : trostReaktionen;

    if (bevorzugterSprecher != null) {
      final passend =
          pool.where((r) => r.sprecher == bevorzugterSprecher).toList();
      if (passend.isNotEmpty) return passend.first;
    }

    final hash = raetselId.codeUnits.fold(0, (a, b) => a + b);
    final index = hash.abs() % pool.length;
    return pool[index];
  }
}
