// Farben — die Farb-ROLLEN der Oberflaeche (AAA-VIS-01/02).
//
// WARUM ES DIESE DATEI GIBT
//   Im Code stehen heute 812 nackte Farb-Literale (Color(0x…) und
//   Colors.whiteNN) verstreut ueber die Ansichten. Das ist zweifach teuer:
//   ein Markenwechsel muesste an Hunderten Stellen passieren, und eine
//   Rolle ("Gefahr") hat viele Schreibweisen — niemand sieht auf einen
//   Blick, ob zwei Rottoene DASSELBE meinen.
//
//   Diese Datei fuehrt die Oberflaeche ueber BENANNTE ROLLEN: Flaechen
//   (0-4), Text (primaer/sekundaer), Akzent, Erfolg, Warnung, Gefahr.
//   Spaetere Wellen stellen die Literale darauf um — hier wird nur die
//   Struktur angelegt.
//
// WARUM DIE WERTE AUS lib/render/marke.dart KOMMEN (keine neuen Hex-Werte!)
//   Die Markenfarben existieren schon, benannt und dokumentiert, in
//   [Marke]. Diese Datei ist KEIN zweites Farbsystem — sie ordnet den
//   vorhandenen Markenwerten eine ROLLE zu. Wo das Konzept eine Rolle
//   verlangt, fuer die [Marke] noch keinen Namen hat (z. B. das haeufigste
//   Warn-Amber 0xFFFFA657), wird der im Bestand verwendete Hex-Wert EINMAL
//   hier benannt — kein erfundener Wert, sondern der tatsaechlich 53x im
//   Code stehende Ton.
//
// WARUM ROLLEN UND NICHT NUR FARBEN
//   Eine Ansicht soll sagen "Gefahr", nicht "#FF5630". Rollen machen den
//   spaeteren Marken-/Theme-Wechsel (auch Light/Dark) zu EINER Aenderung.

import 'package:flutter/material.dart';

import '../../render/marke.dart';

/// Die Farb-Rollen der Oberflaeche.
///
/// Alle Werte sind BESTEHENDE Marken-/Bestandsfarben — nichts neu erfunden.
abstract final class Farben {
  // --- Flaechen 0-4 (aufsteigende Schichtung) -----------------------------
  //
  // WARUM 0-4: Die Konzept-Ebenen sind Hintergrund (0) ueber Karte (1),
  // erhoehte Karte (2), Leiste (3) bis Chip (4). Die Ziffern sagen die
  // Schicht, der Name die Rolle — so wie [Marke] es schon vorzeichnet.

  /// Flaeche 0 — der App-Hintergrund.
  static const Color flaeche0 = Marke.hintergrund;

  /// Flaeche 1 — Karte/Panel (Menue-Kachel, AppBar).
  static const Color flaeche1 = Marke.kartenFlaeche;

  /// Flaeche 2 — erhoehte Karte (Ticket-, Story-, Reaktions-Karte).
  static const Color flaeche2 = Marke.karteHoch;

  /// Flaeche 3 — Leiste/Kopfzeile (Werkzeug-/Tab-/Fusszeilen).
  static const Color flaeche3 = Marke.kopfzeile;

  /// Flaeche 4 — Chip/Feld (Badges, kleine Flaechen).
  static const Color flaeche4 = Marke.chip;

  /// Der haeufigste Bestands-Grau-Ton (26x) fuer dunkle Aktionsleisten —
  /// hier als eigene Rolle benannt, damit die spaetere Migration EIN Ziel
  /// hat. ABSICHTLICH NICHT auf eine der Flaechen 0-4 eingedampft: er sitzt
  /// dunkler als flaeche3 und traegt eine eigene Rolle (Aktions-Sockel).
  static const Color aktionsSockel = Color(0xFF2A2E3A);

  // --- Rahmen/Trennlinien -------------------------------------------------

  /// Standardrahmen (Trennlinien, Achsen).
  static const Color rahmen = Marke.rahmen;

  /// Kartenrahmen (etwas heller).
  static const Color rahmenKarte = Marke.rahmenKarte;

  /// Auswahl-/Aktivrahmen (noch heller).
  static const Color rahmenHoch = Marke.rahmenHoch;

  // --- Text ---------------------------------------------------------------

  /// Primaertext auf dunklen Flaechen. Bestand: Colors.white.
  static const Color textPrimaer = Colors.white;

