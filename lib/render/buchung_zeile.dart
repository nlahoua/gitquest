// DAR-04 (Review 5): Eine Hauptbuch-Zeile, die auf Tippen ihre HERKUNFT zeigt.
//
// ANFORDERUNG: Antippen einer Buchung zeigt ihre Herkunft als Kette, zum
// Beispiel „Huerde Anforderung geaendert -> 3 Punkte Nacharbeit ->
// 24 h x 52 EUR/h -> -1.248 EUR".
//
// WARUM EIN EIGENES WIDGET: Die Zeile ist der einzige Ort, an dem Geld
// ENTSTEHT und verschwindet. Genau dort will man nachfragen koennen, woher der
// Betrag kommt. Der Zustand (offen/zu) gehoert in ein StatefulWidget, nicht in
// die Ansicht — sonst muesste die ganze Finanzseite neu bauen.
//
// Die Kette selbst kommt aus `BuchungsKette.aus` — dieses Widget erfindet
// nichts, es klappt nur auf, was die Buchung ohnehin traegt.
import 'package:flutter/material.dart';

import '../core/buchung_kette.dart';
import '../core/economy.dart';
import '../ui/format.dart';
import '../ui/tokens/tokens.dart';
import 'marke.dart';

/// Eine Zeile des Hauptbuchs. Im zugeklappten Zustand unveraendert (#87):
/// Tag, Ausloeser, Betrag, Formel, Kontostand danach. Ein Tippen ergaenzt die
/// Ursachenkette als Gliederkette.
class BuchungsZeile extends StatefulWidget {
  final LedgerEntry buchung;
  const BuchungsZeile({super.key, required this.buchung});

  @override
  State<BuchungsZeile> createState() => _BuchungsZeileState();
}

class _BuchungsZeileState extends State<BuchungsZeile> {
  bool _offen = false;

  @override
  Widget build(BuildContext context) {
    final l = widget.buchung;
    final kette = BuchungsKette.aus(l);
    return GestureDetector(
      key: Key('buchung-${l.day}-${l.cause}'),
      onTap: () => setState(() => _offen = !_offen),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          // WARUM Marke.rahmen: alter fast-schwarzer Trennton (0xFF232733) —
          // auf den angehobenen Leisten wäre er praktisch unsichtbar.
          border: Border(bottom: BorderSide(color: Marke.rahmen)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    'T${l.day}',
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: typoMetaFein,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l.cause,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: typoMikro,
                    ),
                  ),
                ),
                Text(
                  '${l.amount >= 0 ? '+' : '-'}${l.amount.abs().toStringAsFixed(0)}',
                  style: TextStyle(
                    color: l.amount > 0
                        ? Farben.erfolg
                        : (l.amount < 0 ? Farben.rotDunkel : Colors.white38),
                    fontSize: typoMikro,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            // #87: Formel als zweite Zeile, klein — man kann den Betrag
            // nachrechnen ("Commit & Co. zeigt, was es kostet").
            Padding(
              padding: const EdgeInsets.only(left: 44, top: 3),
              child: Text(
                l.formula,
                style: const TextStyle(
                  color: Color(0xFF5A6376),
                  fontSize: typoMikro,
                ),
              ),
            ),
            // #87: Kontostand nach der Buchung.
            Padding(
              padding: const EdgeInsets.only(left: 44, top: 2),
              child: Text(
                'Kontostand danach: ${formatGeld(l.capitalAfter)}',
                style: const TextStyle(
                  color: Colors.white24,
                  fontSize: typoMikro,
                ),
              ),
            ),
            // DAR-04: Die Ursachenkette — erst nach dem Antippen, damit das
            // Hauptbuch in der Ruhe schlank bleibt.
            if (_offen)
              Padding(
                key: Key('kette-${l.day}-${l.cause}'),
                padding: const EdgeInsets.only(left: 44, top: 6),
                child: Text(
                  kette.text,
                  style: const TextStyle(
                    color: Color(0xFF8A93A6),
                    fontSize: typoMikro,
                    height: 1.35,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
