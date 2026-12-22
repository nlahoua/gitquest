// SD-07 — Kampagnen-Karte und Rekord-Feier (Review 3).
//
// WARUM DIESE DATEI:
//   Der Kern der Kampagne (Szenarien als Weg, Sterne schalten frei, Rekorde
//   je Szenario und Seed) steht in [kampagne.dart] — Flutter-frei und
//   headless geprueft. Hier kommt die DARSTELLUNG: die KARTE mit den
//   erreichten Sternen je Szenario und die REKORD-FEIER. Die Feier benutzt
//   die vorhandene Sterne-Feier-Mechanik (Konfetti + einfliegende Sterne),
//   damit ein neuer Rekord genauso zelebriert wird wie ein Sieg.
//
// MARKENFARBEN: nur Toene aus [Marke] plus die Semantikfarben des Spiels.
// KEINE neuen Hex-Literale, kein Diagramm-Paket. Deterministisch (SIM-01).

import 'package:flutter/material.dart';

import '../core/datei_speicher_plattform.dart';
import '../core/kampagne.dart';
import '../core/lehrplan.dart';
import '../core/sterne.dart';
import '../spiel/abschluss_ansichten.dart' show SterneFeier;
import '../ui/format.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';

/// SD-07: Die KAMPAGNEN-KARTE — die Szenarien als Weg mit Sternen.
///
/// Jede Stufe zeigt: Titel, den besten Sternstand und ob sie offen ist.
/// Verschlossene Stufen sind gedimmt und nennen, wie viele Sterne fehlen.
/// Die Karte liest ausschliesslich aus [Kampagne]/[Rekordbuch] — sie rechnet
/// keine Auswahl selbst nach (SIM-02).
class KampagnenKarte extends StatelessWidget {
  final Kampagne kampagne;
  final Rekordbuch rekorde;

  /// MEC-04: Der Lehrplan. Ist er gesetzt, zeigt jede offene Stufe ihr
  /// Lernziel und der Kopf, wie viele Lernziele der Weg abdeckt. Optional —
  /// ohne ihn bleibt die Karte die reine Sternen-Karte.
  final Lehrplan? lehrplan;

  /// Wird gerufen, wenn der Spieler eine offene Stufe waehlt.
  final void Function(String szenarioId)? onWaehlen;

  const KampagnenKarte({
    super.key,
    required this.kampagne,
    required this.rekorde,
    this.lehrplan,
    this.onWaehlen,
  });

