// TEC-06: Teil der Spiel-Shell (Bibliothek `spiel_shell.dart`).
//
// WARUM AUSGELAGERT: die Shell war ueber 3.600 Zeilen lang und damit
// unlesbar. Der Apparat bleibt EINE Klasse; ihr VERHALTEN steht in
// Erweiterungen dieser EINEN Bibliothek, damit alle privaten Felder
// geteilt bleiben. KEIN Verhalten geaendert, nur verschoben (Anker:
// test/widget/verhalten_anker_test.dart).
//
// Abschluss- und Sprint-Report samt Export.
part of 'spiel_shell.dart';

extension on _SpielShellState {
  Widget _abschlussAnsicht(AbschlussReport r) => AbschlussAnsicht(
        report: r,
        berater: _berater,
        insolvent: firma.engine.s.insolvent,
        reportBildKey: _reportBildKey,
        onZurueck: () {
          if (_beendet && widget.onHauptmenue != null) {
            widget.onHauptmenue?.call();
          } else {
            _neuZeichnen(() => _zuModal(Modal.keine));
          }
        },
        onReportAlsBild: () => _reportAlsBild(r),
        onReportAlsText: () => _reportAlsText(r),
        onNeuesProjekt: widget.onNeuesSpiel,
        onHauptmenue: widget.onHauptmenue,
      );

  /// GP-RET-04: Rendert den Report-Bereich als PNG und zeigt ihn als
  /// Dialog (Teilen = kopieren/screenshotten). Nutzt RepaintBoundary — kein
  /// Zusatzpaket, laeuft im Container.
  Future<void> _reportAlsBild(AbschlussReport r) async {
    try {
      final boundary = _reportBildKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final bild = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await bild.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null || !mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Marke.kartenFlaeche,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(10),
                child: Text(
                  'Report als Bild — Bild gespeichert',
                  style: TextStyle(color: Colors.white70, fontSize: typoMikro),
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(bytes.buffer.asUint8List()),
                ),
              ),
              SpielKnopf(
                beschriftung: 'Schließen',
                rolle: KnopfRolle.sekundaer,
                onDruck: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      // Welle 5 (Kit-Migration, AAA-HUD-02): Fehlermeldung als Kit-[Toast]
      // in der Stufe „Warnung" statt Material-SnackBar.
      _toastZeigen('Bild-Export nicht möglich.', Meldestufe.warnung);
    }
  }

