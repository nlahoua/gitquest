// GP-RET-05: Achievements — kleine, bleibende Auszeichnungen.
//
// Sie sind bewusst Flutter-frei und rein datengetrieben: jede Auszeichnung
// beschreibt eine BEDINGUNG ueber dem Spielzustand und wird EINMAL
// verliehen. Das Verleihen ist idempotent (wie die Buchungs-Marker der
// Reviews), damit ein Achievement nie doppelt erscheint.
//
// Kein Zufall, keine Zeitabhaengigkeit: alles leitet sich aus dem
// uebergebenen Zustand ab — damit per `dart run` und im Widget-Test
// pruefbar.

/// Der Zustand, aus dem Achievements abgeleitet werden. Nur die Felder,
/// die wirklich zur Bedingung beitragen — so bleibt die Kopplung klein.
class AchievementZustand {
  final int verkaufteLieferungen;
  final int gemergtePrs;
  final int erledigteTickets;
  final int abgeschlosseneSprints;
  final double kapital;
  final double reputation;
  final int uebersprungeneZeremonien;
  final int behobeneBugs;
  final bool projektErreicht;
  final int tag;

  const AchievementZustand({
    this.verkaufteLieferungen = 0,
    this.gemergtePrs = 0,
    this.erledigteTickets = 0,
    this.abgeschlosseneSprints = 0,
    this.kapital = 0,
    this.reputation = 0,
    this.uebersprungeneZeremonien = 0,
    this.behobeneBugs = 0,
    this.projektErreicht = false,
    this.tag = 0,
  });
}

/// Eine einzelne Auszeichnung: Kennung, Titel, Beschreibung und die
/// Bedingung, die ueber dem Zustand wahr sein muss.
class Achievement {
  final String id;
  final String titel;
  final String beschreibung;
  final bool Function(AchievementZustand) bedingung;

  const Achievement({
    required this.id,
    required this.titel,
    required this.beschreibung,
    required this.bedingung,
  });

  bool erfuellt(AchievementZustand z) => bedingung(z);
}

/// Der Katalog. Reihenfolge = Anzeige-Reihenfolge. Jede Bedingung ist
/// monoton in dem Sinn, dass sie ab dem Erreichen wahr bleibt.
const List<Achievement> achievementKatalog = [
  Achievement(
    id: 'erste-lieferung',
    titel: 'Erste Lieferung',
    beschreibung: 'Ein Merge hat den ersten Umsatz gebracht.',
    bedingung: _ersteLieferung,
  ),
  Achievement(
    id: 'serien-shipper',
    titel: 'Serien-Shipper',
    beschreibung: 'Zehn Merges sind ins Release gewandert.',
    bedingung: _serienShipper,
  ),
  Achievement(
    id: 'sprint-eins',
    titel: 'Sprint eins im Kasten',
    beschreibung: 'Der erste Sprint ist regulär abgeschlossen.',
    bedingung: _sprintEins,
  ),
  Achievement(
    id: 'polster',
    titel: 'Polster aufgebaut',
    beschreibung: '5.000 € Eigenkapital erreicht.',
    bedingung: _polster,
  ),
  Achievement(
    id: 'ruf',
    titel: 'Guter Ruf',
    beschreibung: 'Reputation von 70 erreicht.',
    bedingung: _ruf,
  ),
  Achievement(
    id: 'kein-bug-uebrig',
    titel: 'Bugs im Griff',
    beschreibung: 'Fünf Fehler behoben, ohne den Sprint zu sprengen.',
    bedingung: _bugsImGriff,
  ),
  Achievement(
    id: 'disziplin',
    titel: 'Disziplin',
    beschreibung: 'Drei Sprints ohne übersprungene Zeremonie.',
    bedingung: _disziplin,
  ),
  Achievement(
    id: 'release',
    titel: 'Release gefahren',
    beschreibung: 'Das Projektziel ist erreicht.',
    bedingung: _release,
  ),
];

bool _ersteLieferung(AchievementZustand z) => z.verkaufteLieferungen >= 1;
bool _serienShipper(AchievementZustand z) => z.gemergtePrs >= 10;
bool _sprintEins(AchievementZustand z) => z.abgeschlosseneSprints >= 1;
bool _polster(AchievementZustand z) => z.kapital >= 5000;
bool _ruf(AchievementZustand z) => z.reputation >= 70;
bool _bugsImGriff(AchievementZustand z) => z.behobeneBugs >= 5;
bool _disziplin(AchievementZustand z) =>
    z.abgeschlosseneSprints >= 3 && z.uebersprungeneZeremonien == 0;
bool _release(AchievementZustand z) => z.projektErreicht;

/// Haelt den Verleih-Zustand. [pruefe] liefert die NEU verliehenen
/// Auszeichnungen dieser Runde; bereits verliehene kommen nicht wieder.
class AchievementStand {
  final Set<String> _verliehen;

  AchievementStand([Iterable<String> bereits = const []])
      : _verliehen = {...bereits};

  Set<String> get verliehen => {..._verliehen};

  bool get hatEtwas => _verliehen.isNotEmpty;

  /// Alle erfuellten Auszeichnungen in Katalog-Reihenfolge.
  List<Achievement> alle(AchievementZustand z) =>
      achievementKatalog.where((a) => a.erfuellt(z)).toList();

  /// Die NEU verliehenen Auszeichnungen. Aendert den Stand.
  List<Achievement> pruefe(AchievementZustand z) {
    final neu = <Achievement>[];
    for (final a in achievementKatalog) {
      if (_verliehen.contains(a.id)) continue;
      if (a.erfuellt(z)) {
        _verliehen.add(a.id);
        neu.add(a);
      }
    }
    return neu;
  }

  List<String> serialisiere() => _verliehen.toList()..sort();

  factory AchievementStand.aus(Iterable<String> ids) => AchievementStand(ids);
}
