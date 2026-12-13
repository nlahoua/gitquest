// GP-DATA-04: Lokale A/B-Flags mit STICKIGER Zuordnung auf dem Geraet.
//
// Ein A/B-Test braucht: eine stabile Zuordnung (derselbe Spieler sieht
// immer dieselbe Variante) und keine Server-Abhaengigkeit. Beides leistet
// dieses Modul — Flutter-frei, deterministisch, ohne Netz.
//
// Die Zuordnung ist STICKIG: einmal gezogen, bleibt sie. Sie wird aus einer
// stabilen Geraete-Kennung und der Flag-Kennung abgeleitet, nicht aus Zufall
// bei jedem Aufruf. So kann der Spieler nicht mitten im Test die Variante
// wechseln, indem er die App neu startet.
//
// WARUM LOKAL UND OHNE TELEMETRIE:
// Es gibt kein Backend (GP-DATA-01/02 sind extern blockiert). Diese Flags
// steuern nur, was der Spieler SIEHT — sie senden nichts. Die Auswertung
// waere ein eigener, spaeterer Schritt.

/// Eine Variante eines Experiments.
class AbVariante {
  final String id;
  final String beschreibung;
  const AbVariante(this.id, this.beschreibung);
}

/// Ein Experiment: Kennung + die moeglichen Varianten (meist zwei).
class AbExperiment {
  final String id;
  final String frage;
  final List<AbVariante> varianten;

  const AbExperiment({
    required this.id,
    required this.frage,
    required this.varianten,
  });
}

/// Die A/B-Zuordnung: stickig, aus der Geraete-Kennung abgeleitet.
class AbZuordnung {
  final String geraeteKennung;

  /// Bereits gezogene Varianten (Flag-ID -> Varianten-ID). Das ist der
  /// stickige Speicher; er wird serialisiert und wiederhergestellt.
  final Map<String, String> _gewaehlt;

  AbZuordnung(this.geraeteKennung, [Map<String, String>? bereits])
      : _gewaehlt = {...?bereits};

  /// Die Variante fuer ein Experiment — deterministisch UND stickig.
  /// Ein bereits gezogenes Ergebnis wird NIE ueberschrieben.
  String varianteFuer(AbExperiment e) {
    if (e.varianten.isEmpty) return '';
    final gespeichert = _gewaehlt[e.id];
    if (gespeichert != null) return gespeichert;
    final gewaehlt = e.varianten[_index(e)].id;
    _gewaehlt[e.id] = gewaehlt;
    return gewaehlt;
  }

  /// Der 0-basierte Index in [e.varianten].
  int _index(AbExperiment e) {
    final h = _hash('$geraeteKennung:${e.id}');
    return h % e.varianten.length;
  }

  /// Alle Zuordnungen — fuer die Serialisierung.
  Map<String, String> get zuordnungen => {..._gewaehlt};

  /// Ein stabiler Hash (Fowler/Noll). Kein Zufall: dieselbe Kennung ergibt
  /// immer denselben Wert — das ist die Voraussetzung fuer stickig.
  static int _hash(String s) {
    var h = 2166136261;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 16777619) & 0x7fffffff;
    }
    return h;
  }
}

/// Der Katalog der Experimente. Bewusst klein und inhaltlich: jedes
/// Experiment aendert eine FRAGE, die wirklich offen ist.
class AbKatalog {
  static const AbExperiment einstiegHinweis = AbExperiment(
    id: 'einstieg-hinweis',
    frage: 'Wo zeigt der Einstieg den ersten Hinweis?',
    varianten: [
      AbVariante('kopf', 'Hinweis oben in der Kopfzeile'),
      AbVariante('karte', 'Hinweis als Karte im Feed'),
    ],
  );

  static const AbExperiment paywallText = AbExperiment(
    id: 'paywall-text',
    frage: 'Formuliert der Paywall den Nutzen oder die Funktion?',
    varianten: [
      AbVariante('nutzen', 'Text nennt den Nutzen fuer den Spieler'),
      AbVariante('funktion', 'Text nennt die Funktion sachlich'),
    ],
  );

  static const List<AbExperiment> alle = [einstiegHinweis, paywallText];

  static AbExperiment? nachId(String id) {
    for (final e in alle) {
      if (e.id == id) return e;
    }
    return null;
  }
}
