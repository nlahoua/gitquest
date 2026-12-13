// Spiel-Dynamik: Mechaniken, die Druck und Wettbewerb erzeugen.
//
// REINES Dart (keine Flutter-Abhaengigkeit) — headless testbar per dart run.
//
// Diese Datei buendelt vier Hebel, die aus dem Verlauf ein SPIEL machen:
//   12. Entscheidungen mit Deadline (Countdown, sonst Default/Zufall)
//   13. Rivalen-Firma / Bestenliste (deterministische Gegnerkurve)
//   14. Ereignis-Ticker mit Vorwarnung ("noch 3 Tage")
//   15. Freischalt-Pfad (Meta-Loop, lokal persistiert)
//   16. Repo-Bezug-Adapter (injizierbar, kein Netzwerk/Token im Kern)

import 'dart:math';

// ---------------------------------------------------------------------------
// 12. Entscheidungen mit Deadline
// ---------------------------------------------------------------------------

/// Eine Entscheidung mit Frist: wird sie nicht bis [fristTag] beantwortet,
/// greift die Option [defaultOptionId] (der Zufall/Default entscheidet).
class FristEntscheidung {
  final String id;
  final int gestelltTag;
  final int fristTag;
  final String defaultOptionId;
  const FristEntscheidung({
    required this.id,
    required this.gestelltTag,
    required this.fristTag,
    required this.defaultOptionId,
  });

  /// Verbleibende Tage bis zur Frist (0 = heute letzte Chance).
  int restTage(int heute) => max(0, fristTag - heute);

  /// Ist die Frist ueberschritten? Dann entscheidet der Default.
  bool abgelaufen(int heute) => heute > fristTag;

  /// Warnstufe fuer die Anzeige: true, wenn es eng wird.
  bool dringend(int heute) => restTage(heute) <= 1;
}

/// Verwaltet offene Frist-Entscheidungen und wendet den Default an, wenn
/// die Frist verstreicht (deterministisch, KEIN Zufall — der Default ist
/// die ehrliche „Nicht-Entscheidung").
class EntscheidungsFristen {
  final List<FristEntscheidung> _offen = [];

  List<FristEntscheidung> get offen => List.unmodifiable(_offen);

  void stelle(FristEntscheidung e) => _offen.add(e);

  /// Beantwortet eine Entscheidung (entfernt sie aus der offenen Liste).
  bool beantworte(String id) {
    final vorher = _offen.length;
    _offen.removeWhere((e) => e.id == id);
    return _offen.length != vorher;
  }

  /// Die Entscheidungen, deren Frist heute abgelaufen ist, samt Default.
  List<FristEntscheidung> heuteAbgelaufen(int heute) => [
        for (final e in _offen)
          if (e.abgelaufen(heute)) e
      ];
}

// ---------------------------------------------------------------------------
// 13. Rivalen-Firma / Bestenliste
// ---------------------------------------------------------------------------

/// Eine feste, deterministische Gegner-Strategie: waechst jeden Tag um
/// [wachstumProTag] und nimmt denselben Startwert wie der Spieler.
class Rivale {
  final String name;
  final double startKapital;
  final double wachstumProTag;
  const Rivale({
    required this.name,
    required this.startKapital,
    required this.wachstumProTag,
  });

  /// Kapitalstand des Rivalen an Tag [tag].
  double kapitalAn(int tag) => startKapital + wachstumProTag * max(0, tag);

  /// Verlauf bis [bisTag] — fuer die Vergleichskurve.
  List<({int tag, double wert})> verlauf(int bisTag) =>
      [for (int t = 0; t <= bisTag; t++) (tag: t, wert: kapitalAn(t))];
}

/// Platzierung im Vergleich Spieler vs. Rivale.
class Bestenliste {
  final int platz; // 1 = vorne
  final double rueckstand; // negativ = hinten
  const Bestenliste(this.platz, this.rueckstand);

