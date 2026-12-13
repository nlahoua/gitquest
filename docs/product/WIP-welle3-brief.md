# WIP Brief — Welle 3 (SP-01/SP-02/SP-03) GitQuest

Ziel: Welle 3 vollständig umsetzen, verifizieren, lokal committen (KEIN push).
Branch: `feature/review2-spielspass-grafik`. Repo: `/data/.openclaw/workspace/gitquest-repo`.

## Toolchain (WICHTIG — normaler `flutter`-Wrapper hängt an pub/TLS!)
Der Flutter-Tool-Snapshot ist gebaut. **Immer den Snapshot direkt aufrufen**, nie
`flutter analyze/pub get` (hängt an `dart pub upgrade` über den Proxy):

```
DART=/data/.openclaw/workspace/toolchain/flutter/bin/cache/dart-sdk/bin/dart
SNAP=/data/.openclaw/workspace/toolchain/flutter/bin/cache/flutter_tools.snapshot
export PUB_CACHE=/data/.openclaw/workspace/toolchain/pubcache
export NO_PROXY=127.0.0.1,localhost

$DART $SNAP analyze --no-pub
$DART $SNAP test --no-pub test/unit/... test/widget/...
```
Kontext: `package_config.json` ist gültig, pubcache hat alle Pakete. `pubspec.lock`
ist committet und darf NICHT gelöscht werden (sonst will pub neu auflösen).

Bekannt: `$DART $SNAP analyze` meldet 161 Issues — **alle in `tool/`** (Mess-Skripte,
avoid_print etc.). `lib/` und `test/` sind sauber. Das ist der Ist-Zustand; die
`tool/`-Warnungen sind nicht Teil des Gates. Änderungen dürfen in lib/test KEINE
neuen Issues erzeugen.

## Bereits vorhanden (WIP, unkommittet)
- `lib/core/team_regeln.dart` (neu, untracked): SP-01-Kern — `Regelart`,
  `RegelHaltung`, `TeamRegel`, `TeamRegelsatz`, `SprintEntscheidungsBudget`.
  Flutter-frei, serialisierbar (`toJson`/`fromJson`). Noch NICHT verdrahtet und
  noch OHNE Tests.
- Golden-Failure-PNGs unter `test/golden/failures/` — Artefakte eines
  fehlgeschlagenen Golden-Laufs. Diese NICHT committen; klären ob nach
  UI-Änderung neu erzeugt werden muss (siehe unten).

## SP-01 · Weniger, aber größere Entscheidungen (Muss, L)
Anforderung (docs/product/issues-review2-spielspass-grafik.md Z.33):
> Max. 2 Entscheidungs-Situationen/Sprint (+ Planning+Review); Tagesfragen
> (merge, Bug, Review) werden zu einmal festgelegten, jederzeit änderbaren
> Team-Regeln.

Umsetzung:
1. `team_regeln.dart` fertig verdrahten:
   - `TeamRegelsatz` + `SprintEntscheidungsBudget` in `Firma`/`EngineState`
     oder in den Spielstand aufnehmen (Serialisierung über App-Neustart, SIM-01
     deterministisch).
   - Die bisherigen **Tagesfragen** (`_entscheidungenVorlegen` in `lib/main.dart`
     ~Z.1493, Rhythmus `t % 3` → merge/bug/review) Werden durch die
     **Team-Regeln** ersetzt: pro Tag wirkt die Regel (Tageswirkung) statt eines
     kleinen Dialogs. Die Regel gilt ab dem nächsten Tag, änderbar jederzeit.
   - Es bleiben dann nur die **großen Situations-Entscheidungen** (aus SP-02),
     maximal `SprintEntscheidungsBudget.proSprint == 2` pro Sprint. Planning +
     Review zählen NICHT mit.
   - UI: eine sichtbare Team-Regel-Leiste/Badges (Chips) mit den drei Regeln,
     umschaltbar. Bestehende Skin-Muster nutzen (`lib/render/…`).
   - Die alte `entscheidung.dart`-Tagesentscheidung NICHT löschen (Unit-Tests
     hängen daran: b1_entscheidung_test, spielstand_test, widget-Tests) — sie
     bleibt als Katalog; die Engine-Verdrahtung entscheidet, ob sie noch über
     den Tagesrhythmus ausgelöst wird. Ziel: **im Spiel** löst der Tagesrhythmus
     keine kleinen Entscheidungen mehr aus.
2. Tests: `test/unit/team_regeln_test.dart` neu:
   - Standard = alle gründlich; `setze` liefert alte Haltung / null bei gleich.
   - Tageswirkung ohne Merge zählt Merge-Regel nicht; mit Merge schon.
   - Serialisierung round-trip; `fromJson(null)` = Standard.
   - `SprintEntscheidungsBudget`: 2 pro Sprint, dritte abgelehnt; Zähler
     sprint-spezifisch.

