// Farbwahl fuer Wirkungs-Chips — REINES Dart, keine Flutter-Abhaengigkeit.
//
// Der Entscheidungs-Screen faerbt jede Wirkung ein: gruen = gut fuer den
// Spieler, rot = schlecht. Bei den meisten Werten ist "positiv = gut"
// (Kapital, Qualitaet, Ruf). Bei den Last-Werten dreht es sich um: mehr
// Bugs, mehr Tage und mehr Tech-Debt sind SCHLECHT.
//
// Die Farbwahl lag frueher tief in `entscheidung_skin.dart` und war damit
// nicht ohne den (hier defekten) Flutter-Test-Host pruefbar. Sie ist hier
// als reine Funktion herausgezogen; das Widget konsumiert nur noch.

/// Wirkungen, deren POSITIVER Wert schlecht ist (Last-Werte). Alles andere
/// ist Nutzen: positiver Wert = gut.
enum Wirkungsart {
  /// Mehr Geld, mehr Qualitaet, mehr Ruf = gut.
  nutzen,

  /// Mehr Bugs, mehr Tage, mehr Tech-Debt = schlecht.
  last,
}

/// True, wenn ein positiver [wert] fuer den Spieler gut ist.
///
/// Genau die Zusage des Chips: Nutzen positiv = gut; Last positiv =
/// schlecht (und damit negativ = Tilgung/Abbau = gut).
bool wirkungIstGut(Wirkungsart art, double wert) {
  if (wert == 0) return true; // neutral, wird ohnehin nicht gezeigt
  final positivIstGut = art == Wirkungsart.nutzen;
  return wert > 0 ? positivIstGut : !positivIstGut;
}
