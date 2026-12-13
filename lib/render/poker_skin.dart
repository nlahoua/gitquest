// Planning Poker — die sichtbare Seite der Team-Schaetzung.
//
// Diese Ansicht bildet das Azure-DevOps-Vorgehen Stufe fuer Stufe ab:
//
//   1. AUSSPIELEN (verdeckt) — jede Story hat einen "Schaetzen"-Knopf.
//      Ein Tipp spielt die Karten des Teams VERDECKT aus. Man sieht, dass
//      gespielt wurde, aber nicht was — genau der Sinn des Verdeckten:
//      keine Ankereffekte.
//   2. AUFDECKEN — der naechste Tipp deckt auf. Jetzt stehen die
//      Fibonacci-Karten des Teams da, mit Streuung.
//   3. DISKUSSION — liegt das Team auseinander, sagt die Ansicht das
//      ausdruecklich und bietet die naechste Runde an (enger, weil sich
//      das Team angenaehert hat).
//   4. KONSENS — einigt sich das Team, steht die Zahl. Sie wandert in den
//      Sprint; das vorhandene Konfidenzintervall zieht den neuen Wert.
//
// Die Ansicht entscheidet NICHTS — sie zeigt das Ergebnis aus
// [lib/core/planning_poker.dart] und meldet es ueber [onErgebnis]. Die
// Rechenlogik bleibt Flutter-frei und headless pruefbar.

import 'package:flutter/material.dart';
import '../core/backlog.dart';
import '../core/planning_poker.dart';
import '../core/schaetzung.dart';
import 'marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Der Zustand einer Poker-Sitzung im UI. Die Karten selbst kommen aus
/// dem Kern; hier wird nur gehalten, ob aufgedeckt ist und welche Runde
/// gerade laeuft.
class PokerSitzung {
  /// Die Story, um die gespielt wird.
  final Anforderung story;

  /// Die gekapselte Sitzung des Kerns (Runden + Ergebnis).
  final PlanningPokerLauf lauf;

  /// Zeigt die Ansicht gerade die Karten offen an?
  final bool aufgedeckt;

  const PokerSitzung({
    required this.story,
    required this.lauf,
    this.aufgedeckt = false,
  });

  PokerSitzung mitAufdeckung(bool offen) =>
      PokerSitzung(story: story, lauf: lauf, aufgedeckt: offen);
}

/// Ein duenner, UI-naher Fahrer um das reine Poker des Kerns.
///
/// Er haelt die bereits gespielten Runden und spielt auf Wunsch die
/// naechste — die RECHNUNG bleibt in [PlanningPoker]. So kann die UI
/// "verdeckt ausspielen" und "aufdecken" als zwei Schritte anbieten,
/// ohne die Determinismus-Regeln zu duplizieren.
class PlanningPokerLauf {
  final Anforderung story;
  final List<PokerRunde> runden;
  PokerErgebnis? ergebnis;

  PlanningPokerLauf._(this.story, this.runden, this.ergebnis);

  /// Beginn: spielt die erste Runde VERDECKT (noch nicht aufgedeckt).
  factory PlanningPokerLauf.start(Anforderung story) {
    final gespielt = PlanningPoker.spiele(
      story,
      runde: 1,
      anker: PlanningPoker.wahrKarte(story),
    );
    return PlanningPokerLauf._(story, [gespielt], null);
  }

  /// Deckt die zuletzt gespielte Runde auf. Ist diese ein Konsens, steht
  /// das Ergebnis; sonst ist die Diskussionsrunde faellig.
  PlanningPokerLauf aufdecken() {
    final offen = runden.last.aufdecken;
    runden[runden.length - 1] = offen;
    if (offen.hatKonsens) {
      ergebnis = PokerErgebnis(
        story: story,
        runden: runden,
        punkte: offen.konsensKarte,
        konsens: true,
        streuung: _ersteStreuung(),
      );
    }
    return this;
  }

  /// Ist eine Diskussionsrunde noetig (Streuung ohne Konsens)?
  bool get brauchtDiskussion =>
      ergebnis == null && runden.last.aufgedeckt && !runden.last.hatKonsens;

  /// Spielt die naechste Runde — enger, um den Median der letzten Runde.
  PlanningPokerLauf diskutiere() {
    final anker = PokerRegeln.median(runden.last.karten);
    runden.add(
        PlanningPoker.spiele(story, runde: runden.length + 1, anker: anker));
    return this;
  }

  /// Bricht nach [PokerRegeln.maxRunden] ab und nimmt den Median als
  /// Ergebnis — ohne Konsens, mit Vermerk.
  PlanningPokerLauf abschliessenOhneKonsens() {
    final median = PokerRegeln.median(runden.last.karten);
    ergebnis = PokerErgebnis(
      story: story,
      runden: runden,
      punkte: PokerKarten.naechsteKarte(median),
      konsens: false,
      streuung: _ersteStreuung(),
    );
    return this;
  }

