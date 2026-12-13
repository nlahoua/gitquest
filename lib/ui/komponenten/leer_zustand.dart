// UX-08: Einheitlicher Leerzustand fuer Listen und Ansichten.
//
// Zeigt ein Symbol/Icon, einen klaren Titel, einen erklaerenden Satz dazu,
// wann sich der Bereich fuellt, und optional einen Aktionsknopf zum naechsten Schritt.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'spiel_knopf.dart';

/// Eine einheitliche Komponente fuer leere Ansichten (UX-08).
///
/// Nach dem Muster von Entwicklung › Code-Review gebaut:
/// Icon, Titel, Subtext, optionaler Folge-Knopf.
class LeerZustand extends StatelessWidget {
  /// Das Symbol (IconData).
  final IconData icon;

  /// Der Haupttitel.
  final String titel;

  /// Erklaerender Satz dazu, wann sich der Zustand aendert / was zu tun ist.
  final String nachricht;

  /// Optional: Beschriftung fuer den Aktionsknopf.
  final String? aktionLabel;

  /// Optional: Icon fuer den Aktionsknopf.
  final IconData? aktionIcon;

  /// Optional: Aktion bei Klick auf den Folgeknopf.
  final VoidCallback? onAktion;

  /// Optional: Test-Key fuer den Aktionsknopf.
  final Key? aktionKey;

  const LeerZustand({
    super.key,
    required this.icon,
    required this.titel,
    required this.nachricht,
    this.aktionLabel,
    this.aktionIcon,
    this.onAktion,
    this.aktionKey,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Abstaende.m),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(Abstaende.l),
          decoration: BoxDecoration(
            color: Farben.flaeche2,
            borderRadius: BorderRadius.circular(Radien.mittel),
            border: Border.all(
              color: Farben.rahmen,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: Farben.akzent,
                size: 40,
              ),
              const SizedBox(height: Abstaende.m),
              Text(
                titel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Farben.textPrimaer,
                  fontSize: typoText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: Abstaende.s),
              Text(
                nachricht,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Farben.textGedaempft,
                  fontSize: typoLabel,
                  height: 1.4,
                ),
              ),
              if (aktionLabel != null && onAktion != null) ...[
                const SizedBox(height: Abstaende.l),
                SpielKnopf(
                  key: aktionKey,
                  beschriftung: aktionLabel!,
                  icon: aktionIcon,
                  rolle: KnopfRolle.sekundaer,
                  onDruck: onAktion,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