  static Bestenliste vergleiche({
    required double spieler,
    required Rivale rivale,
    required int tag,
  }) {
    final r = rivale.kapitalAn(tag);
    final diff = spieler - r;
    return Bestenliste(diff >= 0 ? 1 : 2, diff);
  }
}

// ---------------------------------------------------------------------------
// 14. Ereignis-Ticker mit Vorwarnung
// ---------------------------------------------------------------------------

/// Ein angekuendigtes Ereignis mit Vorlauf: „Grosskunde springt ab, noch
/// 3 Tage" — es erzeugt SPANNUNG vor dem Klick.
class Vorwarnung {
  final String titel;
  final String beschreibung;
  final int ausloeseTag;
  final int warnungAbTag;
  const Vorwarnung({
    required this.titel,
    required this.beschreibung,
    required this.ausloeseTag,
    required this.warnungAbTag,
  });

  /// Ist heute die Warnung aktiv (aber noch nicht ausgeloest)?
  bool warnt(int heute) => heute >= warnungAbTag && heute < ausloeseTag;

  /// Tage bis zum Ausloesen.
  int tageBis(int heute) => max(0, ausloeseTag - heute);

  /// Der Ticker-Text fuer heute (leer, wenn nichts ansteht).
  String? tickerText(int heute) =>
      warnt(heute) ? '$beschreibung — noch ${tageBis(heute)} Tage' : null;
}

// ---------------------------------------------------------------------------
// 15. Freischalt-Pfad (Meta-Loop)
// ---------------------------------------------------------------------------

/// Ein dauerhaftes Upgrade, das den naechsten Lauf veraendert.
class Freischaltung {
  final String id;
  final String titel;
  final String beschreibung;
  final int kostenPunkte;
  const Freischaltung({
    required this.id,
    required this.titel,
    required this.beschreibung,
    required this.kostenPunkte,
  });
}

/// Der Stand des Meta-Loops: gesammelte Punkte und freigeschaltete Upgrades.
/// Bewusst als reine Daten + eine [PersistenzSchnittstelle] — die konkrete
/// Ablage (z.B. SharedPreferences) wird injiziert, damit der Kern headless
/// testbar bleibt.
class MetaLoop {
  final PersistenzSchnittstelle speicher;
  int _punkte;
  final Set<String> _freigeschaltet;

  MetaLoop(this.speicher, {int? punkte, Set<String>? freigeschaltet})
      : _punkte = punkte ?? _lesePunkte(speicher),
        _freigeschaltet = freigeschaltet != null
            ? {...freigeschaltet}
            : _leseFreigeschaltet(speicher);

  static int _lesePunkte(PersistenzSchnittstelle speicher) {
    final daten = speicher.lese();
    final p = daten?['punkte'];
    if (p is int) return p;
    if (p is num) return p.toInt();
    return 0;
  }

  static Set<String> _leseFreigeschaltet(PersistenzSchnittstelle speicher) {
    final daten = speicher.lese();
    final frei = daten?['frei'];
    if (frei is Iterable) {
      return {for (final e in frei) e.toString()};
    }
    return <String>{};
  }

  int get punkte => _punkte;
  Set<String> get freigeschaltet => Set.unmodifiable(_freigeschaltet);

  /// SPS-04: Berechnet die verdienten Meta-Punkte am Ende einer Partie
  /// anhand der Sterne (0..3), ob das Ergebnis im Plus lag und ob Insolvenz
  /// eintrat.
  static int punkteFuerAbschluss({
    required int sterne,
    required bool imPlus,
    required bool insolvent,
  }) {
    if (insolvent) return 5;
    final basis = 15 + sterne.clamp(0, 3) * 15 + (imPlus ? 15 : 0);
    return imPlus && basis < 30 ? 30 : basis;
  }

  /// Punkte aus einem abgeschlossenen Lauf gutschreiben (z.B. Score*100).
  void gutschreiben(int p) {
    _punkte += p;
    _sichern();
  }

