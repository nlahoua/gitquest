// LO-06: Kleine Überraschungen — Easter Eggs und humorvolle Zwischenfälle.
// Reine Logik, kein Flutter, pure SIM-01 Determinismus.

/// Eine kleine Überraschung oder ein Easter Egg im Spiel.
class Ueberraschung {
  final String id;
  final String titel;
  final String symbol;
  final String nachricht;
  final String belohnungText;
  final int stimmungsBonus;

  const Ueberraschung({
    required this.id,
    required this.titel,
    required this.symbol,
    required this.nachricht,
    required this.belohnungText,
    this.stimmungsBonus = 5,
  });
}

/// Katalog für kleine Überraschungen und Easter Eggs.
class UeberraschungsKatalog {
  const UeberraschungsKatalog._();

  static const List<Ueberraschung> alle = [
    Ueberraschung(
      id: 'ueb-pflanze',
      titel: 'Büropflanze gegossen',
      symbol: '🌱',
      nachricht:
          'Die Monstera im Großraumbüro bedankt sich mit frischem Sauerstoff. Das Team atmet auf und arbeitet entspannter!',
      belohnungText: 'Ruf +5',
      stimmungsBonus: 5,
    ),
    Ueberraschung(
      id: 'ueb-pizza',
      titel: 'Spontane Pizza-Lieferung!',
      symbol: '🍕',
      nachricht:
          'Der Pizzabote hat die Adresse verwechselt — aber die Pizza ist bezahlt und heiß! Das Team jubelt.',
      belohnungText: 'Ruf +10',
      stimmungsBonus: 10,
    ),
    Ueberraschung(
      id: 'ueb-git-meme',
      titel: 'Git-Meme an der Whiteboard-Wand',
      symbol: '🔥',
      nachricht:
          '„In case of fire: 1. git add . 2. git commit -m "on fire" 3. git push 4. leave building.“ Das Team grinst und nickt zustimmend.',
      belohnungText: 'Ruf +5',
      stimmungsBonus: 5,
    ),
    Ueberraschung(
      id: 'ueb-gummiente-held',
      titel: 'Gummiente gekrönt',
      symbol: '👑',
      nachricht:
          'Jemand hat der Debug-Gummiente eine winzige Origami-Krone aufgesetzt. Sie thront majestätisch auf dem Monitor.',
      belohnungText: 'Ruf +5',
      stimmungsBonus: 5,
    ),
  ];

  /// Findet eine Überraschung anhand ihrer ID.
  static Ueberraschung nachId(String id) {
    return alle.firstWhere(
      (u) => u.id == id,
      orElse: () => alle.first,
    );
  }

  /// Wählt eine deterministische (SIM-01) Überraschung für einen Tag.
  static Ueberraschung fuerTag(int tag, String seed) {
    final hash = seed.codeUnits.fold(0, (a, b) => a + b);
    final index = (tag + hash).abs() % alle.length;
    return alle[index];
  }
}
