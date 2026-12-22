// AV-01 — Die End-/Abschluss-Ansichten (aus main.dart gezogen).
//
// WARUM AUSGELAGERT:
//   `_CommitCoAppState`/`_SpielShellState` in main.dart waren ueber 5.000
//   Zeilen. Diese Ansichten sind SELBSTSTAENDIGE Widgets (sie brauchen nur
//   den [AbschlussReport] bzw. den [SprintReport]) — sie gehoeren nicht in
//   den Bildschirm-Apparat. Hier leben sie als eigene, benannte Widgets;
//   main.dart baut sie weiterhin zusammen, ist aber schlanker.
//
// KEIN UI-PAKET: alles Material/CustomPaint (SIM-01: Determinismus).

import 'package:flutter/material.dart';

import '../core/abschluss.dart';
import '../core/berater.dart';
import '../core/sterne.dart';
import '../core/sprint_report.dart';
import '../render/kampagne_skin.dart' show RekordFeier;
import '../render/marke.dart';
// Welle 7 (AAA-MOM-04): Die Abschluss-Zeremonie (Nacht-Szene mit
// Sternenfall + Bericht) kommt aus dem Moment-Barrel. Der Import bindet
// die Momente auch in den Import-Graphen ein (Architektur-Erreichbarkeit:
// main.dart -> abschluss_ansichten -> momente).
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/momente/momente.dart';
import '../ui/tokens/tokens.dart';

/// Die Zahlen kommen ausschliesslich aus dem [AbschlussReport]; die Ansicht
/// rechnet nichts selbst nach (SIM-02).
class BeendetAnsicht extends StatelessWidget {
  final AbschlussReport report;
  final VoidCallback onNeuesProjekt;

  /// SD-07: Wurde mit diesem Ergebnis ein NEUER REKORD aufgestellt? Dann
  /// traegt die Ansicht die Rekord-Feier (vorhandene Sterne-Feier-Mechanik).
  final bool neuerRekord;

  /// Optionaler Berater (z. B. konfigurierter LLM-Berater aus dem Hauptmenü).
  final Berater berater;

  /// Optionaler Rücksprung ins Hauptmenü (z. B. aus „Abschluss ansehen").
  final VoidCallback? onZurueck;

