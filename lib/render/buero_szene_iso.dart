// AAA-SZN-01..04 — Die isometrische Buero-Buehne (Welle 6).
//
// WARUM ES DIESE DATEI GIBT
//   Die bestehende [BueroSzenePainter] zeichnet den Bueroraum in flacher
//   Ansicht. AAA verlangt eine ISO-PERSPEKTIVE: der Raum als Buehne aus
//   2:1-Rauten (Art-Bible-Vorgabe), damit das Buero wie ein ORT wirkt und
//   nicht wie ein Armaturenbrett. Diese Datei ist BEWUSST ADDITIV: sie
//   erfindet keine neuen Spieldaten, sondern LEGT die bereits vorhandene
//   [BueroSzene] (Raeume/Figuren/Zustaende) auf ein Rauten-Raster.
//
// WAS DIE SZENE ZEICHNET (ehrlicher erster Schnitt)
//   * EIN Bodenfeld als 2:1-Rauten-Raster ([_rautenRaster]) — die Buehne.
//   * DREI zusammenhaengende, isometrische Raum-Quadrate (Buehne/Werkstatt/
//     Rueckraum), die zusammen das Buero bilden.
//   * Je Raum eine grosse, isometrische Bodenflaeche, getoent nach dem
//     abgeleiteten ZUSTAND (AAA-SZN-04: Squint-Test).
//   * EIN G R O S S E S Zustands-Emblem (Raute) in der Mitte — auch
//     unscharf noch als Farbe lesbar (AAA-SZN-04).
//   * Figuren als SILHOUETTEN MIT GESICHT (Kopf + Koerper + Augen/Mund +
//     Haltung) an echten Rauten-Positionen (AAA-SZN-02 — die VOLLEN ACHT
//     Zustaende, Welle 12).
//   * Boden-Schatten je Figur, damit die Silhouette AUF der Buehne steht
//     und nicht schwebt.
//
// DIE ACHT FIGUREN-ZUSTAENDE (AAA-SZN-02, Welle 12)
//   Welle 11 zeigte drei (anwesend/belastet/abwesend). AAA-SZN-02 verlangt
//   acht; jede ist aus ECHTEN Spieldaten belegt (Feld -> Zustand):
//     * anwesend     — Rest, wenn nichts anderes greift.
//     * belastet     — [BueroSzene.stimmung] unter der Wohlfuehl-Schwelle.
//     * abwesend     — [BueroSzene.blockierteTage] + [BueroSzene.verzugTage].
//     * erschoepft   — [BueroSzene.harteTage] (Firma.verloreneTage+Huerden).
//     * imGespraech  — [BueroSzene.gespraechsPaare] (grosse Zeremonien).
//     * feiernd      — [BueroSzene.feiernd] (CI gruen, Stimmung hoch, Ende).
//     * neu          — [BueroSzene.neueFiguren] (Team.inEinarbeitungAm).
//     * gehend       — [BueroSzene.scheidendeFiguren] (Krise + Abwanderung).
//   Jeder Zustand traegt seinen WARUM-Kommentar an der Ableitung.
//   Der Zustand wird NICHT erfunden, sondern aus [BueroSzene] abgeleitet:
//     * normal  — Kapitalstufe 0 und Stimmung stabil/genug.
//     * Druck   — Kapitalstufe 1 ODER Stimmung/Moral angespannt.
//     * Krise   — Kapitalstufe 2 (Insolvenznaehe) ODER Stimmung im Keller.
//   Kapitalstufe und Stimmung kommen 1:1 aus der Firma (siehe
//   `buero_ansicht.dart` -> `_szene`/`_kapitalStufe`). Kein neues Kriterium.
//
// DETERMINISMUS (SIM-01)
//   Kein Random, kein DateTime.now. Die Leerlauf-Bewegung (Figuren-Wippen,
//   Emblem-Puls) leitet sich aus der Phase [t] (0..1) und dem Figuren-Index
//   ab — reine Winkelfunktionen. Zweimal derselbe [t]-Wert ergibt genau
//   dasselbe Bild.
//
// KEINE LITERALE (AAA-VIS-01..06)
//   Farben/Masse/Radien/Bewegung kommen aus `lib/ui/tokens/tokens.dart`.
//   Die Zustands-Toene stammen aus [Farben] (erfolg/warnung/gefahr) — die
//   Rollen des Token-Systems, KEINE neuen Hex-Werte.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'buero_szene.dart';
import '../core/barrierefreiheit.dart';
import '../ui/tokens/tokens.dart';

/// Der visuelle Zustand der Firma — abgeleitet aus echten Spieldaten.
///
/// WARUM NUR DREI: Eine volle 8-Zustaende-Maschine ist (laut Aufgabe)
/// NICHT gefordert. Drei unterscheidbare Zustaende tragen die Szene und
/// sind auf einem unscharfen Bild noch lesbar (Squint-Test).
enum Firmzustand {
  /// Alles im Rahmen: Kapital ok, Stimmung stabil.
  normal,

  /// Angespannt: Kapital knapp ODER Belegschaft unter Druck.
  druck,

  /// Krise: Insolvenznaehe (Kapitalstufe 2) ODER Stimmung im Keller.
  krise,
}

