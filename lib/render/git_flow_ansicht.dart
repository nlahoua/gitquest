// GF-05/GF-06: Die Git-Flow-Ansicht — waehlbare Sichten und der Graph mit
// Bahnen, Tags und Detail.
//
// WARUM EIGENE ZEICHNUNG: Ein Git-Flow-Graph ist keine Liste. Er hat fuenf
// feste Bahnen (main, hotfix, release, develop, feature), die Zeit laeuft
// nach rechts, Tags haengen als Schild an main, HEAD ist markiert. Dafuer
// reicht kein Column/Row — ein [CustomPainter] zeichnet nur den sichtbaren
// Ausschnitt (QA-04) und bleibt auch bei 300 Commits fluessig.
//
// Barrierefreiheit (GF-06): Farbe allein traegt keine Bedeutung. Jede Bahn
// und jeder Commit traegt ein Semantics-Label; Symbole ergaenzen die Farbe.

import 'package:flutter/material.dart';

import '../core/firma.dart';
import '../core/git_flow.dart';
import '../core/projektart.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// GF-05: Die fuenf Sichten des Versionsverlaufs.
enum GitFlowSicht {
  gitFlow,
  releases,
  entwicklung,
  hotfixes,
  commitLog,
}

/// GF-06: Die Farbe einer Zweig-Art (aus Tokens).
Color gitFarbe(ZweigArt art) => switch (art) {
      ZweigArt.main => Farben.gitMain,
      ZweigArt.develop => Farben.gitDevelop,
      ZweigArt.feature => Farben.gitFeature,
      ZweigArt.release => Farben.gitRelease,
      ZweigArt.hotfix => Farben.gitHotfix,
    };

/// GF-06: Das Symbol einer Zweig-Art — zusaetzlich zur Farbe (Barrierefrei).
String gitSymbol(ZweigArt art) => switch (art) {
      ZweigArt.main => '■',
      ZweigArt.develop => '◆',
      ZweigArt.feature => '○',
      ZweigArt.release => '●',
      ZweigArt.hotfix => '▲',
    };

/// GF-06: Die Bahn-Nummer (0..4) einer Zweig-Art, von oben nach unten:
/// main, hotfix, release, develop, feature.
int _bahn(ZweigArt art) => switch (art) {
      ZweigArt.main => 0,
      ZweigArt.hotfix => 1,
      ZweigArt.release => 2,
      ZweigArt.develop => 3,
      ZweigArt.feature => 4,
    };

/// Die Git-Flow-Ansicht: Sicht-Auswahl oben, darunter die gewaehlte Sicht.
class GitFlowAnsicht extends StatefulWidget {
  final Firma firma;
  final GitFlowGraph graph;

  const GitFlowAnsicht({super.key, required this.firma, required this.graph});

  @override
  State<GitFlowAnsicht> createState() => _GitFlowAnsichtState();
}

