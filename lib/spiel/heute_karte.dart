// NAV-06: Die Heute-Karte — die EINE Hauptaktion im Büro.
//
// WARUM GENAU EIN KNOPF
//   Das Büro ist der Start: es soll nicht mit zwölf Optionen erschlagen,
//   sondern EINEN klaren nächsten Schritt zeigen. Gibt es eine offene Sache
//   (Entscheidung, Review, Release, Hotfix, Kasse), ist sie die Hauptaktion;
//   sonst steht dort schlicht „Weiter".

import 'package:flutter/material.dart';

import '../core/heute.dart';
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

  /// Wird mit dem Ziel der Hauptaktion gerufen (null = „Weiter").
  final void Function(OffeneSache?) onHauptaktion;

  const HeuteKarte({
    super.key,
    required this.sachen,
    required this.kasseDelta,
    required this.meldungen,
    required this.onHauptaktion,
  });

  @override
  Widget build(BuildContext context) {
    final erste = sachen.isNotEmpty ? sachen.first : null;
    return Container(
      key: const Key('heute-karte'),
      margin: const EdgeInsets.fromLTRB(
          Abstaende.m, Abstaende.s, Abstaende.m, Abstaende.s),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: const Border(left: BorderSide(color: Farben.akzent, width: 3)),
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
              Text(
                formatGeld(kasseDelta, mitVorzeichen: kasseDelta >= 0),
                style: TextStyle(
                  color: kasseDelta >= 0 ? Farben.erfolg : Farben.gefahr,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: Abstaende.s),
          Text(
            erste?.titel ?? 'Kein offener Punkt',
            style: const TextStyle(
                color: Farben.textPrimaer, fontSize: typoTextKlein),
          ),
          if (meldungen.isNotEmpty) ...[
            const SizedBox(height: Abstaende.s),
            for (final m in meldungen.take(5))
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('· $m',
                    style: const TextStyle(
                        color: Farben.textGedaempft, fontSize: typoMetaFein)),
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
    );
  }
}
