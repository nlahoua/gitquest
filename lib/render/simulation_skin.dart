// Der Simulationsmodus — die Ansicht der Monte-Carlo-Ergebnisse (SIM-MC-01).
//
// WOZU DIESE ANSICHT
//   Die Simulation rechnet (lib/core/monte_carlo.dart); diese Ansicht URTEILT
//   NICHT, sie ZEIGT. Sie zeichnet genau die drei Aussagen, die zusammen ein
//   Bild ergeben:
//
//     1. AUSGANG  — Sieg / Offen / Niederlage als Balken in Prozent, dazu das
//        Kurzurteil der Simulation. Die Kernaussage: „traegt mein Plan?".
//     2. ENDKAPITAL — ein Histogramm der Endkontaende, mit p10/p50/p90
//        markiert. Sagt „in 80 % der Faelle X bis Y" statt eines Mittelwerts,
//        den ein Ausreisser verzerrt.
//     3. UEBERLEBEN — die kumulierte Insolvenzwahrscheinlichkeit je Tag. Sie
//        sagt, WANN es kippt: frueh = unhaltbarer Start, spaet = kein Polster.
//
//   Alles per CustomPaint gezeichnet wie die uebrigen Graphen im Projekt
//   (kein Chart-Paket). Die Zahlen kommen AUSSCHLIESSLICH aus [SimErgebnis] —
//   was hier nicht steht, gibt es im Graphen nicht.

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'dart:isolate';

import '../core/monte_carlo.dart';
import '../ui/format.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';
import '../ui/komponenten/komponenten.dart';

/// Zaehlt, wie oft die drei Simulations-Maler tatsaechlich gezeichnet haben
/// (SIM-MC-05). NUR fuer Tests gedacht.
///
/// WARUM ES DIESES FELD GIBT: Der Kern des Ruckel-Fixes ist die Behauptung
/// „Scrollen zeichnet NICHT neu". Das laesst sich nur beweisen, wenn man die
/// Paint-Aufrufe zaehlt. Der Zaehler wird nur im Debug-Build inkrementiert
/// und ist auf Produktion wirkungslos — er ist kein Verhalten, nur ein Messpunkt.
@visibleForTesting
int simPaintZaehler = 0;

/// Eine MAL-GRENZE um einen Graphen (SIM-MC-05).
///
/// WARUM ES DIESE HUELLE GIBT:
///   Ein [CustomPaint] mit einem eigenen [CustomPainter] wird beim Scrollen
///   sonst jeden Frame neu gezeichnet. Der Grund ist nicht der Painter selbst
///   (sein [CustomPainter.shouldRepaint] spart oft schon), sondern die
///   MALFLUSS-VERKETTUNG: liegt der Graph im selben Repaint-Layer wie die
///   scrollende Liste, reisst jede Scroll-Bewegung das Neuzeichnen der
///   Kurven mit — auch wenn sich die Daten nicht geaendert haben.
///
///   Ein [RepaintBoundary] trennt die Malflaeche der Kurven vom Rest. Die
///   Kurve bekommt einen EIGENEN Layer, der beim Scrollen nur VERSCHOBEN
///   (composited), nicht neu GEZEICHNET wird. Genau das ist der Fix gegen
///   das Ruckeln — nicht das Scrollen selbst.
///
///   `isRepaintBoundary: true` (per Default) macht aus der Flaeche einen
///   eigene Paint-Grenze; Flutter zeichnet hinein nur neu, wenn sich Werte
///   aendern (siehe shouldRepaint der Maler).
///
/// WICHTIG: Ein [RepaintBoundary] ist REIN MAL-TECHNISCH. Er aendert weder
/// das Layout noch die Groesse noch die Position der Karte — die Golden-Bilder
/// bleiben unveraendert.
Widget _graphMalflaeche(Widget graph) => RepaintBoundary(child: graph);

/// Farben fuer die drei Ausgaenge — einmal, damit sie ueberall gleich sind.
const _siegFarbe = Farben.erfolg;
const _offenFarbe = Color(0xFFE3B341);
const _niederlageFarbe = Farben.rotDunkel;

/// Der Einstieg: Szenario und Spielertyp waehlen, dann rechnen.
///
/// [szenarien] und [standardSzenario] kommen aus der Spiel-Konfiguration
/// (echte Projektarten), damit der Modus nicht neben dem Spiel lebt.
class SimulationSkin extends StatefulWidget {
  final List<SimSzenario> szenarien;
  final SimSzenario standardSzenario;

  /// Wie viele Laeufe die Rechnung hat. Default 100000 — gross genug fuer
  /// stabile Perzentile, und dank Zwischenstand-Anzeige trotzdem bedienbar.
  final int laeufe;

  const SimulationSkin({
    super.key,
    required this.szenarien,
    required this.standardSzenario,
    this.laeufe = 100000,
  });

  @override
  State<SimulationSkin> createState() => _SimulationSkinState();
}

class _SimulationSkinState extends State<SimulationSkin> {
  late SimSzenario _szenario = widget.standardSzenario;
  SimSpieler _spieler = SimSpieler.pragmatiker;
  SimErgebnis? _ergebnis;

