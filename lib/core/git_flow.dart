// GF-01: Das Git-Flow-Modell im Kern — reine Werteklassen, kein Flutter.
//
// WARUM ES DIESE DATEI GIBT
//   Der Versionsverlauf zeigte bisher einen einzigen Pipeline-Lauf und einen
//   dekorierten "GitTree" aus Zaehlern (merges/reverted). Git Flow ist aber
//   ein VERLAUF: main, develop, feature/*, release/* und hotfix/* entstehen
//   aus dem, was im Spiel WIRKLICH passiert ist. Dieser Kern baut aus einem
//   Ereignisprotokoll ([GitFlowEreignis]) einen deterministischen Graphen
//   ([GitFlowGraph]) — dieselbe Eingabe ergibt dieselben Hashes (SIM-01).
//
// REINER KERN: keine Flutter-Imports, kein `Random`, kein `DateTime.now()`.
// Hashes sind FNV-1a (wie der alte GitTree._hash) — stabil, kein Zufall.

import 'code_raetsel.dart';

/// Die fuenf Zweig-Arten von Git Flow (GF-01, Abschnitt 6).
enum ZweigArt { main, develop, feature, release, hotfix }

/// Die Art eines Commits: normaler Commit, Merge oder Tag.
enum CommitArt { commit, merge, tag }

/// Eine SemVer-Version (GF-03): Major, Minor, Patch.
class Version {
  final int major;
  final int minor;
  final int patch;

  /// Der Kurz-Hash des Tag-Commits auf main.
  final String commit;

  /// Der Spieltag, an dem der Tag gesetzt wurde.
  final int tag;

  const Version(
    this.major,
    this.minor,
    this.patch, {
    this.commit = '',
    this.tag = 0,
  });

  /// Die ausgeschriebene Version, z. B. `v1.2.0`.
  String get bezeichnung => 'v$major.$minor.$patch';

  /// GF-03: Das naechste Kunden-Release. Vom Platzhalter v0.1.0 springt das
  /// erste Release auf v1.0.0 (Minor +1); danach erhoeht ein Release den
  /// Minor und setzt den Patch auf 0.
  Version naechstesRelease() {
    if (major == 0) return const Version(1, 0, 0);
    return Version(major, minor + 1, 0);
  }

  /// GF-03: Der Hotfix, der auf DIESER Version ansetzt — Patch +1.
  /// Ein Hotfix auf v1.2.0 heisst hotfix/1.2.1.
  Version naechsterHotfix() => Version(major, minor, patch + 1);

  @override
  bool operator ==(Object other) =>
      other is Version &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => bezeichnung;
}

/// Ein Zweig im Git-Flow-Graphen (GF-01).
class Zweig {
  final String name;
  final ZweigArt art;

  /// Der Name des Zweigs, von dem er abzweigt (null bei main).
  final String? ursprung;

  /// Der Spieltag, an dem der Zweig erstellt wurde.
  final int tagErstellt;

  /// Der Spieltag, an dem der Zweig gemergt wurde (null = noch offen).
  final int? tagGemergt;

  /// Die Zweige, in die er gemergt wurde (feature -> develop, hotfix ->
  /// main + develop, release -> main + develop).
  final List<String> ziele;

  const Zweig({
    required this.name,
    required this.art,
    this.ursprung,
    required this.tagErstellt,
    this.tagGemergt,
    this.ziele = const [],
  });
}

/// Ein Commit im Graphen (GF-01).
class Commit {
  /// Der stabile Kurz-Hash (7 Zeichen, FNV-1a).
  final String hash;

  /// Der Spieltag des Commits.
  final int spieltag;

  /// Der Zweig, auf dem der Commit liegt.
  final String zweig;

  final CommitArt art;
  final String titel;

  /// Die Hashes der Eltern-Commits (leer = Wurzel).
  final List<String> eltern;

  /// Bezug auf die Buchung im Hauptbuch (z. B. "Merge: Auth-Flow") — null,
  /// wenn der Commit keine Geldwirkung hat.
  final String? buchung;

  const Commit({
    required this.hash,
    required this.spieltag,
    required this.zweig,
    required this.art,
    required this.titel,
    this.eltern = const [],
    this.buchung,
  });
}