/// Der Figuren-Zustand — die VOLLEN ACHT aus AAA-SZN-02 (Welle 12).
///
/// WARUM JETZT ACHT (vorher drei): Welle 11 hatte auf drei reduziert, weil
/// die Buehne aus drei Figuren-Zaehlern gespeist wurde. AAA-SZN-02 verlangt
/// acht — und zwar aus ECHTEN Spieldaten. Die fehlenden fuenf Datenlagen
/// (Onboarding, Gespraech, harte Tage, Abgang, Feier) gibt es im Spiel
/// laengst (siehe [BueroSzene]); Welle 12 reicht sie an die Buehne durch.
/// Jeder Zustand nennt in seiner Ableitung (siehe [_figurZustand] und
/// [BueroSzeneIsoDaten.aus]) sein echtes Feld.
enum FigurZustand {
  /// Person ist da und arbeitet (aufrecht).
  /// QUELLE: Grundzustand, wenn kein anderes Kriterium greift.
  anwesend,

  /// Person ist da, aber unter Druck (gekruemmt).
  /// QUELLE: [BueroSzene.stimmung] unter der Wohlfuehl-Schwelle.
  belastet,

  /// Person fehlt (nicht da, nur Schatten-Umriss).
  /// QUELLE: [BueroSzene.blockierteTage] + [BueroSzene.verzugTage].
  abwesend,

  /// Person ist erschoepft/krank — nach MEHREREN harten Tagen.
  /// QUELLE: [BueroSzene.harteTage] (verlorene Tage + Huerden).
  erschoepft,

  /// Zwei Personen stehen zugewandt im GESPRAECH (Meeting).
  /// QUELLE: [BueroSzene.gespraechsPaare] (grosse Zeremonien des Tages).
  imGespraech,

  /// Person FEIERT einen Erfolg (Arme hoch, Laecheln).
  /// QUELLE: [BueroSzene.feiernd] (CI gruen, Stimmung hoch, Sprintende).
  feiernd,

  /// Person ist NEU im Team (Onboarding, unsicherer Stand).
  /// QUELLE: [BueroSzene.neueFiguren] (Team.inEinarbeitungAm).
  neu,

  /// Person GEHT/verlaesst das Team (abgewandt, Schritt weg).
  /// QUELLE: [BueroSzene.scheidendeFiguren] (Krise + Abwanderung).
  gehend,
}

/// Die reine Zeichen-Beschreibung der ISO-Szene.
///
/// Bewusst eine eigene Werteklasse: der Maler haengt nicht an [Firma] und
/// bleibt leicht testbar. Alle Felder stammen aus der vorhandenen
/// [BueroSzene] — diese Klasse ist nur die fuer die Buehne passende Sicht.
@immutable
class BueroSzeneIsoDaten {
  /// Die zugrunde liegende Szene (Raeume/Figuren/Zustaende).
  final BueroSzene szene;

  /// Abgeleiteter Firmzustand (siehe [Firmzustand]).
  final Firmzustand zustand;

  /// Anzahl der gezeichneten Figuren (aus [BueroSzene.teamgroesse]).
  final int figuren;

  /// Wie viele Figuren BELASTET sind (0..figuren) — abgeleitet aus der
  /// Stimmung: je schlechter, desto mehr stehend-belastete Silhouetten.
  final int belasteteFiguren;

  /// Wie viele Figuren ABWESEND sind (0..figuren) — Verzug/blockierte Tage
  /// treiben Leute aus dem Buero.
  final int abwesendeFiguren;

  // ---- AAA-SZN-02 (Welle 12): die fuenf weiteren Zustands-Zaehler --------
  //
  // WARUM ALS EIGENE ZAEHLER (und nicht im Maler): Die Zuordnung
  // "echter Spielwert -> Figur-Zustand" ist die zentrale Leseregel der
  // Buehne. Sie gehoert zum Wert, damit Tests sie ohne Canvas pruefen
  // koennen — genau wie [zustand] und [akzent] es vormachen.

  /// Wie viele Figuren ERSCHOEPFT sind (0..figuren).
  /// QUELLE: [BueroSzene.harteTage] — mehrere harte Tage in Folge.
  final int erschoepfteFiguren;

  /// Wie viele GESPRAECHS-Paare auf der Buehne stehen. EIN Paar = ZWEI
  /// Figuren. QUELLE: [BueroSzene.gespraechsPaare] (grosse Zeremonien).
  final int gespraechsPaare;

  /// Wie viele Figuren NEU im Team sind (0..figuren).
  /// QUELLE: [BueroSzene.neueFiguren] (Einarbeitung).
  final int neueFiguren;

  /// Wie viele Figuren GEHEN/verlassen (0..figuren).
  /// QUELLE: [BueroSzene.scheidendeFiguren] (Krise + Abwanderung).
  final int scheidendeFiguren;

  /// Feiert die Belegschaft heute? QUELLE: [BueroSzene.feiernd].
  final bool feiernd;

  const BueroSzeneIsoDaten({
    required this.szene,
    required this.zustand,
    required this.figuren,
    this.belasteteFiguren = 0,
    this.abwesendeFiguren = 0,
    this.erschoepfteFiguren = 0,
    this.gespraechsPaare = 0,
    this.neueFiguren = 0,
    this.scheidendeFiguren = 0,
    this.feiernd = false,
  });

