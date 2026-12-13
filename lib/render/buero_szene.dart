// UI-01 — Die programmatisch gezeichnete Buero-Szene (CustomPainter).
//
// WARUM EINE ZEICHNUNG STATT KACHELN:
//   Die alte BueroAnsicht war eine Kachelseite aus Kennzahlen. Das Spiel
//   wirkt dadurch wie ein Armaturenbrett, nicht wie ein Ort. Diese Datei
//   zeichnet den Bueroraum selbst: Schreibtische, Figuren, Whiteboard mit
//   Sprint-Board, CI-Lampe und Fenster. Der Zustand der Firma steckt SICHTBAR
//   in der Szene (Teamgroesse, Stimmung, CI-Farbe, Tageszeit/Akte, Verzug).
//
// DETERMINISMUS (SIM-01):
//   Es gibt KEIN Random und KEIN DateTime.now. Alle Bewegungen ("Leerlauf")
//   leiten sich aus der Phase [t] (0..1) und der Figuren-Index-Position ab —
//   reine Winkelfunktionen. Zweimal derselbe [t]-Wert ergibt exakt dasselbe
//   Bild. Die Animation liefert die Ansicht selbst (AnimationController).
//
// MARKENFARBEN:
//   Ausschliesslich Toene aus [Marke] plus die Semantikfarben, die im Spiel
//   schon verwendet werden (gruen/rot/amber). KEINE neuen Hex-Literale.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// Der aus der Firma abgeleitete, reine Zeichen-Zustand.
///
/// Bewusst ein eigener Wertetyp: die Szene haengt nicht an [Firma] und bleibt
/// damit leicht testbar (ein Test kann jeden Zustand direkt setzen).
@immutable
class BueroSzene {
  /// 1..12 — wie viele Figuren im Raum stehen (Teamgroesse).
  final int teamgroesse;

  /// 0..100 — Stimmung der Belegschaft (Gesicht der Figuren).
  final double stimmung;

  /// 0..100 — Produktqualitaet (Zustand der Monitore/Tische).
  final double qualitaet;

  /// Offene Bugs — kleine rote Marker an den Tischen.
  final int offeneBugs;

  /// Verzug in Tagen (0 = im Plan): verschiebt den Sonnenstand und faerbt
  /// das Fenster.
  final int verzugTage;

  /// Kapital-Status: 0 = ok, 1 = Warnung, 2 = kritisch (Rahmen + Lampe).
  final int kapitalStufe;

  /// KI-Reifegrad-Stufe 0..5 (0 = kein Abo). Steuert die KI-Anzeige an der
  /// Tafel und die Anzahl der "Bildschirme".
  final int kiStufe;

  /// Sprintphase 0..1 (0 = Sprintstart, 1 = Sprintende) fuer die Tafel.
  final double sprintPhase;

  /// Ist die CI gruen? Steuert die CI-Lampe (gruen/rot).
  final bool ciGruen;

  /// Blockierte Tage (schwere Huerde): eine sichtbare Stau-Markierung.
  final int blockierteTage;

  // ---- AAA-SZN-02 (Welle 12): die vollen ACHT Figuren-Zustaende ----------
  //
  // WARUM DIESE FELDER HIER STEHEN
  //   Bis Welle 11 leitete die ISO-Buehne nur DREI Figuren-Zustaende ab
  //   (anwesend/belastet/abwesend). AAA-SZN-02 verlangt ACHT — und zwar
  //   aus ECHTEN Spieldaten, nicht erfunden. Diese vier Felder sind die
  //   fehlenden, BELEGBAREN Datenlagen. Jedes stammt 1:1 aus einem bereits
  //   vorhandenen Wert aus [Firma] (siehe `buero_ansicht.dart` -> `_szene`),
  //   das die flache Szene schon liest, aber die Buehne bisher nicht sah.
  //   Kein Feld ist geraten: jedes nennt in der Ableitung seinen Ursprung.

  /// Wie viele Figuren FRISCH im Team sind (Onboarding).
  ///
  /// QUELLE: `Firma.teamFuerAnalyse` -> `Team.inEinarbeitungAm(tag)` —
  /// die Personen, deren Einarbeitungsfenster (8 Tage) noch laeuft. Ohne
  /// Wechsel ist das 0; wer neue Rollen einstellt, sieht sie hier.
  final int neueFiguren;