  /// Sekundaertext auf dunklen Flaechen. Bestand: Colors.white70.
  static const Color textSekundaer = Colors.white70;

  /// Gedaempfter Text (Hinweise, Platzhalter). Bestand: Colors.white54.
  static const Color textGedaempft = Colors.white54;

  /// Text auf HELLEN Flaechen (Gegenstueck zu [textPrimaer]).
  static const Color textPrimaerHell = Marke.textHell;

  /// Sekundaertext auf HELLEN Flaechen.
  static const Color textSekundaerHell = Marke.textGedaempftHell;

  // --- Semantik -----------------------------------------------------------

  /// Akzent (Marken-Blau): die Hauptlinie, Links, aktive Kanten. 44x im Code.
  static const Color akzent = Marke.blau;

  /// Erfolg (Marken-Gruen). 32x im Code als 0xFF2EA043.
  static const Color erfolg = Color(0xFF2EA043);

  /// Warnung/Hinweis — Bestands-Amber 0xFFFFA657 (53x, haeufigstes Literal).
  /// NICHT [Marke.hinweis] (0xFFFFC857): das ist der Kalender-Punkt-Ton,
  /// waehrend das Spiel fuer Warnungen durchgaengig 0xFFFFA657 nutzt.
  static const Color warnung = Color(0xFFFFA657);

  /// Gefahr/Fehler — Bestands-Rot 0xFFFF5630 (38x im Code).
  static const Color gefahr = Color(0xFFFF5630);

  /// Sekundaerer Meta-Akzent (Freischaltungen).
  static const Color meta = Marke.meta;

  /// Marken-Erfolgsgruen fuer Texte auf dunklem Grund (Bestand 0xFF6BE39B).
  static const Color erfolgText = Color(0xFF6BE39B);

  // --- Neue Rollen (Welle 3) ----------------------------------------------
  //
  // WARUM DIESE ROLLEN ERST JETZT
  //   Welle 2 liess 163 nackte Color(0x…)-Literale stehen, weil es fuer sie
  //   keine Rolle gab. Die folgenden Toene kommen im Code >= 5x vor und
  //   tragen eine KLARE Semantik (aus dem Kontext ersehen) — genau die
  //   Vorbedingung fuer eine Rolle. Toene unter 5x bleiben unangetastet
  //   (zu selten fuer eine wiederverwendbare Benennung; ein Name-Klima aus
  //   Einmal-Toenen waere schlimmer als das Literal).
  //   Alle Werte sind BESTEHENDE Bestandsfarben — nichts neu erfunden.

  /// Etwas helleres Marken-Blau als [akzent] fuer Story-Flaechen, Planungs-
  /// Akzente und Zeitstrahlen (Bestand 0xFF4C9AFF, 17x).
  static const Color akzentHell = Color(0xFF4C9AFF);

  /// Gruen fuer BESTANDEN/Fortschritt in Diagrammen, Chips und Verlauf —
  /// unterscheidet sich bewusst von [erfolg] (0xFF2EA043, Aktionen) und
  /// [erfolgText] (0xFF6BE39B, Text auf dunkel). 0xFF3FB950, 12x.
  static const Color erfolgBalken = Color(0xFF3FB950);

  /// Weiches Rot fuer Fehler-/Konfliktmarkierungen (Chips, ueberfuellte
  /// Tage, Bug-Marker). Bestand 0xFFFF6B6B, 11x — bewusst NEBEN [gefahr]
  /// (0xFFFF5630, harte Aktionen).
  static const Color fehlerHell = Color(0xFFFF6B6B);

  /// Dunkleres Rot fuer Git-Knoten (Hotfix) und Rueckruf-Kurven.
  /// Bestand 0xFFD73A49, 9x.
  static const Color rotDunkel = Color(0xFFD73A49);

  /// Neutrales Grau fuer inaktive/leere Serien, "Spaeter"-Rang und leere
  /// Zustaende. Bestand 0xFF8B949E, 7x.
  static const Color neutral = Color(0xFF8B949E);

  /// Sehr dunkler Text auf hellen/amberfarbenen Buttonflaechen (z. B.
  /// gefuellte Primaerknoepfe). Bestand 0xFF1A1500, 7x.
  static const Color textAufHell = Color(0xFF1A1500);

  /// Goldgelb fuer Auszeichnungen, Siege und Erfolgs-Badges.
  /// Bestand 0xFFFFC84A, 6x.
  static const Color auszeichnung = Color(0xFFFFC84A);

