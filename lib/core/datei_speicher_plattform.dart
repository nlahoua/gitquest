// Plattformweiche fuer die textbasierte Persistenz (IO-Datei vs. Web-Storage).
//
// Haelt `dart:io` aus gemeinsam genutzten Kern-, Render- und Spiel-Dateien
// heraus (ARC-02: kein `package:flutter` in `lib/core/`).

import 'datei_speicher_io.dart'
    if (dart.library.js_interop) 'datei_speicher_web.dart' as plattform;

/// Liest gespeicherten Text fuer [schluesselOderPfad] oder `null`, falls leer/fehlend.
Future<String?> liesPlattformText(
  String schluesselOderPfad, {
  bool sessionOnly = false,
}) =>
    plattform.liesText(schluesselOderPfad, sessionOnly: sessionOnly);

/// Schreibt [inhalt] fuer [schluesselOderPfad] dauerhaft (oder sitzungsbezogen).
Future<void> schreibPlattformText(
  String schluesselOderPfad,
  String inhalt, {
  bool sessionOnly = false,
}) =>
    plattform.schreibText(
      schluesselOderPfad,
      inhalt,
      sessionOnly: sessionOnly,
    );

/// Loescht den gespeicherten Text fuer [schluesselOderPfad].
Future<void> loeschPlattformText(
  String schluesselOderPfad, {
  bool sessionOnly = false,
}) =>
    plattform.loeschText(schluesselOderPfad, sessionOnly: sessionOnly);