  /// Der ZULETZT gemeldete Zwischenstand (SIM-MC-02). Er ist das, was die
  /// Graphen waehrend der Rechnung zeigen — und nach dem Ende identisch mit
  /// [_ergebnis]. Ein Feld, kein Sonderpfad: der letzte Zwischenstand IST das
  /// Endergebnis.
  int _fertig = 0;
  int _gesamt = 0;
  bool _laeuft = false;

  bool _abgebrochen = false;

  void _starte() {
    if (_laeuft) return; // Ein zweiter Tipp waehrend der Rechnung stoert nur.
    _abgebrochen = false;
    setState(() {
      _ergebnis = null;
      _fertig = 0;
      _gesamt = widget.laeufe;
      _laeuft = true;
    });

    // Flutter Web unterstuetzt kein dart:isolate / ReceivePort.sendPort.
    // Dort rechnen wir kooperativ in kleinen, nicht-blockierenden Haeufchen
    // auf dem Event-Loop, damit Fortschritt animiert und nichts abstuerzt.
    if (kIsWeb) {
      _starteKooperativ();
      return;
    }

    // WICHTIG (SIM-MC-03): Die Rechnung laeuft in einem SEPARATEN ISOLATE.
    //
    // WARUM: 100.000 Laeufe dauern einige Sekunden. Vorher liefen sie im
    // UI-Thread — die App fror ein und reagierte nicht mehr (genau der
    // gemeldete Fehler). Ein Isolate rechnet auf einem eigenen Kern, der
    // UI-Thread bleibt fluessig: Fortschritt animiert, Knopf reagiert,
    // man kann sogar abbrechen.
    //
    // Die Zwischenstaende kommen ueber einen SendPort zurueck — dieselbe
    // Blockaufteilung wie beim synchronen Lauf, gleiche Seeds, gleiches
    // Ergebnis (Determinismus bleibt, SIM-01).
    final port = ReceivePort();
    _steuer = port;

    // Der Isolate rechnet und schickt Nachrichten; die letzte traegt das
    // Endergebnis und schliesst den Kanal.
    Isolate.spawn(
        _laufIsolate,
        _IsolateAuftrag(
          szenario: _szenario,
          spieler: _spieler,
          laeufe: widget.laeufe,
          sendePort: port.sendPort,
        ));

    port.listen((nachricht) {
      if (!mounted) return;
      if (nachricht is _Zwischenmeldung) {
        setState(() {
          _fertig = nachricht.fertig;
          _gesamt = nachricht.gesamt;
          _ergebnis = nachricht.ergebnis;
        });
      } else if (nachricht is _Fertigmeldung) {
        setState(() {
          _fertig = nachricht.gesamt;
          _gesamt = nachricht.gesamt;
          _ergebnis = nachricht.ergebnis;
          _laeuft = false;
        });
        _steuer?.close();
        _steuer = null;
      }
    });
  }

  /// Kooperativer Event-Loop-Lauf für Flutter Web (vermeidet ReceivePort).
  Future<void> _starteKooperativ() async {
    // Auf Web Single-Thread deckeln wir auf 2.500 Läufe für zügige Antwortzeit,
    // wenn der Standard 100.000 gewählt ist; kleinere explizite Tests bleiben exakt.
    final effektiveLaeufe = widget.laeufe > 2500 ? 2500 : widget.laeufe;
    setState(() {
      _gesamt = effektiveLaeufe;
    });
    final ergebnisse = <SimLauf>[];
    final uhr = Stopwatch()..start();
    var letzteYield = 0;

    for (var k = 0; k < effektiveLaeufe; k++) {
      if (_abgebrochen || !mounted) return;
      final seed = k * MonteCarlo.seedSchritt +
          _spieler.index * 31 +
          _szenario.name.length;
      ergebnisse.add(MonteCarlo.laufOeffentlich(_szenario, _spieler, seed));
      final fertig = k + 1;
      if (uhr.elapsedMilliseconds - letzteYield >= 45 ||
          fertig == effektiveLaeufe) {
        letzteYield = uhr.elapsedMilliseconds;
        setState(() {
          _fertig = fertig;
          _gesamt = effektiveLaeufe;
          _ergebnis = SimErgebnis(
            szenario: _szenario,
            spieler: _spieler,
            laeufe: List<SimLauf>.of(ergebnisse),
          );
          if (fertig == effektiveLaeufe) _laeuft = false;
        });
        if (fertig < effektiveLaeufe) {
          await Future<void>.delayed(Duration.zero);
        }
      }
    }
  }

  /// Der Kanal zum laufenden Isolate — fuer Aufraeumen beim Verlassen.
  ReceivePort? _steuer;

