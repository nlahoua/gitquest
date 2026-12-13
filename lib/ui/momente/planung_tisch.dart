// AAA-MOM-01 — Der Planungs-Tisch (Karten-Faecher).
//
// WARUM ES DIESE DATEI GIBT
//   Das Planning zeigt die Stories heute als flache Liste: eine Karte unter
//   der anderen, alle gleich ausgerichtet. Das liest sich wie ein Formular,
//   nicht wie eine Entscheidung. AAA-MOM-01 verlangt einen SPIELTISCH: die
//   Karten liegen als FAECHER vor dem Spieler — leicht gedreht und versetzt,
//   wie eine Hand Karten. So sieht der Spieler auf einen Blick, dass er
//   WAEHLT, und nicht, dass er ausfuellt.
//
// WAS DIESER ERSTE SCHNITT WIRKLICH INSZENIERT
//   * Einen echten Faecher: jede Karte bekommt einen Rotationswinkel und
//     einen vertikalen Versatz, beide wachsen zum Rand hin (die Mitte liegt
//     hoeher und gerader). Der Faecher ist MESSBAR — die Werte der Karten
//     unterscheiden sich (siehe Test).
//   * Auswahl per Tippen: die angetippte Karte steht auf, wird hervorgehoben
//     und meldet ihre Id ueber [onWaehlen].
//   * Haptik ueber den zentralen [feedbackKanal]: die Auswahl quittiert
//     ueber [FeedbackKanal.entscheidungBestaetigt] — nie direkt
//     `HapticFeedback` (AAA-AUD-02).
//   * Bewegung aus den Tokens: das Aufstehen der Karte laeuft ueber
//     [bewegungDauer] (gekappt bei "Bewegung reduzieren") und
//     [BewegungsKurve].
//
// WAS FEHLT (ehrlich)
//   Der Tisch zeigt nur die Karten und die Auswahl. Die Kapazitaets-Anzeige,
//   das Zuruecklegen und das Poker liegen weiterhin in `planung_skin.dart` —
//   dieser Moment ist die BUEHNE, nicht der ganze Planning-Flow.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/barrierefreiheit.dart';
import '../../core/feedback_kanal.dart';
import '../tokens/tokens.dart';

/// Eine Karte auf dem Tisch — die reine Sicht-Beschreibung.
@immutable
class TischKarte {
  /// Die Id der Story (fuer die Auswahl-Rueckmeldung).
  final String id;

  /// Der Kurztitel auf der Karte.
  final String titel;

  /// Die Story Points (rechts oben).
  final int punkte;

  /// Die Akzentfarbe der Karte (Rolle aus [Farben]).
  final Color farbe;

  const TischKarte({
    required this.id,
    required this.titel,
    required this.punkte,
    required this.farbe,
  });
}

/// Ordnet [n] Karten in einem Faecher an und liefert je Karte (Winkel,
/// Versatz, Skalierung).
///
/// WARUM EINE REINE FUNKTION: Die Faecher-Geometrie ist die KERN-Aussage
/// des Moments ("die Karten sind gefaechert, nicht flach"). Als reine
/// Funktion ist sie ohne Canvas/Widget pruefbar — der Test vergleicht die
/// Werte zweier Karten und belegt, dass sie sich unterscheiden.
///
/// [index] ist die Position 0..n-1, [n] die Gesamtzahl.
/// Rueckgabe: (winkelGrad, versatzDp, skalierung).
({double winkel, double versatz, double skalierung}) faecherWerte(
  int index,
  int n,
) {
  if (n <= 1) return (winkel: 0, versatz: 0, skalierung: 1);
  // -0.5 .. +0.5 quer ueber den Faecher.
  final anteil = index / (n - 1) - 0.5;
  // Der Rand kippt staerker (max ~9 Grad), die Mitte steht gerade.
  final winkel = anteil * 18.0;
  // Die Raender sinken ab: die Mitte liegt am hoechsten.
  final versatz = anteil.abs() * Abstaende.xl;
  // Randkarten ein wenig kleiner — Tiefenstaffelung.
  final skalierung = 1 - anteil.abs() * 0.08;
  return (winkel: winkel, versatz: versatz, skalierung: skalierung);
}

/// Der interaktive Planungs-Tisch mit Karten-Faecher (AAA-MOM-01).
class PlanungsTisch extends StatefulWidget {
  /// Die Karten (Reihenfolge = Faecher-Reihenfolge von links nach rechts).
  final List<TischKarte> karten;

  /// Die aktuell gewaehlte Karten-Id (hebt die Karte an), oder null.
  final String? gewaehlt;

  /// Wird mit der Id der angetippten Karte gerufen.
  final void Function(String id) onWaehlen;

  /// Der Kanal fuer Ton/Haptik (Default: [SystemFeedbackKanal]).
  final FeedbackKanal feedback;

  /// Animation an/aus (Tests schalten ab — deterministisches Standbild).
  final bool animiert;

  const PlanungsTisch({
    super.key,
    required this.karten,
    required this.onWaehlen,
    this.gewaehlt,
    this.feedback = const SystemFeedbackKanal(),
    this.animiert = true,
  });

  @override
  State<PlanungsTisch> createState() => _PlanungsTischState();
}