  const BeendetAnsicht({
    super.key,
    required this.report,
    required this.onNeuesProjekt,
    this.berater = const LokalerBerater(),
    this.onZurueck,
    this.neuerRekord = false,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Marke.hintergrund,
        body: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: Marke.kartenFlaeche,
                child: Row(
                  children: [
                    if (onZurueck != null) ...[
                      SpielKnopf.icon(
                        key: const Key('beendet-zurueck'),
                        beschriftung: 'Hauptmenü',
                        iconData: Icons.arrow_back,
                        rolle: KnopfRolle.sekundaer,
                        onDruck: onZurueck,
                      ),
                      const SizedBox(width: Abstaende.s),
                    ],
                    const Expanded(
                      child: Text(
                        'Projekt abgeschlossen',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: typoTextKlein,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: EndAnsicht(
                  report: report,
                  berater: berater,
                  insolvent: report.insolvent,
                  feier: true,
                  neuerRekord: neuerRekord,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Abstaende.m),
                child: SizedBox(
                  width: double.infinity,
                  child: SpielKnopf(
                    key: const Key('beendet-neues-projekt'),
                    beschriftung: 'Neues Projekt',
                    rolle: KnopfRolle.primaer,
                    onDruck: onNeuesProjekt,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class SterneBanner extends StatelessWidget {
  final Sterne sterne;
  const SterneBanner({super.key, required this.sterne});

  @override
  Widget build(BuildContext context) {
    final farbe = sterne.anzahl >= 3
        ? Farben.auszeichnung
        : sterne.anzahl == 2
            ? const Color(0xFF9AD9FF)
            : Farben.textGedaempft2;
    // AV-07: Der Sterne-Kopf traegt ein Semantics-Label mit dem Ergebnis als
    // Satz — die Sterne-Zeichen allein sind fuer einen Screenreader stumm.
    return Semantics(
      container: true,
      label: '${sterne.anzahl} von ${Sterne.maximum} Sternen. '
          '${Sterne.regel()}',
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radien.mittel),
          border: Border.all(color: farbe.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < Sterne.maximum; i++)
                    Icon(
                      i < sterne.anzahl
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: i < sterne.anzahl ? farbe : Colors.white24,
                      size: 24,
                    ),
                ],
              ),
            ),
            const SizedBox(width: Abstaende.m),
            Expanded(
              child: Text(
                '${sterne.anzahl} von ${Sterne.maximum} Sternen · '
                '1 Stern: Release · 2 Sterne: im Plus · '
                '3 Sterne: ohne Verzug und Qualität >= $sternQualitaet',
                style:
                    const TextStyle(color: Colors.white54, fontSize: typoMikro),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ZE-03: Der animierte Sterne-Kopf des Endbildschirms. Die Sterne fliegen
/// gestaffelt ein; bei einem Sieg (mindestens ein Stern) dazu Konfetti in
/// der Firmenfarbe. Reines Flutter — keine externen Assets.
class SterneFeier extends StatefulWidget {
  final Sterne sterne;
  final bool istSieg;
  const SterneFeier({super.key, required this.sterne, required this.istSieg});

  @override
  State<SterneFeier> createState() => SterneFeierState();
}

class SterneFeierState extends State<SterneFeier>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sterne;
    final farbe = s.anzahl >= 3
        ? Farben.auszeichnung
        : s.anzahl == 2
            ? const Color(0xFF9AD9FF)
            : Farben.textGedaempft2;
    // AV-07: Der animierte Sterne-Kopf beschreibt sein Ergebnis in Worten.
    // Die Stern-Glyphen und das Konfetti sind dekorativ (ExcludeSemantics),
    // das ERGEBNIS traegt das Label.
    return Semantics(
      container: true,
      label: s.anzahl == 0
          ? 'Kein Stern — das Projekt wurde nicht abgeschlossen.'
          : '${s.anzahl} von ${Sterne.maximum} Sternen. ${Sterne.regel()}',
      child: Container(
        key: const Key('ende-sterne'),
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radien.mittel_),
          border: Border.all(color: farbe.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            // Konfetti nur beim Sieg (mindestens ein Stern) — bei null
            // Sternen bleibt der Kopf kahl, das Ende ist eine Niederlage.
            if (widget.istSieg && s.anzahl > 0)
              ExcludeSemantics(
                child: SizedBox(
                  height: 40,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (_, __) => CustomPaint(
                      size: const Size(double.infinity, 40),
                      painter: KonfettiMaler(
                        fortschritt: _c.value,
                        farben: const [
                          Farben.auszeichnung,
                          Farben.erfolgText,
                          Color(0xFF9AD9FF),
                          Color(0xFFFF8A65),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < Sterne.maximum; i++)
                    _einfliegenderStern(i, i < s.anzahl, farbe),
                ],
              ),
            ),
            const SizedBox(height: Abstaende.s),
            Text(
              s.anzahl == 0
                  ? 'Kein Stern — das Projekt wurde nicht abgeschlossen.'
                  : '${s.anzahl} von ${Sterne.maximum} Sternen',
              style: TextStyle(
                color: farbe,
                fontSize: typoLabel,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              '1 Stern: Release · 2 Sterne: im Plus · '
              '3 Sterne: ohne Verzug und Qualität >= $sternQualitaet',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: typoMikro),
            ),
          ],
        ),
      ),
    );
  }

  /// Ein Stern, der um [index] x 180 ms verzoegert einfliegt und aufpoppt.
  Widget _einfliegenderStern(int index, bool gefuellt, Color farbe) {
    final start = (index * 0.22).clamp(0.0, 0.8);
    final a = CurvedAnimation(
      parent: _c,
      curve: Interval(start, (start + 0.4).clamp(0.0, 1.0),
          curve: Curves.easeOutBack),
    );
    return AnimatedBuilder(
      animation: a,
      builder: (_, __) {
        final t = a.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.4 + 0.6 * t,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                gefuellt ? Icons.star_rounded : Icons.star_border_rounded,
                color: gefuellt ? farbe : Colors.white24,
                size: 42,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Ein schlichtes Konfetti: Partikel fallen und drehen sich. Deterministisch
/// aus Position+Tempo abgeleitet (kein Zufall) — damit die Animation
/// reproduzierbar bleibt (SIM-01).
class KonfettiMaler extends CustomPainter {
  final double fortschritt;
  final List<Color> farben;
  const KonfettiMaler({required this.fortschritt, required this.farben});

  @override
  void paint(Canvas canvas, Size size) {
    const n = 24;
    for (var i = 0; i < n; i++) {
      // Deterministische Startpositionen quer ueber die Breite.
      final x0 = (i * 97 % 100) / 100 * size.width;
      final phase = (i * 37 % 100) / 100;
      final t = (fortschritt + phase).clamp(0.0, 1.0);
      final y = t * size.height;
      final drift = (t * 20) * ((i % 2 == 0) ? 1 : -1);
      final farbe = farben[i % farben.length];
      final mal = Paint()
        ..color = farbe.withValues(alpha: (1 - t).clamp(0.0, 1.0) * 0.9);
      canvas.save();
      canvas.translate(x0 + drift, y);
      canvas.rotate(t * 6.28);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 5, height: 8),
        mal,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(KonfettiMaler old) => old.fortschritt != fortschritt;
}

class EndAnsicht extends StatefulWidget {
  final AbschlussReport report;
  final Berater berater;

  /// SE-01/ZE-02: Ist die Partie insolvent geendet (kein Release)? Dann
  /// traegt sie KEINEN Stern, egal wie die Zahlen stehen.
  final bool insolvent;

  /// ZE-03: Wird der animierte Feier-Kopf gezeigt? Im Beenden-Bildschirm
  /// (dem einzigen Ort ohne Werkzeugleiste) ist er an — sonst schlicht.
  final bool feier;

  /// SD-07: Wurde mit diesem Ergebnis ein NEUER REKORD aufgestellt? Dann
  /// zeigt der Kopf die Rekord-Feier statt des schlichten Sterne-Bannners.
  final bool neuerRekord;

  const EndAnsicht({
    super.key,
    required this.report,
    required this.berater,
    this.insolvent = false,
    this.feier = false,
    this.neuerRekord = false,
  });

  @override
  State<EndAnsicht> createState() => EndAnsichtState();
}

class EndAnsichtState extends State<EndAnsicht> {
  Beratung? _beratung;
  bool _laeuft = false;

  @override
  void initState() {
    super.initState();
    _beraten();
  }

  @override
  void didUpdateWidget(covariant EndAnsicht oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.berater != widget.berater ||
        oldWidget.report != widget.report) {
      _beraten();
    }
  }

  Future<void> _beraten() async {
    setState(() => _laeuft = true);
    final b = await widget.berater.berate(widget.report);
    if (!mounted) return;
    setState(() {
      _beratung = b;
      _laeuft = false;
    });
  }

  String _eur(double v) => formatGeld(v);

  bool get _istInsolvent => widget.insolvent || widget.report.insolvent;

  bool get _istNiederlage => _istInsolvent || widget.report.istVerzugNiederlage;

  /// ZE-02: Die Sterne des Ergebnisses. Insolvenz oder Verzug-Abbruch = kein Stern.
  Sterne get _sterne => Sterne.ausReport(
        imPlus: widget.report.imPlus,
        insolvent: _istNiederlage,
        ohneVerzug: widget.report.verzugTage <= 0,
        qualitaet: widget.report.endQualitaet,
      );

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final vorzeitig = r.istVorzeitigBeendet(insolventOverride: _istInsolvent);
    final endTag = r.gespielteTage ?? r.tatsaechlicheTage;
    return ListView(
      padding: const EdgeInsets.all(Abstaende.l),
      children: [
        // Welle 7 (AAA-MOM-04) + UX-19: Die Abschluss-Zeremonie zeigt den
        // Ausgangssatz und das Ergebnis, aber keine zweite Sterne-Zeile.
        AbschlussZeremonie(
          ergebnis: widget.report.ergebnis,
          sterne: _sterne.anzahl,
          imPlus: widget.report.imPlus,
          animiert: widget.feier,
          ausgangSatz: r.ausgangGrundSatz(insolventOverride: _istInsolvent),
          zeigeSterne: false,
        ),
        const SizedBox(height: Abstaende.l),
        // ZE-02/ZE-03: Der einzige Sterne-Kopf im Abschlussbericht.
        if (widget.feier)
          widget.neuerRekord
              ? RekordFeier(
                  sterne: _sterne,
                  neuerRekord: true,
                  score: widget.report.ergebnis,
                )
              : SterneFeier(sterne: _sterne, istSieg: !_istNiederlage)
        else
          SterneBanner(sterne: _sterne),
        // Ergebnis-Kopf.
        Container(
          padding: const EdgeInsets.all(Abstaende.l),
          decoration: BoxDecoration(
            color: Marke.kartenFlaeche,
            borderRadius: BorderRadius.circular(Radien.mittel),
            border: Border(
              left: BorderSide(
                color: r.imPlus ? Farben.erfolgText : Farben.gefahr,
                width: 4,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.imPlus ? 'Projekt im Plus' : 'Projekt im Minus',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: typoText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ergebnis ${_eur(r.ergebnis)} • Deckung '
                '${r.deckung.toStringAsFixed(0)}%',
                style:
                    const TextStyle(color: Colors.white70, fontSize: typoLabel),
              ),
              const SizedBox(height: Abstaende.xs),
              Text(
                vorzeitig
                    ? 'Verzug: ${r.verzugTage} Tage '
                        '(${r.geplanteTage} geplant · Ende an Tag $endTag · Prognose ${r.tatsaechlicheTage} Tage)'
                    : 'Verzug: ${r.verzugTage} Tage '
                        '(${r.geplanteTage} geplant, ${r.tatsaechlicheTage} gebraucht)',
                style:
                    const TextStyle(color: Colors.white54, fontSize: typoMikro),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Groesster Kostenblock.
        if (r.groessterPosten != null)
          _block(
            'Größter Kostenblock',
            '${r.groessterPosten!.titel}: '
                '${_eur(r.groessterPosten!.betrag)}',
          ),
        const SizedBox(height: 14),

        // AN-04: Der Bericht als zusammenhaengende ERZAEHLUNG — der rote
        // Faden „So lief das Projekt" von Start bis Ausgang.
        if (r.kapitel.isNotEmpty) ...[
          const Text(
            'So lief das Projekt',
            style: TextStyle(
              color: Colors.white,
              fontSize: typoTextKlein,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          for (final k in r.kapitel) ...[
            _block(k.titel, k.text),
            const SizedBox(height: Abstaende.s),
          ],
          const SizedBox(height: 6),
        ],

        // Beratung.
        const Text(
          'Beratung',
          style: TextStyle(
            color: Colors.white,
            fontSize: typoTextKlein,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        if (_laeuft)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Beratung wird erstellt …',
              style: TextStyle(color: Colors.white54, fontSize: typoMikro),
            ),
          )
        else if (_beratung != null) ...[
          Container(
            padding: const EdgeInsets.all(Abstaende.m),
            decoration: BoxDecoration(
              color: Marke.kartenFlaeche,
              borderRadius: BorderRadius.circular(Radien.klein),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MarkdownBeratungText(text: _beratung!.zusammenfassung),
                const SizedBox(height: Abstaende.s),
                Text(
                  _beratung!.quelle == 'llm'
                      ? 'Quelle: KI-Berater'
                      : 'Quelle: lokale Analyse',
                  style: const TextStyle(
                    color: Farben.textGedaempft,
                    fontSize: typoMikro,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),

        // Lehren.
        const Text(
          'Lehren',
          style: TextStyle(
            color: Colors.white,
            fontSize: typoTextKlein,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        if (r.lehren.isEmpty)
          const Text(
            'Keine besonderen Lehren — das Projekt lief rund.',
            style: TextStyle(color: Colors.white54, fontSize: typoMikro),
          )
        else
          for (final l in r.lehren) ...[
            _block(
              l.titel,
              '${l.beobachtung}\n${l.empfehlung}',
            ),
            const SizedBox(height: Abstaende.s),
          ],

        // GP-ONB-06: Nach dem ERSTEN gewonnenen Sprint (hier: nach dem
        // Projekt, dem groessten "Win") wird der Repo-Anschluss angeboten —
        // nicht auf dem Startscreen, wo er den Einstieg verstopft.
        const SizedBox(height: Abstaende.l),
        _repoHinweis(),
      ],
    );
  }

  /// GP-ONB-06: "Mit deinem eigenen Repo spielen" — erst NACH dem ersten
  /// Erfolg. Zeigt den Hinweis und den Weg in die Einstellungen.
  Widget _repoHinweis() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF16211A),
          borderRadius: BorderRadius.circular(Radien.mittel),
          border: Border.all(color: Farben.erfolg.withValues(alpha: 0.5)),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // UI-07: Kettenglied als Material-Icon statt Emoji im Titel.
            Row(
              children: [
                Icon(Icons.link, color: Farben.erfolgText, size: 15),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Mit deinem eigenen Repo spielen',
                    style: TextStyle(
                      color: Farben.erfolgText,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: Abstaende.xs),
            Text(
              'Du kennst das Spiel jetzt. Der nächste Schritt: verbinde ein '
              'echtes Git-Repo, damit die Merges, Reviews und Fehler aus '
              'deinem Projekt kommen. Die Einrichtung liegt in den '
              'Einstellungen — freiwillig und jederzeit umkehrbar.',
              style: TextStyle(color: Colors.white70, fontSize: typoMikro),
            ),
          ],
        ),
      );

  Widget _block(String titel, String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titel,
              style: const TextStyle(
                color: Farben.warnung,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Abstaende.xs),
            Text(
              text,
              style:
                  const TextStyle(color: Colors.white70, fontSize: typoMikro),
            ),
          ],
        ),
      );
}

/// AN-02: Das einseitige Sprint-Report-Blatt fuer die Retro. Reine
/// Kennzahlen des Teams/der Firma — KEINE Personennamen, keine
/// Einzelleistungen (DAT-05). Wird in einer RepaintBoundary gerendert und
/// als Bild exportiert (kein Netz, kein Paket).
class SprintReportBlatt extends StatelessWidget {
  final SprintReport report;

  const SprintReportBlatt({super.key, required this.report});

  String _eur(double v) => formatGeld(v);

  @override
  Widget build(BuildContext context) {
    final r = report;
    return Container(
      width: 360,
      padding: const EdgeInsets.all(Abstaende.l),
      decoration: BoxDecoration(
        color: Marke.hintergrund,
        borderRadius: BorderRadius.circular(Radien.mittel_),
        border: Border.all(color: Marke.rahmenKarte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sprint-Report — ${r.firmenname}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: typoText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Sprint ${r.sprintNummer} · Tag ${r.startTag}–${r.endTag}',
            style: const TextStyle(
                color: Colors.white54, fontSize: typoMetaHalbfein),
          ),
          const SizedBox(height: Abstaende.m),
          _kopf(
            r.zielErreicht ? 'Sprintziel erreicht' : 'Sprintziel verfehlt',
            r.zielErreicht ? Marke.gruen : Farben.gefahr,
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            r.sprintZiel,
            style: const TextStyle(color: Colors.white70, fontSize: typoMikro),
          ),
          const SizedBox(height: 10),
          _zeile('Abgenommen',
              '${r.fertigeStories} Stories · ${r.fertigePunkte} P'),
          _zeile('Offen', '${r.offeneStories} Stories · ${r.offenePunkte} P'),
          const SizedBox(height: 10),
          _kopf('Kunde', Marke.blau),
          const SizedBox(height: Abstaende.xs),
          Text(
            r.kundenreaktion,
            style: const TextStyle(color: Colors.white70, fontSize: typoMikro),
          ),
          const SizedBox(height: 10),
          _kopf('Code-Reviews', Marke.blau),
          const SizedBox(height: Abstaende.xs),
          Text(
            r.reviewsSatz,
            key: const Key('sprint-report-reviews-satz'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: typoMikro,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (r.reviewHinweise.isNotEmpty) ...[
            const SizedBox(height: 4),
            for (final hinweis in r.reviewHinweise)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  hinweis,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: typoMikro),
                ),
              ),
          ],
          if (r.teuerste.isNotEmpty) ...[
            const SizedBox(height: 10),
            _kopf('Teuerste Posten', Marke.hinweis),
            const SizedBox(height: Abstaende.xs),
            for (final p in r.teuerste) _zeile(p.titel, _eur(p.betrag)),
          ],
          const SizedBox(height: 10),
          _kopf('Ergebnis', r.ergebnis >= 0 ? Marke.gruen : Farben.gefahr),
          const SizedBox(height: Abstaende.xs),
          _zeile('Ergebnis', _eur(r.ergebnis)),
          _zeile('Einnahmen', _eur(r.einnahmen)),
          _zeile('Kosten', _eur(r.kosten)),
          const SizedBox(height: 10),
          _kopf('Trend', Marke.meta),
          const SizedBox(height: Abstaende.xs),
          _miniTrend(),
          const SizedBox(height: 6),
          Text(
            r.trendSatz,
            style: const TextStyle(color: Colors.white70, fontSize: typoMikro),
          ),
          const SizedBox(height: Abstaende.m),
          _kopf('Lehre', Marke.blau),
          const SizedBox(height: Abstaende.xs),
          Text(
            r.lehre,
            style: const TextStyle(color: Colors.white70, fontSize: typoMikro),
          ),
          const SizedBox(height: 14),
          const Text(
            'Nur Team- und Firmenkennzahlen — keine Personendaten.',
            style: TextStyle(color: Colors.white38, fontSize: typoMetaFein),
          ),
        ],
      ),
    );
  }

  /// Ein Kapital-tauglicher Mini-Balken-Vergleich der Trend-Ergebnisse.
  /// Kein Achsen-Diagramm — nur Balkenhoehen relativ zum groessten Wert.
  Widget _miniTrend() {
    final werte = report.trendErgebnisse;
    if (werte.isEmpty) return const SizedBox.shrink();
    final maxAbs = werte.map((w) => w.abs()).fold(1, (a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (int i = 0; i < werte.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 8 + 42 * (werte[i].abs() / maxAbs),
                decoration: BoxDecoration(
                  color: werte[i] >= 0 ? Marke.gruen : Farben.gefahr,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                i < report.trendBeschriftung.length
                    ? report.trendBeschriftung[i]
                    : 'S$i',
                style: const TextStyle(
                    color: Colors.white38, fontSize: typoMetaFein),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _kopf(String text, Color farbe) => Text(
        text.toUpperCase(),
        style: TextStyle(
          color: farbe,
          fontSize: typoMetaFein,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      );

  Widget _zeile(String label, String wert) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style:
                    const TextStyle(color: Colors.white54, fontSize: typoMikro),
              ),
            ),
            Text(
              wert,
              style: const TextStyle(
                color: Colors.white,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

/// Rendert einfache Markdown-Ausgaben des KI-Beraters (### Überschriften,
/// Stichpunkte, nummerierte Listen, **fett**, `code` und --- Trennlinien)
/// als saubere Token-konforme Flutter-Widgets ohne externe Abhängigkeiten.
class _MarkdownBeratungText extends StatelessWidget {
  final String text;

  const _MarkdownBeratungText({required this.text});

  static final RegExp _inlineMuster =
      RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|\*[^*]+\*)');

  @override
  Widget build(BuildContext context) {
    final zeilen = text.replaceAll('\r\n', '\n').split('\n');
    final kinder = <Widget>[];
    for (final roh in zeilen) {
      final z = roh.trim();
      if (z.isEmpty) {
        if (kinder.isNotEmpty) {
          kinder.add(const SizedBox(height: Abstaende.xs));
        }
        continue;
      }
      if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(z)) {
        kinder.add(
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Abstaende.s),
            child: Divider(color: Farben.rahmenKarte, height: 1),
          ),
        );
        continue;
      }
      final kopfMatch = RegExp(r'^#{1,4}\s+(.+)$').firstMatch(z);
      if (kopfMatch != null) {
        kinder.add(
          Padding(
            padding: EdgeInsets.only(
              top: kinder.isEmpty ? 0 : Abstaende.s,
              bottom: Abstaende.xs,
            ),
            child: Text(
              kopfMatch.group(1)!.replaceAll('**', '').trim(),
              style: const TextStyle(
                color: Farben.akzentHell,
                fontSize: typoLabel,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
        continue;
      }
      final punktMatch = RegExp(r'^[-*•]\s+(.+)$').firstMatch(z);
      if (punktMatch != null) {
        kinder.add(
          Padding(
            padding: const EdgeInsets.only(bottom: Abstaende.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '• ',
                  style: TextStyle(
                    color: Farben.akzent,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Expanded(child: _inlineText(punktMatch.group(1)!)),
              ],
            ),
          ),
        );
        continue;
      }
      final numMatch = RegExp(r'^(\d+\.)\s+(.+)$').firstMatch(z);
      if (numMatch != null) {
        kinder.add(
          Padding(
            padding: const EdgeInsets.only(bottom: Abstaende.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${numMatch.group(1)!} ',
                  style: const TextStyle(
                    color: Farben.akzent,
                    fontSize: typoBestandFliess,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Expanded(child: _inlineText(numMatch.group(2)!)),
              ],
            ),
          ),
        );
        continue;
      }
      kinder.add(
        Padding(
          padding: const EdgeInsets.only(bottom: Abstaende.xs),
          child: _inlineText(z),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: kinder,
    );
  }

  Widget _inlineText(String eingabe) {
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final m in _inlineMuster.allMatches(eingabe)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: eingabe.substring(cursor, m.start)));
      }
      final token = m.group(0)!;
      if (token.startsWith('**') && token.endsWith('**') && token.length > 4) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(
              color: Farben.textPrimaer,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      } else if (token.startsWith('`') &&
          token.endsWith('`') &&
          token.length > 2) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(
              color: Farben.akzentHell,
              fontFamily: 'monospace',
              fontSize: typoMikro,
            ),
          ),
        );
      } else if (token.startsWith('*') &&
          token.endsWith('*') &&
          token.length > 2) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else {
        spans.add(TextSpan(text: token));
      }
      cursor = m.end;
    }
    if (cursor < eingabe.length) {
      spans.add(TextSpan(text: eingabe.substring(cursor)));
    }
    return Text.rich(
      TextSpan(
        style: const TextStyle(
          color: Farben.textPrimaer,
          fontSize: typoBestandFliess,
          height: 1.4,
        ),
        children: spans,
      ),
    );
  }
}