/// Ein Eintrag im Ereignisprotokoll (GF-02).
///
/// Entsteht aus einem verarbeiteten [RepoSignal] (Spieler-Ereignis) oder aus
/// einer Git-Flow-Aktion des Spielers (GF-07). Reine Daten — die Engine legt
/// sie in `repoVerlauf` ab, `GitFlow.aus` baut daraus den Graphen.
enum GitFlowEreignisArt {
  /// Projektstart: main mit Tag v0.1.0, develop zweigt ab.
  start,

  /// Ein PR wurde gemergt: feature/<slug> zweigt von develop ab, 1–3 Commits
  /// je Groesse (S/M/L), Merge zurueck nach develop.
  feature,

  /// Refactoring: Commit "refactor: …" auf develop.
  refactoring,

  /// Ein Release-Branch wurde erstellt (Feature-Freeze).
  releaseErstellt,

  /// Ein Bug wurde waehrend der Release-Phase behoben: "fix: …" auf release/*.
  fix,

  /// Release abgeschlossen: release/* -> main mit Tag, Rueck-Merge nach
  /// develop (Minor +1).
  release,

  /// Rueckruf/Revert: hotfix/* zweigt vom letzten Tag auf main ab.
  revert,

  /// Hotfix abgeschlossen: hotfix -> main mit Tag (Patch +1), Rueck-Merge.
  hotfix,

  /// CI rot: roter Lauf am letzten Commit des betroffenen Zweigs.
  ciRed,
}

class GitFlowEreignis {
  final int tag;
  final GitFlowEreignisArt art;
  final String titel;

  /// S/M/L als 1..3 — bestimmt die Commit-Anzahl eines Features.
  final int size;

  /// Bezug auf die Buchung (z. B. "Merge: Auth-Flow"); null = kein Geldfluss.
  final String? buchung;

  const GitFlowEreignis(this.tag, this.art, this.titel, this.size,
      {this.buchung});

  /// GF-02: Als JSON-taugliche Map (fuer den Spielstand).
  Map<String, Object?> toJson() => {
        'tag': tag,
        'art': art.name,
        'titel': titel,
        'size': size,
        if (buchung != null) 'buchung': buchung,
      };

  /// GF-02: Aus einer Map. Robust: unbekannte Art -> null.
  static GitFlowEreignis? fromJson(Map<String, Object?> json) {
    final artName = json['art'];
    if (artName is! String) return null;
    GitFlowEreignisArt? art;
    for (final a in GitFlowEreignisArt.values) {
      if (a.name == artName) art = a;
    }
    if (art == null) return null;
    final tag = json['tag'] is num ? (json['tag'] as num).toInt() : 0;
    final size = json['size'] is num ? (json['size'] as num).toInt() : 1;
    final titel = json['titel'] is String ? json['titel'] as String : '';
    final buchung =
        json['buchung'] is String ? json['buchung'] as String : null;
    return GitFlowEreignis(tag, art, titel, size, buchung: buchung);
  }
}

/// Der fertige Git-Flow-Graph (GF-01).
class GitFlowGraph {
  final List<Zweig> zweige;
  final List<Commit> commits;

  /// Die Tags auf main, in Reihenfolge (v0.1.0, v1.0.0, …).
  final List<Version> versionen;

  /// Der aktuelle Stand: die zuletzt getaggte Version auf main.
  final Version kopf;

  const GitFlowGraph({
    required this.zweige,
    required this.commits,
    required this.versionen,
    required this.kopf,
  });
}

/// GF-07: Die vier Git-Flow-Aktionen des Spielers (Branches-Untertab).
enum GitFlowAktion {
  releaseErstellen,
  releaseAbschliessen,
  hotfixStarten,
  hotfixAbschliessen
}

/// GF-04: Ein Pipeline-Lauf — echte laufende Nummer, Zweig und Commit-Hash.
class PipelineLauf {
  /// Laufende Nummer (1-basiert, aeltester Lauf = 1).
  final int nummer;
  final String zweig;
  final String commit;

  /// Die rot gewordene Stufe (Build/Test/Analyse/Deploy) — null = gruen.
  final String? roteStufe;

  const PipelineLauf({
    required this.nummer,
    required this.zweig,
    required this.commit,
    this.roteStufe,
  });

  /// Deploy laeuft nur fuer main (Produktion) und release/* (Staging).
  bool get deploy => zweig == 'main' || zweig.startsWith('release/');
}

