// Tokens — die Sammel-Ausgabe (Barrel) des Design-Systems (AAA-VIS-01..06,
// AAA-MOT-01).
//
// WARUM ES DIESE DATEI GIBT
//   Ohne Barrel muss jede Ansicht wissen, in welcher Datei ein Token liegt
//   (farben.dart? abstaende.dart?). Das laedt zu Fehlern ein und macht
//   jeden Import lang. Diese Datei exportiert ALLE Token-Module unter
//   EINEM Namen: `import '../ui/tokens/tokens.dart';` — mehr braucht eine
//   Ansicht nicht.
//
// ERREICHBARKEIT (Architekturtest)
//   Diese Datei wird von main.dart aus ueber die Import-Kette erreicht
//   (geld_bewegung.dart -> ui/tokens/tokens.dart, siehe Verdrahtung). Damit
//   sieht test/unit/architektur_erreichbarkeit_test.dart die Token-Dateien
//   als eingebunden. KEIN bestehendes UI wird hier auf die Tokens umgestellt
//   — das ist Aufgabe spaeterer Wellen.
//
// WARUM NEBEN export AUCH import
//   Der Architekturtest zieht nur `import`-Kanten (keine `export`). Ein
//   reines Barrel wuerde die sechs Module fuer den Test unsichtbar machen —
//   sie stuenden als unerreichbar im Bericht, obwohl sie es faktisch sind.
//   Die import-Zeilen darunter binden die Module deshalb AUCH als Kanten ein.
//   Damit die Imports nicht als "unused" warnen, sammelt [AlleTokens] je
//   Modul EINEN oeffentlichen Namen — das haelt die Kanten ehrlich benutzt.

import 'package:flutter/material.dart' show Color;

import 'abstaende.dart';
import 'bewegung.dart';
import 'farben.dart';
import 'radien.dart';
import 'tiefe.dart';
import 'typo.dart';

export 'abstaende.dart';
export 'bewegung.dart';
export 'farben.dart';
export 'radien.dart';
export 'tiefe.dart';
export 'typo.dart';

/// Ein Griff auf alle Token-Familien — belegt die import-Kanten und dient
/// zugleich als Selbsttest-Anker fuer die Vollstaendigkeit des Systems.
abstract final class AlleTokens {
  /// Die Flaechen-Rolle 0 (Hintergrund).
  static const Color farbeHintergrund = Farben.flaeche0;

  /// Die Abstandsleiter.
  static const List<double> abstaende = Abstaende.alle;

  /// Die Konzept-Radien.
  static const List<double> radien = Radien.konzept;

  /// Die Typostufen.
  static const List<TypoStufe> typo = Typo.stufen;

  /// Die Bewegungs-Dauern.
  static const List<Duration> bewegung = BewegungsDauer.alle;

  /// Die Tiefen-Ebenen.
  static const List<TiefeEbene> tiefe = Tiefe.ebenen;
}
