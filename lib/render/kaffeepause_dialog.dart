// LO-01: Kaffeepause-Dialog — humorvoller Team-Moment.
import 'package:flutter/material.dart';

import '../core/kaffeepause.dart';
import '../ui/tokens/tokens.dart';
import '../ui/komponenten/komponenten.dart';
import 'marke.dart';

class KaffeepauseSheet extends StatefulWidget {
  final KaffeepauseMoment moment;
  final VoidCallback? onFertig;

  const KaffeepauseSheet({
    super.key,
    required this.moment,
    this.onFertig,
  });

  @override
  State<KaffeepauseSheet> createState() => _KaffeepauseSheetState();
}

class _KaffeepauseSheetState extends State<KaffeepauseSheet> {
  int? _gewaehlt;

  @override
  Widget build(BuildContext context) {
    final m = widget.moment;
    final istAufgeloest = _gewaehlt != null;

    return Container(
      key: const Key('kaffeepause-sheet'),
      padding: const EdgeInsets.all(Abstaende.l),
      decoration: const BoxDecoration(
        color: Marke.kartenFlaeche,
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(Radien.mittel)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_cafe_rounded,
                    size: 24, color: Farben.warnung),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Text(
                    'Kaffeepause: ${m.titel}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: typoTitel,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: Abstaende.m),
            Container(
              padding: const EdgeInsets.all(Abstaende.m),
              decoration: BoxDecoration(
                color: Marke.hintergrund,
                borderRadius: BorderRadius.circular(Radien.klein),
                border: Border.all(color: Farben.aktionsSockel),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Portraet(
                    groesse: 32,
                    farbe: Farben.akzent,
                  ),
                  const SizedBox(width: Abstaende.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${m.sprecher} (${m.sprecherRolle})',
                          style: const TextStyle(
                            color: Farben.akzent,
                            fontSize: typoMikro,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m.dialog,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: typoLabel,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Abstaende.m),
            Text(
              m.frage,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: typoLabel,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: Abstaende.s),
            for (var i = 0; i < m.optionen.length; i++) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: SpielKnopf(
                    key: Key('kaffeepause-option-$i'),
                    rolle: _gewaehlt == i
                        ? KnopfRolle.primaer
                        : KnopfRolle.sekundaer,
                    beschriftung: m.optionen[i],
                    onDruck: istAufgeloest
                        ? null
                        : () {
                            setState(() {
                              _gewaehlt = i;
                            });
                          },
                  ),
                ),
              ),
            ],
            if (istAufgeloest) ...[
              const SizedBox(height: Abstaende.m),
              Container(
                key: const Key('kaffeepause-aufloesung'),
                padding: const EdgeInsets.all(Abstaende.m),
                decoration: BoxDecoration(
                  color: Farben.erfolg.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(Radien.klein),
                  border: Border.all(color: Farben.erfolg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.sentiment_very_satisfied,
                            color: Farben.erfolg, size: 20),
                        const SizedBox(width: Abstaende.s),
                        Text(
                          'Ruf +${m.moralBonus}!',
                          style: const TextStyle(
                            color: Farben.erfolg,
                            fontWeight: FontWeight.bold,
                            fontSize: typoLabel,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.pointe,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: typoTextKlein,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Abstaende.m),
              SizedBox(
                width: double.infinity,
                child: SpielKnopf(
                  key: const Key('kaffeepause-schliessen-knopf'),
                  rolle: KnopfRolle.primaer,
                  beschriftung: 'Schließen',
                  onDruck: () {
                    widget.onFertig?.call();
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
