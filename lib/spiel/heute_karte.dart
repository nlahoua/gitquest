// NAV-06: Die Heute-Karte — die EINE Hauptaktion im Büro.
//
// WARUM GENAU EIN KNOPF
//   Das Büro ist der Start: es soll nicht mit zwölf Optionen erschlagen,
//   sondern EINEN klaren nächsten Schritt zeigen. Gibt es eine offene Sache
//   (Entscheidung, Review, Release, Hotfix, Kasse), ist sie die Hauptaktion;
//   sonst steht dort schlicht „Weiter".

import 'package:flutter/material.dart';

import '../core/heute.dart';
import '../core/juice.dart';
import '../ui/format.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Die Heute-Karte (NAV-06).
class HeuteKarte extends StatelessWidget {
  /// Die offenen Dinge (aus `heute.dart`), in Reihenfolge ihrer Priorität.
  final List<OffeneSache> sachen;

  /// Die Tagesbilanz: Kasse Δ des letzten Tages.
  final double kasseDelta;

  /// Höchstens fünf Meldungen.
  final List<String> meldungen;

  /// Review 15: Vorschau auf den naechsten Sprint-/Release-Meilenstein.
  final String? meilensteinHinweis;

  /// Review 15: Chronik-Eintraege fuer ruhige Tage (ohne Routine-Buchungen).
  final List<FeedEintrag> highlights;

  /// Wird mit dem Ziel der Hauptaktion gerufen (null = „Weiter").
  final void Function(OffeneSache?) onHauptaktion;

  const HeuteKarte({
    super.key,
    required this.sachen,
    required this.kasseDelta,
    required this.meldungen,
    required this.onHauptaktion,
    this.meilensteinHinweis,
    this.highlights = const [],
  });

  @override
  Widget build(BuildContext context) {
    final erste = sachen.isNotEmpty ? sachen.first : null;
    final deltaFarbe = kasseDelta >= 0 ? Farben.erfolgText : Farben.gefahr;
    return Container(
      key: const Key('heute-karte'),
      margin: const EdgeInsets.fromLTRB(
          Abstaende.m, Abstaende.s, Abstaende.m, Abstaende.s),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Farben.flaeche2, Farben.flaeche1],
        ),
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: Farben.rahmenKarte.withValues(alpha: 0.85)),
        boxShadow: Tiefe.karte.schattenListe,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(KitRadien.karte),
        child: Container(
          padding: const EdgeInsets.all(Abstaende.m),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Farben.akzent, width: 2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Heute',
                      style: TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoLabel,
                          fontWeight: FontWeight.w700)),
                  const Spacer(),
                  // Tagesbilanz: Kasse Δ des letzten Tages.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Abstaende.s,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: deltaFarbe.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(KitRadien.kreis),
                      border:
                          Border.all(color: deltaFarbe.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      formatGeld(kasseDelta, mitVorzeichen: kasseDelta >= 0),
                      style: TextStyle(
                        color: deltaFarbe,
                        fontSize: typoMikro,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Abstaende.s),
              Text(
                erste?.titel ?? 'Kein offener Punkt',
                style: const TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: typoTextKlein,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (meldungen.isNotEmpty) ...[
                const SizedBox(height: Abstaende.s),
                for (final m in meldungen.take(5))
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('· $m',
                        style: const TextStyle(
                            color: Farben.textGedaempft,
                            fontSize: typoMetaFein)),
                  ),
              ] else if (erste == null && highlights.isNotEmpty) ...[
                const SizedBox(height: Abstaende.s),
                for (final h in highlights.take(2))
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${h.emoji} ${h.titel}: ${h.text}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Farben.textSekundaer,
                        fontSize: typoMetaFein,
                      ),
                    ),
                  ),
              ],
              if (erste == null &&
                  meilensteinHinweis != null &&
                  meilensteinHinweis!.isNotEmpty) ...[
                const SizedBox(height: Abstaende.s),
                Container(
                  key: const Key('heute-meilenstein-chip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Abstaende.s,
                    vertical: Abstaende.xs,
                  ),
                  decoration: BoxDecoration(
                    color: Farben.flaeche3,
                    borderRadius: BorderRadius.circular(KitRadien.chip),
                    border:
                        Border.all(color: Farben.rahmen.withValues(alpha: 0.7)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_outlined,
                        size: 13,
                        color: Farben.akzentHell,
                      ),
                      const SizedBox(width: Abstaende.xs),
                      Flexible(
                        child: Text(
                          'Nächster Takt: $meilensteinHinweis',
                          style: const TextStyle(
                            color: Farben.textSekundaer,
                            fontSize: typoMetaFein,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: Abstaende.m),
              // NAV-06: GENAU EIN Knopf als Hauptaktion — aber nur, wenn es eine
              // offene Sache gibt. Ohne offene Sache bleibt der "Weiter"-Knopf
              // der Fusszeile die EINE Aktion (kein zweiter "Weiter"-Text, der
              // kollidieren koennte).
              if (erste != null)
                SpielKnopf(
                  key: const Key('heute-hauptaktion'),
                  beschriftung: erste.aktion,
                  rolle: KnopfRolle.primaer,
                  // START-02: Das Verb kann laenger sein als der enge Karten-
                  // Slot (z. B. "Rätsel lösen · +250 €") — dann kuerzen statt
                  // ueberlaufen.
                  kuerzen: true,
                  onDruck: () => onHauptaktion(erste),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
