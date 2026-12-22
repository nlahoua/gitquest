// Die Tutorial-Ansicht — die sichtbare Seite des Tutorial-Inhalts.
//
// Sie ist ein reiner Renderer: die Texte stehen ALLE in
// `tutorial_inhalt.dart`. Diese Datei kennt keinen Inhalt, nur die Form.
// Kommt ein neues Spiel-Element, wird es dort ergaenzt — hier aendert sich
// nichts.
//
// Der Aufbau: eine Karte je Kapitel, mit Zusammenfassung, Schritten und
// den Elementen. Ganz oben steht der Hinweis, dass das Tutorial mit der
// Entwicklung mitwaechst.

import 'package:flutter/material.dart';
import '../core/perspektive.dart';
import 'tutorial_inhalt.dart';
import 'marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';

/// Die gefuehrte Uebersicht: was es im Spiel gibt und wie man es benutzt.
class TutorialAnsicht extends StatelessWidget {
  /// Callback: das Tutorial verlassen und normal weiterspielen.
  final VoidCallback onFertig;

  /// ROL-05: Die gewählte Rolle bestimmt das erste Kapitel („Dein erster Tag als …").
  final SpielerRolle aktiveRolle;

  const TutorialAnsicht({
    super.key,
    required this.onFertig,
    this.aktiveRolle = SpielerRolle.ceo,
  });

  @override
  Widget build(BuildContext context) {
    final kapitelListe = TutorialInhalt.kapitelFuerRolle(aktiveRolle);
    return Container(
      color: Marke.hintergrund,
      child: Column(
        children: [
          _kopf(kapitelListe.length),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.all(Abstaende.m),
                  children: [
                    _hinweis(),
                    const SizedBox(height: Abstaende.m),
                    for (final k in kapitelListe) ...[
                      _kapitelKarte(k),
                      const SizedBox(height: Abstaende.s),
                    ],
                    const SizedBox(height: Abstaende.xs),
                    SpielKnopf(
                      key: const Key('tutorial-fertig'),
                      beschriftung: 'Verstanden — los spielen',
                      rolle: KnopfRolle.primaer,
                      onDruck: onFertig,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kopf(int anzahlKapitel) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Abstaende.m,
          vertical: Abstaende.s,
        ),
        color: Marke.kartenFlaeche,
        child: Row(
          children: [
            const Icon(Icons.school, color: Farben.akzent, size: 18),
            const SizedBox(width: Abstaende.s),
            const Text(
              'Tutorial',
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoTextKlein,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: Abstaende.s),
            Expanded(
              child: Text(
                '$anzahlKapitel Kapitel',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Farben.textGedaempft, fontSize: typoMetaFein),
              ),
            ),
            const SizedBox(width: Abstaende.xs),
            TextButton(
              key: const Key('tutorial-ueberspringen'),
              onPressed: onFertig,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: Abstaende.s,
                  vertical: Abstaende.xs,
                ),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Überspringen',
                style: TextStyle(
                  color: Farben.akzent,
                  fontSize: typoMikro,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _hinweis() => Container(
        padding: const EdgeInsets.all(Abstaende.s),
        decoration: BoxDecoration(
          color: Farben.akzentHell.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radien.klein_),
          border: const Border(
              left: BorderSide(color: Farben.akzentHell, width: 3)),
        ),
        child: const Text(
          'Kurze Einführung in die wichtigsten Mechaniken. Du kannst das '
          'Tutorial jederzeit überspringen und sofort losspielen.',
          style: TextStyle(color: Farben.akzent, fontSize: typoMikro),
        ),
      );

  Widget _kapitelKarte(TutorialKapitel k) => Container(
        key: Key('tutorial-kapitel-${k.id}'),
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
          border:
              const Border(left: BorderSide(color: Farben.akzent, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              k.titel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: typoLabel,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: Abstaende.xs),
            Text(
              k.zusammenfassung,
              style: const TextStyle(
                  color: Colors.white70, fontSize: typoMetaHalbfein),
            ),
            const SizedBox(height: Abstaende.s),
            const Text(
              'Vorgehen',
              style: TextStyle(
                color: Farben.warnung,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            for (final s in k.schritte)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '•  $s',
                  style: const TextStyle(
                      color: Colors.white60, fontSize: typoMetaFein),
                ),
              ),
            const SizedBox(height: Abstaende.s),
            const Text(
              'Elemente',
              style: TextStyle(
                color: Farben.akzent,
                fontSize: typoMikro,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            for (final e in k.elemente)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: typoMetaFein,
                      height: 1.3,
                    ),
                    children: [
                      TextSpan(
                        text: '${e.name}: ',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextSpan(text: e.erklaerung),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
}