  /// Ein Upgrade freischalten, wenn die Punkte reichen.
  bool schalteFrei(Freischaltung f) {
    if (_freigeschaltet.contains(f.id)) return false;
    if (_punkte < f.kostenPunkte) return false;
    _punkte -= f.kostenPunkte;
    _freigeschaltet.add(f.id);
    _sichern();
    return true;
  }

  bool istFrei(String id) => _freigeschaltet.contains(id);

  void _sichern() =>
      speicher.schreibe({'punkte': _punkte, 'frei': _freigeschaltet.toList()});

  /// Die dokumentierten Standard-Freischaltungen.
  static List<Freischaltung> standard() => const [
        Freischaltung(
          id: 'startkapital-plus',
          titel: 'Polster',
          beschreibung: '+2.000 € Startkapital im nächsten Lauf.',
          kostenPunkte: 30,
        ),
        Freischaltung(
          id: 'kein-altbug',
          titel: 'Aufräumer',
          beschreibung: 'Ein Alt-Bug weniger zu Beginn.',
          kostenPunkte: 50,
        ),
      ];
}

/// Minimale Persistenz-Abstraktion (injizierbar; headless umsetzbar).
abstract class PersistenzSchnittstelle {
  void schreibe(Map<String, Object?> daten);
  Map<String, Object?>? lese();
}

/// In-Memory-Implementierung fuer Tests (ARC-03: eindeutiger Name).
class DynamikSpeicherImSpeicher implements PersistenzSchnittstelle {
  Map<String, Object?>? _daten;
  @override
  void schreibe(Map<String, Object?> daten) => _daten = {...daten};
  @override
  Map<String, Object?>? lese() => _daten == null ? null : {..._daten!};
}

// ---------------------------------------------------------------------------
// 16. Repo-Bezug-Adapter
// ---------------------------------------------------------------------------

/// Ein einzelnes PR-Ereignis aus einem echten Repository.
class RepoPullRequest {
  final int nummer;
  final String titel;
  final int reviewKommentare;
  final int aenderungen;
  final bool merged;
  final bool reverted;
  const RepoPullRequest({
    required this.nummer,
    required this.titel,
    required this.reviewKommentare,
    required this.aenderungen,
    required this.merged,
    required this.reverted,
  });
}

/// Schnittstelle fuer eine PR-Quelle. Die konkrete Umsetzung (GitHub-API)
/// wird INJIZIERT — der Kern kennt kein Netzwerk und keinen Token.
abstract class RepoQuelle {
  /// Die letzten [limit] Pull Requests, neueste zuerst.
  List<RepoPullRequest> letztePrs({int limit = 50});
}

/// Uebersetzt PRs in Spielereignisse (deterministisch, offline testbar).
class RepoAdapter {
  final RepoQuelle quelle;
  const RepoAdapter(this.quelle);

  /// Das „Spieljahr": je PR ein Tag, abgeleitet aus echten PR-Daten.
  List<({int tag, RepoPullRequest pr})> spieljahr({int limit = 50}) {
    final prs = quelle.letztePrs(limit: limit);
    final alt = prs.reversed.toList();
    return [for (int i = 0; i < alt.length; i++) (tag: i + 1, pr: alt[i])];
  }

  /// Grobe Schwierigkeit eines PRs: viele Kommentare + grosse Diffs = harte
  /// Reviews. Deterministisch und nachvollziehbar.
  static int schwieriqkeit(RepoPullRequest pr) =>
      (pr.reviewKommentare * 2 + pr.aenderungen ~/ 100).clamp(0, 100);
}

/// Eine feste, offline nutzbare PR-Quelle (Fake) fuer Tests und Demo.
class FesteRepoQuelle implements RepoQuelle {
  final List<RepoPullRequest> _prs;
  const FesteRepoQuelle(this._prs);
  @override
  List<RepoPullRequest> letztePrs({int limit = 50}) =>
      _prs.take(limit).toList();
}