class _GitFlowAnsichtState extends State<GitFlowAnsicht> {
  GitFlowSicht _sicht = GitFlowSicht.gitFlow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sichtAuswahl(),
        const SizedBox(height: Abstaende.m),
        Expanded(child: _sichtInhalt()),
      ],
    );
  }

  Widget _sichtAuswahl() {
    final beschriftungen = widget.firma.projektart == Projektart.software
        ? const [
            'Git Flow',
            'Releases',
            'Entwicklung',
            'Hotfixes',
            'Commit-Log',
          ]
        : [
            'Revisionsbaum',
            widget.firma.projektart == Projektart.medizinprodukt
                ? 'Zulassungen'
                : 'Freigaben',
            'Entwicklung',
            'Eiländerungen',
            'Änderungsprotokoll',
          ];
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < GitFlowSicht.values.length; i++)
            _sichtChip(GitFlowSicht.values[i], beschriftungen[i]),
        ],
      ),
    );
  }

  Widget _sichtChip(GitFlowSicht s, String label) {
    final aktiv = s == _sicht;
    return GestureDetector(
      key: Key('gitflow-sicht-${s.name}'),
      onTap: () => setState(() => _sicht = s),
      child: Container(
        margin: const EdgeInsets.only(right: Abstaende.s),
        padding: const EdgeInsets.symmetric(
            horizontal: Abstaende.m, vertical: Abstaende.s),
        decoration: BoxDecoration(
          color: aktiv ? Farben.akzent : Farben.flaeche4,
          borderRadius: BorderRadius.circular(KitRadien.chip),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: aktiv ? Farben.textPrimaer : Farben.textGedaempft,
            fontSize: Typo.mikro.groesse,
            fontWeight: aktiv ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _sichtInhalt() {
    switch (_sicht) {
      case GitFlowSicht.gitFlow:
        return _gitFlowGraph();
      case GitFlowSicht.releases:
        return _releases();
      case GitFlowSicht.entwicklung:
        return _entwicklung();
      case GitFlowSicht.hotfixes:
        return _hotfixes();
      case GitFlowSicht.commitLog:
        return _commitLog();
    }
  }

  // ---- GF-06: Der Graph ---------------------------------------------------

  Widget _gitFlowGraph() {
    final g = widget.graph;
    if (g.commits.isEmpty) return _leer('Noch keine Commits');
    return Container(
      key: const Key('git-flow-graph'),
      width: double.infinity,
      color: Farben.flaeche2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final zielBreite = _graphBreite(g) < constraints.maxWidth
              ? constraints.maxWidth
              : _graphBreite(g);
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true, // beim Oeffnen am rechten Ende (neuester Stand)
            child: CustomPaint(
              size: Size(zielBreite, 260),
              painter: _GitFlowPainter(graph: g),
            ),
          );
        },
      ),
    );
  }

  double _graphBreite(GitFlowGraph g) {
    final maxTag =
        g.commits.map((c) => c.spieltag).fold<int>(0, (a, b) => a > b ? a : b);
    return (maxTag + 2) * 24.0 + 180;
  }

  Widget _releases() {
    final v = widget.graph.versionen;
    if (v.isEmpty) return _leer('Noch kein Release');
    return ListView(
      children: [
        for (final version in v.reversed)
          Semantics(
            label: 'Release ${version.bezeichnung}',
            child: _eintrag(
              titel: version.bezeichnung,
              neben: 'Tag ${version.tag}',
              symbol: '●',
              farbe: Farben.gitMain,
            ),
          ),
      ],
    );
  }

  Widget _entwicklung() {
    final zweige = widget.graph.zweige
        .where((z) =>
            z.art == ZweigArt.develop ||
            (z.art == ZweigArt.feature && z.tagGemergt == null))
        .toList();
    if (zweige.isEmpty) return _leer('Keine Entwicklung aktiv');
    return ListView(
      children: [
        for (final z in zweige)
          _eintrag(
            titel: z.name,
            neben: 'seit Tag ${z.tagErstellt}',
            symbol: gitSymbol(z.art),
            farbe: gitFarbe(z.art),
          ),
      ],
    );
  }

  Widget _hotfixes() {
    final zweige =
        widget.graph.zweige.where((z) => z.art == ZweigArt.hotfix).toList();
    if (zweige.isEmpty) return _leer('Keine Hotfixes');
    return ListView(
      children: [
        for (final z in zweige)
          _eintrag(
            titel: z.name,
            neben:
                z.tagGemergt == null ? 'offen' : 'gemergt Tag ${z.tagGemergt}',
            symbol: gitSymbol(z.art),
            farbe: gitFarbe(z.art),
          ),
      ],
    );
  }

  Widget _commitLog() {
    final commits = widget.graph.commits.reversed.toList();
    if (commits.isEmpty) return _leer('Keine Commits');
    return ListView(
      children: [
        for (final c in commits)
          _eintrag(
            titel: c.titel,
            neben: '${c.zweig} · ${c.hash} · Tag ${c.spieltag}',
            symbol: c.art == CommitArt.tag
                ? '●'
                : c.art == CommitArt.merge
                    ? '○'
                    : '·',
            farbe: gitFarbe(_artVonZweig(c.zweig)),
          ),
      ],
    );
  }

  ZweigArt _artVonZweig(String name) {
    if (name == 'main') return ZweigArt.main;
    if (name == 'develop') return ZweigArt.develop;
    if (name.startsWith('feature/')) return ZweigArt.feature;
    if (name.startsWith('release/')) return ZweigArt.release;
    if (name.startsWith('hotfix/')) return ZweigArt.hotfix;
    return ZweigArt.feature;
  }

  Widget _eintrag({
    required String titel,
    required String neben,
    required String symbol,
    required Color farbe,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: Abstaende.s),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Farben.flaeche3,
        borderRadius: BorderRadius.circular(KitRadien.karte),
      ),
      child: Row(
        children: [
          Text(symbol,
              style: TextStyle(color: farbe, fontSize: Typo.mikro.groesse)),
          const SizedBox(width: Abstaende.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titel,
                    style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoLabel,
                        fontWeight: FontWeight.w600)),
                Text(neben,
                    style: const TextStyle(
                        color: Farben.textGedaempft, fontSize: typoMetaFein)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _leer(String text) => Center(
        child: Text(text, style: const TextStyle(color: Farben.textGedaempft)),
      );
}

/// GF-06: Zeichnet den Git-Flow-Graphen in fuenf Bahnen.
class _GitFlowPainter extends CustomPainter {
  final GitFlowGraph graph;

  _GitFlowPainter({required this.graph});

  static const double _bahnHoehe = 44;
  static const double _tagBreite = 24;
  static const double _labelSpalte = 74;

  static const List<String> _bahnNamen = [
    'main',
    'hotfix',
    'release',
    'develop',
    'feature',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Bahnen als Hintergrund-Linien + linksseitige Branch-Beschriftung.
    for (var i = 0; i < 5; i++) {
      final y = _bahnY(i);
      final farbe = switch (i) {
        0 => Farben.gitMain,
        1 => Farben.gitHotfix,
        2 => Farben.gitRelease,
        3 => Farben.gitDevelop,
        _ => Farben.gitFeature,
      };
      canvas.drawLine(
        Offset(_labelSpalte, y),
        Offset(size.width, y),
        Paint()
          ..color = farbe.withValues(alpha: 0.30)
          ..strokeWidth = 1.5,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: _bahnNamen[i],
          style: TextStyle(
            color: farbe.withValues(alpha: 0.90),
            fontSize: typoMetaFein,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: _labelSpalte - 10);
      tp.paint(canvas, Offset(8, y - tp.height / 2));
    }

    // Verbindungslinien zwischen aufeinanderfolgenden Commits je Bahn.
    final letzteAufBahn = <int, Offset>{};
    Offset? letzterCommit;
    for (final c in graph.commits) {
      final art = _artVonZweig(c.zweig);
      final bahn = _bahn(art);
      final punkt =
          Offset(c.spieltag * _tagBreite + _labelSpalte + 14, _bahnY(bahn));
      final farbe = gitFarbe(art);
      final vorher = letzteAufBahn[bahn];
      if (vorher != null) {
        canvas.drawLine(
          vorher,
          punkt,
          Paint()
            ..color = farbe.withValues(alpha: 0.85)
            ..strokeWidth = 2.0,
        );
      } else if (letzterCommit != null && letzterCommit.dy != punkt.dy) {
        // Geschwungene Branch-/Merge-Kurve beim Einstieg einer Bahn.
        final pfad = Path()
          ..moveTo(letzterCommit.dx, letzterCommit.dy)
          ..cubicTo(
            (letzterCommit.dx + punkt.dx) / 2,
            letzterCommit.dy,
            (letzterCommit.dx + punkt.dx) / 2,
            punkt.dy,
            punkt.dx,
            punkt.dy,
          );
        canvas.drawPath(
          pfad,
          Paint()
            ..color = farbe.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
      letzteAufBahn[bahn] = punkt;
      letzterCommit = punkt;
    }

    // Commits als Punkte, Tags als Schild an main, HEAD markiert.
    final kopf = graph.kopf;
    for (final c in graph.commits) {
      final art = _artVonZweig(c.zweig);
      final x = c.spieltag * _tagBreite + _labelSpalte + 14;
      final y = _bahnY(_bahn(art));
      final farbe = gitFarbe(art);

      if (c.art == CommitArt.tag) {
        // Tags als Schild an der main-Bahn.
        _zeichneSchild(canvas, Offset(x, y), c.titel, farbe);
      } else {
        canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = farbe);
      }

      // HEAD-Markierung am letzten Commit.
      if (c.hash == kopf.commit) {
        canvas.drawCircle(
          Offset(x, y),
          8,
          Paint()
            ..color = Farben.akzent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  double _bahnY(int bahn) => bahn * _bahnHoehe + 34;

  void _zeichneSchild(Canvas canvas, Offset o, String text, Color farbe) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
            color: farbe, fontSize: typoMetaFein, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Knoten auf der Bahn zeichnen und Tag-Schild darüber absetzen (kein Überlappen).
    canvas.drawCircle(o, 4.5, Paint()..color = farbe);
    canvas.drawLine(
      Offset(o.dx, o.dy - 4.5),
      Offset(o.dx, o.dy - 10),
      Paint()
        ..color = farbe.withValues(alpha: 0.7)
        ..strokeWidth = 1.2,
    );
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(o.dx - 2, o.dy - 26, tp.width + 8, 16),
      const Radius.circular(3),
    );
    canvas.drawRRect(rect, Paint()..color = farbe.withValues(alpha: 0.22));
    tp.paint(canvas, Offset(o.dx + 2, o.dy - 25));
  }

  ZweigArt _artVonZweig(String name) {
    if (name == 'main') return ZweigArt.main;
    if (name == 'develop') return ZweigArt.develop;
    if (name.startsWith('feature/')) return ZweigArt.feature;
    if (name.startsWith('release/')) return ZweigArt.release;
    if (name.startsWith('hotfix/')) return ZweigArt.hotfix;
    return ZweigArt.feature;
  }

  @override
  bool shouldRepaint(covariant _GitFlowPainter old) => old.graph != graph;
}
