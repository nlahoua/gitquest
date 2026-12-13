// BER-01 — Die Firmenansicht ("Büro"). Ziel: <2s sichtbar (PER-02).
//
// UI-01 (Review 3): Die Ansicht zeigt jetzt eine PROGRAMMATISCH GEZEICHNETE
// SZENE statt einer Kachelseite. Schreibtische, Figuren mit Leerlauf,
// Whiteboard mit Sprint-Board, CI-Lampe und Fenster. Der wirtschaftliche
// Kern (Firmenwert, Kapital, Schulden, Qualitaet, Bugs, Verzug …) wird in
// einer kompakten Zustandsleiste unter der Szene sichtbar — die Kennzahlen
// sind NICHT verschwunden, nur in die Szene/Leiste gewandert.
//
// KEINE Personen-Leistungswerte (DAT-05): die Figuren sind namenlos. Die
// Zahl der Figuren ist die Teamgroesse — kein Einzel-Ranking.
import 'package:flutter/material.dart';
import '../core/barrierefreiheit.dart';
import '../core/firma.dart';
import '../core/kaffeepause.dart';
import '../core/scrum.dart' show ZeremonieArt;
import '../core/ueberraschungen.dart';
import 'buero_szene.dart';
import 'buero_szene_iso.dart';
import 'gegenspieler_skin.dart';
import 'kaffeepause_dialog.dart';
import 'kennzahl_info.dart';
import 'marke.dart';
import 'ueberraschung_dialog.dart';
import '../ui/format.dart';
import '../ui/tokens/tokens.dart';
import '../ui/komponenten/komponenten.dart';

class BueroAnsicht extends StatefulWidget {
  final Firma firma;

  /// UI-01: Animation an/aus. Default AN; im Golden-Test abschaltbar, damit
  /// der Vergleich deterministisch bleibt.
  final bool animiert;

  /// KLAR-01: Der echte Spieltag. Die [Firma] traegt ihn nicht (dayOf90
  /// bleibt 0); die Shell reicht ihn hier herein. null => Fallback auf
  /// firma.dayOf90 (Golden-Tests setzen ihn explizit).
  final int? tag;

  const BueroAnsicht({
    super.key,
    required this.firma,
    this.animiert = true,
    this.tag,
  });

  @override
  State<BueroAnsicht> createState() => _BueroAnsichtState();
}

