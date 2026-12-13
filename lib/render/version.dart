// AV-05: Version und Commit fuer die 'Ueber'-Ansicht.
//
// WARUM EINE EIGENE DATEI:
//   Die App soll im Menue unter 'Ueber' die VERSION und den COMMIT zeigen.
//   Die Version kommt aus `pubspec.yaml` (eine Quelle), der Commit ist die
//   Git-Kurz-ID zur BUILD-ZEIT. Beides wird hier EINMAL gebuendelt.
//
// OFFLINE-FEST — KEINE NETZ-ABHAENGIGKEIT:
//   Der Commit wird beim Bauen per `--dart-define=GIT_COMMIT=<sha>` gesetzt
//   (siehe tool/version_setzen.md). Ist er nicht gesetzt, greift ein
//   Platzhalter mit Hinweis. Damit rendert die Ansicht IMMER, auch ohne den
//   Define — kein Build bricht, kein Netz wird gebraucht.
//
// WARUM DIE VERSION ALS KONSTANTE UND NICHT AUS pubspec GELESEN:
//   `pubspec.yaml` ist zur Laufzeit nicht verfuegbar. Die Versionsnummer
//   wird daher hier gespiegelt und per Test gegen `pubspec.yaml` gehalten
//   (test/unit/version_test.dart) — so koennen die beiden nicht auseinander-
//   laufen, ohne dass ein Test rot wird.

/// Die App-Version ohne Build-Nummer (z. B. "0.2.0").
const String appVersion = '0.3.0';

/// Die Build-Nummer (z. B. 4).
const int appBuild = 5;

/// Die Git-Kurz-ID des Commits, aus dem gebaut wurde.
///
/// Beim Bauen gesetzt via `--dart-define=GIT_COMMIT=<sha>`; sonst der
/// Platzhalter [commitUnbekannt].
const String gitCommit = String.fromEnvironment(
  'GIT_COMMIT',
  defaultValue: commitUnbekannt,
);

/// Der Platzhalter, wenn kein Commit eingebettet wurde.
const String commitUnbekannt = 'unbekannt';

/// "0.2.0+4" — die volle Version fuer die Fusszeile.
String get versionText => '$appVersion+$appBuild';

/// Der anzuzeigende Commit — mit einem kurzen Hinweis statt einer Luege,
/// wenn keiner eingebettet wurde.
String get commitText =>
    gitCommit == commitUnbekannt ? 'lokal (kein Commit)' : gitCommit;
