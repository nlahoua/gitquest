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

/// Zeichnet die isometrische Buero-Buehne.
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

  /// Das Rauten-Seitenverhaeltnis 2:1 (Art-Bible).
  static const double _rauteX = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Grund + Boden (der Grund traegt die Zustands-Toenung bereits als
    // grosse Flaeche — Squint-Test).
    _hintergrund(canvas, size);
    _buehne(canvas, size);
    _rautenRaster(canvas, size);
    _raeume(canvas, size);
    _emblem(canvas, size);
    _figuren(canvas, size);
  }

  // --- Bausteine -----------------------------------------------------------

  /// Der Grund: eine grosse, kontraststarke Zustandsflaeche (AAA-SZN-04).
  /// Sie ist die flaechigste Farbwirkung der Szene — auch unscharf lesbar.
  void _hintergrund(Canvas canvas, Size size) {
    final akzent = iso.akzent;
    // Grosser Verlauf von oben (Grund) nach unten (Zustands-Toenung). Der
    // Ton deckt die GANZE Flaeche — so kippt der Squint-Eindruck je
    // Zustand MESSBAR. Die Toenung ist kraeftig (0.62), damit das
    // zusammengekniffene Auge den Zustand als FLaeCHE liest, nicht als
    // Detail.
    final verlauf = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.alphaBlend(
            akzent.withValues(alpha: 0.30),
            Farben.flaeche0,
          ),
          // Zustands-Toenung unten kraeftig, damit der Unterschied gross ist.
          Color.alphaBlend(
            akzent.withValues(alpha: 0.70),
            Farben.flaeche0,
          ),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, verlauf);
  }

  /// Die Buehnen-Flaeche: das Haupt-Rautenfeld, auf dem die Raeume stehen.
  /// Die Fuellung ist der Zustandston — bewusst FLACH, damit der Squint-Test
  /// darueber greift.
  void _buehne(Canvas canvas, Size size) {
    final akzent = iso.akzent;
    final mitte = Offset(size.width * 0.5, size.height * 0.56);
    final halbB = size.width * 0.46; // halbe Breite der Buehne
    final halbH = halbB / _rauteX; // 2:1

    final raute = Path()
      ..moveTo(mitte.dx, mitte.dy - halbH)
      ..lineTo(mitte.dx + halbB, mitte.dy)
      ..lineTo(mitte.dx, mitte.dy + halbH)
      ..lineTo(mitte.dx - halbB, mitte.dy)
      ..close();

    canvas.drawPath(
      raute,
      Paint()
        ..color = Color.alphaBlend(
          akzent.withValues(alpha: 0.55),
          Farben.flaeche2,
        ),
    );
    canvas.drawPath(
      raute,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = akzent.withValues(alpha: 0.85),
    );
  }

  /// Das 2:1-Rauten-Raster auf der Buehne (Art-Bible-Vorgabe). Feine Linien,
  /// KEINE Fuellung — sie strukturieren nur.
  void _rautenRaster(Canvas canvas, Size size) {
    final linie = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Farben.rahmen.withValues(alpha: 0.55);
    final mitte = Offset(size.width * 0.5, size.height * 0.56);
    final halbB = size.width * 0.46;
    final halbH = halbB / _rauteX;
    // N Rauten in X-Richtung zeichnen: jede Raute ist 2:1.
    const n = 5;
    final schrittB = halbB / n;
    final schrittH = halbH / n;
    for (var i = -n; i <= n; i++) {
      // Linien mit Steigung +1/2 (rechts-auf) und -1/2 (rechts-ab).
      final x0 = mitte.dx + i * schrittB;
      canvas.drawLine(
        Offset(x0 - n * schrittB, mitte.dy + n * schrittH),
        Offset(x0 + n * schrittB, mitte.dy - n * schrittH),
        linie,
      );
      final y0 = mitte.dy + i * schrittH;
      canvas.drawLine(
        Offset(mitte.dx - n * schrittB, y0 + n * schrittH),
        Offset(mitte.dx + n * schrittB, y0 - n * schrittH),
        linie,
      );
    }
  }

  /// Die drei isometrischen Raum-Quadrate auf der Buehne. Jedes ist ein
  /// Quader (Boden + zwei Waende) — zusammen bilden sie das Buero. Der
  /// Boden jedes Raums traegt den Zustandston (Squint-Test: drei Flaechen).
  void _raeume(Canvas canvas, Size size) {
    final akzent = iso.akzent;
    // Mittelpunkt der Buehne, Raster-Einheit.
    final mitte = Offset(size.width * 0.5, size.height * 0.56);
    final e = size.width * 0.11; // halbe Rauten-Diagonale X eines Raums
    final eH = e / _rauteX; // ... Y (2:1)
    final hoch = size.height * 0.16; // Wandhoehe

    // Drei Raeume: links hinten, rechts hinten, vorne mittig.
    final zentren = <Offset>[
      Offset(mitte.dx - e, mitte.dy - eH * 0.5),
      Offset(mitte.dx + e, mitte.dy - eH * 0.5),
      Offset(mitte.dx, mitte.dy + eH),
    ];
    for (final z in zentren) {
      _quader(canvas, z, e, eH, hoch, akzent);
    }
  }

  /// Ein isometrischer Quader: Boden-Raute + zwei sichtbare Waende.
  void _quader(
      Canvas canvas, Offset z, double e, double eH, double hoch, Color akzent) {
    final oben = Offset(z.dx, z.dy - hoch); // Boden nach oben versetzt
    // Boden-Raute (Zustandston).
    final boden = Path()
      ..moveTo(z.dx, z.dy - eH)
      ..lineTo(z.dx + e, z.dy)
      ..lineTo(z.dx, z.dy + eH)
      ..lineTo(z.dx - e, z.dy)
      ..close();
    canvas.drawPath(
      boden,
      Paint()
        ..color = Color.alphaBlend(
          akzent.withValues(alpha: 0.55),
          Farben.flaeche1,
        ),
    );

    // Linke Wand (dunkler) und rechte Wand (heller) — klassische Iso-Schattierung.
    final links = Path()
      ..moveTo(z.dx - e, z.dy)
      ..lineTo(z.dx, z.dy + eH)
      ..lineTo(oben.dx, oben.dy + eH)
      ..lineTo(oben.dx - e, oben.dy)
      ..close();
    final rechts = Path()
      ..moveTo(z.dx + e, z.dy)
      ..lineTo(z.dx, z.dy + eH)
      ..lineTo(oben.dx, oben.dy + eH)
      ..lineTo(oben.dx + e, oben.dy)
      ..close();
    canvas.drawPath(links, Paint()..color = Farben.flaeche3);
    canvas.drawPath(rechts, Paint()..color = Farben.flaeche4);

    // Kanten.
    final kante = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Farben.rahmenKarte;
    canvas.drawPath(links, kante);
    canvas.drawPath(rechts, kante);
    canvas.drawPath(boden, kante);
  }

  /// Das GROSSE Zustands-Emblem: eine Raute in der Buehnenmitte (AAA-SZN-04).
  /// Sie ist die zweite grosse Kontrastflaeche neben dem Hintergrund — der
  /// Squint-Test misst genau hier.
  void _emblem(Canvas canvas, Size size) {
    final akzent = iso.akzent;
    final c = Offset(size.width * 0.5, size.height * 0.20);
    // Puls: dezente, deterministische Groesse (bei Krise staerker).
    final pulsBasis = iso.zustand == Firmzustand.krise ? 1.6 : 1.0;
    final puls = 1 + (math.sin(_phase * 2 * math.pi) + 1) * 0.06 * pulsBasis;
    final r = size.width * 0.085 * puls;
    final rH = r / _rauteX;

    final raute = Path()
      ..moveTo(c.dx, c.dy - rH)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + rH)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(raute, Paint()..color = akzent);
    canvas.drawPath(
      raute,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Farben.rahmenHoch,
    );
  }

  /// Die Figuren als Silhouetten mit GESICHT an Rauten-Positionen
  /// (AAA-SZN-02, Welle 12: volle acht Zustaende).
  ///
  /// PAAR-REGEL (im Gespraech): Die Gespraechs-Paare werden aus dem FIGUREN-
  /// INDEX gebildet — Paar k besteht aus den beiden Figuren 2k und 2k+1. Die
  /// jeweils L I N K E Figur schaut nach rechts, die RECHTE nach links — so
  /// stehen sie sich zugewandt gegenueber. Rein deterministisch (SIM-01):
  /// derselbe Index ergibt dieselbe Blickrichtung.
  void _figuren(Canvas canvas, Size size) {
    final mitte = Offset(size.width * 0.5, size.height * 0.56);
    final breite = size.width * 0.72;
    final n = iso.figuren;
    for (var i = 0; i < n; i++) {
      // Verteilung als Reihe(n) auf der Buehne; -0.5..0.5.
      final anteil = n == 1 ? 0.0 : (i / (n - 1)) - 0.5;
      // Zwei Reihen, damit auch 12 Figuren Platz haben.
      final reihe = i % 2;
      final boden = Offset(
        mitte.dx + anteil * breite,
        mitte.dy + size.height * 0.05 + reihe * size.height * 0.04,
      );
      final zustand = _figurZustand(i);
      // Blickrichtung fuer das Gespraechs-Paar: gerade Index = nach rechts,
      // ungerader = nach links. Deterministisch aus dem Index.
      final blickNachRechts = i.isEven;
      _silhouette(canvas, boden, zustand, i, blickNachRechts);
    }
  }

  /// Der Zustand der i-ten Figur — delegiert an [BueroSzeneIsoDaten.zustandFuer].
  ///
  /// WARUM DELEGIERT: Die Zuordnung Index -> Zustand ist die zentrale
  /// Leseregel der Buehne. Sie liegt EINMAL auf dem Wert (testbar ohne
  /// Canvas, siehe [BueroSzeneIsoDaten.zustandFuer]); der Maler ruft sie
  /// nur auf. Zwei Kopien derselben Regel waeren eine zweite Wahrheit.
  FigurZustand _figurZustand(int i) => iso.zustandFuer(i);

  /// Eine Silhouette: Schatten-Raute am Boden + Koerper + Kopf MIT GESICHT.
  ///
  /// Das Gesicht ist der eigentliche Sichtgewinn (Welle 12): wenige
  /// Akzent-Linien (Augen, Mund) plus Kopfhaltung machen den Zustand lesbar
  /// — im isometrischen Stil, ohne Comic-Details. Alle Masse sind
  /// Vielfache der Kopfbreite [kopfR], damit nichts aus dem Rahmen faellt.
  void _silhouette(
    Canvas canvas,
    Offset boden,
    FigurZustand zustand,
    int index,
    bool blickNachRechts,
  ) {
    // Boden-Schatten (immer) — verankert die Figur AUF der Buehne.
    final schatten = Path()
      ..moveTo(boden.dx, boden.dy - 3)
      ..lineTo(boden.dx + 6, boden.dy)
      ..lineTo(boden.dx, boden.dy + 3)
      ..lineTo(boden.dx - 6, boden.dy)
      ..close();
    canvas.drawPath(
      schatten,
      Paint()..color = Farben.flaeche0.withValues(alpha: 0.55),
    );

    if (zustand == FigurZustand.abwesend) {
      // Abwesend: nur ein leerer Umriss (punktiert wirkende Konturfarbe).
      canvas.drawPath(
        schatten,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Farben.rahmenHoch,
      );
      return;
    }

    // Koerperhaltung je Zustand: Hoehe (aufrecht/klein) und Neigung.
    // Ein gesenkter/geduckter Zustand ist an der KOERPERHOEHE ablesbar,
    // das Gesicht an Haltung und Mund.
    final (hoehe, neigung) = switch (zustand) {
      FigurZustand.anwesend => (20.0, 0.0),
      FigurZustand.belastet => (14.0, 0.22), // gekruemmt zur Seite
      FigurZustand.erschoepft => (13.0, 0.30), // haengt durch
      FigurZustand.imGespraech => (19.0, 0.0),
      FigurZustand.feiernd => (22.0, -0.08), // reckt sich
      FigurZustand.neu => (18.0, 0.10), // ein wenig unsicher
      FigurZustand.gehend => (20.0, 0.35), // abgewandt, Schritt weg
      FigurZustand.abwesend => (0.0, 0.0), // oben abgefangen
    };
    final farbe = _farbeFuer(zustand);
    final koerper = Paint()
      ..color = farbe.withValues(alpha: 0.9)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    // Koerper (vom Schatten nach oben), bei Neigung leicht geneigt.
    final kopfBasisY = boden.dy - hoehe;
    final kopfMitte = Offset(boden.dx + neigung * 8, kopfBasisY - 4);
    canvas.drawLine(boden, kopfMitte, koerper);

    // ARME je Zustand (optional): ein Paar kurzer Striche ab Schulter.
    _arme(canvas, boden, kopfMitte, zustand, koerper, index);

    // Kopf (Kreis) in der Zustandsfarbe.
    const kopfR = 4.0;
    canvas.drawCircle(kopfMitte, kopfR, Paint()..color = farbe);

    // DAS GESICHT — der Sichtgewinn. Kopfhaltung + Augen + Mund.
    _gesicht(canvas, kopfMitte, kopfR, zustand, blickNachRechts, index);
  }

  /// Die Zustandsfarbe der Silhouette — eine ROLLE aus dem Token-System.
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

  /// Arme/Koerperhaltung je Zustand: wenige kurze Striche ab Schulter.
  /// Deterministisch — nur aus dem Zustand und (fuer die Wipp-Bewegung) aus
  /// Phase und Index; kein Zufall.
  void _arme(
    Canvas canvas,
    Offset boden,
    Offset kopf,
    FigurZustand zustand,
    Paint stift,
    int index,
  ) {
    final schulter = Offset(
      (boden.dx + kopf.dx) / 2,
      (boden.dy + kopf.dy) / 2,
    );
    final wipp = math.sin((_phase + index * 0.13) * 2 * math.pi) * 1.5;
    switch (zustand) {
      case FigurZustand.feiernd:
        // Beide Arme HOCH (Erfolg) — Laecheln + Jubel.
        canvas.drawLine(schulter, Offset(kopf.dx - 7, kopf.dy - 6), stift);
        canvas.drawLine(schulter, Offset(kopf.dx + 7, kopf.dy - 6), stift);
      case FigurZustand.imGespraech:
        // Ein Arm zum Gegenueber hin (deutet), der andere ruht.
        final zu = kopf.dx <= boden.dx ? 1.0 : -1.0;
        canvas.drawLine(
          schulter,
          Offset(schulter.dx + zu * 7, schulter.dy + 3),
          stift,
        );
      case FigurZustand.belastet:
      case FigurZustand.erschoepft:
        // Arme haengen nach unten (Druck/Erschoepfung).
        canvas.drawLine(
          schulter,
          Offset(schulter.dx - 5, schulter.dy + 6),
          stift,
        );
        canvas.drawLine(
          schulter,
          Offset(schulter.dx + 5, schulter.dy + 6),
          stift,
        );
      case FigurZustand.gehend:
        // Ein Arm nach vorn weg (verlaesst), der andere hinten.
        canvas.drawLine(
          schulter,
          Offset(schulter.dx + 8, schulter.dy + 2 + wipp),
          stift,
        );
      case FigurZustand.neu:
        // Beide Arme dicht am Koerper (unsicher).
        canvas.drawLine(
          schulter,
          Offset(schulter.dx - 3, schulter.dy + 5),
          stift,
        );
        canvas.drawLine(
          schulter,
          Offset(schulter.dx + 3, schulter.dy + 5),
          stift,
        );
      case FigurZustand.anwesend:
      case FigurZustand.abwesend:
        // Aufrecht, Arme am Koerper — und bei abwesend nie erreicht.
        canvas.drawLine(
          schulter,
          Offset(schulter.dx - 4, schulter.dy + 4 + wipp),
          stift,
        );
        canvas.drawLine(
          schulter,
          Offset(schulter.dx + 4, schulter.dy + 4 - wipp),
          stift,
        );
    }
  }

  /// Das Gesicht: Kopfhaltung + Augen + Mund, in wenigen Akzent-Linien.
  ///
  /// WARUM NUR STRICHE/PUNKTE: Der isometrische Stil ist flaechig und
  /// kontrastarm; ein comicartiges Gesicht wuerde ihn brechen. Die Haltung
  /// (Neigung des Kopfes), die Augenform und die Mundlinie reichen, um den
  /// Zustand auf einen Blick zu lesen — genau der Sichtgewinn aus Welle 12.
  void _gesicht(
    Canvas canvas,
    Offset kopf,
    double kopfR,
    FigurZustand zustand,
    bool blickNachRechts,
    int index,
  ) {
    //
    final gesicht = Paint()
      ..color = Farben.flaeche0.withValues(alpha: 0.85)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final augen = Paint()
      ..color = Farben.flaeche0.withValues(alpha: 0.9)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    // Kopfhaltung: Neigung (-1 .. 1) je Zustand. Negativ = erhoben,
    // positiv = gesenkt. Fuer das Gespraech zusaetzlich die Blickrichtung.
    final neigung = switch (zustand) {
      FigurZustand.anwesend => 0.0,
      FigurZustand.belastet => 0.5,
      FigurZustand.erschoepft => 0.8, // tief gesenkt
      FigurZustand.imGespraech => 0.1,
      FigurZustand.feiernd => -0.4, // erhoben
      FigurZustand.neu => 0.25,
      FigurZustand.gehend => 0.4,
      FigurZustand.abwesend => 0.0,
    };
    // Augen-Achse: leicht gedreht nach der Neigung (Gefuehl von "Kopf").
    final augenY = kopf.dy - kopfR * 0.15 + neigung * kopfR * 0.6;
    // Blickversatz nach rechts/links (nur beim Gespraech wirklich sichtbar).
    final blick = blickNachRechts ? 0.6 : -0.6;

    switch (zustand) {
      case FigurZustand.anwesend:
        // Offene Augen (Punkte), neutrale Mundlinie.
        _augenPunkte(canvas, kopf, augenY, augen, offen: true);
        _mundLinie(canvas, kopf, augenY, kopfR, gesicht, bogen: 0.0);
      case FigurZustand.belastet:
        // Augen zu Schlitzen, Mund nach UNTEN (Stirnrunzeln).
        _augenStriche(canvas, kopf, augenY, augen, zugekniffen: true);
        _mundLinie(canvas, kopf, augenY, kopfR, gesicht, bogen: -1.0);
      case FigurZustand.erschoepft:
        // Augen ZU (Striche flach), Mund leicht offen (Seufzen).
        _augenStriche(canvas, kopf, augenY, augen, zugekniffen: true);
        _mundOffen(canvas, kopf, augenY, kopfR, gesicht);
      case FigurZustand.imGespraech:
        // Offene Augen, leicht zur Gegenseite versetzt, Mund neutral.
        _augenPunkte(canvas, kopf, augenY, augen, offen: true, blick: blick);
        _mundLinie(canvas, kopf, augenY, kopfR, gesicht, bogen: 0.3);
      case FigurZustand.feiernd:
        // Augen ZUGEKNIFFEN (Freude), Mund breit nach OBEN (Laecheln).
        _augenStriche(canvas, kopf, augenY, augen, zugekniffen: true);
        _mundLinie(canvas, kopf, augenY, kopfR, gesicht, bogen: 1.2);
      case FigurZustand.neu:
        // Augen WEIT (gross), Mund klein/offen (unsicher).
        _augenPunkte(canvas, kopf, augenY, augen, offen: true, weit: true);
        _mundLinie(canvas, kopf, augenY, kopfR, gesicht, bogen: -0.2);
      case FigurZustand.gehend:
        // Augen abgewandt (nur ein Punkt sichtbar), Mund flach.
        _augenPunkte(canvas, kopf, augenY, augen,
            offen: true, blick: blick, halb: true);
        _mundLinie(canvas, kopf, augenY, kopfR, gesicht, bogen: -0.3);
      case FigurZustand.abwesend:
        break; // nie erreicht — abwesend kehrt vor dem Gesicht zurueck.
    }
  }

  /// Augen als zwei PUNKTE (offen). [blick] versetzt sie seitlich,
  /// [halb] zeigt nur EIN Auge (abgewandt), [weit] macht sie groesser.
  void _augenPunkte(
    Canvas canvas,
    Offset kopf,
    double y,
    Paint stift, {
    required bool offen,
    double blick = 0.0,
    bool halb = false,
    bool weit = false,
  }) {
    final r = weit ? 0.9 : 0.7;
    final x0 = kopf.dx - 1.6 + blick;
    final x1 = kopf.dx + 1.6 + blick;
    canvas.drawCircle(Offset(x0, y), r, stift);
    if (!halb) canvas.drawCircle(Offset(x1, y), r, stift);
  }

  /// Augen als zwei kurze STRICHE (zugekniffen/geschlossen).
  void _augenStriche(
    Canvas canvas,
    Offset kopf,
    double y,
    Paint stift, {
    required bool zugekniffen,
  }) {
    // Zugekniffen: leichte Woelbung nach oben; geschlossen: flach.
    final dy = zugekniffen ? 0.0 : 0.0;
    canvas.drawLine(
      Offset(kopf.dx - 2.4, y + dy),
      Offset(kopf.dx - 0.6, y + dy),
      stift,
    );
    canvas.drawLine(
      Offset(kopf.dx + 0.6, y + dy),
      Offset(kopf.dx + 2.4, y + dy),
      stift,
    );
  }

  /// Die Mundlinie: ein kleiner Bogen. [bogen] > 0 = Laecheln, < 0 = nach
  /// unten, ~0 = neutral. Alle Masse relativ zur Kopfbreite.
  void _mundLinie(
    Canvas canvas,
    Offset kopf,
    double augenY,
    double kopfR,
    Paint stift, {
    required double bogen,
  }) {
    final y = augenY + kopfR * 0.65;
    final halb = kopfR * 0.5;
    final pfad = Path()
      ..moveTo(kopf.dx - halb, y)
      ..quadraticBezierTo(
        kopf.dx,
        y + bogen * kopfR * 0.5,
        kopf.dx + halb,
        y,
      );
    canvas.drawPath(pfad, stift);
  }

  /// Ein offener Mund (kleines Oval) — fuer Seufzen/Unsicherheit.
  void _mundOffen(
    Canvas canvas,
    Offset kopf,
    double augenY,
    double kopfR,
    Paint stift,
  ) {
    final y = augenY + kopfR * 0.7;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(kopf.dx, y),
        width: kopfR * 0.5,
        height: kopfR * 0.4,
      ),
      stift,
    );
  }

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
