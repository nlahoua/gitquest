// effekte.dart — das Barrel der Bildschirm-Effekte (AAA-MOT-05/06).
//
// WARUM ES DIESE DATEI GIBT
//   Zwei Effekt-Dateien (Partikel, Kamera). Ohne Barrel muesste jede Ansicht
//   wissen, in welcher Datei der Effekt liegt. Diese Datei exportiert BEIDE
//   unter EINEM Import: `import '../ui/effekte/effekte.dart';`.
//
// ERREICHBARKEIT (Architekturtest)
//   Der Architekturtest zieht nur `import`-Kanten (keine `export`). Ein
//   reines Barrel wuerde die zwei Dateien fuer den Test unsichtbar machen.
//   Deshalb importiert diese Datei die Effekte AUCH — und [AlleEffekte]
//   sammelt je Datei EINEN oeffentlichen Namen, damit die Kanten ehrlich
//   benutzt bleiben. Eingebunden wird das Barrel von einer bestehenden
//   Ansicht/Szene, damit main.dart die Effekte ueber den Graphen sieht.

import 'kamera.dart';
import 'partikel.dart';

export 'kamera.dart';
export 'partikel.dart';

/// Ein Griff auf jeden Effekt — belegt die import-Kanten und dient als
/// Vollstaendigkeits-Anker (analog [AlleKomponenten]).
abstract final class AlleEffekte {
  /// Die Effekt-Widget-Typen in Reihenfolge der Dateien.
  static const List<Type> typen = [
    PartikelRegen,
    KameraEffekt,
  ];

  /// Die harte Partikel-Obergrenze (Dokument-Vorgabe) als Anker.
  static const int maxPartikel = PartikelPool.maxPartikel;
}