  /// Sekundaeres Grau fuer Chip-Beschriftungen und inaktive Labels.
  /// Bestand 0xFF9AA0AC, 6x.
  static const Color textGedaempft2 = Color(0xFF9AA0AC);

  /// Bernstein/Orange fuer offene/ausstehende Zustaende in Simulation und
  /// Diagrammen. Bestand 0xFFFFC107, 5x.
  static const Color offen = Color(0xFFFFC107);

  /// Violett fuer Retro-Zeremonien und Fundament-Chips.
  /// Bestand 0xFFB08CFF, 5x.
  static const Color violett = Color(0xFFB08CFF);

  // GF-06: Die fuenf Bahnen des Git-Flow-Graphen — je Zweig-Art eine eigene
  // Farbe (aus Tokens, DAR-06). Symbole/Beschriftung kommen in der Ansicht
  // hinzu (Barrierefreiheit), die Farbe allein traegt keine Bedeutung.
  static const Color gitMain = Color(0xFF4C9AFF);
  static const Color gitHotfix = Color(0xFFFF5630);
  static const Color gitRelease = Color(0xFF3FB950);
  static const Color gitDevelop = Color(0xFFB08CFF);
  static const Color gitFeature = Color(0xFFFFC84A);

  /// Vollstaendige Transparenz fuer Overlays und Klickflaechen.
  static const Color transparent = Color(0x00000000);
}

/// GFX-04 / GFX-07 / GFX-08: Zentrale Vektor- und Illustrationsfarben.
///
/// Definiert die standardisierten Farbtöne für Medaillen, Kopfbilder
/// und Vektor-Szenen gemäß Art-Bible (ADR-009).
abstract final class GrafikFarben {
  // --- Metalle für Medaillen (GFX-08) ---
  static const Color gold = Color(0xFFFFD700);
  static const Color goldHell = Color(0xFFFFF176);
  static const Color goldDunkel = Color(0xFFC69200);
  static const Color goldAkzent = Color(0xFFFF8F00);

  static const Color silberHell = Color(0xFFFFFFFF);
  static const Color silber = Color(0xFFE0E0E0);
  static const Color silberDunkel = Color(0xFF9E9E9E);
  static const Color silberAkzent = Color(0xFF757575);

  static const Color bronzeHell = Color(0xFFFFCC80);
  static const Color bronze = Color(0xFFCD7F32);
  static const Color bronzeDunkel = Color(0xFF8D4D1E);
  static const Color bronzeAkzent = Color(0xFF6E3610);

  static const Color cyberHell = Color(0xFFB3E5FC);
  static const Color cyber = Color(0xFF4FC3F7);
  static const Color cyberDunkel = Color(0xFF0288D1);
  static const Color cyberAkzent = Color(0xFF01579B);

  static const Color bandRot = Color(0xFFD32F2F);
  static const Color bandGelb = Color(0xFFFFD54F);

  static const Color schlossGrau = Color(0xFF232838);
  static const Color schlossRand = Color(0xFF384055);
  static const Color schlossSymbol = Color(0xFF5E6982);

  // --- Szenen- & Kopfbildfarben (GFX-07) ---
  static const Color szeneBg1 = Color(0xFF0F1420);
  static const Color szeneBg2 = Color(0xFF161E30);
  static const Color tisch = Color(0xFF263238);
  static const Color board = Color(0xFF1E2838);
  static const Color monitor = Color(0xFF101824);
  static const Color rack = Color(0xFF1B2333);
  static const Color rackRand = Color(0xFF37474F);
  static const Color rackLeiste = Color(0xFF2C394F);
  static const Color ledOrange = Color(0xFFFFB74D);
  static const Color notizGelb = Color(0xFFFFD54F);
  static const Color notizCyan = Color(0xFF4FC3F7);
  static const Color notizGruen = Color(0xFF81C784);
  static const Color notizRot = Color(0xFFFF8A80);
  static const Color kriseDreieck = Color(0xFF26181B);
  static const Color blitzGelb = Color(0xFFFFD54F);
  static const Color kleeblatt = Color(0xFF66BB6A);
  static const Color siegelRot = Color(0xFFC62828);

  // --- Kategoriefarben (GFX-07) ---
  static const Color katTechnik = Color(0xFF4FC3F7);
  static const Color katSicherheit = Color(0xFF00E676);
  static const Color katGlueck = Color(0xFFFFD700);
  static const Color katBehoerde = Color(0xFF90CAF9);
}
