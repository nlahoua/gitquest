// UI-10 — Heller Modus und Systemschrift.
//
// WARUM ES DIESE DATEI GIBT
//   Bis UI-10 hatte die App nur ThemeData.dark — sie folgte der
//   Systemeinstellung NICHT, und ein heller Modus war in marke.dart sogar
//   ausdruecklich ausgeschlossen. UI-10 verlangt: ein heller Modus NACH
//   SYSTEMEINSTELLUNG, und eine Schriftgroesse, die der Systemeinstellung
//   bis 130 % folgt.
//
// WARUM NICHT IN app_wurzel.dart
//   Die App-Wurzel ist bereits umfangreich. Dieses Modul traegt nur das
//   THEMA — so kann ein Test den hellen Modus pruefen, ohne die ganze App
//   zu bauen.
//
// WARUM DIE MARKENFARBEN NICHT ZERSTOERT WERDEN
//   Die AKZENTE (blau, gruen, hinweis, meta) bleiben unveraendert — sie
//   tragen die Marke in beiden Modi. Nur die FLACHEN und RAHMEN bekommen
//   helle Gegenstuecke aus [Marke] (keine neuen Hex-Literale hier). So
//   bleibt „Commit & Co." auch hell sofort erkennbar.
//
// DETERMINISMUS (SIM-01): Die Wahl des Themes ist reine Anzeige. Sie
// beeinflusst KEINEN Spielzustand und zieht keine Zeit in die Rechnung.
//
// SCHRIFTSKALA (130 %-Deckel)
//   Die Systemschrift darf bis 130 % wachsen — mehr nicht. Sonst laufen
//   die dichten Kopfzeilen/Karten auf kleinen Geraeten ueber. Der Deckel
//   wird ueber [gedeckelteTextskala] angewandt (MediaQuery.textScaler).

import 'package:flutter/material.dart';

import '../ui/tokens/tokens.dart';
import 'marke.dart';

/// Der groesste erlaubte Skalierungsfaktor der Systemschrift (UI-10).
///
/// WARUM 130 %: Das Spiel ist dicht (Kopfzeilen, Chips, Karten in einem
/// festen Raster). Bis 130 % bleibt alles lesbar und passt; darueber
/// laufen die Zeilen ueber. Das ist die Obergrenze aus der Anforderung.
const double maxTextskala = 1.3;

/// Deckelt den Textskalierungsfaktor der [MediaQuery] auf [maxTextskala].
///
/// WARUM EIN EIGENER HELFER: Der Deckel soll an EINER Stelle stehen und
/// testbar sein. Die UI rechnet nicht selbst — sie ruft diese Funktion.
///
/// Die Systemeinstellung selbst (0.8, 1.0, 1.3, 2.0 …) kommt aus
/// `MediaQuery.textScaler` des Geraets. Unsere Aufgabe ist NUR das
/// Gedeckeln; wir erfinden keine Groesse.
TextScaler gedeckelteTextskala(TextScaler system) {
  final faktor = system.scale(1) / 1; // der Faktor bei Basisschrift 1
  // TextScaler kann nonlinear sein (Android 14+). Wir deckeln die Wirkung,
  // indem wir bei zu grosser Skalierung auf den linearen Deckel gehen.
  final begrenzt = faktor > maxTextskala ? maxTextskala : faktor;
  return TextScaler.linear(begrenzt);
}

/// Baut das dunkle Marken-Theme aus den Obsidian-Telemetry-[Marke]-Toenen.
ThemeData markenThemeDunkel() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Marke.hintergrund,
      canvasColor: Marke.kartenFlaeche,
      dividerColor: Marke.rahmen,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Marke.blau,
        brightness: Brightness.dark,
        primary: Marke.blau,
        secondary: Marke.gruen,
        surface: Marke.kartenFlaeche,
        surfaceContainer: Marke.kartenFlaeche,
        surfaceContainerHigh: Marke.karteHoch,
        surfaceContainerHighest: Marke.chip,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Marke.kartenFlaeche,
        surfaceTintColor: Farben.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radien.gross),
          side: const BorderSide(color: Marke.rahmenKarte),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Marke.kartenFlaeche,
        surfaceTintColor: Farben.transparent,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(Radien.gross)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Marke.rahmen,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Marke.kopfzeile,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radien.mittel),
          borderSide: const BorderSide(color: Marke.rahmenKarte),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radien.mittel),
          borderSide: const BorderSide(color: Marke.rahmen),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radien.mittel),
          borderSide: const BorderSide(color: Marke.blau, width: 1.5),
        ),
      ),
    );

/// Baut das helle Marken-Theme (UI-10).
///
/// Die FLAECHEN kommen aus den hellen [Marke]-Toenen; die AKZENTE bleiben
/// die Marken-Akzente. So ist der helle Modus dieselbe Marke, nur hell.
ThemeData markenThemeHell() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: Marke.hintergrundHell,
      canvasColor: Marke.hintergrundHell,
      dividerColor: Marke.rahmenHell,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Marke.blau,
        brightness: Brightness.light,
        // Explizit die Marken-Akzente setzen: ein heller Modus darf die
        // Marke nicht in irgendeinen Standard-Blauton umfaerben.
        primary: Marke.blau,
        secondary: Marke.gruen,
        surface: Marke.kartenFlaecheHell,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Marke.kartenFlaecheHell,
        surfaceTintColor: Farben.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radien.gross),
          side: const BorderSide(color: Marke.rahmenHell),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Marke.kartenFlaecheHell,
        surfaceTintColor: Farben.transparent,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(Radien.gross)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Marke.rahmenHell,
        thickness: 1,
        space: 1,
      ),
    );