  @override
  Widget build(BuildContext context) {
    final posten = kampagne.wegMitStand(rekorde);
    final gesammelt = kampagne.gesammelteSterne(rekorde);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel),
        border: Border.all(color: Marke.rahmenKarte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.map_outlined, color: Marke.meta, size: 16),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Kampagne',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$gesammelt / ${kampagne.maximalSterne}',
                    style: const TextStyle(
                        color: Marke.hinweis, fontSize: typoMikro),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.star_rounded,
                      color: Marke.hinweis, size: 14),
                ],
              ),
            ],
          ),
          // MEC-04: Der Weg ist ein Lehrplan — der Kopf nennt, wie viele
          // Lernziele die Stationen ZUSAMMEN erfahrbar machen.
          if (lehrplan != null) ...[
            const SizedBox(height: Abstaende.xs),
            Row(
              children: [
                const Icon(Icons.school_outlined, color: Marke.meta, size: 13),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Lehrplan: ${lehrplan!.abgedecktAnzahl} von '
                    '${lehrplan!.gesamtAnzahl} Lernzielen',
                    key: const Key('lehrplan-stand'),
                    style: const TextStyle(
                        color: Marke.hinweis, fontSize: typoMikro),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: Abstaende.s),
          for (var i = 0; i < posten.length; i++)
            _stufe(posten[i], i + 1, letzte: i == posten.length - 1),
        ],
      ),
    );
  }

  Widget _stufe(KampagnenPosten p, int nummer, {required bool letzte}) {
    final farbe = p.offen ? Marke.blau : Marke.rahmenHoch;
    final textFarbe = p.offen ? Colors.white : Colors.white38;
    final station = lehrplan?.fuerSzenario(p.szenario.id);
    final lernziel = (station != null && station.lernziele.isNotEmpty)
        ? station.lernziele.first.titel
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: Key('kampagne-${p.szenario.id}'),
          onTap: p.offen ? () => onWaehlen?.call(p.szenario.id) : null,
          borderRadius: BorderRadius.circular(Radien.klein),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Row(
              children: [
                // Der Knoten des Wegs: Nummer oder Schloss.
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: farbe.withValues(alpha: p.offen ? 0.18 : 0.10),
                    shape: BoxShape.circle,
                    border: Border.all(color: farbe),
                  ),
                  child: p.offen
                      ? Text('$nummer',
                          style: const TextStyle(
                              color: Colors.white, fontSize: typoMetaFein))
                      : const Icon(Icons.lock_outline,
                          color: Colors.white38, size: 12),
                ),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.szenario.titel,
                        style: TextStyle(
                          color: textFarbe,
                          fontSize: typoBestandFliess,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (!p.offen)
                        Text(
                          'Noch ${p.fehlendeSterne} ${p.fehlendeSterne == 1 ? 'Stern' : 'Sterne'} im vorigen Szenario',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: typoMetaFein),
                        )
                      else if (p.szenario.lehre.isNotEmpty)
                        Text(
                          p.szenario.lehre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: typoMetaFein),
                        ),
                      // MEC-04: Was diese Stufe lehrt — aus dem Lehrplan,
                      // nicht aus dem Text des Szenarios. Nur bei offenen
                      // Stufen, damit die Karte auf Handybreite ruhig bleibt.
                      if (p.offen && lernziel != null)
                        Text(
                          'Lernziel: $lernziel',
                          key: Key('lernziel-${p.szenario.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: typoMetaFein),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Abstaende.s),
                // Die erreichten Sterne (gefuellt) von maximalen.
                _sterneZeile(p.besteSterne),
              ],
            ),
          ),
        ),
        if (!letzte)
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: SizedBox(
              height: 8,
              child: Container(
                width: 2,
                color: Marke.rahmen,
              ),
            ),
          ),
      ],
    );
  }

  Widget _sterneZeile(int erreicht) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < Sterne.maximum; i++)
            Padding(
              padding: const EdgeInsets.only(left: 1),
              child: Icon(
                i < erreicht ? Icons.star_rounded : Icons.star_border_rounded,
                color: i < erreicht ? _sternFarbe(erreicht) : Colors.white24,
                size: 16,
              ),
            ),
        ],
      );

  /// Die Sterne-Farbe wie im Abschluss: drei Sterne golden, zwei blau,
  /// sonst neutral — dieselbe Sprache wie [SterneBanner].
  static Color _sternFarbe(int anzahl) => anzahl >= 3
      ? Farben.auszeichnung
      : anzahl == 2
          ? const Color(0xFF9AD9FF)
          : Farben.textGedaempft2;
}

/// SD-07: Die REKORD-FEIER — ein neuer Rekord wird zelebriert.
///
/// Nutzt die vorhandene Sterne-Feier-Mechanik ([SterneFeier]): dieselben
/// einfliegenden Sterne samt Konfetti. Darueber sagt ein Band, was passiert
/// ist — ehrlich und knapp („Neuer Rekord"), damit die Feier nicht mit dem
/// Sterne-Kopf um denselben Platz streitet.
class RekordFeier extends StatelessWidget {
  final Sterne sterne;
  final bool neuerRekord;

  /// Das Ergebnis in EUR — die zweite Achse des Rekords.
  final double score;

  const RekordFeier({
    super.key,
    required this.sterne,
    required this.neuerRekord,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (neuerRekord)
          Container(
            key: const Key('neuer-rekord'),
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Marke.hinweis.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(Radien.mittel),
              border: Border.all(color: Marke.hinweis.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: Marke.hinweis, size: 18),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Text(
                    'Neuer Rekord! ${sterne.anzahl} von ${Sterne.maximum} '
                    'Sternen · ${formatGeld(score)}',
                    style: const TextStyle(
                      color: Marke.hinweis,
                      fontSize: typoBestandFliess,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Die vorhandene Feier-Mechanik — dieselben Sterne wie im Abschluss.
        SterneFeier(sterne: sterne, istSieg: sterne.anzahl > 0),
      ],
    );
  }
}

/// Eine dateibasierte Ablage der Rekorde — AUSSERHALB des Repositories.
///
/// Dasselbe Muster wie [DateiSpielstand]: der Pfad kommt von aussen herein,
/// damit die Klasse nicht versehentlich ins Repository schreibt. Die Rekorde
/// sind Spielerzustand, kein Quelltext.
class DateiRekordSpeicher implements RekordSpeicher {
  final String pfad;

  const DateiRekordSpeicher(this.pfad);

  @override
  Future<String?> lies() => liesPlattformText(pfad);

  @override
  Future<void> schreib(String json) => schreibPlattformText(pfad, json);
}