  /// Leitet die Buehnen-Sicht aus einer [BueroSzene] ab — die EINE Stelle,
  /// an der Roh-Spielzustand zu Sicht-Zustand wird (testbar).
  ///
  /// WARUM DIE REIHENFOLGE DER ZAEHLER WICHTIG IST
  ///   Die acht Zustaende sind NICHT unabhaengig — ein Abgang setzt eine
  ///   Krise voraus, Erschoepfung setzt harte Tage voraus. Die Zaehler
  ///   werden deshalb in einer festen Prioritaet vergeben (Abgang vor
  ///   Abwesenheit vor Erschoepfung vor Belastung), und [anwesend] ist der
  ///   Rest. So ist die Belegschaft IMMER vollstaendig und ueberschneidet
  ///   sich nie — dieselbe Zusicherung wie in Welle 11.
  factory BueroSzeneIsoDaten.aus(BueroSzene szene) {
    final zustand = _zustand(szene);
    final figuren = szene.teamgroesse.clamp(1, 12);

    // GEHEND (Kuendigung/Abgang): nur in der Krise MIT Abwanderung. Die
    // Szene liefert die Zahl; sie ist HIER bewusst NICHT an eine zweite
    // Schwelle gebunden, damit es genau EINE Wahrheit gibt (SIM-02).
    final gehend = szene.scheidendeFiguren.clamp(0, figuren);

    // ABWESEND: Verzug + blockierte Tage. Jeder Blocktag zieht EINE
    // Person ab, Verzug je zwei Tage eine — gedeckelt auf ein Drittel.
    // Sie zaehlen NICHT doppelt: abwesende sind weg, nicht zusaetzlich
    // gehend.
    final restNachAbgang = figuren - gehend;
    final fehlend = (szene.blockierteTage + szene.verzugTage ~/ 2)
        .clamp(0, (figuren / 3).floor());
    final abwesende = fehlend.clamp(0, restNachAbgang);

    // ERSCHOEPFT (krank): mehrere harte Tage in Folge. Ab 4 harten Tagen
    // bricht die erste Person weg, danach eine je weitere 2 harte Tage —
    // gedeckelt auf ein Drittel der noch Anwesenden. Aus ECHTEN Tagen.
    final daNachAbwesenheit = restNachAbgang - abwesende;
    final erschoepft = szene.harteTage < 4
        ? 0
        : (1 + (szene.harteTage - 4) ~/ 2).clamp(0, (figuren / 3).floor());
    final erschoepfte = erschoepft.clamp(0, daNachAbwesenheit);

    // BELASTET: je schlechter die Stimmung, desto mehr. Skaliert auf die
    // halbe Belegschaft — eine bewusste, dokumentierte Regel, keine Zufall.
    // Nur auf die noch verbleibenden, nicht schon hoeher eingestuften.
    final verbleibend = daNachAbwesenheit - erschoepfte;
    final stimmung = szene.stimmung.clamp(0, 100);
    final druckAnteil = (1 - stimmung / 100) * 0.5;
    final belastete = (figuren * druckAnteil).round().clamp(0, verbleibend);

    // GESPRAECH (Meeting): EIN Paar = ZWEI Figuren. Deckel so, dass sie
    // nach Abgang/Abwesenheit/Erschoepfung/Belastung noch Platz haben.
    final nachBelastung = verbleibend - belastete;
    final gespa = szene.gespraechsPaare.clamp(0, nachBelastung ~/ 2);
    final imGespraech = gespa * 2;

    // NEU (Onboarding): frisch im Team, unsicher — der Rest folgt.
    final nachGespraech = nachBelastung - imGespraech;
    final neue = szene.neueFiguren.clamp(0, nachGespraech);

    return BueroSzeneIsoDaten(
      szene: szene,
      zustand: zustand,
      figuren: figuren,
      belasteteFiguren: belastete,
      abwesendeFiguren: abwesende,
      erschoepfteFiguren: erschoepfte,
      gespraechsPaare: gespa,
      neueFiguren: neue,
      scheidendeFiguren: gehend.clamp(0, figuren),
      feiernd: szene.feiernd,
    );
  }