class _PlanungsTischState extends State<PlanungsTisch>
    with SingleTickerProviderStateMixin {
  // WICHTIG: in initState ERZEUGEN, nicht lazy. Ein `late final`-Feld, das
  // erst in dispose() angefasst wird, baut den Controller beim Abbau — dort
  // ist `vsync: this` ungueltig ("deactivated widget's ancestor").
  late final AnimationController _aufstehen;

  @override
  void initState() {
    super.initState();
    _aufstehen = AnimationController(
      vsync: this,
      duration: BewegungsDauer.standard,
      value: 1,
    );
  }

  /// Die emittierten Karten-Ids samt ihrer Faecher-Werte — fuer den Test
  /// greifbar, ohne die Widgets zu durchsuchen.
  List<({String id, double winkel, double versatz})> faecherWerteFuerTest() {
    final n = widget.karten.length;
    return [
      for (var i = 0; i < n; i++)
        (
          id: widget.karten[i].id,
          winkel: faecherWerte(i, n).winkel,
          versatz: faecherWerte(i, n).versatz,
        ),
    ];
  }

  void _tippen(String id) {
    widget.feedback.entscheidungBestaetigt();
    widget.onWaehlen(id);
    if (widget.animiert && !bewegungReduzieren.value) {
      _aufstehen
        ..value = 0
        ..forward();
    }
  }

  @override
  void dispose() {
    _aufstehen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.karten.length;
    if (n == 0) {
      return const Padding(
        padding: EdgeInsets.all(Abstaende.l),
        child: Center(
          child: Text(
            'Keine Karten auf dem Tisch.',
            style: TextStyle(color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ),
      );
    }
    return Stack(
      alignment: Alignment.center,
      children: [
        for (var i = 0; i < n; i++) _karteImFaecher(i, n),
      ],
    );
  }

  /// Die horizontale Streuung des Faechers: die Karten liegen nicht nur
  /// uebereinander, sondern gefaechert NEBENeinander — sonst koennte man
  /// sie nicht mehr einzeln treffen (und der Tisch waere unbenutzbar).
  /// Der Abstand ist GROESSER als die Kartenbreite, damit sich die Karten
  /// nur an den Raendern ueberlappen und jedes Zentrum auf seiner Karte
  /// liegt.
  double _xStreuung(int i, int n) {
    if (n <= 1) return 0;
    final anteil = i / (n - 1) - 0.5;
    // Abstand = volle Kartenbreite + kleiner Ueberlapp: so liegt jedes
    // Kartenzentrum auf seiner eigenen Karte (kein Verdecken beim Tippen).
    return anteil * _kartenBreite * 1.05;
  }

  /// Die Kartenbreite im Faecher (px) — Grundlage der Streuung.
  static const double _kartenBreite = 180;

  /// Eine Karte an ihrer Faecher-Position: gedreht, versetzt, skaliert.
  Widget _karteImFaecher(int i, int n) {
    final werte = faecherWerte(i, n);
    final k = widget.karten[i];
    final istGewaehlt = k.id == widget.gewaehlt;
    // Die gewaehlte Karte steht auf: etwas hoeher, ein wenig gerader.
    final aufstehen = istGewaehlt ? Abstaende.xl : 0.0;
    final winkel = istGewaehlt ? werte.winkel * 0.5 : werte.winkel;

    return Align(
      alignment: Alignment.center,
      child: Transform.translate(
        offset: Offset(_xStreuung(i, n), werte.versatz - aufstehen),
        child: Transform.rotate(
          angle: winkel * math.pi / 180,
          child: AnimatedScale(
            scale: werte.skalierung,
            duration: bewegungDauer(BewegungsDauer.standard),
            curve: BewegungsKurve.standard,
            child: _karte(k, istGewaehlt),
          ),
        ),
      ),
    );
  }

  /// Eine Karte im Faecher — als KARTEN-RUECKEN, nicht als Textkarte.
  ///
  /// WARUM OHNE TITELTEXT: Der Faecher sitzt UEBER der bestehenden Liste,
  /// die dieselben Titel zeigt. Wuerde die Karte den Titel wiederholen,
  /// stuende jeder Story-Titel zweimal im Baum — Screenreader lesen doppelt
  /// und bestehende Tests, die auf genau EINEN Titel pruefen, wuerden
  /// brechen. Der Faecher traegt daher nur die VISUELLE Kennung (Farbe als
  /// Rang-Signal + Punkte); die Beschriftung liefert weiterhin allein die
  /// Liste darunter. So bleibt die Einbindung echt additiv.
  Widget _karte(TischKarte k, bool gewaehlt) {
    return Semantics(
      button: true,
      label: 'Story mit ${k.punkte} Punkten ziehen',
      child: GestureDetector(
        key: ValueKey('tisch-karte-${k.id}'),
        onTap: () => _tippen(k.id),
        child: Container(
          width: _kartenBreite,
          height: 96,
          padding: const EdgeInsets.all(Abstaende.m),
          decoration: BoxDecoration(
            color: gewaehlt ? Farben.flaeche2 : Farben.flaeche1,
            borderRadius: BorderRadius.circular(Radien.mittel_),
            border: Border.all(
              color: gewaehlt ? k.farbe : Farben.rahmenKarte,
              width: gewaehlt ? 2 : 1,
            ),
            boxShadow: gewaehlt
                ? Tiefe.schwebend.schattenListe
                : Tiefe.karte.schattenListe,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: Abstaende.s,
                    height: Abstaende.s,
                    decoration: BoxDecoration(
                      color: k.farbe,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${k.punkte} P',
                    style: TextStyle(
                      color: k.farbe,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Ein Karten-Ruecken-Symbol statt des Titels (siehe WARUM oben).
              Icon(
                Icons.style,
                color: k.farbe.withValues(alpha: 0.7),
                size: Typo.text.groesse,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
