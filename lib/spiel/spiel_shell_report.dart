// R4-SON-02 (Variante b): Der ABSCHLUSS-REPORT der Spiel-Shell — die
// Endansicht samt Export-Leiste (Bild/Text fuers Retro).
//
// WARUM AUSGELAGERT:
//   spiel_shell.dart bleibt die State-Datei; die Ansichten werden bewusst
//   getrennt (Weg b). Die Klassen bekommen eine explizite Wert-/Callback-API.
//   Der GlobalKey fuer den Bild-Export liegt im Aufrufer (State).
//
// VERHALTEN BITGLEICH: derselbe Aufbau, nur als eigenes Widget parametrisiert.

import 'package:flutter/material.dart';

import '../core/abschluss.dart';
import '../core/berater.dart';
import '../render/marke.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'abschluss_ansichten.dart';
import 'spiel_shell_overlays.dart' show UnterKopf;

/// #114/GP-RET-04: Die Abschluss-Ansicht am Projektende — Export-Leiste plus
/// [EndAnsicht] im [RepaintBoundary] fuer den Bild-Export.
class AbschlussAnsicht extends StatelessWidget {
  final AbschlussReport report;
  final Berater berater;
  final bool insolvent;

  /// Der Schluessel des Report-Bereichs fuer den Bild-Export (State haelt ihn).
  final Key reportBildKey;

  final VoidCallback onZurueck;
  final VoidCallback onReportAlsBild;
  final VoidCallback onReportAlsText;
  final VoidCallback? onNeuesProjekt;
  final VoidCallback? onHauptmenue;

  const AbschlussAnsicht({
    super.key,
    required this.report,
    required this.berater,
    required this.insolvent,
    required this.reportBildKey,
    required this.onZurueck,
    required this.onReportAlsBild,
    required this.onReportAlsText,
    this.onNeuesProjekt,
    this.onHauptmenue,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        UnterKopf(titel: 'Projektabschluss', onZurueck: onZurueck),
        Expanded(
          child: Column(
            children: [
              // GP-RET-04: Der Report fuer das Retro — Bild + Text.
              ReportExportLeiste(
                onBild: onReportAlsBild,
                onText: onReportAlsText,
              ),
              Expanded(
                child: RepaintBoundary(
                  key: reportBildKey,
                  child: EndAnsicht(
                    report: report,
                    berater: berater,
                    insolvent: insolvent,
                    feier: true,
                  ),
                ),
              ),
              if (onNeuesProjekt != null || onHauptmenue != null)
                Padding(
                  padding: const EdgeInsets.all(Abstaende.m),
                  child: Row(
                    children: [
                      if (onHauptmenue != null) ...[
                        Expanded(
                          child: SpielKnopf(
                            key: const Key('abschluss-hauptmenue'),
                            beschriftung: 'Hauptmenü',
                            rolle: KnopfRolle.sekundaer,
                            onDruck: onHauptmenue,
                          ),
                        ),
                        const SizedBox(width: Abstaende.s),
                      ],
                      if (onNeuesProjekt != null)
                        Expanded(
                          child: SpielKnopf(
                            key: const Key('abschluss-neues-projekt'),
                            beschriftung: 'Nächstes Projekt',
                            rolle: KnopfRolle.primaer,
                            onDruck: onNeuesProjekt,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// GP-RET-04: Die Export-Leiste unter dem Abschluss-Report. Sie erzeugt
/// ein BILD (RepaintBoundary -> PNG) und einen TEXT (Markdown) fuers
/// Retro — beides ohne externe Pakete, damit es im Container laeuft.
class ReportExportLeiste extends StatelessWidget {
  final VoidCallback onBild;
  final VoidCallback onText;

  const ReportExportLeiste({
    super.key,
    required this.onBild,
    required this.onText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Marke.kartenFlaeche,
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Report fürs Retro teilen',
              style: TextStyle(color: Colors.white70, fontSize: typoMikro),
            ),
          ),
          SpielKnopf(
            key: const Key('report-als-bild'),
            beschriftung: 'Bild',
            icon: Icons.image_outlined,
            rolle: KnopfRolle.tertiaer,
            onDruck: onBild,
          ),
          const SizedBox(width: Abstaende.xs),
          SpielKnopf(
            key: const Key('report-als-text'),
            beschriftung: 'Text',
            icon: Icons.article_outlined,
            rolle: KnopfRolle.tertiaer,
            onDruck: onText,
          ),
        ],
      ),
    );
  }
}
