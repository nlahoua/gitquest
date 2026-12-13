// Phase->Icon: Welches Material-Symbol steht fuer welche Prozessphase?
//
// WARUM hier und nicht in lib/core/prozess.dart: Der Kern (prozess.dart) ist
// Flutter-frei und darf keine IconData kennen — Icons sind reine ANZEIGE.
// Die Zuordnung Phase->Icon ist deshalb eine Render-Angelegenheit und liegt
// hier. main.dart importiert diese Datei; damit ist sie vom Einstiegspunkt
// aus erreichbar (Architekturtest: jede lib/-Datei ist von main.dart erreichbar).
import 'package:flutter/material.dart';

import '../core/prozess.dart';

/// Icon je Prozessphase (Rounded-Variante, passend zur P3-Ikonografie).
///
/// Bewusst eine Funktion statt einer const-Map: ProzessPhase.planung usw. als
/// Map-Schluessel sind nicht const-faehig, eine switch-Loesung ist ausserdem
/// erschoepfend — ein neuer Enum-Wert faellt so sofort im Analyzer auf.
IconData phaseIcon(ProzessPhase phase) {
  switch (phase) {
    // Planung: Backlog/Board — Kanban-Spalten treffen die Anmutung am besten.
    case ProzessPhase.planung:
      return Icons.view_kanban_rounded;
    // Entwicklung: Code/IDE.
    case ProzessPhase.entwicklung:
      return Icons.code_rounded;
    // Integration: Pipelines/Verzweigungen (CI/CD).
    case ProzessPhase.integration:
      return Icons.account_tree_rounded;
    // Betrieb: Monitoring/Incidents — das Herz mit Puls sagt "System lebt".
    case ProzessPhase.betrieb:
      return Icons.monitor_heart_rounded;
    // Kommunikation: Chat/Kanaele.
    case ProzessPhase.kommunikation:
      return Icons.forum_rounded;
    // Finanzen: Buchhaltung/Bilanz.
    case ProzessPhase.finanz:
      return Icons.account_balance_rounded;
  }
}