/// Baut aus einem Ereignisprotokoll den Git-Flow-Graphen (GF-01/GF-02/GF-03).
///
/// Verbindliche Regeln (GF-03):
///   * main traegt nur Tags; feature/* mündet nur in develop.
///   * release/* zweigt nur von develop ab; hotfix/* nur von main.
///   * Release erhoeht Minor, Hotfix erhoeht Patch auf der Version, auf der
///     er ansetzt.
abstract final class GitFlow {
  /// FNV-1a (32 Bit) — derselbe stabile Hash wie der alte `GitTree._hash`.
  static String _hash(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h = (h ^ c) * 0x01000193 & 0xffffffff;
    }
    return h.toRadixString(16).padLeft(8, '0').substring(0, 7);
  }

  /// Macht aus einem Titel einen Zweig-Slug: klein, Umlaute aufgeloest,
  /// alles ausser [a-z0-9] wird zum Bindestrich.
  static String slug(String titel) {
    var t = titel.toLowerCase();
    t = t
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll('ß', 'ss');
    final buf = StringBuffer();
    for (final r in t.runes) {
      final c = String.fromCharCode(r);
      buf.write(RegExp(r'[a-z0-9]').hasMatch(c) ? c : '-');
    }
    return buf
        .toString()
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }

  /// GF-04: Die letzten fuenf Pipeline-Laeufe mit laufender Nummer, Zweig
  /// und Commit-Hash. Ein `ciRed` faerbt den Lauf des betroffenen Zweigs rot;
  /// main bleibt gruen (Produktion faellt nicht wegen eines Features aus).
  static List<PipelineLauf> pipelineLaeufe(GitFlowGraph graph) {
    final commits = graph.commits.reversed.toList();
    final laeufe = <PipelineLauf>[];
    final roteZweige = <String>{};
    // Ein ciRed-Commit markiert den Zweig rot.
    for (final c in graph.commits) {
      if (c.titel.startsWith('CI rot:')) {
        roteZweige.add(c.zweig);
      }
    }
    for (final c in commits) {
      final zweig = c.zweig;
      final rot = roteZweige.contains(zweig) && zweig != 'main';
      laeufe.add(PipelineLauf(
        nummer: laeufe.length + 1,
        zweig: zweig,
        commit: c.hash,
        roteStufe: rot ? 'Analyse' : null,
      ));
      if (laeufe.length == 5) break;
    }
    return laeufe;
  }

  /// GF-07: Bewertet, ob eine Git-Flow-Aktion des Spielers erlaubt ist.
  ///
  /// Die Regeln folgen Git Flow: ein Release-Branch nur von develop (nicht,
  /// wenn schon einer offen ist); ein Hotfix nur bei einem Produktionsvorfall
  /// ([reverted] > 0) und keinem bereits offenen Hotfix. Kein Knopf bringt
  /// ein feature/* direkt nach main.
  static bool aktionErlaubt(GitFlowGraph graph, GitFlowAktion aktion,
      {int reverted = 0}) {
    final offenesRelease = graph.zweige
        .any((z) => z.art == ZweigArt.release && z.tagGemergt == null);
    final offenerHotfix = graph.zweige
        .any((z) => z.art == ZweigArt.hotfix && z.tagGemergt == null);
    switch (aktion) {
      case GitFlowAktion.releaseErstellen:
        // develop hat neue Features und es ist kein Release offen.
        return graph.zweige.any((z) => z.art == ZweigArt.feature) &&
            !offenesRelease;
      case GitFlowAktion.releaseAbschliessen:
        return offenesRelease;
      case GitFlowAktion.hotfixStarten:
        // Nur bei offenem Produktionsvorfall (ein revert-Ereignis) und
        // keinem bereits offenen Hotfix.
        return reverted > 0 && !offenerHotfix;
      case GitFlowAktion.hotfixAbschliessen:
        return offenerHotfix;
    }
  }

  /// AUF-08: Erzeugt eine passende Git-Aufgabe aus der aktuellen Lage des Graphen.
  /// Wenn ein Release-Branch offen ist, entsteht eine Ordnen-Aufgabe mit den
  /// Befehlen zum Abschließen des genauen Branches (z. B. 'release/1.0').
  static CodeRaetsel? aufgabeAusLage(GitFlowGraph graph) {
    // 1. Suche nach offenem Release-Branch
    final offeneReleases = graph.zweige
        .where((z) => z.art == ZweigArt.release && z.tagGemergt == null)
        .toList();

    if (offeneReleases.isNotEmpty) {
      final releaseZweig = offeneReleases.last;
      final name = releaseZweig.name;
      final vName = name.replaceFirst('release/', '');
      final tagStr = vName.startsWith('v') ? vName : 'v$vName';

      final ungeordnet = [
        'git tag -a $tagStr',
        'git checkout main',
        'git branch -d $name',
        'git merge --no-ff $name',
        'git checkout develop',
      ];
      final richtigeReihenfolge = [1, 3, 0, 4, 2];

      return CodeRaetsel.ordnen(
        id: 'GIT-REL-${GitFlow.slug(name).toUpperCase()}',
        sprache: RaetselSprache.git,
        stufe: 2,
        thema: 'Git Flow',
        frage:
            'Bringe die Git-Befehle in die richtige Reihenfolge, um den Branch „$name“ abzuschließen:',
        ungeordneteZeilen: ungeordnet,
        richtigeReihenfolge: richtigeReihenfolge,
        erklaerung:
            'Git Flow schließt ein Release ab, indem der Branch „$name“ nach main gemergt, mit einem Tag ($tagStr) versehen, nach develop zurückgemergt und danach gelöscht wird.',
        herkunft: name,
        wirkung: 'Release $name vorbereitet',
      );
    }

    // 2. Suche nach offenem Hotfix-Branch
    final offeneHotfixes = graph.zweige
        .where((z) => z.art == ZweigArt.hotfix && z.tagGemergt == null)
        .toList();

    if (offeneHotfixes.isNotEmpty) {
      final hotfixZweig = offeneHotfixes.last;
      final name = hotfixZweig.name;
      final vName = name.replaceFirst('hotfix/', '');
      final tagStr = vName.startsWith('v') ? vName : 'v$vName';

      final ungeordnet = [
        'git tag -a $tagStr',
        'git checkout main',
        'git branch -d $name',
        'git merge --no-ff $name',
        'git checkout develop',
      ];
      final richtigeReihenfolge = [1, 3, 0, 4, 2];

      return CodeRaetsel.ordnen(
        id: 'GIT-HOT-${GitFlow.slug(name).toUpperCase()}',
        sprache: RaetselSprache.git,
        stufe: 2,
        thema: 'Git Flow',
        frage:
            'Bringe die Git-Befehle in die richtige Reihenfolge, um den Hotfix „$name“ abzuschließen:',
        ungeordneteZeilen: ungeordnet,
        richtigeReihenfolge: richtigeReihenfolge,
        erklaerung:
            'Ein Hotfix „$name“ wird nach main gemergt, getaggt ($tagStr), nach develop zurückgemergt und dann aufgeräumt.',
        herkunft: name,
        wirkung: 'Hotfix $name eingespielt',
      );
    }

    return null;
  }

  /// Baut den Graphen deterministisch aus dem Verlauf.
  static GitFlowGraph aus(List<GitFlowEreignis> verlauf) =>
      _GitFlowBuilder().baue(verlauf);

  /// GF-02: Ersatzverlauf fuer alte Spielstaende ohne [repoVerlauf].
  ///
  /// Bisher baute der Versionsverlauf aus den Zaehlern `merges` und
  /// `reverted` (alle drei Merges ein Release, je Revert ein Hotfix). Ein
  /// alter Stand hat keinen Verlauf — dieser Ersatz rekonstruiert ihn aus
  /// genau diesen Zaehlern, damit der Graph beim Laden nicht leer ist.
  static List<GitFlowEreignis> ersatzVerlauf({
    required int merges,
    required int reverted,
  }) {
    final verlauf = <GitFlowEreignis>[];
    const mergesProRelease = 3;
    var tag = 1;
    for (var i = 0; i < merges; i++) {
      verlauf.add(GitFlowEreignis(
          tag, GitFlowEreignisArt.feature, 'Feature ${i + 1}', 2));
      tag += 2;
      // Alle mergesProRelease Merges ein Release abschliessen.
      if ((i + 1) % mergesProRelease == 0) {
        verlauf.add(GitFlowEreignis(
            tag, GitFlowEreignisArt.release, 'Release ${(i + 1) ~/ 3}', 1));
        tag += 1;
      }
    }
    // Je Revert ein Hotfix, der an den letzten Tag ansetzt und abgeschlossen
    // wird — so wie der alte GitTree je Revert einen Hotfix-Ast trug.
    for (var r = 0; r < reverted; r++) {
      verlauf
          .add(GitFlowEreignis(tag, GitFlowEreignisArt.revert, 'Rueckruf', 1));
      tag += 1;
      verlauf.add(GitFlowEreignis(tag, GitFlowEreignisArt.hotfix, 'Hotfix', 1));
      tag += 1;
    }
    return verlauf;
  }
}