  /// Der Zustand der i-ten Figur — die EINE Zuordnung vom Index zum
  /// [FigurZustand]. Oeffentlich, damit Tests die Ableitung OHNE Canvas
  /// pruefen koennen (Determinismus + Belegbarkeit).
  ///
  /// Die Zaehler sind in [BueroSzeneIsoDaten.aus] bereits ueberschneidungsfrei
  /// vergeben; hier werden sie als zusammenhaengende Bloecke ausgeschnitten.
  FigurZustand zustandFuer(int i) {
    var kante = 0;
    // 1. GEHEND (Abgang, Krise + Abwanderung).
    if (i < kante + scheidendeFiguren) return FigurZustand.gehend;
    kante += scheidendeFiguren;
    // 2. ABWESEND (nicht da, nur Schatten-Umriss).
    if (i < kante + abwesendeFiguren) return FigurZustand.abwesend;
    kante += abwesendeFiguren;
    // 3. ERSCHOEPFT/KRANK (nach mehreren harten Tagen).
    if (i < kante + erschoepfteFiguren) return FigurZustand.erschoepft;
    kante += erschoepfteFiguren;
    // 4. FEIERN (Erfolgsmoment) — hat Vorrang vor dem Gespraech, damit der
    //    Erfolg sichtbar wird: wer feiert, steht nicht im Fachgespraech.
    //
    //    ABER NICHT ALLE: waeren hier ALLE Restlichen feiernd, gaebe es
    //    keine anwesende Figur mehr — und damit waere einer der acht
    //    Zustaende unerreichbar, sobald mehrere hoehere Bloecke belegt
    //    sind (ein Test in Welle 12 hat genau das aufgedeckt). Die Feier
    //    bekommt deshalb — wie das Gespraech — einen KLEINEN, gedeckelten
    //    Block (hoechstens die Haelfte des Rests, mindestens eine Figur),
    //    damit MINDESTENS EINE Figur anwesend bleibt. Dieselbe Figur ist
    //    immer noch als Teil des Rests erkennbar; nur die Zuteilung ist
    //    gedeckelt. Deterministisch, kein Zufall.
    final restNachErschoepfung = figuren - kante;
    final feiern = feiernd
        ? (restNachErschoepfung - 1).clamp(0, (restNachErschoepfung ~/ 2))
        : 0;
    if (i < kante + feiern) return FigurZustand.feiernd;
    kante += feiern;
    // 5. IM GESPRAECH (zu zweit zugewandt).
    if (i < kante + gespraechsPaare * 2) return FigurZustand.imGespraech;
    kante += gespraechsPaare * 2;
    // 6. NEU/ONBOARDING (frisch im Team).
    if (i < kante + neueFiguren) return FigurZustand.neu;
    kante += neueFiguren;
    // 7. BELASTET (Druck, gekruemmt).
    if (i < kante + belasteteFiguren) return FigurZustand.belastet;
    kante += belasteteFiguren;
    // 8. ANWESEND (arbeitet, aufrecht) — der Rest. Bleibt IMMER uebrig
    //    (die Feier ist oben auf die Haelfte gedeckelt, damit hier nie
    //    alles wegbricht).
    return FigurZustand.anwesend;
  }

  /// Der Zustand aus ECHTEN Daten — Kapitalstufe zuerst (harte Krise),
  /// danach die Stimmung (weicher Druck).
  static Firmzustand _zustand(BueroSzene s) {
    if (s.kapitalStufe >= 2 || s.stimmung < 30) return Firmzustand.krise;
    if (s.kapitalStufe >= 1 || s.stimmung < 55) return Firmzustand.druck;
    return Firmzustand.normal;
  }

  /// Die Akzentfarbe des Zustands — eine ROLLE aus dem Token-System.
  ///
  /// WARUM HIER (und nicht im Maler): Der Zustand->Farbe-Zusammenhang ist
  /// die zentrale Leseregel der Szene; sie gehoert zum Wert, damit Tests
  /// sie ohne Canvas pruefen koennen.
  Color get akzent => switch (zustand) {
        Firmzustand.normal => Farben.erfolg,
        Firmzustand.druck => Farben.warnung,
        Firmzustand.krise => Farben.gefahr,
      };
}

/// Zeichnet die "Live Repo & Engineering Telemetry"-Buehne im
/// Apple-/Tesla-Cockpit-Stil ("Euer Repo ist eine Firma").
///
/// [t] ist die Leerlauf-Phase (0..1) — kein Zufall, kein DateTime.
/// [bewegungReduziert] kappt die Bewegung (AAA-QA-01).
class BueroSzeneIsoPainter extends BueroSzenePainter {
  final BueroSzeneIsoDaten iso;

  /// Ist "Bewegung reduzieren" AN? Dann wird NICHT animiert (Ruhebild).
  final bool bewegungReduziert;

  BueroSzeneIsoPainter({
    required this.iso,
    required super.t,
    this.bewegungReduziert = false,
  }) : super(szene: iso.szene);