## SP-02 · Situationen mit Geschichte (Muss, L)
Anforderung (Z.34):
> Katalog ≥ 30 Situationen, je Titel + kurze Szene + 3 Optionen mit Risiko.

Umsetzung:
- Neue Datei `lib/core/situationen.dart` (Flutter-frei, deterministisch):
  - `Situation` = id, Titel, Szene (2–3 Sätze), 3 `SituationsOption`
    (id, Titel, Wirkung via `OptionsWirkung`, ehrlicher Handel, Chance/Risiko).
  - `SituationsKatalog` mit **≥ 30** Situationen, prozedural/deterministisch aus
    stabilen Daten zusammengesetzt (kein Zufall — SIM-01). Sie müssen zur
    Domäne passen (Merge/Bug/Review/Kunde/Team/Tech-Debt/Release/…).
  - Auswahl deterministisch aus Tag/Sprint/Seed → reproduzierbar.
- Verdrahtung: die 2 Situations-Entscheidungen pro Sprint kommen aus diesem
  Katalog (statt der Tagesfragen). `main.dart` nutzt `SprintEntscheidungsBudget`.
- Tests: `test/unit/situationen_test.dart`: ≥30 Einträge, jeder 3 Optionen,
  jede Option hat Titel+Handel+Wirkung, IDs eindeutig, Auswahl deterministisch,
  Chancen in [0,1].

## SP-03 · Spannungsbogen pro Sprint und Projekt (Muss, M)
Anforderung (Z.35):
> Sichtbares Sprintziel + Countdown + Review-Höhepunkt (Kunde reagiert mit
> Bonus/Abzug); 3 Akte: Aufbau, Krise (Meilenstein-Hürde), Endspurt.

Umsetzung:
- Neues Modul (z. B. `lib/core/spannungsbogen.dart`): aus Tag/Sprint/Projektart
  deterministisch ableiten:
  - aktueller **Akt** (Aufbau / Krise / Endspurt) je Sprinter fortschritt
    (z. B. erstes Drittel / mittleres / letztes Drittel des Sprints bzw. Projekts),
  - **Sprintziel** (messbar, aus Planung),
  - **Countdown** (verbleibende Tage im Sprint),
  - **Krisen-Schwelle** (Meilenstein-Hürde im mittleren Akt).
- Verdrahtung in der UI: sichtbarer Spannungsbogen-Indikator im Kopf/Büro
  (Akt-Name, Countdown, Ziel) — an bestehende Skins anschließen.
- Review-Höhepunkt: das bestehende Review (Zeremonie) reagiert mit Bonus/Abzug
  je nach Zielerreichung (falls noch nicht geschehen, an Sprintziel koppeln).
- Tests: `test/unit/spannungsbogen_test.dart`: Akt-Grenzen deterministisch,
  Countdown korrekt, Krise nur im mittleren Akt, Zielerreichung → Bonus/Abzug.

## Verifikation (Release-Gate)
Nach der Umsetzung:
1. `$DART $SNAP analyze --no-pub` → keine NEUEN Issues in lib/ test/.
2. `$DART $SNAP test --no-pub` für: neue Unit-Tests + bestehende
   `test/unit/spielstand_test.dart`, `b1_entscheidung_test.dart`,
   `review_teaser_test.dart`, `huerden_test.dart`, `sterne_test.dart`,
   `spielende_test.dart`, `tages_zusammenfassung_test.dart`. Alles grün.
3. Architekturtest `test/unit/architektur_erreichbarkeit_test.dart` muss grün
   bleiben: jede neue `lib/`-Datei muss von `lib/main.dart` erreichbar sein.
4. Guards: `tool/dynamik_guard_check.dart`, `tool/spielstand_guard_check.dart`
   laufen lassen (via `$DART run`), keine Regression.
5. Golden-Tests: `test/golden/skins_golden_test.dart` — wenn UI ändert,
   Golden neu erzeugen (`--update-goldens`) und committen, NUR die gewollten.
   Die Failure-PNGs in `test/golden/failures/` sind Artefakte → nicht committen.

## Commits (lokal, KEIN push)
Getrennte, sprechende Commits je Anforderung, Stil wie bisher
(`feat(spielspass): … (SP-01)`). `docs/product/issues-review2-spielspass-grafik.md`
Status je ID auf `da` setzen. CHANGELOG `[Unreleased]` ergänzen.

## Kontextdateien zum Lesen
- `lib/core/team_regeln.dart` (WIP), `lib/core/entscheidung.dart` (Katalog),
  `lib/core/economy.dart` (Engine, closeDay Z.655, Balancing), `lib/core/firma.dart`,
  `lib/core/scrum.dart` (Sprints/Zeremonien), `lib/core/planung_zyklus.dart`,
  `lib/main.dart` (~Z.380–660 State/Entscheidungen, Z.1493 Tagesrhythmus).
- Issue-Liste: `docs/product/issues-review2-spielspass-grafik.md`.