/// Interne Zustandsmaschine: haelt HEAD je Zweig und die Tag-Version.
class _GitFlowBuilder {
  final List<Zweig> zweige = [];
  final List<Commit> commits = [];
  final List<Version> versionen = [];
  final Map<String, String> _head = {};
  final Map<String, int> _zaehler = {};

  /// Die zuletzt getaggte Version auf main (Start v0.1.0).
  late Version _version;

  /// Das offene Release (release/*-Zweig), falls vorhanden.
  String? _offenesRelease;

  GitFlowGraph baue(List<GitFlowEreignis> verlauf) {
    // Projektstart: main mit Tag v0.1.0, develop zweigt von main ab.
    _version = const Version(0, 1, 0);
    final mainHash = _commit(0, 'main', CommitArt.tag, 'v0.1.0', const []);
    versionen.add(_versionWith(mainHash, 0));
    zweige.add(const Zweig(name: 'main', art: ZweigArt.main, tagErstellt: 0));
    // develop teilt den Start-Commit mit main.
    _head['develop'] = mainHash;
    zweige.add(const Zweig(
      name: 'develop',
      art: ZweigArt.develop,
      ursprung: 'main',
      tagErstellt: 0,
    ));

    for (final e in verlauf) {
      switch (e.art) {
        case GitFlowEreignisArt.start:
          // Expliziter Start ist idempotent — der Grundzustand steht schon.
          break;
        case GitFlowEreignisArt.feature:
          _feature(e);
        case GitFlowEreignisArt.refactoring:
          _refactoring(e);
        case GitFlowEreignisArt.releaseErstellt:
          _releaseErstellen(e);
        case GitFlowEreignisArt.fix:
          _fix(e);
        case GitFlowEreignisArt.release:
          _releaseAbschliessen(e);
        case GitFlowEreignisArt.revert:
          _hotfixStarten(e);
        case GitFlowEreignisArt.hotfix:
          _hotfixAbschliessen(e);
        case GitFlowEreignisArt.ciRed:
          _ciRot(e);
      }
    }

    return GitFlowGraph(
      zweige: List.unmodifiable(zweige),
      commits: List.unmodifiable(commits),
      versionen: List.unmodifiable(versionen),
      kopf: versionen.last,
    );
  }