  /// GP-RET-04: Zeigt den Report als Markdown-Text zum Kopieren.
  void _reportAlsText(AbschlussReport r) {
    final text = reportAlsMarkdown(r);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Marke.kartenFlaeche,
        title: const Text(
          'Report als Text',
          style: TextStyle(color: Colors.white, fontSize: typoText),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(
                  color: Colors.white70, fontSize: typoMetaHalbfein),
            ),
          ),
        ),
        actions: [
          SpielKnopf(
            key: const Key('report-text-kopieren'),
            beschriftung: 'Kopieren',
            icon: Icons.copy,
            rolle: KnopfRolle.primaer,
            onDruck: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) {
                _toastZeigen(
                    'Report in Zwischenablage kopiert', Meldestufe.erfolg);
              }
            },
          ),
          SpielKnopf(
            beschriftung: 'Schließen',
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------------
  // AN-02 — Sprint-Report fuer die Retro
  // -----------------------------------------------------------------------

  /// Baut den Sprint-Report des Sprints [nummer] aus dem heutigen Zustand
  /// und zeigt ihn als Overlay — mit Bild- und Text-Export (kein Netz).
  ///
  /// Der Report ist EHEN nur Kennzahlen des Teams/der Firma: keine
  /// Personennamen, keine Einzelleistungen (DAT-05).
  void _zeigeSprintReport(int nummer) {
    final report = _sprintReportFuer(nummer);
    if (report == null) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Marke.kartenFlaeche,
        insetPadding: const EdgeInsets.all(Abstaende.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sprint-Report (Retro)',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  SpielKnopf(
                    key: const Key('sprint-report-als-bild'),
                    beschriftung: 'Bild',
                    icon: Icons.image_outlined,
                    rolle: KnopfRolle.tertiaer,
                    onDruck: () => _sprintReportAlsBild(),
                  ),
                  const SizedBox(width: Abstaende.xs),
                  SpielKnopf(
                    key: const Key('sprint-report-als-text'),
                    beschriftung: 'Text',
                    icon: Icons.article_outlined,
                    rolle: KnopfRolle.tertiaer,
                    onDruck: () => _sprintReportAlsText(report),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: RepaintBoundary(
                  key: _sprintReportBildKey,
                  child: SprintReportBlatt(report: report),
                ),
              ),
            ),
            SpielKnopf(
              beschriftung: 'Schließen',
              rolle: KnopfRolle.sekundaer,
              onDruck: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  /// Sammelt die Eingaben fuer [baueSprintReport] aus Zyklus, Firma und
  /// Kalender. Nur die aktuellen Kennzahlen — keine Personendaten.
  SprintReport? _sprintReportFuer(int nummer) {
    final u = _zyklus.urteil(nummer);
    final sprint = _zyklus.naechsterSprint(nummer - 1) ?? firma.sprint(tag);
    // Die Sprint-Grenzen stammen aus dem Plan; ohne Plan sind sie 0.
    final startTag = sprint?.startTag ?? 0;
    final endTag = sprint?.endTag ?? 0;
    final ziel = sprint?.ziel ?? 'Sprint $nummer';

    // 1. Zielerreichung aus dem Gate (falls vorhanden).
    final fertigeStories = u?.fertigeStories.length ?? 0;
    final offeneStories = u?.offeneStories.length ?? 0;
    final fertigePunkte = u?.fertigePunkte ?? 0;
    final offenePunkte = u?.offenePunkte ?? 0;
    final kunden = u?.kundenfeedback ?? 'Kein Review gebucht.';

    // 4. Trend: die letzten zwei VORHERIGEN Sprints mit gebuchtem Review.
    final vorher = <SprintKennzahl>[];
    for (final s in _zyklus.reviewGebuchteSprints) {
      if (s >= nummer) continue;
      vorher.add(_sprintKennzahlFuer(s));
    }
    final letzteZwei =
        vorher.length <= 2 ? vorher : vorher.sublist(vorher.length - 2);

    // SP-03: Review-Folgen und Kennzahlen für diesen Sprint
    final reviewHinweise = firma.reviewHinweiseFuerBereich(startTag, endTag);
    final aufzeichnungen = firma.engine.reviewAufzeichnungen
        .where((r) => r.tag >= startTag && r.tag <= endTag)
        .toList();
    final reviewsGefunden = aufzeichnungen.where((r) => r.richtig).length;
    final reviewsGesamt = aufzeichnungen.length;

    return baueSprintReport(
      firmenname: firma.name,
      sprintNummer: nummer,
      startTag: startTag,
      endTag: endTag,
      sprintZiel: ziel,
      fertigeStories: fertigeStories,
      offeneStories: offeneStories,
      fertigePunkte: fertigePunkte,
      offenePunkte: offenePunkte,
      kundenreaktion: kunden,
      buchungen: firma.buchungen,
      vorherigeSprints: letzteZwei,
      reviewsGefunden: reviewsGefunden,
      reviewsGesamt: reviewsGesamt,
      reviewHinweise: reviewHinweise,
    );
  }

  /// Die Kennzahl eines schon gelaufenen Sprints — fuer den Trend.
  SprintKennzahl _sprintKennzahlFuer(int nummer) {
    final sprint = _zyklus.naechsterSprint(nummer - 1);
    final startTag = sprint?.startTag ?? 0;
    final endTag = sprint?.endTag ?? 0;
    final u = _zyklus.urteil(nummer);
    double summe(bool positiv) => firma.buchungen
        .where((b) =>
            b.day >= startTag &&
            b.day <= endTag &&
            (positiv ? b.amount > 0 : b.amount < 0))
        .fold(0.0, (s, b) => s + b.amount.abs());
    return SprintKennzahl(
      sprintNummer: nummer,
      startTag: startTag,
      endTag: endTag,
      fertigePunkte: u?.fertigePunkte ?? 0,
      offenePunkte: u?.offenePunkte ?? 0,
      einnahmen: summe(true),
      kosten: summe(false),
    );
  }

  /// AN-02: Rendert das Report-Blatt als PNG (kein Netz, kein Paket).
  Future<void> _sprintReportAlsBild() async {
    try {
      final boundary = _sprintReportBildKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final bild = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await bild.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null || !mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Marke.kartenFlaeche,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(10),
                child: Text(
                  'Sprint-Report als Bild — Bild gespeichert',
                  style: TextStyle(color: Colors.white70, fontSize: typoMikro),
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(bytes.buffer.asUint8List()),
                ),
              ),
              SpielKnopf(
                beschriftung: 'Schließen',
                rolle: KnopfRolle.sekundaer,
                onDruck: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      // Welle 5 (Kit-Migration, AAA-HUD-02): Fehlermeldung als Kit-[Toast]
      // in der Stufe „Warnung" statt Material-SnackBar.
      _toastZeigen('Bild-Export nicht möglich.', Meldestufe.warnung);
    }
  }

  /// AN-02: Zeigt den Sprint-Report als Text zum Kopieren.
  void _sprintReportAlsText(SprintReport report) {
    final text = report.alsText();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Marke.kartenFlaeche,
        title: const Text('Sprint-Report als Text',
            style: TextStyle(color: Colors.white, fontSize: typoText)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(
                  color: Colors.white70, fontSize: typoMetaHalbfein),
            ),
          ),
        ),
        actions: [
          SpielKnopf(
            key: const Key('sprint-report-text-kopieren'),
            beschriftung: 'Kopieren',
            icon: Icons.copy,
            rolle: KnopfRolle.primaer,
            onDruck: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) {
                _toastZeigen('Sprint-Report in Zwischenablage kopiert',
                    Meldestufe.erfolg);
              }
            },
          ),
          SpielKnopf(
            beschriftung: 'Schließen',
            rolle: KnopfRolle.sekundaer,
            onDruck: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }
}