  bool get amEnde => runden.length >= PokerRegeln.maxRunden;

  double _ersteStreuung() {
    final r = runden.first;
    return r.streuung <= 0 ? 0 : (r.streuung - 1) / r.streuung;
  }

  /// Die Schaetzung aus dem Ergebnis — die Bruecke zum bestehenden
  /// Intervall-Mechanismus. Gibt null, solange kein Ergebnis steht.
  Schaetzung? alsSchaetzung() {
    final e = ergebnis;
    if (e == null) return null;
    return PlanningPoker.alsSchaetzung(e);
  }
}

/// Farbe je Karte: kleine Karten gruen, grosse rot — wie die
/// Kapazitaetsfarbe im Planning.
Color pokerKartenFarbe(int karte) {
  if (karte <= 3) return Farben.erfolg;
  if (karte <= 8) return Farben.warnung;
  return Farben.fehlerHell;
}

/// Die Planning-Poker-Karte einer Story — als Dialog im Stil der
/// bestehenden Screens (dunkles Theme, Amber-Akzent).
///
/// Sie zeigt genau die vier Schritte des Azure-DevOps-Vorgehens und
/// liefert das Konsens-Ergebnis ueber [onErgebnis] an die Shell.
class PlanningPokerDialog extends StatefulWidget {
  final Anforderung story;

  /// Der Sprint, in dem gespielt wird — nur fuer den Kopf.
  final int sprintNummer;

  /// Meldet das Konsens-Ergebnis (Story-ID -> Punkte).
  final void Function(String id, int punkte) onErgebnis;

  const PlanningPokerDialog({
    super.key,
    required this.story,
    this.sprintNummer = 1,
    required this.onErgebnis,
  });

  @override
  State<PlanningPokerDialog> createState() => _PlanningPokerDialogState();
}

class _PlanningPokerDialogState extends State<PlanningPokerDialog> {
  late PlanningPokerLauf _lauf;

  @override
  void initState() {
    super.initState();
    _lauf = PlanningPokerLauf.start(widget.story);
  }

  void _aufdecken() => setState(() => _lauf.aufdecken());

  void _diskutiere() => setState(() => _lauf.diskutiere());

  void _abschliessen() {
    setState(() {
      if (_lauf.ergebnis == null) _lauf.abschliessenOhneKonsens();
    });
    final e = _lauf.ergebnis;
    if (e != null) widget.onErgebnis(widget.story.id, e.punkte);
  }