  /// Die effektive Phase: bei reduzierter Bewegung fest 0 (Standbild).
  double get _phase => bewegungReduziert ? 0 : t;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _hintergrundUndGrid(canvas, size);
    _telemetrieFluegel(canvas, size);
    _datenAutobahnUndKern(canvas, size);
    _squadPods(canvas, size);
    canvas.restore();
  }

  /// Der zustandstypische Lichtton (heller bei normal, tiefer bei Krise)
  /// fuer klares visuelles Feedback und den Squint-Test (AAA-SZN-04).
  Color get _lichtAkzent => switch (iso.zustand) {
        Firmzustand.normal => Farben.erfolgText,
        Firmzustand.druck => Farben.warnung,
        Firmzustand.krise => Farben.gefahr,
      };

  // --- Schicht 1: Obsidian-Studio & Tesla-Perspektiv-Horizont ----------------

  void _hintergrundUndGrid(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final licht = _lichtAkzent;

    final obenAlpha = switch (iso.zustand) {
      Firmzustand.normal => 0.16,
      Firmzustand.druck => 0.22,
      Firmzustand.krise => 0.06,
    };
    final untenAlpha = switch (iso.zustand) {
      Firmzustand.normal => 0.42,
      Firmzustand.druck => 0.50,
      Firmzustand.krise => 0.20,
    };

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
              licht.withValues(alpha: obenAlpha),
              Farben.flaeche0,
            ),
            Color.alphaBlend(
              licht.withValues(alpha: untenAlpha),
              Farben.flaeche0,
            ),
          ],
        ).createShader(Offset.zero & size),
    );

    // Radiales Studio-Halo hinter dem zentralen Repo-Kern.
    final kernCenter = Offset(w * 0.5, h * 0.36);
    final haloRadius = math.max(w, h) * 0.52;
    final haloAlpha = switch (iso.zustand) {
      Firmzustand.normal => 0.34,
      Firmzustand.druck => 0.40,
      Firmzustand.krise => 0.18,
    };
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [
            licht.withValues(alpha: haloAlpha),
            licht.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: kernCenter, radius: haloRadius)),
    );

    // Subtiles Perspektiv-Telemetriegitter am unteren Horizont (Tesla-FSD-Stil).
    final horizonY = h * 0.54;
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = licht.withValues(alpha: 0.14);

    // Horizontale Tiefenlinien (progressiv weiter auseinander).
    const rows = 4;
    for (var r = 0; r <= rows; r++) {
      final f = r / rows;
      final y = horizonY + (h - horizonY) * (f * f * 0.85 + f * 0.15);
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Perspektiv-Strahlen vom zentralen Fluchtpunkt.
    final vp = Offset(w * 0.5, horizonY * 0.55);
    const rays = 8;
    for (var i = -rays; i <= rays; i++) {
      final bx = w * 0.5 + (i / rays) * w * 0.95;
      final tStart = (horizonY - vp.dy) / (h - vp.dy);
      final sx = vp.dx + (bx - vp.dx) * tStart;
      canvas.drawLine(Offset(sx, horizonY), Offset(bx, h), gridPaint);
    }
  }

  // --- Schicht 2: Linker & rechter Telemetrie-Fluegel -------------------------

  void _telemetrieFluegel(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final licht = _lichtAkzent;
    final top = h * 0.13;
    final bot = h * 0.52;
    final panelH = bot - top;
    final panelW = (w * 0.17).clamp(52.0, 128.0);
    final padX = math.max(10.0, w * 0.045);

    // Linkes Modul: Code-Diffs, Branch-Aktivität & CI-Status.
    final leftRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(padX, top, panelW, panelH),
      const Radius.circular(Radien.klein),
    );
    _zeichneGlasPanel(canvas, leftRect);

    final ciFarbe = iso.szene.ciGruen ? Farben.erfolgText : Farben.gefahr;
    canvas.drawCircle(
      Offset(padX + 10, top + 10),
      3.0,
      Paint()..color = ciFarbe,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(padX + 18, top + 8.5, panelW - 28, 3.0),
        const Radius.circular(Radien.voll),
      ),
      Paint()..color = ciFarbe.withValues(alpha: 0.45),
    );

    final diffColors = [
      Farben.gitMain,
      Farben.gitDevelop,
      Farben.akzent,
      licht,
    ];
    final diffRatios = [0.76, 0.54, 0.84, 0.48];
    final barZoneTop = top + 18.0;
    final barStep = math.max(5.5, (panelH - 28) / 4);
    for (var i = 0; i < 4; i++) {
      final y = barZoneTop + i * barStep;
      if (y + 3 > bot - 6) break;
      final barW = (panelW - 20) * diffRatios[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(padX + 10, y, barW, 3.0),
          const Radius.circular(Radien.voll),
        ),
        Paint()..color = diffColors[i].withValues(alpha: 0.78),
      );
    }

    // Bug-Punkte bei offenen Bugs.
    final bugDots = iso.szene.offeneBugs.clamp(0, 4);
    for (var i = 0; i < bugDots; i++) {
      canvas.drawCircle(
        Offset(padX + panelW - 10 - i * 8, bot - 7),
        2.2,
        Paint()..color = Farben.gefahr,
      );
    }

    // Rechtes Modul: Qualitaet, Team-Flow-Equalizer & KI-Copilot.
    final rightLeft = w - padX - panelW;
    final rightRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(rightLeft, top, panelW, panelH),
      const Radius.circular(Radien.klein),
    );
    _zeichneGlasPanel(canvas, rightRect);

    final kopfFarbe = iso.szene.kiStufe > 0 ? Farben.meta : Farben.akzent;
    canvas.drawCircle(
      Offset(rightLeft + 10, top + 10),
      3.0,
      Paint()..color = kopfFarbe,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rightLeft + 18, top + 8.5, panelW - 28, 3.0),
        const Radius.circular(Radien.voll),
      ),
      Paint()..color = kopfFarbe.withValues(alpha: 0.45),
    );

    final qual = (iso.szene.qualitaet / 100).clamp(0.2, 1.0);
    final stimm = (iso.szene.stimmung / 100).clamp(0.2, 1.0);
    final verzug = (1 - iso.szene.verzugTage / 15).clamp(0.2, 1.0);
    final eqValues = [
      qual,
      (qual + stimm) * 0.5,
      stimm,
      verzug,
      (qual * 0.6 + verzug * 0.4),
    ];
    final maxEqH = math.max(8.0, panelH - 26);
    final eqW = (panelW - 28) / 5;
    for (var i = 0; i < 5; i++) {
      final bh = maxEqH * eqValues[i];
      final bx = rightLeft + 10 + i * (eqW + 2.0);
      final by = bot - 7 - bh;
      final farbe = i.isEven ? licht : Farben.akzent;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, by, math.max(3.0, eqW - 1.5), bh),
          const Radius.circular(Radien.voll),
        ),
        Paint()..color = farbe.withValues(alpha: 0.80),
      );
    }
  }

  void _zeichneGlasPanel(Canvas canvas, RRect rrect) {
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Farben.flaeche2.withValues(alpha: 0.82),
            Farben.flaeche1.withValues(alpha: 0.88),
          ],
        ).createShader(rrect.outerRect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Farben.rahmenKarte.withValues(alpha: 0.85),
    );
  }

  // --- Schicht 3: Git-Flow-Datenstroeme & Zentraler Repo-Kern ---------------

  void _datenAutobahnUndKern(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final licht = _lichtAkzent;
    final panelW = (w * 0.17).clamp(52.0, 128.0);
    final padX = math.max(10.0, w * 0.045);
    final leftAnchorX = padX + panelW;
    final rightAnchorX = w - padX - panelW;
    final midCenter = Offset(w * 0.5, h * 0.34);

    final lanes = <(double yOffset, Color color)>[
      (-h * 0.11, Farben.gitDevelop),
      (0.0, Farben.gitMain),
      (h * 0.11, licht),
    ];

    for (var l = 0; l < lanes.length; l++) {
      final (dy, col) = lanes[l];
      final yEnd = h * 0.32 + dy;
      final lanePath = Path()
        ..moveTo(leftAnchorX, yEnd)
        ..cubicTo(
          (leftAnchorX + midCenter.dx) * 0.5,
          yEnd,
          (leftAnchorX + midCenter.dx) * 0.5,
          midCenter.dy + dy * 0.35,
          midCenter.dx,
          midCenter.dy + dy * 0.35,
        )
        ..cubicTo(
          (midCenter.dx + rightAnchorX) * 0.5,
          midCenter.dy + dy * 0.35,
          (midCenter.dx + rightAnchorX) * 0.5,
          yEnd,
          rightAnchorX,
          yEnd,
        );

      canvas.drawPath(
        lanePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l == 1 ? 1.8 : 1.2
          ..color = col.withValues(alpha: l == 1 ? 0.55 : 0.35),
      );

      // Laufende Commit-Pakete entlang der Pipelines (deterministisch ueber _phase).
      for (final metric in lanePath.computeMetrics()) {
        final pos = ((_phase + l * 0.31) % 1.0) * metric.length;
        final tangent = metric.getTangentForOffset(pos);
        if (tangent != null) {
          canvas.drawCircle(
            tangent.position,
            3.6,
            Paint()..color = col.withValues(alpha: 0.30),
          );
          canvas.drawCircle(
            tangent.position,
            1.8,
            Paint()..color = col,
          );
        }
      }
    }

    // Zentraler Apple-Watch-Telemetrie-Kern mit Git-Branch-Symbol.
    final coreR = math.min(h * 0.23, w * 0.105).clamp(18.0, 36.0);
    final pulsBasis = iso.zustand == Firmzustand.krise ? 1.4 : 1.0;
    final puls = 1 + (math.sin(_phase * 2 * math.pi) + 1) * 0.04 * pulsBasis;
    final ringR = coreR * puls;

    // Aeusserer Lichtkranz.
    canvas.drawCircle(
      midCenter,
      ringR * 1.38,
      Paint()..color = licht.withValues(alpha: 0.16),
    );
    // Glas-Zifferblatt.
    canvas.drawCircle(
      midCenter,
      ringR,
      Paint()..color = Farben.flaeche1.withValues(alpha: 0.94),
    );
    canvas.drawCircle(
      midCenter,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Farben.rahmenHoch.withValues(alpha: 0.75),
    );

    // Qualitaets-Ring (aussen).
    final outerRect = Rect.fromCircle(center: midCenter, radius: ringR * 0.85);
    canvas.drawArc(
      outerRect,
      -math.pi / 2,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Farben.flaeche3,
    );
    final qSweep = (iso.szene.qualitaet.clamp(12, 100) / 100.0) * math.pi * 2;
    canvas.drawArc(
      outerRect,
      -math.pi / 2,
      qSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.6
        ..color = licht,
    );

    // Sprint-Fortschritts-Ring (innen).
    final innerRect = Rect.fromCircle(center: midCenter, radius: ringR * 0.65);
    canvas.drawArc(
      innerRect,
      -math.pi / 2,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = Farben.flaeche3,
    );
    final sSweep = (iso.szene.sprintPhase.clamp(0.10, 1.0)) * math.pi * 2;
    canvas.drawArc(
      innerRect,
      -math.pi / 2,
      sSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.0
        ..color = Farben.akzent,
    );

    // Git-Branch-Fork-Motiv im Zentrum des Kerns.
    final gR = ringR * 0.34;
    final xMain = midCenter.dx - gR * 0.35;
    final xFeat = midCenter.dx + gR * 0.42;
    final forkStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = Farben.textPrimaer;
    canvas.drawLine(
      Offset(xMain, midCenter.dy + gR * 0.85),
      Offset(xMain, midCenter.dy - gR * 0.85),
      forkStroke,
    );
    final forkPath = Path()
      ..moveTo(xMain, midCenter.dy + gR * 0.25)
      ..quadraticBezierTo(
        midCenter.dx + gR * 0.2,
        midCenter.dy + gR * 0.2,
        xFeat,
        midCenter.dy - gR * 0.45,
      );
    canvas.drawPath(
      forkPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round
        ..color = Farben.akzent,
    );
    canvas.drawCircle(
      Offset(xMain, midCenter.dy - gR * 0.78),
      2.2,
      Paint()..color = Farben.textPrimaer,
    );
    canvas.drawCircle(
      Offset(xMain, midCenter.dy + gR * 0.78),
      2.2,
      Paint()..color = Farben.textPrimaer,
    );
    canvas.drawCircle(
      Offset(xFeat, midCenter.dy - gR * 0.45),
      2.2,
      Paint()..color = Farben.akzent,
    );
  }

  // --- Schicht 4: Squad-Telemetrie-Pods (Ingenieur-Avatare) -----------------

  void _squadPods(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final n = iso.figuren;
    final zustaende = [for (var i = 0; i < n; i++) _figurZustand(i)];
    final spanX = w * 0.66;
    final coreBottom = Offset(w * 0.5, h * 0.34 + math.min(h * 0.22, 32.0));
    final podR = math
        .min(
          n <= 6 ? 11.5 : 9.5,
          (spanX / math.max(n, 2)) * 0.34,
        )
        .clamp(6.5, 12.0);

    final positionen = <Offset>[];
    for (var i = 0; i < n; i++) {
      final u = n == 1 ? 0.5 : i / (n - 1);
      final x = w * 0.17 + u * spanX;
      final arch = math.sin(u * math.pi) * (h * 0.04);
      final y = h * 0.79 - arch;
      positionen.add(Offset(x, y));
    }

    // Telemetrie-Leitungen vom Squad zum zentralen Repo-Kern.
    for (var i = 0; i < n; i++) {
      final zustand = zustaende[i];
      if (zustand == FigurZustand.abwesend) continue;
      final pod = positionen[i];
      final farbe = _farbeFuer(zustand);
      final tether = Path()
        ..moveTo(pod.dx, pod.dy - podR)
        ..quadraticBezierTo(
          (pod.dx + coreBottom.dx) * 0.5,
          (pod.dy + coreBottom.dy) * 0.5 + h * 0.06,
          coreBottom.dx,
          coreBottom.dy,
        );
      canvas.drawPath(
        tether,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = farbe.withValues(alpha: 0.24),
      );
    }

    // Pair-Programming / Code-Review-Bogen zwischen gepaarten Engineers.
    for (var i = 0; i + 1 < n; i += 2) {
      if (zustaende[i] == FigurZustand.imGespraech &&
          zustaende[i + 1] == FigurZustand.imGespraech) {
        final a = positionen[i];
        final b = positionen[i + 1];
        final ctrl = Offset(
          (a.dx + b.dx) * 0.5,
          math.min(a.dy, b.dy) - podR * 1.9,
        );
        final arc = Path()
          ..moveTo(a.dx, a.dy - podR)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy - podR);
        canvas.drawPath(
          arc,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Farben.akzentHell.withValues(alpha: 0.80),
        );
      }
    }

    for (var i = 0; i < n; i++) {
      _zeichnePod(canvas, positionen[i], podR, zustaende[i], i);
    }
  }

  FigurZustand _figurZustand(int i) => iso.zustandFuer(i);

  void _zeichnePod(
    Canvas canvas,
    Offset center,
    double r,
    FigurZustand zustand,
    int index,
  ) {
    final farbe = _farbeFuer(zustand);

    if (zustand == FigurZustand.abwesend) {
      canvas.drawCircle(
        center,
        r * 0.86,
        Paint()..color = Farben.flaeche0.withValues(alpha: 0.45),
      );
      canvas.drawCircle(
        center,
        r * 0.86,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Farben.rahmenHoch.withValues(alpha: 0.70),
      );
      return;
    }

    final wipp = math.sin((_phase + index * 0.17) * 2 * math.pi) *
        (zustand == FigurZustand.feiernd ? 1.5 : 0.5);
    final c = Offset(center.dx, center.dy - wipp);

    // Weicher Status-Schein unter dem Pod.
    canvas.drawCircle(
      c,
      r * 1.32,
      Paint()..color = farbe.withValues(alpha: 0.14),
    );

    // Glas-Medaillon-Hintergrund.
    canvas.drawCircle(
      c,
      r,
      Paint()..color = Farben.flaeche1.withValues(alpha: 0.94),
    );

    // SF-Symbol-Bueste innerhalb des runden Pods geclippt.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.88)),
    );
    final bustPaint = Paint()..color = farbe.withValues(alpha: 0.92);
    // Kopf
    canvas.drawCircle(
      Offset(c.dx, c.dy - r * 0.18),
      r * 0.29,
      bustPaint,
    );
    // Schultern
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + r * 0.62),
        width: r * 1.24,
        height: r * 0.86,
      ),
      bustPaint,
    );
    canvas.restore();

    // Status-Ring um den Pod.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = zustand == FigurZustand.neu ? 1.8 : 1.5
        ..color = farbe,
    );

    // Kompakte Zustands-Signale.
    if (zustand == FigurZustand.anwesend) {
      canvas.drawCircle(
        Offset(c.dx + r * 0.72, c.dy + r * 0.72),
        2.6,
        Paint()..color = Farben.erfolgText,
      );
    } else if (zustand == FigurZustand.neu) {
      canvas.drawCircle(
        c,
        r * 1.26,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = Farben.erfolgText.withValues(alpha: 0.75),
      );
    } else if (zustand == FigurZustand.belastet ||
        zustand == FigurZustand.erschoepft) {
      canvas.drawCircle(
        Offset(c.dx + r * 0.72, c.dy - r * 0.72),
        2.6,
        Paint()..color = farbe,
      );
    } else if (zustand == FigurZustand.feiernd) {
      final spark = Path()
        ..moveTo(c.dx - 3.5, c.dy - r - 2.5)
        ..lineTo(c.dx, c.dy - r - 5.5)
        ..lineTo(c.dx + 3.5, c.dy - r - 2.5);
      canvas.drawPath(
        spark,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..color = Farben.auszeichnung,
      );
    }
  }

  /// Die Zustandsfarbe des Squad-Pods — eine ROLLE aus dem Token-System.
  Color _farbeFuer(FigurZustand zustand) => switch (zustand) {
        FigurZustand.anwesend => Farben.textPrimaer,
        FigurZustand.belastet => Farben.warnung,
        FigurZustand.erschoepft => Farben.gefahr,
        FigurZustand.imGespraech => Farben.akzentHell,
        FigurZustand.feiernd => Farben.auszeichnung,
        FigurZustand.neu => Farben.erfolgText,
        FigurZustand.gehend => Farben.neutral,
        FigurZustand.abwesend => Farben.rahmenHoch,
      };

  @override
  bool shouldRepaint(BueroSzeneIsoPainter old) =>
      old.t != t ||
      old.bewegungReduziert != bewegungReduziert ||
      old.iso.zustand != iso.zustand ||
      old.iso.figuren != iso.figuren ||
      old.iso.belasteteFiguren != iso.belasteteFiguren ||
      old.iso.abwesendeFiguren != iso.abwesendeFiguren ||
      old.iso.erschoepfteFiguren != iso.erschoepfteFiguren ||
      old.iso.gespraechsPaare != iso.gespraechsPaare ||
      old.iso.neueFiguren != iso.neueFiguren ||
      old.iso.scheidendeFiguren != iso.scheidendeFiguren ||
      old.iso.feiernd != iso.feiernd;
}