  Version _versionWith(String commit, int tag) =>
      Version(_version.major, _version.minor, _version.patch,
          commit: commit, tag: tag);

  /// Legt einen Commit auf [zweig] an und fuehrt dessen HEAD fort.
  String _commit(
      int tag, String zweig, CommitArt art, String titel, List<String> eltern) {
    final n = _zaehler[zweig] ?? 0;
    _zaehler[zweig] = n + 1;
    final hash = GitFlow._hash('$zweig#$n#$tag#$titel');
    commits.add(Commit(
      hash: hash,
      spieltag: tag,
      zweig: zweig,
      art: art,
      titel: titel,
      eltern: eltern,
    ));
    _head[zweig] = hash;
    return hash;
  }

  /// Erstellt einen Zweig, der von [von] abzweigt (teilt dessen HEAD).
  void _verzweige(String name, ZweigArt art, String von, int tag) {
    _head[name] = _head[von]!;
    zweige.add(Zweig(
      name: name,
      art: art,
      ursprung: von,
      tagErstellt: tag,
    ));
  }

  /// Mergt [von] in [nach] und markiert den Ziel-Zweig im Quell-Zweig.
  void _merge(String von, String nach, int tag, String titel) {
    _commit(tag, nach, CommitArt.merge, titel, [_head[von]!, _head[nach]!]);
    final idx = zweige.indexWhere((z) => z.name == von);
    if (idx >= 0) {
      final alt = zweige[idx];
      zweige[idx] = Zweig(
        name: alt.name,
        art: alt.art,
        ursprung: alt.ursprung,
        tagErstellt: alt.tagErstellt,
        tagGemergt: tag,
        ziele: [...alt.ziele, nach],
      );
    }
  }