  /// Wie viele Figuren heute in einem GESPRAECH stehen (Beratung/Meeting).
  ///
  /// QUELLE: `Firma.termine(tag)` — die Zeremonien des Tages. Eine grosse
  /// Zeremonie (Planning/Review/Retro/Refinement) versammelt das Team;
  /// das ist der belegbare Meeting-Kontext.
  final int gespraechsPaare;

  /// Wie viele HARTE Tage in Folge die Belegschaft schon schuftet.
  ///
  /// QUELLE: `Firma.verloreneTage` (durch schwere Huerden verlorene
  /// Arbeitstage) plus `Firma.huerden`. Beides sind echte Kennzahlen; ihre
  /// Summe waechst nur, wenn es wirklich hart war — der Beleg fuer
  /// "krank/erschoepft" nach mehreren schweren Tagen.
  final int harteTage;

  /// Wie viele Figuren das Team VERLASSEN (Krise mit Abwanderung).
  ///
  /// QUELLE: Krise (`kapitalStufe 2` oder Stimmung im Keller) ZUSAMMEN mit
  /// sichtbarer Abwesenheit (`blockierteTage`/`verzugTage`). Nur wenn beides
  /// gilt, deutet die Buehne einen Abgang an — eine normale Abwesenheit ist
  /// kein Abgang (siehe Ableitung).
  final int scheidendeFiguren;

  /// Ist heute ein ERFOLGSMOMENT? (Feiern).
  ///
  /// QUELLE: CI gruen UND hohe Stimmung UND Sprint kurz vor dem Ende
  /// (`sprintPhase >= 0.8`). Das ist der belegbare Abschluss-/Erfolgsmoment
  /// eines Sprints — genau dann wird in den Zeremonien gefeiert.
  final bool feiernd;

  const BueroSzene({
    this.teamgroesse = 4,
    this.stimmung = 60,
    this.qualitaet = 60,
    this.offeneBugs = 0,
    this.verzugTage = 0,
    this.kapitalStufe = 0,
    this.kiStufe = 0,
    this.sprintPhase = 0,
    this.ciGruen = true,
    this.blockierteTage = 0,
    this.neueFiguren = 0,
    this.gespraechsPaare = 0,
    this.harteTage = 0,
    this.scheidendeFiguren = 0,
    this.feiernd = false,
  });
}

/// Zeichnet die Buero-Szene. [t] ist die Leerlauf-Phase (0..1) — kein
/// Zufall, kein DateTime.
class BueroSzenePainter extends CustomPainter {
  final BueroSzene szene;

  /// Leerlauf-Phase 0..1 (wird von der Ansicht animiert).
  final double t;

