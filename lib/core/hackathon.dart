// LO-02: Hackathon-Wochenende — spielerische Prototypen und Wissenstransfer.
// Reine Logik, kein Flutter, pure SIM-01 Determinismus.

/// Ein Hackathon-Projekt, das das Team am Hackathon-Wochenende anpacken kann.
class HackathonProjekt {
  final String id;
  final String titel;
  final String beschreibung;
  final String teamTandem;
  final int punkteErtrag;
  final int qualitaetBonus;
  final int techDebtAbbau;
  final String lernerfolg;

  const HackathonProjekt({
    required this.id,
    required this.titel,
    required this.beschreibung,
    required this.teamTandem,
    required this.punkteErtrag,
    required this.qualitaetBonus,
    required this.techDebtAbbau,
    required this.lernerfolg,
  });
}

/// Katalog möglicher Hackathon-Themen.
class HackathonKatalog {
  const HackathonKatalog._();

  static const List<HackathonProjekt> alle = [
    HackathonProjekt(
      id: 'hack-ki-copilot',
      titel: 'KI-Pair-Programming Assistent',
      beschreibung:
          'Sam und Robin bauen einen kleinen internen Bot, der Pull Requests auf typische Git- und Syntaxfallen prüft.',
      teamTandem: 'Sam (Entwickler) & Robin (Werkstudent)',
      punkteErtrag: 6,
      qualitaetBonus: 8,
      techDebtAbbau: 3,
      lernerfolg:
          'Das Team meistert Prompt Engineering und CI-Hook-Architektur.',
    ),
    HackathonProjekt(
      id: 'hack-refactor-blitz',
      titel: 'Refactoring-Rausch & Clean Code',
      beschreibung:
          'Alex und Kim nehmen sich die ältesten Legacy-Module vor und schreiben saubere Schnittstellen und Unit-Tests.',
      teamTandem: 'Alex (Senior-Entwickler) & Kim (Junior-Entwickler)',
      punkteErtrag: 4,
      qualitaetBonus: 12,
      techDebtAbbau: 8,
      lernerfolg:
          'Praktisches Wissenstransfer zu Entwurfsmustern und Testbarkeit.',
    ),
    HackathonProjekt(
      id: 'hack-perf-turbo',
      titel: 'Performance-Turbo & Caching',
      beschreibung:
          'Mika und Chris optimieren Datenbankabfragen und Speicherzugriffe um 40% mit intelligenter Memoization.',
      teamTandem: 'Mika (Softwarearchitekt) & Chris (Testleitung)',
      punkteErtrag: 5,
      qualitaetBonus: 10,
      techDebtAbbau: 4,
      lernerfolg:
          'Tiefes Verständnis von Profiling, Caching-Strategien und Latenzen.',
    ),
    HackathonProjekt(
      id: 'hack-dev-experience',
      titel: 'One-Click Deployment & DevEx',
      beschreibung:
          'Robin und Sam verkürzen die lokale Build-Zeit und automatisieren Test-Pipelines für maximale Entwickler-Freude.',
      teamTandem: 'Robin (Werkstudent) & Sam (Entwickler)',
      punkteErtrag: 7,
      qualitaetBonus: 6,
      techDebtAbbau: 5,
      lernerfolg:
          'Beherrschung moderner Continuous-Delivery- und Container-Konzepte.',
    ),
  ];

  /// Wählt deterministisch (SIM-01) zwei Vorschläge für einen Sprint aus.
  static List<HackathonProjekt> vorschlaegeFuerSprint({
    required int sprint,
    required String seed,
  }) {
    final seedHash = seed.codeUnits.fold(0, (a, b) => a + b);
    final startIndex = (sprint * 2 + seedHash).abs() % alle.length;
    final erster = alle[startIndex];
    final zweiter = alle[(startIndex + 1) % alle.length];
    return [erster, zweiter];
  }
}