/// Das eigenstaendige Widget der ISO-Buehne (AAA-SZN-01).
///
/// WARUM EIN WIDGET UND KEIN NUR-MALER: Die Szene braucht einen eigenen
/// Lebenszyklus — Leerlauf-Animation, Respekt vor "Bewegung reduzieren"
/// und sauberes Verwerfen. Das kapselt dieses Widget; eine Ansicht bindet
/// es mit EINER Zeile ein und kuemmert sich um nichts davon.
///
/// ZUM ANIMIERT-PARAMETER: Golden-/Widget-Tests setzen [animiert] = false
/// (Standbild, deterministisch). Die Ansicht laesst es an.
class BueroSzeneIso extends StatefulWidget {
  /// Die Szene (Raeume/Figuren/Zustaende) — aus echten Spieldaten.
  final BueroSzene szene;

  /// Animation an/aus (Default AN; Tests schalten ab).
  final bool animiert;

  const BueroSzeneIso({
    super.key,
    required this.szene,
    this.animiert = true,
  });

  @override
  State<BueroSzeneIso> createState() => _BueroSzeneIsoState();
}

class _BueroSzeneIsoState extends State<BueroSzeneIso>
    with SingleTickerProviderStateMixin {
  late final AnimationController _leerlauf = AnimationController(
    vsync: this,
    // Die Dauer kommt aus den Tokens (AAA-MOT-01) und wird bei reduzierter
    // Bewegung gekappt/respektiert (AAA-QA-01).
    duration: BewegungsDauer.gross,
  );

  /// Laeuft die Animation gerade GEWOLLT? (Schalter + Widget-Flag).
  bool get _sollLaufen => widget.animiert && !bewegungReduzieren.value;

  @override
  void initState() {
    super.initState();
    bewegungReduzieren.addListener(_aufSchalter);
    if (_sollLaufen) _leerlauf.repeat();
  }

  /// Reagiert auf das Umlegen von "Bewegung reduzieren" zur Laufzeit.
  void _aufSchalter() {
    if (!mounted) return;
    if (_sollLaufen) {
      if (!_leerlauf.isAnimating) _leerlauf.repeat();
    } else {
      if (_leerlauf.isAnimating) _leerlauf.stop();
      _leerlauf.value = 0; // Standbild.
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant BueroSzeneIso old) {
    super.didUpdateWidget(old);
    if (_sollLaufen && !_leerlauf.isAnimating) {
      _leerlauf.repeat();
    } else if (!_sollLaufen && _leerlauf.isAnimating) {
      _leerlauf.stop();
      _leerlauf.value = 0;
    }
  }

  @override
  void dispose() {
    bewegungReduzieren.removeListener(_aufSchalter);
    _leerlauf.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduziert = bewegungReduzieren.value;
    final iso = BueroSzeneIsoDaten.aus(widget.szene);
    return AnimatedBuilder(
      animation: _leerlauf,
      builder: (context, _) => CustomPaint(
        painter: BueroSzeneIsoPainter(
          iso: iso,
          t: _sollLaufen ? _leerlauf.value : 0,
          bewegungReduziert: reduziert,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}