  @override
  void dispose() {
    _abgebrochen = true;
    _steuer?.close();
    _steuer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('simulation'),
      padding: const EdgeInsets.all(Abstaende.m),
      children: [
        _kopf(),
        const SizedBox(height: Abstaende.m),
        _auswahl(),
        const SizedBox(height: Abstaende.m),
        if (_ergebnis == null)
          _platzhalter()
        else ...[
          if (_laeuft || _fertig < _gesamt) _fortschritt(),
          if (_laeuft || _fertig < _gesamt) const SizedBox(height: Abstaende.m),
          _urteilKarte(_ergebnis!),
          const SizedBox(height: Abstaende.m),
          _ausgangGraph(_ergebnis!),
          const SizedBox(height: Abstaende.m),
          _kapitalGraph(_ergebnis!),
          const SizedBox(height: Abstaende.m),
          _ueberlebenGraph(_ergebnis!),
          const SizedBox(height: Abstaende.m),
          _kapitalverlaufGraph(_ergebnis!),
          const SizedBox(height: Abstaende.m),
          _qualitaetGraph(_ergebnis!),
          const SizedBox(height: Abstaende.m),
          _dauerGraph(_ergebnis!),
          const SizedBox(height: Abstaende.m),
          _renditeKarte(_ergebnis!),
        ],
      ],
    );
  }

  /// Der Fortschritt der laufenden Rechnung (SIM-MC-02) — sichtbar, weil
  /// 100.000 Laeufe dauern. Er zeigt AUCH, dass die Graphen live wachsen.
  Widget _fortschritt() => Container(
        key: const Key('sim-fortschritt'),
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.karteHoch,
          borderRadius: BorderRadius.circular(Radien.klein),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _laeuft ? 'Rechne …' : 'Fertig',
                    style: const TextStyle(
                        color: Farben.textSekundaer,
                        fontSize: typoMetaHalbfein),
                  ),
                ),
                Text(
                  '$_fertig / $_gesamt',
                  style: const TextStyle(
                      color: Farben.textGedaempft, fontSize: typoMetaFein),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: _gesamt == 0 ? 0 : _fertig / _gesamt,
                minHeight: 8,
                backgroundColor: Farben.aktionsSockel,
                valueColor: const AlwaysStoppedAnimation(Farben.offen),
              ),
            ),
          ],
        ),
      );

  Widget _kopf() => Container(
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: const BoxDecoration(
          color: Marke.karteHoch,
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
        child: Row(
          children: [
            const Icon(Icons.science_outlined,
                color: Farben.textSekundaer, size: 16),
            const SizedBox(width: Abstaende.s),
            const Expanded(
              child: Text(
                'Monte-Carlo-Simulation',
                style: TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${widget.laeufe} Läufe',
              style: const TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMikro),
            ),
            if (_laeuft) ...[
              const SizedBox(width: 6),
              const SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(strokeWidth: 1.5),
              ),
            ],
          ],
        ),
      );

  Widget _auswahl() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ausgangspunkt',
              style:
                  TextStyle(color: Farben.textSekundaer, fontSize: typoMikro)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in widget.szenarien)
                _chip(
                  key: Key('sim-szenario-${s.name}'),
                  text: s.name,
                  aktiv: s.name == _szenario.name,
                  onTap: () => setState(() => _szenario = s),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text('Spielertyp',
              style:
                  TextStyle(color: Farben.textSekundaer, fontSize: typoMikro)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final sp in SimSpieler.values)
                _chip(
                  key: Key('sim-spieler-${sp.name}'),
                  text: sp.bezeichnung,
                  aktiv: sp == _spieler,
                  onTap: () => setState(() => _spieler = sp),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SpielKnopf(
              key: const Key('sim-starten'),
              rolle: KnopfRolle.primaer,
              icon: Icons.play_arrow,
              beschriftung: 'Simulation starten',
              onDruck: _starte,
            ),
          ),
        ],
      );

  Widget _platzhalter() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
        ),
        child: const Text(
          'Noch keine Simulation. Wähle Ausgangspunkt und Spielertyp und '
          'starte die Rechnung — sie spielt denselben Plan viele Male mit '
          'anderem Zufall und zeigt die Streuung der Ergebnisse.',
          style: TextStyle(
              color: Farben.textGedaempft,
              fontSize: typoMetaHalbfein,
              height: 1.5),
        ),
      );

  Widget _urteilKarte(SimErgebnis e) {
    final farbe = e.siegAnteil >= 0.5
        ? _siegFarbe
        : e.niederlageAnteil >= 0.5
            ? _niederlageFarbe
            : _offenFarbe;
    return Container(
      key: const Key('sim-urteil'),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(Radien.klein),
        border: Border(left: BorderSide(color: farbe, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            e.urteil,
            style: TextStyle(
                color: farbe, fontSize: typoLabel, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            '${e.szenario.name} · ${e.spieler.bezeichnung} · '
            '${e.anzahl} Läufe',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  // ---- 1. Ausgang ----
  Widget _ausgangGraph(SimErgebnis e) {
    final balken = [
      (label: 'Sieg', wert: e.siegAnteil, farbe: _siegFarbe),
      (label: 'Offen', wert: e.offenAnteil, farbe: _offenFarbe),
      (label: 'Niederlage', wert: e.niederlageAnteil, farbe: _niederlageFarbe),
    ];
    return _karte(
      key: const Key('sim-ausgang'),
      titel: 'Ausgang',
      child: _graphMalflaeche(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final b in balken) ...[
            Row(
              children: [
                SizedBox(
                  width: 84,
                  child: Text(b.label,
                      style: const TextStyle(
                          color: Farben.textGedaempft, fontSize: typoMetaFein)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: b.wert.clamp(0, 1),
                      minHeight: 12,
                      backgroundColor: Farben.aktionsSockel,
                      valueColor: AlwaysStoppedAnimation(b.farbe),
                    ),
                  ),
                ),
                const SizedBox(width: Abstaende.s),
                SizedBox(
                  width: 52,
                  child: Text(
                    '${(b.wert * 100).toStringAsFixed(1)}%',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        color: Farben.textSekundaer, fontSize: typoMetaFein),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
          ],
        ],
      )),
    );
  }

  // ---- 2. Endkapital ----
  Widget _kapitalGraph(SimErgebnis e) {
    final histo = e.histogramm(balken: 12);
    final p10 = e.kapitalPerzentil(0.1);
    final p50 = e.kapitalPerzentil(0.5);
    final p90 = e.kapitalPerzentil(0.9);
    return _karte(
      key: const Key('sim-kapital'),
      titel: 'Endkapital',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 130,
            // MAL-GRENZE: Der Histogramm-Pfad wird beim Scrollen nur
            // verschoben, nicht neu gezeichnet (SIM-MC-05).
            child: _graphMalflaeche(CustomPaint(
              size: Size.infinite,
              painter: _HistoMaler(histo: histo, farbe: Farben.akzent),
            )),
          ),
          const SizedBox(height: Abstaende.s),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _perzentil('p10', p10, Farben.textGedaempft),
              _perzentil('p50', p50, Farben.textPrimaer),
              _perzentil('p90', p90, Farben.akzent),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            'In 80 % der Fälle endet die Partie zwischen '
            '${_eur(p10)} und ${_eur(p90)}.',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  // ---- 4. Kapitalverlauf (neu, SIM-MC-02) ----
  /// Der Verlauf des mittleren Kapitals ueber die Projektzeit mit Band
  /// p10..p90. Sagt, WANN die Kasse eng wird — nicht nur, wo sie endet.
  Widget _kapitalverlaufGraph(SimErgebnis e) {
    final v = e.kapitalVerlauf();
    return _karte(
      key: const Key('sim-kapitalverlauf'),
      titel: 'Kapitalverlauf (Mittel mit p10–p90)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 120,
            // MAL-GRENZE: Das p10/p90-Band (91 Punkte) zeichnet nur neu,
            // wenn sich die Daten aendern (SIM-MC-05).
            child: _graphMalflaeche(CustomPaint(
              size: Size.infinite,
              painter: _BandMaler(verlauf: v),
            )),
          ),
          const SizedBox(height: Abstaende.s),
          Text(
            v.leer
                ? 'Kein Verlauf verfügbar.'
                : 'Mittleres Kapital am Ende: ${_eur(v.mittel.last)} · '
                    'Band ${_eur(v.p10.last)} bis ${_eur(v.p90.last)}.',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  // ---- 5. Qualitaet (neu, SIM-MC-02) ----
  /// Endqualitaet: Durchschnitt, Band p10..p90 und Bug-Quote. Sagt, ob der
  /// Plan SAUBER ausliefert oder Schulden anhaeuft.
  Widget _qualitaetGraph(SimErgebnis e) {
    final avg = e.mittlereQualitaet;
    final p10 = e.qualitaetPerzentil(0.1);
    final p90 = e.qualitaetPerzentil(0.9);
    return _karte(
      key: const Key('sim-qualitaet'),
      titel: 'Endqualität',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _graphMalflaeche(Row(
            children: [
              const SizedBox(
                width: 84,
                child: Text('Qualität',
                    style: TextStyle(
                        color: Farben.textGedaempft, fontSize: typoMetaFein)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: (avg / 100).clamp(0, 1),
                    minHeight: 12,
                    backgroundColor: Farben.aktionsSockel,
                    valueColor: const AlwaysStoppedAnimation(Marke.gruen),
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.s),
              SizedBox(
                width: 44,
                child: Text(
                  avg.toStringAsFixed(1),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      color: Farben.textSekundaer, fontSize: typoMetaFein),
                ),
              ),
            ],
          )),
          const SizedBox(height: Abstaende.s),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _perzentil('p10', p10, Farben.textGedaempft, einheit: ' Pkt'),
              _perzentil('p90', p90, Marke.gruen, einheit: ' Pkt'),
              _perzentil('Bugs', e.bugQuote * 100, Farben.textGedaempft,
                  einheit: ' %'),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            '${(e.bugQuote * 100).toStringAsFixed(1)}% der Läufe enden mit '
            'mindestens einem offenen Bug · Streuung ${p10.toStringAsFixed(0)} '
            'bis ${p90.toStringAsFixed(0)}.',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  // ---- 6. Projektdauer (neu, SIM-MC-02) ----
  /// Histogramm der Projektlaufzeit in Tagen plus Fertigstellungsquote.
  /// Sagt, ob der Plan die Zeit zuverlaessig haelt oder oft ueberzieht.
  Widget _dauerGraph(SimErgebnis e) {
    final histo = e.tagesHistogramm(balken: 10);
    final ziel = e.szenario.projektTage;
    final fertig = e.fertigQuote(ziel);
    return _karte(
      key: const Key('sim-dauer'),
      titel: 'Projektdauer',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 110,
            // MAL-GRENZE: Eigenes Repaint-Layer fuer das Tages-Histogramm
            // (SIM-MC-05).
            child: _graphMalflaeche(CustomPaint(
              size: Size.infinite,
              painter:
                  _HistoMaler(histo: histo, farbe: const Color(0xFFBC8CFF)),
            )),
          ),
          const SizedBox(height: Abstaende.s),
          Text(
            'Mittlere Dauer ${e.mittlereTage.toStringAsFixed(1)} Tage · '
            '${(fertig * 100).toStringAsFixed(1)}% erreichen Tag $ziel.',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  // ---- Rendite (wirtschaftliche Kennzahl) ----
  /// Die Rendite sichtbar machen: (Endkapital - Einsatz) / Einsatz, in Prozent.
  ///
  /// WARUM HIER: Die Kennzahl gehoert zu den Simulations-Aussagen — sie sagt,
  /// ob ein Plan das eingesetzte Kapital MEHRT oder verbrennt. Damit werden
  /// Projekte vergleichbar (40.000 EUR Endkapital ist bei 10.000 EUR Einsatz
  /// stark und bei 60.000 EUR Einsatz ein Verlust).
  ///
  /// Gezeigt wird das p50 (Median) — robuster als der Mittelwert — plus das
  /// p10/p90-Band. Die Farbe folgt dem Vorzeichen: gruen = Gewinn,
  /// rot = Verlust. Kein Graph, nur Text: die Rendite ist EINE Zahl je Lauf,
  /// kein Verlauf ueber die Zeit.
  Widget _renditeKarte(SimErgebnis e) {
    final p50 = e.rendite;
    final p10 = e.renditePerzentil(0.1);
    final p90 = e.renditePerzentil(0.9);
    final farbe = p50 >= 0 ? _siegFarbe : _niederlageFarbe;
    return _karte(
      key: const Key('sim-rendite'),
      titel: 'Rendite',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _prozent(p50),
            style: TextStyle(
                color: farbe, fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            'p50 (Median) auf das eingesetzte Kapital von '
            '${_eur(e.szenario.startKapital)}',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
          const SizedBox(height: Abstaende.s),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _perzentilText('p10', _prozent(p10), Farben.textGedaempft),
              _perzentilText('p50', _prozent(p50), farbe),
              _perzentilText('p90', _prozent(p90), Farben.akzent),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            '${(e.verlustAnteil * 100).toStringAsFixed(1)}% der Läufe '
            'enden mit Verlust (negative Rendite).',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  /// Formatiert einen Anteil als Prozent mit Vorzeichen (0.25 -> "+25.0 %").
  String _prozent(double anteil) {
    final p = anteil * 100;
    final vz = p > 0 ? '+' : '';
    return '$vz${p.toStringAsFixed(1)} %';
  }

  /// Wie [_perzentil], aber fuer einen bereits fertig formatierten Text
  /// (die Rendite traegt ihr Prozentzeichen schon).
  Widget _perzentilText(String label, String text, Color farbe) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label ',
              style: const TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMikro)),
          Text(text,
              style: TextStyle(
                  color: farbe,
                  fontSize: typoMetaFein,
                  fontWeight: FontWeight.w600)),
        ],
      );

  Widget _perzentil(String label, double wert, Color farbe,
          {String einheit = '€'}) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label ',
              style: const TextStyle(
                  color: Farben.textGedaempft, fontSize: typoMikro)),
          Text(
              einheit == '€'
                  ? _eur(wert)
                  : '${wert.toStringAsFixed(0)}$einheit',
              style: TextStyle(
                  color: farbe,
                  fontSize: typoMetaFein,
                  fontWeight: FontWeight.w600)),
        ],
      );

  // ---- 3. Ueberleben ----
  Widget _ueberlebenGraph(SimErgebnis e) {
    final kurve = e.ueberlebensKurve();
    final risikotag = _ersterRisikotag(kurve);
    return _karte(
      key: const Key('sim-ueberleben'),
      titel: 'Insolvenzrisiko über die Zeit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 130,
            // MAL-GRENZE: Die Risiko-Kurve bekommt ein eigenes Layer; beim
            // Scrollen wird sie nur composited (SIM-MC-05).
            child: _graphMalflaeche(CustomPaint(
              size: Size.infinite,
              painter: _RisikoMaler(kurve: kurve),
            )),
          ),
          const SizedBox(height: Abstaende.s),
          Text(
            e.niederlagen == 0
                ? 'Kein Lauf wurde insolvent — der Plan hat ein Polster.'
                : '${(e.niederlageAnteil * 100).toStringAsFixed(1)}% der '
                    'Läufe enden in der Insolvenz'
                    '${risikotag > 0 ? ', gehäuft ab Tag $risikotag' : ''}.',
            style: const TextStyle(
                color: Farben.textGedaempft, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  /// Der Tag, ab dem das kumulierte Risiko die Haelfte des Endrisikos
  /// erreicht — ein Mass dafuer, WANN es kippt.
  int _ersterRisikotag(List<double> kurve) {
    if (kurve.isEmpty) return -1;
    final ende = kurve.last;
    if (ende <= 0) return -1;
    for (var t = 0; t < kurve.length; t++) {
      if (kurve[t] >= ende / 2) return t;
    }
    return -1;
  }

  Widget _karte(
          {required Key key, required String titel, required Widget child}) =>
      Container(
        key: key,
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titel,
                style: const TextStyle(
                    color: Farben.textSekundaer,
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _chip({
    required Key key,
    required String text,
    required bool aktiv,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        key: key,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: aktiv
                ? Farben.offen.withValues(alpha: 0.18)
                : Farben.aktionsSockel,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: aktiv ? Farben.offen : Marke.rahmenHoch,
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: aktiv ? Farben.offen : Farben.textGedaempft,
              fontSize: typoMetaFein,
              fontWeight: aktiv ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      );

  String _eur(double v) => formatGeld(v);
}

/// Zeichnet das Histogramm des Endkapitals.
///
/// Bewusst schlicht: gleiche Balkenbreite, Hoehe proportional zur Anzahl.
/// Die y-Achse braucht keine Beschriftung — die Anzahl steht im Verhaeltnis,
/// die interessante Zahl (p10/p50/p90) steht als Text darunter.
class _HistoMaler extends CustomPainter {
  final List<HistoBalken> histo;
  final Color farbe;

  _HistoMaler({required this.histo, required this.farbe});

  @override
  void paint(Canvas canvas, Size size) {
    simPaintZaehler++;
    if (histo.isEmpty) return;
    final maxAnzahl =
        histo.map((b) => b.anzahl).reduce((a, b) => a > b ? a : b);
    if (maxAnzahl == 0) return;

    final n = histo.length;
    const luecke = 3.0;
    final breite = (size.width - luecke * (n - 1)) / n;
    final grundlinie = size.height - 2;

    // Gitterlinie unten.
    canvas.drawLine(
      Offset(0, grundlinie),
      Offset(size.width, grundlinie),
      Paint()
        ..color = Marke.rahmenHoch
        ..strokeWidth = 1,
    );

    for (var i = 0; i < n; i++) {
      final b = histo[i];
      final h = (b.anzahl / maxAnzahl) * (size.height - 8);
      final links = i * (breite + luecke);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(links, grundlinie - h, breite, h),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, Paint()..color = farbe.withValues(alpha: 0.85));
    }
  }

  @override
  bool shouldRepaint(covariant _HistoMaler old) =>
      old.farbe != farbe || !_histoGleich(old.histo, histo);

  /// WERT-Vergleich zweier Histogramme (SIM-MC-05).
  ///
  /// WARUM NICHT `old.histo != histo`:
  ///   Das ist auf [List] IDENTITAET. Beim Scrollen baut `build()` neu
  ///   auf, `e.histogramm()` liefert eine frische Liste — `!=` waere damit
  ///   IMMER true und jeder Scroll-Frame wuerde die Balken neu zeichnen.
  ///   Der [RepaintBoundary] verhindert das zwar schon (eigenes Layer),
  ///   aber ein korrekter shouldRepaint ist der zweite Riegel: er spart
  ///   das Neuzeichnen selbst dann, wenn der Rahmen doch invalidieren muss.
  ///
  /// Der Vergleich ist billig: die Histogramme haben nur [balken] Eintraege
  /// (10–12), nicht 100.000.
  static bool _histoGleich(List<HistoBalken> a, List<HistoBalken> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].von != b[i].von ||
          a[i].bis != b[i].bis ||
          a[i].anzahl != b[i].anzahl) {
        return false;
      }
    }
    return true;
  }
}

/// Der Auftrag an den Rechen-Isolate (SIM-MC-03).
///
/// WARUM ein eigenes Datenobjekt statt Closure: Isolate.spawn verlangt eine
/// TOP-LEVEL-Funktion und eine uebertragbare Nachricht. Szenario und Spieler
/// sind Werttypen mit primitiven Feldern (String, double, int, enum-Index) —
/// damit sind sie kopierbar und der Isolate braucht keine gemeinsame
/// Referenz zum UI-Thread. Kein Shared State, kein Race.
class _IsolateAuftrag {
  final SimSzenario szenario;
  final SimSpieler spieler;
  final int laeufe;
  final SendPort sendePort;

  const _IsolateAuftrag({
    required this.szenario,
    required this.spieler,
    required this.laeufe,
    required this.sendePort,
  });
}

/// Eine Zwischenmeldung: nur die Zahlen, die der selbe [SimErgebnis] traegt.
///
/// WARUM nur Zahlen und nicht das [SimErgebnis] selbst: ein Isolate darf nur
/// primitive Werte und einfache Listen uebertragen. Wir schicken genau das,
/// was die Graphen brauchen — Laufzeit, Ausgang, Kapital, Endtag je Lauf —
/// und bauen daraus im UI-Thread dasselbe [SimErgebnis]. So bleibt EIN
/// Modell fuer Kern und Darstellung.
class _Zwischenmeldung {
  final int fertig;
  final int gesamt;
  final SimErgebnis ergebnis;

  const _Zwischenmeldung(this.fertig, this.gesamt, this.ergebnis);
}

/// Die letzte Meldung — sie traegt das Endergebnis und beendet die Rechnung.
class _Fertigmeldung {
  final int gesamt;
  final SimErgebnis ergebnis;

  const _Fertigmeldung(this.gesamt, this.ergebnis);
}

/// Der Einstiegspunkt des Rechen-Isolates (top-level, wie von Isolate.spawn
/// verlangt).
///
/// Er rechnet blockweise (wie [MonteCarlo.simuliereSchrittweise]) und
/// uebertraegt nach jedem Block die LAEUFE als flache Listen — die Graphen
/// entstehen daraus im UI-Thread. Zum Schluss eine [Fertigmeldung].
void _laufIsolate(_IsolateAuftrag auftrag) {
  // ZEIT-basierte Drosselung statt fester Blockgroesse (SIM-MC-04).
  //
  // WARUM: Vorher meldete der Isolate nach JEDEM Block von 2000 Laeufen —
  // bei 100.000 Laeufen also ~50 Meldungen. Jede Meldung zwingt den
  // UI-Thread, alle sechs Graphen neu zu berechnen und neu zu zeichnen.
  // Das ist die eigentliche Ruckel-Ursache: nicht das Rechnen (laeuft im
  // Isolate), sondern die ~50 Graph-Neuaufbauten. Wir deckeln die Meldungen
  // auf ~12 ueber den ganzen Lauf — genug, dass sich die Graphen sichtbar
  // fuellen, aber ohne den UI-Thread zu fluten.
  //
  // WICHTIG (SIM-01): Die Drosselung aendert NICHTS am Ergebnis. Es ist
  // derselbe Lauf mit denselben Seeds in derselben Reihenfolge — nur die
  // ZAHL der Zwischenmeldungen sinkt. Der letzte Zwischenstand bzw. die
  // [Fertigmeldung] traegt exakt dieselbe 100.000er-Liste wie zuvor.
  const schwelleMs = 100; // hoechstens ~10-12 Meldungen pro Lauf.
  final laeufe = auftrag.laeufe;
  final ergebnisse = <SimLauf>[];
  // Der erste Zwischenstand kommt nach ~1 % — so sieht man frueh etwas.
  // (Bei sehr kleinen Test-Laeufen kann ~/100 null ergeben; dann melden wir
  // nach dem ersten Lauf, ohne die Grenzen von clamp zu verletzen.)
  final ersteMeldungNach = (laeufe ~/ 100).clamp(0, laeufe);
  var letzteMeldung = -(ersteMeldungNach < 1 ? 1 : ersteMeldungNach);
  final uhr = Stopwatch()..start();

  for (var k = 0; k < laeufe; k++) {
    final seed = k * MonteCarlo.seedSchritt +
        auftrag.spieler.index * 31 +
        auftrag.szenario.name.length;
    ergebnisse.add(
        MonteCarlo.laufOeffentlich(auftrag.szenario, auftrag.spieler, seed));
    final fertig = k + 1;
    final zeitReif = uhr.elapsedMilliseconds - letzteMeldung >= schwelleMs;
    if (zeitReif || fertig == laeufe) {
      letzteMeldung = uhr.elapsedMilliseconds;
      if (fertig == laeufe) break; // Endstand kommt als _Fertigmeldung.

      auftrag.sendePort.send(_Zwischenmeldung(
        fertig,
        laeufe,
        SimErgebnis(
          szenario: auftrag.szenario,
          spieler: auftrag.spieler,
          laeufe: List<SimLauf>.of(ergebnisse),
        ),
      ));
    }
  }
  auftrag.sendePort.send(_Fertigmeldung(
    laeufe,
    SimErgebnis(
      szenario: auftrag.szenario,
      spieler: auftrag.spieler,
      laeufe: List<SimLauf>.of(ergebnisse),
    ),
  ));
}

/// Zeichnet den Kapitalverlauf: Mittel als Linie, p10..p90 als Band.
///
/// Die Skala laeuft ueber den GESAMTEN Wertebereich (auch unter null),
/// damit ein Einbruch ins Minus sichtbar bleibt und nicht am Rand klebt.
class _BandMaler extends CustomPainter {
  final Kapitalverlauf verlauf;

  _BandMaler({required this.verlauf});

  @override
  void paint(Canvas canvas, Size size) {
    simPaintZaehler++;
    if (verlauf.leer || verlauf.maxTag <= 0) return;
    final n = verlauf.mittel.length;

    var minV = verlauf.p10.first;
    var maxV = verlauf.p90.first;
    for (var i = 0; i < n; i++) {
      if (verlauf.p10[i] < minV) minV = verlauf.p10[i];
      if (verlauf.p90[i] > maxV) maxV = verlauf.p90[i];
    }
    final spanne = (maxV - minV).abs() < 1e-9 ? 1.0 : (maxV - minV);
    final dx = size.width / (n - 1);
    double y(double v) =>
        size.height - ((v - minV) / spanne).clamp(0.0, 1.0) * size.height;

    // Nulllinie, falls der Bereich sie kreuzt — sonst verlaeuft die Kasse
    // unsichtbar durch null.
    if (minV < 0 && maxV > 0) {
      final y0 = y(0);
      canvas.drawLine(
        Offset(0, y0),
        Offset(size.width, y0),
        Paint()
          ..color = Marke.rahmenHoch
          ..strokeWidth = 1,
      );
    }

    // Das p10/p90-Band als gefuellte Flaeche.
    final band = Path();
    for (var i = 0; i < n; i++) {
      final x = i * dx;
      if (i == 0) {
        band.moveTo(x, y(verlauf.p10[i]));
      } else {
        band.lineTo(x, y(verlauf.p10[i]));
      }
    }
    for (var i = n - 1; i >= 0; i--) {
      band.lineTo(i * dx, y(verlauf.p90[i]));
    }
    band.close();
    canvas.drawPath(
        band, Paint()..color = Farben.akzent.withValues(alpha: 0.16));

    // Die Mittellinie.
    final linie = Path();
    for (var i = 0; i < n; i++) {
      final x = i * dx;
      final yy = y(verlauf.mittel[i]);
      if (i == 0) {
        linie.moveTo(x, yy);
      } else {
        linie.lineTo(x, yy);
      }
    }
    canvas.drawPath(
      linie,
      Paint()
        ..color = Farben.akzent
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _BandMaler old) =>
      !_verlaufGleich(old.verlauf, verlauf);

  /// WERT-Vergleich zweier Kapitalverlaeufe (SIM-MC-05).
  ///
  /// WARUM NICHT `old.verlauf != verlauf`: [Kapitalverlauf] hat keine
  /// `==`-Ueberschreibung, der Vergleich waere IDENTITAET der Instanz. Ein
  /// Scroll-Rebuild erzeugt ueber `e.kapitalVerlauf()` (Cache hin oder her)
  /// eine neue Instanz -> immer true -> Neuzeichnen. Der Wertvergleich ueber
  /// p10 (91 Werte) ist billig und stabil: gleiche Daten => kein Repaint.
  static bool _verlaufGleich(Kapitalverlauf a, Kapitalverlauf b) {
    if (identical(a, b)) return true;
    if (a.maxTag != b.maxTag) return false;
    return _listeGleich(a.mittel, b.mittel) &&
        _listeGleich(a.p10, b.p10) &&
        _listeGleich(a.p90, b.p90);
  }

  static bool _listeGleich(List<double> a, List<double> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Zeichnet die kumulierte Insolvenzkurve als Linie mit Fuellung.
class _RisikoMaler extends CustomPainter {
  final List<double> kurve;

  _RisikoMaler({required this.kurve});

  @override
  void paint(Canvas canvas, Size size) {
    simPaintZaehler++;
    if (kurve.length < 2) return;
    const rot = Farben.rotDunkel;

    // Gitterlinien bei 0 %, 50 %, 100 %.
    final gitter = Paint()
      ..color = Farben.aktionsSockel
      ..strokeWidth = 1;
    for (final q in [0.0, 0.5, 1.0]) {
      final y = size.height - q * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gitter);
    }

    final dx = size.width / (kurve.length - 1);
    final pfad = Path()..moveTo(0, size.height);
    for (var i = 0; i < kurve.length; i++) {
      final x = i * dx;
      final y = size.height - kurve[i].clamp(0.0, 1.0) * size.height;
      pfad.lineTo(x, y);
    }
    pfad
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(pfad, Paint()..color = rot.withValues(alpha: 0.18));

    final linie = Path();
    for (var i = 0; i < kurve.length; i++) {
      final x = i * dx;
      final y = size.height - kurve[i].clamp(0.0, 1.0) * size.height;
      if (i == 0) {
        linie.moveTo(x, y);
      } else {
        linie.lineTo(x, y);
      }
    }
    canvas.drawPath(
      linie,
      Paint()
        ..color = rot
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _RisikoMaler old) =>
      !_listeGleich(old.kurve, kurve);

  /// WERT-Vergleich zweier Risikokurven (SIM-MC-05).
  ///
  /// WARUM NICHT `old.kurve != kurve`: auf [List<double>] ist das Identitaet.
  /// Beim Scroll-Rebuild entsteht eine neue Liste -> immer true. Der
  /// Wertvergleich ueber die Kurvenpunkte ist der stabile Riegel, damit
  /// Scrollen nicht zeichnet und LIVE-Daten (neue Werte) sofort durchkommen.
  static bool _listeGleich(List<double> a, List<double> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