  void _feature(GitFlowEreignis e) {
    final name = 'feature/${GitFlow.slug(e.titel)}';
    _verzweige(name, ZweigArt.feature, 'develop', e.tag);
    // 1 bis 3 Commits je Groesse (S/M/L), danach Merge zurueck nach develop.
    final anzahl = e.size.clamp(1, 3);
    for (var i = 0; i < anzahl; i++) {
      _commit(e.tag, name, CommitArt.commit, '${e.titel} (${i + 1}/$anzahl)',
          [_head[name]!]);
    }
    _merge(name, 'develop', e.tag, 'Merge $name nach develop');
  }

  void _refactoring(GitFlowEreignis e) {
    _commit(e.tag, 'develop', CommitArt.commit, 'refactor: ${e.titel}',
        [_head['develop']!]);
  }

  void _releaseErstellen(GitFlowEreignis e) {
    if (_offenesRelease != null) return; // schon ein Release offen
    final v = _version.naechstesRelease();
    final name = 'release/${v.major}.${v.minor}';
    _verzweige(name, ZweigArt.release, 'develop', e.tag);
    _offenesRelease = name;
  }

  void _fix(GitFlowEreignis e) {
    final ziel = _offenesRelease ?? 'develop';
    _commit(e.tag, ziel, CommitArt.commit, 'fix: ${e.titel}', [_head[ziel]!]);
  }

  void _releaseAbschliessen(GitFlowEreignis e) {
    final name = _offenesRelease ?? 'release/1.0';
    // Fallback: ohne explizit erstellten Release-Branch wird einer angelegt.
    if (_offenesRelease == null) {
      _verzweige(name, ZweigArt.release, 'develop', e.tag);
      _offenesRelease = name;
    }
    _merge(name, 'main', e.tag, 'Merge $name nach main');
    _version = _version.naechstesRelease();
    final tagHash = _commit(
        e.tag, 'main', CommitArt.tag, _version.bezeichnung, [_head['main']!]);
    versionen.add(_versionWith(tagHash, e.tag));
    _merge(name, 'develop', e.tag, 'Merge $name zurueck nach develop');
    _offenesRelease = null;
  }

  void _hotfixStarten(GitFlowEreignis e) {
    final v = _version.naechsterHotfix();
    final name = 'hotfix/${v.major}.${v.minor}.${v.patch}';
    _verzweige(name, ZweigArt.hotfix, 'main', e.tag);
    // Der Hotfix traegt mindestens einen Fix-Commit (die eigentliche Arbeit).
    _commit(e.tag, name, CommitArt.commit, 'fix: ${e.titel}', [_head[name]!]);
  }

  void _hotfixAbschliessen(GitFlowEreignis e) {
    // Der juengste offene Hotfix wird geschlossen.
    final offene = zweige
        .where((z) => z.art == ZweigArt.hotfix && z.tagGemergt == null)
        .toList();
    final name = offene.isNotEmpty ? offene.last.name : 'hotfix/1.0.1';
    if (offene.isEmpty) {
      _verzweige(name, ZweigArt.hotfix, 'main', e.tag);
      _commit(e.tag, name, CommitArt.commit, 'fix: ${e.titel}', [_head[name]!]);
    }
    _merge(name, 'main', e.tag, 'Merge $name nach main');
    _version = _version.naechsterHotfix();
    final tagHash = _commit(
        e.tag, 'main', CommitArt.tag, _version.bezeichnung, [_head['main']!]);
    versionen.add(_versionWith(tagHash, e.tag));
    // Rueck-Merge: ins offene Release, sonst nach develop (GF-03).
    _merge(name, _offenesRelease ?? 'develop', e.tag, 'Merge $name zurueck');
  }

  void _ciRot(GitFlowEreignis e) {
    final ziel = _offenesRelease ?? 'develop';
    _commit(
        e.tag, ziel, CommitArt.commit, 'CI rot: ${e.titel}', [_head[ziel]!]);
  }
}
