// LO-04: Gummiente fragen (Rubber Duck Debugging).
// Reine Logik, kein Flutter, pure SIM-01 Determinismus.

/// Das Rubber-Duck-Debugging-System für humorvolle Denkanstöße zur Selbsthilfe.
class Gummiente {
  const Gummiente._();

  static const List<String> sprueche = [
    'Quak! Lies dir den Code mal laut vor — Zeile für Zeile. Was tut er wirklich im Vergleich zu dem, was du erwartest?',
    'Quak! Prüfe die Randfälle: Was passiert, wenn eine Liste leer ist oder ein Parameter null bzw. 0 ist?',
    'Quak! Folge den Datentypen: Werden hier wirklich Zahlen mit Zahlen verglichen oder schleicht sich ein String ein?',
    'Quak! Off-by-one? Denk dran: In fast allen Programmiersprachen beginnen Indizes bei 0, nicht bei 1!',
    'Quak! Wenn zwei Zeilen fast gleich aussehen: Hat sich beim Copy & Paste vielleicht ein unbemerkter Tippfehler eingeschlichen?',
    'Quak! Atme kurz durch. Erklär mir einfach Schritt für Schritt, was die erste Zeile macht — oft fällt der Groschen sofort!',
    'Quak! Verändert eine Schleife die Liste, über die sie gerade iteriert? Das bringt selbst die geduldigste Ente aus dem Konzept.',
    'Quak! Achte auf die Variablen-Sichtbarkeit (Scope): Greift die Funktion auf die lokale oder die globale Variable zu?',
  ];

  /// Wählt deterministisch (SIM-01) einen passenden Denkanstoß für ein Rätsel.
  static String tippFuerAufgabe({
    required String raetselId,
    String? thema,
  }) {
    if (thema != null) {
      final t = thema.toLowerCase();
      if (t.contains('liste') || t.contains('array') || t.contains('index')) {
        return 'Quak! Schau dir Schleifenenden und Indexgrenzen ganz genau an. Listenfehler verstecken sich gern an den Rändern!';
      }
      if (t.contains('typ') || t.contains('string') || t.contains('variable')) {
        return 'Quak! Prüfe, welche Typen die Variablen zur Laufzeit haben. Automatische Typkonvertierung kann tückisch sein!';
      }
      if (t.contains('git') || t.contains('flow') || t.contains('branch')) {
        return 'Quak! Visualisiere den Git-Graphen: Wo steht der HEAD, und wohin zeigt der Feature-Branch wirklich?';
      }
    }

    final hash = raetselId.codeUnits.fold(0, (a, b) => a + b);
    final index = hash.abs() % sprueche.length;
    return sprueche[index];
  }
}
