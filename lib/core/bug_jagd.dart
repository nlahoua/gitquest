// LO-03: Bug-Jagd — Mini-Event zur gemeinsamen Fehlersuche im Team.
// Reine Logik, kein Flutter, pure SIM-01 Determinismus.

import 'code_raetsel.dart';

/// Eine konkrete Fehlersuch-Aufgabe für die Bug-Jagd.
class BugAufgabe {
  final String id;
  final String titel;
  final RaetselSprache sprache;
  final List<String> code;
  final int fehlerZeile; // 1-basierte Zeilennummer
  final String erklaerung;
  final String bugTyp;

  const BugAufgabe({
    required this.id,
    required this.titel,
    required this.sprache,
    required this.code,
    required this.fehlerZeile,
    required this.erklaerung,
    required this.bugTyp,
  });

  bool istRichtig(int gewaehlteZeile) => gewaehlteZeile == fehlerZeile;
}

/// Der Katalog der Bug-Jagd-Aufgaben.
class BugJagdKatalog {
  const BugJagdKatalog._();

  static const List<BugAufgabe> alle = [
    BugAufgabe(
      id: 'bj-01',
      titel: 'Off-by-One Fehler in Schleife',
      sprache: RaetselSprache.python,
      code: [
        'def summiere(liste):',
        '    summe = 0',
        '    for i in range(len(liste) + 1):',
        '        summe += liste[i]',
        '    return summe',
      ],
      fehlerZeile: 3,
      bugTyp: 'IndexError',
      erklaerung:
          'range(len(liste) + 1) greift um 1 über die Listenlänge hinaus und wirft einen IndexError.',
    ),
    BugAufgabe(
      id: 'bj-02',
      titel: 'Fehlender Null-Check vor Methodenaufruf',
      sprache: RaetselSprache.dart,
      code: [
        'String formatiere(User? nutzer) {',
        '  if (nutzer == null) {',
        '    return "Gast";',
        '  }',
        '  return nutzer.profil!.name.toUpperCase();',
        '}',
      ],
      fehlerZeile: 5,
      bugTyp: 'NullPointerException',
      erklaerung:
          'Der Force-Unwrap (!) auf nutzer.profil stürzt ab, wenn profil null ist.',
    ),
    BugAufgabe(
      id: 'bj-03',
      titel: 'Falscher Vergleichsoperator',
      sprache: RaetselSprache.javascript,
      code: [
        'function istVolljaehrig(alter) {',
        '  if (alter = 18) {',
        '    return true;',
        '  }',
        '  return alter > 18;',
        '}',
      ],
      fehlerZeile: 2,
      bugTyp: 'Assignment Instead of Comparison',
      erklaerung:
          'Einfaches Gleichheitszeichen (=) weist zu, statt zu vergleichen (===). Dadurch wird alter immer auf 18 gesetzt.',
    ),
    BugAufgabe(
      id: 'bj-04',
      titel: 'Unbehandelte Division durch Null',
      sprache: RaetselSprache.python,
      code: [
        'def berechne_schnitt(punkte, anzahl):',
        '    if punkte < 0:',
        '        return 0',
        '    schnitt = punkte / anzahl',
        '    return round(schnitt, 2)',
      ],
      fehlerZeile: 4,
      bugTyp: 'ZeroDivisionError',
      erklaerung:
          'Wenn anzahl gleich 0 ist, stürzt die Funktion mit ZeroDivisionError ab.',
    ),
    BugAufgabe(
      id: 'bj-05',
      titel: 'Verschluckte Exception',
      sprache: RaetselSprache.dart,
      code: [
        'Future<void> ladeDaten() async {',
        '  try {',
        '    await server.fetch();',
        '  } catch (e) {',
        '    // Ignorieren und weitermachen',
        '  }',
        '}',
      ],
      fehlerZeile: 5,
      bugTyp: 'Swallowed Exception',
      erklaerung:
          'Der leere catch-Block verschluckt kritische Netzwerkfehler, ohne Logging oder Fallback.',
    ),
    BugAufgabe(
      id: 'bj-06',
      titel: 'Falsche Rückgabe bei Vorbedingung',
      sprache: RaetselSprache.javascript,
      code: [
        'function pruefeToken(token) {',
        '  if (!token) return true;',
        '  return token.laenge > 10;',
        '}',
      ],
      fehlerZeile: 2,
      bugTyp: 'Security Bug',
      erklaerung:
          'Wenn kein Token übergeben wird, darf die Funktion niemals true zurückgeben!',
    ),
  ];

  /// Wählt deterministisch (SIM-01) genau 3 Aufgaben für eine Bug-Jagd-Session.
  static List<BugAufgabe> waehleFuerSession({
    required int tag,
    required String seed,
  }) {
    final seedHash = seed.codeUnits.fold(0, (a, b) => a + b);
    final start = (tag * 2 + seedHash).abs() % alle.length;
    return [
      alle[start],
      alle[(start + 1) % alle.length],
      alle[(start + 2) % alle.length],
    ];
  }
}

/// Der Spiel-Ertrag einer absolvierten Bug-Jagd.
class BugJagdErgebnis {
  final int gefundeneBugs;
  final int projektBugsAbgebaut;
  final int qualitaetsBonus;
  final int moralBonus;

  const BugJagdErgebnis({
    required this.gefundeneBugs,
    required this.projektBugsAbgebaut,
    required this.qualitaetsBonus,
    required this.moralBonus,
  });

  factory BugJagdErgebnis.berechne({
    required int gefundeneBugs,
    required int offeneProjektBugs,
  }) {
    final abgebaut =
        gefundeneBugs.clamp(0, offeneProjektBugs > 0 ? offeneProjektBugs : 1);
    return BugJagdErgebnis(
      gefundeneBugs: gefundeneBugs,
      projektBugsAbgebaut: abgebaut,
      qualitaetsBonus: gefundeneBugs * 4,
      moralBonus: gefundeneBugs * 5,
    );
  }
}