  @override
  Widget build(BuildContext context) {
    final e = _lauf.ergebnis;
    return Dialog(
      backgroundColor: Marke.kartenFlaeche,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radien.mittel)),
      insetPadding: const EdgeInsets.all(Abstaende.l),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kopf(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _storyZeile(),
                    const SizedBox(height: Abstaende.m),
                    _kartenReihe(),
                    const SizedBox(height: 10),
                    _streuungsZeile(),
                    if (e != null) ...[
                      const SizedBox(height: 10),
                      _ergebnisKasten(e),
                    ],
                    const SizedBox(height: 14),
                    _aktionen(e),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kopf() => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Farben.aktionsSockel),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.style, color: Colors.amber, size: 16),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Planning Poker · Sprint ${widget.sprintNummer}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: typoLabel,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SpielKnopf.icon(
              // Welle 9 (AAA-VIS-08): IconButton -> SpielKnopf.icon (Poker-X).
              // Die Beschriftung ist das Semantik-Label; Tippziel 44 dp bleibt.
              beschriftung: 'Schließen',
              iconData: Icons.close,
              rolle: KnopfRolle.sekundaer,
              onDruck: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      );

  Widget _storyZeile() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.story.titel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoTextKlein,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Grösse ${widget.story.groesse} · '
                  'Richtwert ${widget.story.punkte} P · '
                  '${widget.story.churn} Zeilen',
                  style: const TextStyle(
                      color: Colors.white54, fontSize: typoMikro),
                ),
              ],
            ),
          ),
        ],
      );

  /// Die Karten des Teams: verdeckt vor dem Aufdecken, offen danach —
  /// immer als Fibonacci-Karten.
  Widget _kartenReihe() {
    final letzte = _lauf.runden.last;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final s in letzte.stimmen)
          _karte(
            stimme: s.stimme,
            wert: s.karte,
            verdeckt: !letzte.aufgedeckt,
          ),
      ],
    );
  }

  Widget _karte({
    required String stimme,
    required int wert,
    required bool verdeckt,
  }) {
    final farbe = pokerKartenFarbe(wert);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 62,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color:
                verdeckt ? Farben.aktionsSockel : farbe.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(Radien.klein_),
            border: Border.all(
              color: verdeckt ? const Color(0xFF3A404E) : farbe,
              width: 1.4,
            ),
          ),
          child: verdeckt
              ? const Icon(Icons.style, color: Colors.white24, size: 20)
              : Text(
                  '$wert',
                  style: TextStyle(
                    color: farbe,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        const SizedBox(height: 3),
        SizedBox(
          width: 46,
          child: Text(
            stimme,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                const TextStyle(color: Colors.white38, fontSize: typoMetaFein),
          ),
        ),
      ],
    );
  }

  /// Die Streuung in Worten — vor dem Aufdecken die Aufforderung, danach
  /// das Urteil: Konsens oder Diskussion.
  Widget _streuungsZeile() {
    final letzte = _lauf.runden.last;
    if (!letzte.aufgedeckt) {
      return _hinweis(
        'Karten verdeckt gespielt. Jetzt alle gemeinsam aufdecken — '
        'niemand richtet sich nach dem ersten Wert.',
        Farben.akzent,
        Icons.visibility_off,
      );
    }
    if (letzte.hatKonsens) {
      return _hinweis(
        'Konsens: ${letzte.mehrheitLabel} spielt ${letzte.konsensKarte} '
        '(Spanne ${letzte.konsensKarte}±${letzte.spannweite}).',
        Farben.erfolg,
        Icons.check_circle_outline,
      );
    }
    return _hinweis(
      'Streuung: ${letzte.karten.join(", ")} — das Team liegt '
      '${letzte.spannweite} Stufen auseinander. Diskutieren und '
      'erneut spielen.',
      Farben.warnung,
      Icons.forum_outlined,
    );
  }

  Widget _ergebnisKasten(PokerErgebnis e) {
    final farbe = e.konsens ? Farben.erfolg : Farben.warnung;
    final s = PlanningPoker.alsSchaetzung(e);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(Radien.klein_),
        border: Border(left: BorderSide(color: farbe, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${e.punkte} P',
                style: TextStyle(
                  color: farbe,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: Text(
                  e.konsens
                      ? 'Konsens in ${e.rundenZahl} '
                          '${e.rundenZahl == 1 ? "Runde" : "Runden"}'
                      : 'Kein Konsens — Median nach ${e.rundenZahl} Runden',
                  style: TextStyle(color: farbe, fontSize: typoMetaHalbfein),
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            'Unsicherheit aus der Streuung: '
            '± ${s.range.toStringAsFixed(1)} P '
            '(${(e.streuung * 100).toStringAsFixed(0)} %) · '
            '${e.beleg.bezeichnung}',
            style: const TextStyle(color: Colors.white54, fontSize: typoMikro),
          ),
        ],
      ),
    );
  }

  /// Die Aktionsleiste — sie fuehrt durch die vier Schritte.
  ///
  /// Welle 5 (Kit-Migration, AAA-VIS-08): Die Schritte des Pokers sind
  /// Primaeraktionen — als [SpielKnopf] (Vollweite durch die umgebende
  /// Struktur). Die Nebenaktion „Diskussion" ist gedaempft (sekundaer).
  Widget _aktionen(PokerErgebnis? e) {
    final letzte = _lauf.runden.last;

    if (e != null) {
      return SpielKnopf(
        beschriftung: '${e.punkte} P in Sprint uebernehmen',
        rolle: KnopfRolle.primaer,
        onDruck: _abschliessen,
      );
    }

    if (!letzte.aufgedeckt) {
      return SpielKnopf(
        beschriftung: 'Aufdecken',
        rolle: KnopfRolle.primaer,
        onDruck: _aufdecken,
      );
    }

    // Streuung: Diskussionsrunde — oder nach der letzten Runde der Median.
    return Row(
      children: [
        if (!_lauf.amEnde)
          Expanded(
            child: SpielKnopf(
              beschriftung: 'Diskussion · erneut spielen',
              rolle: KnopfRolle.sekundaer,
              onDruck: _diskutiere,
            ),
          )
        else
          Expanded(
            child: SpielKnopf(
              beschriftung: 'Median uebernehmen',
              rolle: KnopfRolle.primaer,
              onDruck: _abschliessen,
            ),
          ),
      ],
    );
  }

  Widget _hinweis(String text, Color farbe, IconData icon) => Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radien.klein_),
          border: Border(left: BorderSide(color: farbe, width: 3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: farbe, size: 14),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: farbe, fontSize: typoMikro),
              ),
            ),
          ],
        ),
      );
}