class _BueroAnsichtState extends State<BueroAnsicht>
    with SingleTickerProviderStateMixin {
  late final AnimationController _leerlauf = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  bool get _sollLaufen => widget.animiert && !bewegungReduzieren.value;

  @override
  void initState() {
    super.initState();
    bewegungReduzieren.addListener(_aufSchalter);
    if (_sollLaufen) _leerlauf.repeat();
  }

  void _aufSchalter() {
    if (!mounted) return;
    if (_sollLaufen) {
      if (!_leerlauf.isAnimating) _leerlauf.repeat();
    } else {
      if (_leerlauf.isAnimating) _leerlauf.stop();
      _leerlauf.value = 0;
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant BueroAnsicht old) {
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

  /// KLAR-01: Der wirksame Spieltag — der hereingereichte oder der der Firma.
  int get _tag => widget.tag ?? widget.firma.dayOf90;

  /// Baut den reinen Zeichen-Zustand aus der Firma ab — 10 sichtbare
  /// Spielzustaende: Teamgroesse, Qualitaet, Bugs, Verzug, Kapital-Status,
  /// KI-Stufe, Sprintphase, CI-Zustand, Stimmung, blockierte Tage.
  BueroSzene _szene(Firma f) {
    final sprint = f.sprint(_tag);
    return BueroSzene(
      teamgroesse: (f.kiRollen.length + 4).clamp(1, 12),
      stimmung: ((f.qualitaet + f.reputation) / 2).clamp(0, 100),
      qualitaet: f.qualitaet,
      offeneBugs: f.offeneBugs,
      verzugTage: f.verzugTage,
      kapitalStufe: _kapitalStufe(f),
      kiStufe: f.engine.kiAbo?.stufe ?? 0,
      sprintPhase: sprint?.fortschritt(_tag) ?? 0,
      ciGruen: f.ciGruen,
      blockierteTage: f.engine.s.verloreneTage,
      // AAA-SZN-02 (Welle 12): die vier weiteren belegten Datenlagen fuer
      // die vollen acht Figuren-Zustaende der ISO-Buehne. Jede kommt 1:1
      // aus einem bereits vorhandenen Wert der Firma: keine neue Wahrheit.
      neueFiguren: f.teamFuerAnalyse.inEinarbeitungAm(_tag),
      gespraechsPaare: _gespraechsPaare(f),
      harteTage: f.verloreneTage + f.huerden,
      scheidendeFiguren: _scheidendeFiguren(f),
      feiernd: _feiernd(f),
    );
  }

  /// Wie viele GESPRAECHS-Paare heute tagen — aus den echten Zeremonien des
  /// Tages (Planning/Review/Retro/Refinement versammeln das Team; der Daily
  /// ist ein kurzer Steh-Abgleich und zaehlt nicht als Gespraech).
  int _gespraechsPaare(Firma f) {
    var grosse = 0;
    for (final z in f.termine(_tag)) {
      if (z.art != ZeremonieArt.daily) grosse++;
    }
    return grosse.clamp(0, 3);
  }

  /// Wie viele Personen die Firma VERLASSEN — belegbar nur in der Krise
  /// MIT sichtbarer Abwanderung: bei Insolvenznaehe/Stimmung im Keller und
  /// zugleich verlorenen Arbeitstagen. Eine blosse Abwesenheit ist KEIN
  /// Abgang (siehe ISO-Ableitung) — deshalb koppelt diese Zahl beides.
  int _scheidendeFiguren(Firma f) {
    final inKrise = _kapitalStufe(f) >= 2 || f.qualitaet < 30;
    if (!inKrise) return 0;
    final abwanderung = (f.verloreneTage ~/ 3).clamp(0, 3);
    return abwanderung;
  }

  /// Ist heute ein ERFOLGSMOMENT (Feier)? CI gruen, Stimmung hoch und der
  /// Sprint kurz vor dem Ende — der belegbare Abschluss eines Sprints.
  bool _feiernd(Firma f) {
    final sprint = f.sprint(_tag);
    final phase = sprint?.fortschritt(_tag) ?? 0;
    final stimmung = ((f.qualitaet + f.reputation) / 2);
    return f.ciGruen && stimmung >= 70 && phase >= 0.8;
  }

  int _kapitalStufe(Firma f) {
    if (f.insolvent) return 2;
    if (f.eigenkapital < 3000) return 2;
    if (f.eigenkapital < 8000) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.firma;
    return Scaffold(
      backgroundColor: Marke.hintergrund,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                _isoFlaeche(f),
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Marke.kartenFlaeche.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      key: const Key('buero-easter-egg-pflanze'),
                      tooltip: 'Büropflanze gießen',
                      icon: const Icon(
                        Icons.local_florist_rounded,
                        color: Colors.greenAccent,
                        size: 20,
                      ),
                      onPressed: () {
                        // VK-05 / BAL-10: Tooltip und Wirkung passen zusammen — Büropflanze gegossen (Ruf +5).
                        final u = UeberraschungsKatalog.nachId('ueb-pflanze');
                        f.bucheUeberraschung(_tag, u.stimmungsBonus);
                        showDialog<void>(
                          context: context,
                          builder: (ctx) =>
                              UeberraschungDialog(ueberraschung: u),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(Abstaende.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.name,
                    style: const TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoUeberschrift,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: Abstaende.s),
                  _kennzahlLeiste(f),
                  const SizedBox(height: Abstaende.m),
                  // SD-05: Die beiden GEGENSPIELER sichtbar auf dem
                  // Hauptbildschirm — der Rivale (Markt-Rennen) und der Kunde
                  // (Laune mit Sprechblase). Beide reagieren auf die
                  // Entscheidungen des Spielers (siehe Firma.kundenlaune /
                  // Firma.marktRennen).
                  RivalenBalken(
                    rennen: f.marktRennen,
                    spieler: f.firmenwert,
                    tag: _tag,
                  ),
                  const SizedBox(height: Abstaende.m),
                  KundenlauneBlase(laune: f.kundenlaune),
                  const SizedBox(height: Abstaende.m),
                  _stimmung(f.stimmung),
                  _kaffeepauseBereich(context, f),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// LO-01: Kaffeepause — kurze Auflockerung mit dem Team.
  Widget _kaffeepauseBereich(BuildContext context, Firma f) {
    final moment = KaffeepauseKatalog.waehleFuerTag(
      tag: _tag,
      seed: f.name,
    );

    return Container(
      key: const Key('kaffeepause-bereich'),
      margin: const EdgeInsets.only(top: Abstaende.m),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Farben.aktionsSockel),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_cafe_rounded, size: 24, color: Farben.warnung),
          const SizedBox(width: Abstaende.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kaffeepause',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Auszeit mit ${moment.sprecher}: Stärkt den Ruf (+${moment.moralBonus})!',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: typoMikro,
                  ),
                ),
              ],
            ),
          ),
          SpielKnopf.kompakt(
            key: const Key('kaffeepause-aktion-knopf'),
            rolle: KnopfRolle.primaer,
            beschriftung: f.letzterKaffeepauseTag == _tag
                ? 'Heute Pause gemacht'
                : 'Pause machen',
            onDruck: f.letzterKaffeepauseTag == _tag
                ? null
                : () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => KaffeepauseSheet(
                        moment: moment,
                        onFertig: () {
                          setState(() {
                            // VK-06 / BAL-10: Bucht Ruf in Punkten, KEINEN Merge und bringt KEIN Geld.
                            f.bucheKaffeepause(_tag, moment.moralBonus);
                          });
                        },
                      ),
                    );
                  },
          ),
        ],
      ),
    );
  }

  /// AAA-SZN-01..04 (Welle 6): die isometrische Buehne als eigener Block.
  /// Sie liest dieselben echten Spieldaten wie [_szeneFlaeche] (`_szene(f)`)
  /// und traegt den Firmzustand als grosse Zustandsflaeche (Squint-Test).
  Widget _isoFlaeche(Firma f) {
    return Container(
      margin:
          const EdgeInsets.fromLTRB(Abstaende.m, Abstaende.m, Abstaende.m, 0),
      height: 260,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radien.mittel_),
        border: Border.all(color: Marke.rahmen, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: BueroSzeneIso(
        szene: _szene(f),
        animiert: widget.animiert,
      ),
    );
  }

  /// GP-ONB-05: Ein Tap auf die Karte zeigt die Klartext-Erklaerung. Die
  /// wirtschaftlichen Kernzahlen stehen hier kompakt — sie sind NICHT
  /// verschwunden, nur aus der Kachelseite in die Szene/Leiste gewandert.
  Widget _erklaerbar(BuildContext context, String schluessel, Widget inhalt) {
    final info = KennzahlInfo.fuer(schluessel);
    if (info == null) return inhalt;
    return InkWell(
      onTap: () => info.zeige(context),
      borderRadius: BorderRadius.circular(Radien.klein),
      child: inhalt,
    );
  }

  Widget _kennzahlLeiste(Firma f) {
    final posten = <_Kennzahl>[
      _Kennzahl(
          'firmenwert', 'Firmenwert', formatGeld(f.firmenwert), Marke.hinweis),
      // KLAR-06: Eine kritische Kasse ist nie gruen — die Farbe folgt der
      // Kapital-Stufe (ok gruen, Warnung amber, kritisch rot).
      _Kennzahl(
          'kapital',
          'Kapital',
          formatGeld(f.kapital),
          _kapitalStufe(f) >= 2
              ? _rot
              : (_kapitalStufe(f) >= 1 ? Marke.hinweis : Marke.gruen)),
      _Kennzahl('schulden', 'Schulden', formatGeld(f.schulden), _rot),
      _Kennzahl('reputation', 'Reputation',
          '${f.reputation.toStringAsFixed(0)}/100', Marke.blau),
      _Kennzahl('qualitaet', 'Qualität',
          '${f.qualitaet.toStringAsFixed(0)}/100', Marke.gruen),
      _Kennzahl('offeneBugs', 'Offene Bugs', '${f.offeneBugs}', _rot),
      _Kennzahl(
          'verzug',
          'Verzug',
          formatTage(f.verzugTage, mitVorzeichen: f.verzugTage > 0),
          f.verzugTage > 0 ? _rot : Marke.gruen),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in posten)
          _erklaerbar(context, p.schluessel, _kennzahlChip(p)),
      ],
    );
  }

  Widget _kennzahlChip(_Kennzahl p) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: Border.all(color: Marke.rahmenKarte),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  p.label,
                  style: const TextStyle(
                      color: Colors.white54, fontSize: typoMetaFein),
                ),
                const SizedBox(width: 3),
                const Icon(Icons.info_outline, color: Colors.white24, size: 11),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              p.wert,
              style: TextStyle(
                color: p.farbe,
                fontSize: typoTextKlein,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );

  Widget _stimmung(String s) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.mittel),
        ),
        child: Row(
          children: [
            const Icon(Icons.groups, color: Colors.white70, size: 18),
            const SizedBox(width: Abstaende.s),
            // Expanded + Umbruch: ein langer Stimmungstext darf die Zeile
            // nicht aus dem Bild draengen (sonst Overflow auf Handybreite).
            Expanded(
              child: Text(
                'Stimmung der Belegschaft: $s',
                style:
                    const TextStyle(color: Colors.white70, fontSize: typoLabel),
              ),
            ),
          ],
        ),
      );

  static const Color _rot = Farben.gefahr;
}

/// Eine kompakte Kennzahl in der Zustandsleiste.
class _Kennzahl {
  final String schluessel;
  final String label;
  final String wert;
  final Color farbe;
  const _Kennzahl(this.schluessel, this.label, this.wert, this.farbe);
}
