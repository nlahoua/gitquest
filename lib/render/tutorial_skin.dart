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
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                _hinweis(),
                const SizedBox(height: Abstaende.m),
                for (final k in kapitelListe) ...[
                  _kapitelKarte(k),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                // Welle 5 (Kit-Migration, AAA-VIS-08): Abschluss des Tutorials
                // als [SpielKnopf] (primaer, Vollweite durch die Column).
                SpielKnopf(
                  key: const Key('tutorial-fertig'),
                  beschriftung: 'Verstanden — los spielen',
                  rolle: KnopfRolle.primaer,
                  onDruck: onFertig,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kopf(int anzahlKapitel) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        color: Marke.kartenFlaeche,
        child: Row(
          children: [
            const Icon(Icons.school, color: Colors.amber, size: 18),
            const SizedBox(width: Abstaende.s),
            const Text(
              'Tutorial',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            Text(
              '$anzahlKapitel Kapitel',
              style: const TextStyle(
                  color: Colors.white38, fontSize: typoMetaFein),
            ),
          ],
        ),
      );

  /// Der Hinweis, wo neue Elemente einzutragen sind. Ohne ihn findet der
  /// naechste Entwickler die zentrale Stelle nicht.
  Widget _hinweis() => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Farben.akzentHell.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radien.klein_),
          border: const Border(
              left: BorderSide(color: Farben.akzentHell, width: 3)),
        ),
        child: const Text(
          'Das Tutorial wächst mit: Neue Elemente werden in '
          'lib/render/tutorial_inhalt.dart ergänzt — an EINER Stelle.',
          style: TextStyle(color: Farben.akzent, fontSize: typoMikro),
        ),
      );

  Widget _kapitelKarte(TutorialKapitel k) => Container(
        key: Key('tutorial-kapitel-${k.id}'),
        padding: const EdgeInsets.all(Abstaende.m),
        decoration: BoxDecoration(
          color: Marke.kartenFlaeche,
          borderRadius: BorderRadius.circular(Radien.klein),
          border: const Border(left: BorderSide(color: Colors.amber, width: 3)),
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
