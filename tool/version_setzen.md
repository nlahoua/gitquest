# Version und Commit einbetten (AV-05)

Die App zeigt unter **Über / Version** die Version UND den Commit. Beides ist
offline-fest; es gibt KEINE Netz-Abhaengigkeit.

## Version

Die Version steht in `pubspec.yaml` (`version: 0.2.0+4`) und wird in
`lib/render/version.dart` gespiegelt (`appVersion`, `appBuild`). Der Test
`test/unit/version_test.dart` haelt beide zusammen — laufen sie auseinander,
wird der Test rot.

## Commit

Der Commit wird zur **Build-Zeit** als Konstante eingebettet:

```bash
flutter build apk \
  --dart-define=GIT_COMMIT="$(git rev-parse --short HEAD)"
```

Ohne `--dart-define` greift der Platzhalter `lokal (kein Commit)` — die
Ansicht rendert trotzdem sauber. Kein Build bricht, kein Netz wird gebraucht.

### Warum `--dart-define` und keine Datei?

`--dart-define` ist der von Flutter vorgesehene, offline-feste Weg: der Wert
wird in den Dart-Code kompiliert (`String.fromEnvironment`). Eine
Code-Generierung zur Buildzeit (z. B. ein Skript, das `version.dart`
umschreibt) waere ein zweiter Wahrheits-Ort und wuerde bei jeder Aenderung
Diff-Rauschen erzeugen — unnoetig fuer zwei Zeilen.
