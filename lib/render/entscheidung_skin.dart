// Der Entscheidungs-Screen (Spaß-Strategie 1).
//
// Zeigt die Optionen mit ihren KONSEQUENZEN und gibt die Auswahl an die
// Engine. Die Ansicht rechnet nichts selbst — sie liest die Wirkung aus dem
// Entscheidungs-Modell und stellt sie dar (SIM-02).
import 'package:flutter/material.dart';
import '../core/entscheidung.dart';
import '../core/wirkung_farbe.dart';
import 'marke.dart';
import '../ui/tokens/tokens.dart';
import '../ui/komponenten/komponenten.dart';

class EntscheidungsKarte extends StatelessWidget {
  final Entscheidung entscheidung;

  /// Wird mit der Options-Id gerufen. Der Aufrufer bucht in die Engine.
  final void Function(String optionsId) onWaehlen;

  /// True, wenn diese Entscheidung bereits beantwortet ist (Guard-Anzeige).
  final bool bereitsEntschieden;

  const EntscheidungsKarte({
    super.key,
    required this.entscheidung,
    required this.onWaehlen,
    this.bereitsEntschieden = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(Abstaende.l),
      padding: const EdgeInsets.all(Abstaende.l),
      decoration: BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius: BorderRadius.circular(Radien.mittel_),
        border: Border.all(
          color: bereitsEntschieden
              ? Marke.rahmenHoch
              : Colors.amber.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // UI-07: Waage als gezeichnetes Funktions-Icon statt Emoji.
              const Icon(Icons.balance, color: Colors.amber, size: 20),
              const SizedBox(width: Abstaende.s),
              Expanded(
                child: Text(
                  entscheidung.titel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: typoText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entscheidung.kontext,
            style: const TextStyle(
                color: Colors.white70, fontSize: typoBestandFliess),
          ),
          const SizedBox(height: 14),
          for (final o in entscheidung.optionen) ...[
            _option(o),
            const SizedBox(height: 10),
          ],
          if (bereitsEntschieden)
            const Text(
              'Diese Entscheidung ist gefallen.',
              style: TextStyle(
                color: Colors.white38,
                fontSize: typoMetaFein,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }

  Widget _option(EntscheidungsOption o) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.hintergrund,
          borderRadius: BorderRadius.circular(Radien.mittel),
          border: Border.all(color: Marke.rahmen),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              o.titel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: typoTextKlein,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Abstaende.xs),
            Text(
              o.handel,
              style: const TextStyle(
                  color: Colors.white54, fontSize: typoMetaHalbfein),
            ),
            const SizedBox(height: 6),
            _wirkungChips(o.wirkung),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SpielKnopf(
                key: Key('option-${o.id}'),
                rolle: KnopfRolle.sekundaer,
                beschriftung: o.titel,
                onDruck: bereitsEntschieden ? null : () => onWaehlen(o.id),
              ),
            ),
          ],
        ),
      );

  /// Die Wirkung als Chips — gruen = gut, rot = schlecht. So sieht der
  /// Spieler den Trade-off, BEVOR er klickt.
  Widget _wirkungChips(OptionsWirkung w) {
    final chips = <Widget>[];
    void add(String label, double wert, Wirkungsart art) {
      if (wert == 0) return;
      final farbe =
          wirkungIstGut(art, wert) ? Farben.erfolgText : Farben.gefahr;
      final v =
          wert > 0 ? '+${wert.toStringAsFixed(0)}' : wert.toStringAsFixed(0);
      chips.add(_chip('$label $v', farbe));
    }

    add('Kapital', w.kapital, Wirkungsart.nutzen);
    add('Qualität', w.qualitaet, Wirkungsart.nutzen);
    add('Ruf', w.reputation, Wirkungsart.nutzen);
    add('Bugs', w.bugs.toDouble(), Wirkungsart.last);
    add('Tech-Debt', w.techDebt, Wirkungsart.last);
    add('Tage', w.tage.toDouble(), Wirkungsart.last);
    if (chips.isEmpty) {
      chips.add(_chip('Keine direkte Wirkung', Farben.textGedaempft2));
    }
    return Wrap(spacing: 6, runSpacing: 6, children: chips);
  }

  Widget _chip(String text, Color farbe) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: farbe.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(Radien.klein_),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: farbe,
            fontSize: typoMikro,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}
