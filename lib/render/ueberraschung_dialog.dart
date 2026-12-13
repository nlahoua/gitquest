// LO-06: Kleine Überraschungen Dialog.
import 'package:flutter/material.dart';

import '../core/ueberraschungen.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'marke.dart';

class UeberraschungDialog extends StatelessWidget {
  final Ueberraschung ueberraschung;

  const UeberraschungDialog({
    super.key,
    required this.ueberraschung,
  });

  @override
  Widget build(BuildContext context) {
    final u = ueberraschung;

    return Dialog(
      key: const Key('ueberraschung-dialog'),
      backgroundColor: Marke.kartenFlaeche,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radien.mittel),
        side: BorderSide(color: Farben.akzent.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Abstaende.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(u.symbol, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: Abstaende.m),
            Text(
              u.titel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: typoTitel,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: Abstaende.s),
            Text(
              u.nachricht,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: typoTextKlein,
              ),
            ),
            const SizedBox(height: Abstaende.m),
            Container(
              key: const Key('ueberraschung-belohnung'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Farben.erfolg.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(Radien.klein),
                border: Border.all(color: Farben.erfolg),
              ),
              child: Text(
                u.belohnungText,
                style: const TextStyle(
                  color: Farben.erfolg,
                  fontWeight: FontWeight.bold,
                  fontSize: typoLabel,
                ),
              ),
            ),
            const SizedBox(height: Abstaende.l),
            SizedBox(
              width: double.infinity,
              child: SpielKnopf(
                key: const Key('ueberraschung-danke-knopf'),
                beschriftung: 'Klasse!',
                rolle: KnopfRolle.primaer,
                onDruck: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
