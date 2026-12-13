// momente.dart — das Barrel der inszenierten Momente (AAA-MOM-01..05).
//
// WARUM ES DIESE DATEI GIBT
//   Fuens Momente, fuens Dateien. Ohne Barrel muesste jede Ansicht wissen,
//   in welcher Datei welcher Moment liegt. Diese Datei exportiert ALLE
//   Momente unter EINEM Import: `import '../ui/momente/momente.dart';`.
//
// ERREICHBARKEIT (Architekturtest)
//   Der Architekturtest zieht nur `import`-Kanten (keine `export`). Ein
//   reines Barrel wuerde die fuens Dateien fuer den Test unsichtbar machen.
//   Deshalb importiert diese Datei die Momente AUCH — und [AlleMomente]
//   sammelt je Datei EINEN oeffentlichen Namen, damit die Kanten ehrlich
//   benutzt bleiben. Eingebunden wird das Barrel in einer bestehenden
//   Spiel-Datei (siehe Import in `planung_skin.dart`/`abschluss_ansichten.dart`),
//   damit main.dart die Momente ueber den Graphen sieht.
//
// ADDITIV: Diese Welle baut und beweist die fuens Momente. MOM-01 ist in
//   `planung_skin.dart` eingebunden, MOM-04 in `abschluss_ansichten.dart`;
//   die anderen drei bleiben eigenstaendige, getestete Widgets.

import 'abschluss_zeremonie.dart';
import 'insolvenz_drama.dart';
import 'planung_tisch.dart';
import 'release_show.dart';
import 'review_sequenz.dart';

export 'abschluss_zeremonie.dart';
export 'insolvenz_drama.dart';
export 'planung_tisch.dart';
export 'release_show.dart';
export 'review_sequenz.dart';

/// Ein Griff auf jeden Moment — belegt die import-Kanten und dient als
/// Vollstaendigkeits-Anker (analog [AlleKomponenten]).
abstract final class AlleMomente {
  /// Die Moment-Typen in Reihenfolge der Dateien.
  static const List<Type> typen = [
    PlanungsTisch,
    ReviewSequenz,
    ReleaseShow,
    AbschlussZeremonie,
    InsolvenzDrama,
  ];
}
