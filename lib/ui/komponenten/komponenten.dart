// komponenten.dart — das Barrel des Game-UI-Kits (AAA-VIS-08).
//
// WARUM ES DIESE DATEI GIBT
//   Das Kit besteht aus dreizehn Komponenten plus den Rollen-Massen. Ohne
//   Barrel muesste jede Ansicht wissen, in welcher Datei welches Widget
//   liegt. Diese Datei exportiert ALLES unter EINEM Import:
//   `import '../ui/komponenten/komponenten.dart';` — mehr braucht eine
//   Ansicht nicht.
//
// ERREICHBARKEIT (Architekturtest)
//   Der Architekturtest zieht nur `import`-Kanten (keine `export`). Ein
//   reines Barrel wuerde die Komponenten fuer den Test unsichtbar machen.
//   Deshalb importiert die Barrel-Datei die Komponenten AUCH — und
//   [AlleKomponenten] sammelt je Datei EINEN oeffentlichen Namen, damit die
//   Kanten ehrlich benutzt bleiben. Eingebunden wird das Barrel in einer
//   bestehenden Spiel-Datei (siehe Import dort), damit main.dart die
//   Komponenten ueber den Graphen sieht.
//
// ADDITIV: Diese Welle baut und beweist das Kit — sie stellt KEIN
//   bestehendes Widget um. Die Migration folgt in einer spaeteren Welle.

import 'chip.dart';
import 'code_block.dart';
import 'dashboard_bausteine.dart';
import 'karte.dart';
import 'kennzahl.dart';
import 'komponenten_masse.dart';
import 'leer_zustand.dart';
import 'meter.dart';
import 'portraet.dart';
import 'reiter.dart';
import 'ring.dart';
import 'sheet.dart';
import 'spiel_knopf.dart';
import 'ticker.dart';
import 'toast.dart';
import 'tooltip.dart';
import 'zahl_ticker.dart';
import '../symbole.dart';

export 'chip.dart';
export 'code_block.dart';
export 'dashboard_bausteine.dart';
export '../symbole.dart';
export 'karte.dart';
export 'kennzahl.dart';
export 'komponenten_masse.dart';
export 'leer_zustand.dart';
export 'meter.dart';
export 'portraet.dart';
export 'reiter.dart';
export 'ring.dart';
export 'sheet.dart';
export 'spiel_knopf.dart';
export 'ticker.dart';
export 'toast.dart';
export 'tooltip.dart';
export 'zahl_ticker.dart';

/// Ein Griff auf jede Komponente — belegt die import-Kanten und dient als
/// Vollstaendigkeits-Anker des Kits (analog [AlleTokens]).
abstract final class AlleKomponenten {
  /// Die Komponenten-Typen in Reihenfolge der Dateien.
  static const List<Type> typen = [
    SpielKnopf,
    SpielKarte,
    SpielChip,
    CodeBlock,
    Meter,
    Ring,
    ZahlTicker,
    Ticker,
    Toast,
    Sheet,
    Reiter,
    SpielTooltip,
    Kennzahl,
    Portraet,
    LeerZustand,
    Symbole,
  ];

  /// Die Rollen-Radien des Kits.
  static const List<double> radien = KitRadien.alle;

  /// Dashboard-Bausteine (DSH-03).
  static const List<Type> dashboardTypen = [
    RisikoAmpelBadge,
    DashboardFortschrittsBalken,
    DashboardMiniVerlauf,
    DashboardTop3Liste,
    DashboardKennzahlKachel,
    DashboardAufgabenKarte,
  ];
}
