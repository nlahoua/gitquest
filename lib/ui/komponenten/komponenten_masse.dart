// Komponenten-Masse — die Rollen-Radien des Kits (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Die Kit-Komponenten brauchen sprechende Radien-Namen ("Karte", "Chip",
//   "Sheet"). Das Token-System (`lib/ui/tokens/radien.dart`) benennt seine
//   Werte aber nach GROESSE ([Radien.klein_], [Radien.mittel_],
//   [Radien.gross]) und haelt die Konzept- von den Bestandswerten getrennt.
//   Eine Welle-4-Komponente darf keine Token-Datei aendern (additiv!), also
//   bildet diese Datei die vorhandenen Token-Werte auf BENANNTE ROLLEN ab.
//
// WARUM ROLLEN UND KEINE NEUEN WERTE
//   Hier steht KEIN neuer Zahlwert. Jede Rolle zeigt auf einen BESTEHENDEN
//   Token-Wert — genau der Radius, den die Skins im Bestand schon nutzen
//   (Karten 8/10, Chips 6, Sheets 20). So fuegt sich das Kit in den
//   vorhandenen Stil ein, statt daneben zu stehen.
//
// WARUM NICHT IN radien.dart SELBST
//   Das Kit ist in dieser Welle ADDITIV und darf bestehende Dateien nicht
//   anfassen. Sobald eine spaetere Welle die Views migriert, koennen diese
//   Rollen in die Token-Datei wandern — bis dahin leben sie hier.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// Die benannten Radien-Rollen des Kits — jeder Wert aus den Tokens.
abstract final class KitRadien {
  /// Kartenrundung — der im Bestand haeufigste Kartenradius (10 dp).
  static const double karte = Radien.mittel;

  /// Chip-/Badge-Rundung — die kleine Konzept-Kante (6 dp).
  static const double chip = Radien.klein_;

  /// Sheet-/Overlay-Rundung — die grosse Flaechenrundung (20 dp).
  static const double sheet = Radien.gross;

  /// Kleine Feldrundung (8 dp, Bestandsrolle).
  static const double klein = Radien.klein;

  /// Kreisrundung (halbe Kantenlaenge) fuer Portraet/Ring.
  static const double kreis = Radien.voll;

  /// Alle Rollen (testbar).
  static const List<double> alle = [karte, chip, sheet, klein, kreis];
}

/// Die Volltransparenz als Rolle.
///
/// WARUM EINE EIGENE ROLLE: Das Kit verbietet `Colors.*` UND
/// `Color(0x…)`-Literale (Kernanforderung). Ein unsichtbarer Rahmen braucht
/// aber genau eine unsichtbare Farbe. Statt eines Literals leiten wir sie
/// aus einem vorhandenen Token ab (`withValues(alpha: 0)`) — so bleibt der
/// Kit-Quelltext literal-frei und die Transparenz hat EINEN Namen.
abstract final class KitFarben {
  /// Unsichtbar (fuer unsichtbare Rahmen/Trenner).
  static final Color unsichtbar = Farben.textPrimaer.withValues(alpha: 0);
}