  const BueroSzenePainter({required this.szene, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    _boden(canvas, size);
    _fenster(canvas, size);
    _whiteboard(canvas, size);
    _ciLampe(canvas, size);
    _tischeUndFiguren(canvas, size);
    _kiAnzeige(canvas, size);
    _stauMarker(canvas, size);
  }

  // --- Bausteine -----------------------------------------------------------

  void _boden(Canvas canvas, Size size) {
    final wand = Paint()..color = Marke.hintergrund;
    canvas.drawRect(Offset.zero & size, wand);
    // Fussboden unten — eine Stufe heller als die Wand.
    final boden = Paint()..color = Marke.kopfzeile;
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.62, size.width, size.height * 0.38),
      boden,
    );
    // Ein paar dezente Bodenlinien (Perspektive) — deterministisch gesetzt.
    final linie = Paint()
      ..color = Marke.rahmen
      ..strokeWidth = 1;
    for (var i = 1; i <= 4; i++) {
      final y = size.height * (0.62 + i * 0.09);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linie);
    }
  }

  void _fenster(Canvas canvas, Size size) {
    // Fenster rechts oben. Die "Akte"/Tageszeit steckt im Verzug: bei Verzug
    // faerbt sich der Himmel warm (Spaetnachmittag), sonst markenblau.
    final verzoegert = szene.verzugTage > 0;
    final himmel = verzoegert ? Marke.hinweis : Marke.blau;
    final r = Rect.fromLTWH(
      size.width * 0.66,
      size.height * 0.10,
      size.width * 0.26,
      size.height * 0.30,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = himmel.withValues(alpha: 0.22),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Marke.rahmenKarte,
    );
    // Sprossenkreuz.
    final kreuz = Paint()
      ..color = Marke.rahmenKarte
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(r.center.dx, r.top),
      Offset(r.center.dx, r.bottom),
      kreuz,
    );
    canvas.drawLine(
      Offset(r.left, r.center.dy),
      Offset(r.right, r.center.dy),
      kreuz,
    );
  }

  void _whiteboard(Canvas canvas, Size size) {
    // Die Tafel links mit dem Sprint-Board: kleine Karten je Spalte.
    final r = Rect.fromLTWH(
      size.width * 0.04,
      size.height * 0.08,
      size.width * 0.34,
      size.height * 0.34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(4)),
      Paint()..color = Marke.chip,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Marke.rahmenHoch,
    );
    // Drei Spalten (Backlog / In Arbeit / Fertig).
    const spalten = 3;
    final spBreite = r.width / spalten;
    final karte = Paint()..color = Marke.blau.withValues(alpha: 0.55);
    final fertig = Paint()..color = Marke.gruen.withValues(alpha: 0.65);
    for (var s = 0; s < spalten; s++) {
      final x = r.left + s * spBreite + 4;
      // Wie viele Karten je Spalte: aus der Sprint-Phase abgeleitet.
      final basis = szene.sprintPhase * 4;
      final n = s == 0
          ? (4 - basis).ceil().clamp(0, 4)
          : s == 1
              ? 1
              : basis.floor().clamp(0, 4);
      for (var k = 0; k < n; k++) {
        final y = r.top + 8 + k * 8;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, spBreite - 10, 5),
            const Radius.circular(1.5),
          ),
          s == 2 ? fertig : karte,
        );
      }
    }
  }

  void _ciLampe(Canvas canvas, Size size) {
    // Eine kleine Ampel oben in der Mitte: gruen = CI laeuft, rot = rot.
    final center = Offset(size.width * 0.55, size.height * 0.055);
    final farbe = szene.ciGruen ? Marke.gruen : _rot;
    // Puls: ein dezenter, deterministischer Ring bei roter CI.
    if (!szene.ciGruen) {
      final puls = 3 + (math.sin(t * 2 * math.pi) + 1) * 2;
      canvas.drawCircle(
        center,
        9 + puls,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = _rot.withValues(alpha: 0.5),
      );
    }
    canvas.drawCircle(center, 9, Paint()..color = farbe);
    canvas.drawCircle(
      center,
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Marke.rahmenHoch,
    );
  }

  void _tischeUndFiguren(Canvas canvas, Size size) {
    final anzahl = szene.teamgroesse.clamp(1, 12);
    // Zwei Reihen, damit auch 12 Figuren Platz haben.
    final proReihe = ((anzahl + 1) ~/ 2).clamp(1, 6);
    final reihen = ((anzahl / proReihe).ceil()).clamp(1, 2);
    final tischFarbe = Paint()..color = Marke.karteHoch;
    final tischKante = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Marke.rahmenKarte;
    var index = 0;
    for (var reihe = 0; reihe < reihen; reihe++) {
      final yReihe = size.height * (0.66 + reihe * 0.17);
      for (var s = 0; s < proReihe && index < anzahl; s++, index++) {
        final x = size.width * (0.10 + s * (0.80 / proReihe));
        final breite = size.width * (0.62 / proReihe);
        // Tisch.
        final tisch = Rect.fromLTWH(x, yReihe, breite, size.height * 0.045);
        canvas.drawRRect(
          RRect.fromRectAndRadius(tisch, const Radius.circular(3)),
          tischFarbe,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(tisch, const Radius.circular(3)),
          tischKante,
        );
        // Monitor — Qualitaet steuert die Helligkeit des Schirms.
        final schirm = Rect.fromLTWH(
          tisch.left + breite * 0.30,
          tisch.top - size.height * 0.055,
          breite * 0.40,
          size.height * 0.045,
        );
        canvas.drawRect(
          schirm,
          Paint()
            ..color = Marke.gruen
                .withValues(alpha: 0.25 + szene.qualitaet / 100 * 0.5),
        );
        // Offene Bugs: kleine rote Marker am Monitor.
        if (index < szene.offeneBugs.clamp(0, 12)) {
          canvas.drawCircle(
            Offset(schirm.right + 3, schirm.top + 2),
            3,
            Paint()..color = _rot,
          );
        }
        // Die Figur — Leerlauf aus Phase t und Index (KEIN Zufall).
        _figur(canvas, Offset(tisch.left + breite * 0.5, tisch.top), index);
      }
    }
  }

  /// Eine Figur: Kopf, Koerper, Arme. Die Arme wippen mit [t] und der
  /// Stimmung; der Index verschiebt die Phase, damit sie nicht synchron sind.
  void _figur(Canvas canvas, Offset fuss, int index) {
    final phase = (t + index * 0.13) * 2 * math.pi;
    final wipp = math.sin(phase) * 2.5;
    final kopfY = fuss.dy - 26 + wipp * 0.3;
    // Koerper.
    final koerper = Paint()
      ..color = Marke.blau.withValues(alpha: 0.5 + szene.stimmung / 100 * 0.4)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(fuss.dx, fuss.dy - 4), Offset(fuss.dx, kopfY + 4), koerper);
    // Arme wippen — Richtung haengt von der Stimmung ab.
    final armWinkel = 0.4 + (1 - szene.stimmung / 100) * 0.6;
    canvas.drawLine(
      Offset(fuss.dx, kopfY + 8),
      Offset(fuss.dx - 6, kopfY + 8 + wipp * armWinkel),
      koerper,
    );
    canvas.drawLine(
      Offset(fuss.dx, kopfY + 8),
      Offset(fuss.dx + 6, kopfY + 8 - wipp * armWinkel),
      koerper,
    );
    // Kopf.
    canvas.drawCircle(
      Offset(fuss.dx, kopfY),
      5,
      Paint()..color = Marke.hinweis.withValues(alpha: 0.85),
    );
  }

  void _kiAnzeige(Canvas canvas, Size size) {
    if (szene.kiStufe <= 0) return;
    // Kleine KI-Stufen-Anzeige unten rechts: ein Punkt je Stufe.
    final y = size.height * 0.93;
    final startX = size.width - 12;
    for (var i = 0; i < szene.kiStufe.clamp(0, 5); i++) {
      canvas.drawCircle(
        Offset(startX - i * 10, y),
        4,
        Paint()..color = Marke.meta,
      );
    }
  }

  void _stauMarker(Canvas canvas, Size size) {
    if (szene.blockierteTage <= 0) return;
    // Bei blockierten Tagen: ein Stau-Band in Warnfarbe am Boden.
    final r = Rect.fromLTWH(
      0,
      size.height * 0.88,
      size.width * (0.10 + szene.blockierteTage * 0.06).clamp(0.1, 0.6),
      4,
    );
    canvas.drawRect(r, Paint()..color = _rot.withValues(alpha: 0.7));
  }

  static const Color _rot = Farben.gefahr;

  @override
  bool shouldRepaint(BueroSzenePainter old) =>
      old.t != t ||
      old.szene.teamgroesse != szene.teamgroesse ||
      old.szene.stimmung != szene.stimmung ||
      old.szene.qualitaet != szene.qualitaet ||
      old.szene.offeneBugs != szene.offeneBugs ||
      old.szene.verzugTage != szene.verzugTage ||
      old.szene.kapitalStufe != szene.kapitalStufe ||
      old.szene.kiStufe != szene.kiStufe ||
      old.szene.sprintPhase != szene.sprintPhase ||
      old.szene.ciGruen != szene.ciGruen ||
      old.szene.blockierteTage != szene.blockierteTage ||
      // AAA-SZN-02 (Welle 12): die neuen belegten Datenlagen gehoeren in
      // den Repaint-Vergleich — sonst bliebe ein Gesicht stehen, obwohl
      // sich Onboarding/Meeting/harte Tage/Abgang/Feier geaendert haben.
      old.szene.neueFiguren != szene.neueFiguren ||
      old.szene.gespraechsPaare != szene.gespraechsPaare ||
      old.szene.harteTage != szene.harteTage ||
      old.szene.scheidendeFiguren != szene.scheidendeFiguren ||
      old.szene.feiernd != szene.feiernd;
}
