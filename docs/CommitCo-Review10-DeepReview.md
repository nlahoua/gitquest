# Commit & Co. – Review 10: Deep Review über alle Bereiche

Stand 21. Oktober 2026 · Code-Stand `5a74fd7` · 30 Anforderungen (15 Muss, 11 Soll, 4 Kann) in vier Wellen, dazu die 37 Anforderungen aus Review 9 (UI/UX und Grafik).

Review 9 hat Oberfläche und Grafik untersucht. Dieses Review schaut auf alles andere: Speichern, Tests und Toolchain, Build und Release, Architektur, Performance, Spielbalance, Lerninhalte, Sicherheit und Dokumentation. Das Fundament ist stärker als die Oberfläche vermuten lässt – deterministische Engine, über 2.100 Tests, Business-Gates, Simulationswerkzeuge. Aber an mehreren Stellen geht Spielerfortschritt verloren, `main` ist rot, das Release kann nicht gebaut werden, und der Rat im Spiel beruht nicht auf der aktuellen Lage. 30 Anforderungen in vier Wellen.

14 von 30 erledigt · Muss: 6 von 15 erledigt (geprüfter Stand laut Review 11/13: 14 erfüllt, 13 teilweise, 3 offen)
- Welle 1 · Blocker: Fortschritt, Stabilität, grüner Stand (4 / 9)
- Welle 2 · Spielbalance und Lerninhalte (3 / 7)
- Welle 3 · Release, Plattform und Absicherung (4 / 7)
- Welle 4 · Architektur und Wartbarkeit (3 / 7)
- Dazu Review 9 · UI/UX und Grafik (15 / 37 erledigt)

## Kurzfassung

1. **Spielerfortschritt geht verloren.** Spielstand und Rekorde liegen im Temp-Verzeichnis, das Android jederzeit leeren darf. Neu eingestellte Teammitglieder und der Akademie-Fortschritt stehen nicht im Spielstand. Freischaltungen, Einstellungen und die Akademie aus dem Hauptmenü leben nur im Arbeitsspeicher – obwohl die Menükachel „Euer Fortschritt über Partien hinweg“ verspricht.
2. **`main` ist rot, und keiner merkt es.** Auf `5a74fd7` scheitern lokal 159 von 2.133 Tests. 123 davon sind Golden-Tests (plattform- und versionsabhängig), 36 sind echte Befunde, darunter alle Akademie-Tests TR-01 bis TR-07 und das Erreichen des Abschlusses. CI, Matrix und Entwickler nutzen drei verschiedene Flutter-Versionen (3.35.1, „stable“, 3.47.7).
3. **Das Release lässt sich nicht bauen und nicht veröffentlichen.** Die Release-Pipeline vergleicht `pubspec.yaml` (0.3.0) mit `tool/version.txt` (0.1.2) und bricht ab. Die Release-APK ist mit dem Debug-Schlüssel signiert, ein App Bundle für den Play Store gibt es nicht, die Schriftlizenz fehlt.
4. **Der Rat im Spiel ist teuer und ungenau.** Jede Entscheidungskarte rechnet im `build` 1.000 komplette Partien durch (230–370 ms je Aufruf), ohne Cache. Gerechnet wird immer ab Tag 0 mit Startkapital – deshalb steht an Tag 1, an Tag 11 und im Team-Tab dieselbe Prognose „16 % Sieg, engster Stand Tag 22“.
5. **Die Balance kennt nur „verlieren“ oder „weit übers Ziel“.** Ein passiver Spieler ist zu 100 % insolvent (Median Tag 15). Ein planender Spieler gewinnt zu 80 % – mit durchschnittlich 120.953 € Endkapital bei einem Ziel von 20.000 €. Wer zusätzlich übt (Prognose und Rätsel), gewinnt nicht öfter.
6. **Lerninhalte sind gut, aber schmal im Spiel.** Von 41 ausführbaren Rätseln stimmt eines nicht (CR-003), eine Lücken-Aufgabe zeigt ihre Lösung (CR-015). Die Formate aus Review 8 (Ordnen, Lücke, Werte verfolgen, Versionsvergleich, Testauswahl) gibt es je nur fünfmal und nur in der Akademie, nie als Review-Anfrage im Spiel.

### Was gelungen ist und bleibt
- Deterministische Engine (SIM-01): kein `DateTime.now()` und kein ungeseedeter Zufall im Kern
- Kern ohne Abhängigkeit zur Oberfläche (auf `5a74fd7`), Architekturtest zur Erreichbarkeit aller Dateien
- Über 2.100 Tests, Business-Gates (Balance, Lern-Gate, Ökonomie-Gate) und Simulationswerkzeuge unter `tool/`
- Prognose mit 100.000 Läufen im eigenen Isolate
- Spielstand mit Versionsnummer, Migration und robustem Lesen (unbekannte Felder, kaputtes JSON)
- Berater nur über `https://`, Token nur im Authorization-Header und nie im Spielstand
- Spielstand-Sicherung beim Wechsel in den Hintergrund
- Planendes Profil erreicht Tag 45 zu 100 % – FIX-06 aus Review 8 ist erfüllt

## So wurde geprüft
Geprüft auf einer frischen Kopie des committeten Stands `5a74fd7` (`git clone`), unter Windows mit Flutter 3.47.7 aus `C:\src\flutter`. Am Repo wurde außer diesem Dokument nichts geändert. Im Arbeitsverzeichnis liegen über 100 nicht committete Dateien, die gerade Review 9 umsetzen; wo sie einen Befund berühren, steht das dabei.
- **Statische Prüfung:** `flutter analyze` (1 Hinweis), `dart format --set-exit-if-changed` (306 von 477 Dateien würden umformatiert).
- **Tests:** `flutter test --reporter=json`, Fehlschläge nach Datei und Ursache gruppiert.
- **Balance:** `dart run tool/simulation_review7.dart` (je 1.000 Läufe für passiv, planend, geübt) und `dart run tool/messung_lernen_spass.dart`.
- **Performance:** eigenes Messskript – eine Beratung (`SimBeratungswerk.berate`, 1.000 Läufe) dreimal gemessen.
- **Lerninhalte:** Katalog (85 Aufgaben) als JSON ausgegeben; alle 41 ausführbaren Multiple-Choice-Rätsel in Python, Node.js und Dart tatsächlich ausgeführt und mit der markierten Antwort verglichen.
- **Code-Lektüre:** Speichern, Lebenszyklus, Netzwerk, Android-Konfiguration, CI-Workflows, Release-Pipeline, Abhängigkeiten.
- **Grenzen:** CI-Läufe auf GitHub ließen sich nicht abrufen (kein `gh`). Golden-Fehler unter Windows sagen nichts über Linux-CI. Die Performance wurde mit der Dart-VM am Desktop gemessen, nicht auf einem Gerät. Ob Investitionen den Neustart überleben, wurde nicht geprüft.

## Messwerte auf einen Blick

| Bereich | Messung | Wert |
|---|---|---|
| Tests | grün / rot / übersprungen | 1.973 / 159 / 1 |
| Tests | davon rot ohne Golden | 36 |
| Format | Dateien, die `dart format` ändern würde | 306 von 477 |
| Toolchain | Flutter-Versionen im Einsatz | 3.35.1 (CI), „stable“ (Matrix), 3.47.7 (lokal) |
| Balance | passiv: Insolvenz / Median-Tag | 100 % / Tag 15 |
| Balance | planend: Sieg / Ø Endkapital | 80,3 % / 120.953 € (Ziel 20.000 €) |
| Balance | geübt: Sieg / Ø Endkapital | 79,9 % / 84.043 € |
| Lernen | Themen in 45 Tagen | 4 von 18 (22 %) |
| Lerninhalt | ausgeführte Rätsel / Abweichungen | 41 / 1 |
| Performance | eine Beratung mit 1.000 Läufen | 228–368 ms |
| Spielerdaten | Speicherort Spielstand und Rekorde | `Directory.systemTemp` |

## Verhältnis zu Review 9
Review 9 (`docs/CommitCo-Review9-UIUX-Grafik.md`) bleibt die Quelle für alles, was man sieht: Navigation, Texte, Design-System, Grafiken, Zugänglichkeit. Seine beiden Blocker gehören in Welle 1 dieses Reviews:
- **BUG-01** Tagesmeldungen überdecken die App (Fußzeile ohne Höhengrenze, Feed wird nie geleert).
- **BUG-02** „Verlassen“ führt nicht ins Menü (Shell ohne `onNeuesSpiel` geöffnet; der einzige funktionierende Weg löscht den Spielstand).

## Reihenfolge und Abhängigkeiten
- **BAU-01 zuerst:** Erst eine Flutter-Version für alle, dann lassen sich Testfehler (QS-01) eindeutig zuordnen.
- **SPS-01 bis SPS-03 vor neuen Inhalten:** Jede neue Funktion, deren Fortschritt verloren geht, enttäuscht doppelt.
- **PERF-01 zusammen mit BAL-03:** Beide betreffen dieselbe Beratung; erst richtig rechnen (aktuelle Lage), dann im Hintergrund.
- **ARC-01 schrittweise:** Jede Lücke im Spielstand (SPS-02) ist ein Anlass, den betroffenen Zustand aus der Shell zu lösen.

## Offene Entscheidungen
1. **Flutter-Version (BAU-01):** Auf 3.35.1 bleiben (CI-Stand, Goldens passen) oder auf 3.47.x gehen (Entwicklerstand, Goldens neu erzeugen)?
2. **Speicherort (SPS-01):** `path_provider` als einzige neue Abhängigkeit oder ein eigener Plattform-Kanal? Das Projekt schließt Pakete bisher aus.
3. **Veröffentlichung (BAU-03):** Ist ein Play-Store-Release geplant? Davon hängen Upload-Schlüssel, App Bundle, Datenschutzerklärung und Data-Safety-Angaben ab.
4. **Benachrichtigungen (FUN-01):** `flutter_local_notifications` einbinden oder den Schalter entfernen?

## Anforderungen

### Welle 1 · Blocker: Fortschritt, Stabilität, grüner Stand
Was der Spieler erreicht, bleibt erhalten; die App bleibt flüssig und bedienbar; `main` ist grün auf einer festen Toolchain. Dazu BUG-01 und BUG-02 aus Review 9.

#### SPS-01 Spielerdaten im App-Datenverzeichnis (Blocker, Muss, Aufwand S)
- **Anforderung:** Spielstand, Rekorde und alle künftigen Profildaten liegen im App-Support-Verzeichnis (Android: `filesDir`, iOS: Application Support), nicht im Temp-Verzeichnis. Ein vorhandener Stand im Temp-Verzeichnis wird beim ersten Start einmal übernommen. Geschrieben wird atomar (temporäre Datei, dann umbenennen), damit ein Absturz beim Schreiben keinen halben Stand hinterlässt.
- **Warum:** `Directory.systemTemp` ist auf Android das Cache-Verzeichnis der App. Das System leert es bei Speicherknappheit, der Nutzer mit „Cache leeren“ – damit sind laufende Partie und alle Rekorde weg, ohne Warnung.
- **Abnahme:** Unit-Test: der Standardpfad liegt nicht unter `systemTemp`; Migrationstest: ein Stand im alten Pfad ist nach dem Start im neuen Pfad und lesbar. Manuell: „Cache leeren“ auf einem Gerät, Partie lässt sich fortsetzen.
- **Beleg:** `lib/spiel/app_wurzel.dart:47` und `:56`; `lib/core/spielstand.dart:1209-1234` (`DateiSpielstand.schreib` schreibt direkt in die Zieldatei).

#### SPS-02 Der Spielstand enthält alles, was das Spiel beeinflusst (Blocker, Muss, Aufwand M)
- **Anforderung:** Jeder Zustand, der Kosten, Leistung oder Fortschritt verändert, steht im Spielstand und wird beim Fortsetzen wiederhergestellt – mindestens Team-Änderungen (Aufstockungen, Entlassungen) und der Akademie-Fortschritt der Partie. Ein Rundreise-Test spielt eine Partie mit Aufstockung, Investition, Rätseln und Akademie, speichert, lädt in eine neue Shell und vergleicht Kasse, Tageskosten, Team, Qualität, Tag und Akademie-Stand.
- **Warum:** `_teamAenderungen` und `_akademieFortschritt` sind Felder der Shell, aber keine Schlüssel in `Spielstand.toJson`. Nach einem Neustart steht wieder das Startteam da (andere Tageskosten, andere Leistung), und Lernpfad, Abzeichen und Wiederholungsstapel der Partie sind leer. Die vorhandenen Spielstand-Tests prüfen nur Kern-Felder, nicht den Zustand der Shell.
- **Abnahme:** Rundreise-Test wie beschrieben, grün; Liste aller Shell-Felder mit Kennzeichnung „gespeichert“ oder „flüchtig, weil …“ im Code-Kommentar von `Spielstand`.
- **Beleg:** `lib/spiel/spiel_shell.dart:284` und `:559`; `lib/spiel/spiel_shell_teil_overlay.dart:306-325`; `lib/core/spielstand.dart` (`toJson` ohne Team- und Akademie-Felder); `test/unit/spielstand_test.dart`.

#### SPS-03 Fortschritt über Partien wirklich speichern (Blocker, Muss, Aufwand M)
- **Anforderung:** Ein dauerhaftes Spielerprofil (Datei nach SPS-01) hält Freischaltungen, Akademie-Fortschritt (Lernpfad, Abzeichen, Wiederholung, Aufgabe des Tages) und Einstellungen. Hauptmenü und Partie nutzen denselben Akademie-Stand. Die Analyse im Hauptmenü zeigt die letzte oder laufende Partie statt eines leeren Nullzustands – oder entfällt.
- **Warum:** Die Freischaltungen-Seite nutzt einen In-Memory-Speicher, obwohl die Menükachel „Euer Fortschritt über Partien hinweg“ verspricht. Die Akademie aus dem Menü startet als `const AkademieAnsicht()` ohne Fortschritt und ohne Rückmeldung – alles Gelernte ist beim Verlassen weg. Die Einstellungen der Partie (`EinstellungImSpeicher`) und der Menüseite (`NurImSpeicher`) überleben keinen Neustart. Für eine Lern-App ist verlorener Lernfortschritt der härteste Fehler.
- **Abnahme:** Widget-Tests: Abzeichen in der Akademie aus dem Menü freischalten → App neu bauen → Abzeichen sichtbar; derselbe Stand erscheint in der Akademie aus der Partie. Eine Einstellung überlebt einen Neustart.
- **Beleg:** `lib/render/menue_seiten.dart:43` und `:180`; `lib/spiel/app_wurzel.dart:407` und `:413`; `lib/spiel/spiel_shell.dart:221`.

#### QS-01 `main` ist grün (Blocker, Muss, Aufwand M)
- **Anforderung:** Auf der festgelegten Toolchain (BAU-01) läuft `flutter test` ohne Fehlschlag. Fehlschläge werden im Code behoben, nicht durch gelockerte Grenzwerte. Ein Commit auf `main` setzt eine grüne Suite voraus (Branch-Schutz mit Pflicht-Check).
- **Warum:** Auf `5a74fd7` sind lokal 36 Tests ohne Golden-Bezug rot:
  - **Akademie (19):** TR-01 bis TR-07 finden Module, Freies Training und Wiederholungskarte nicht.
  - **Design-System-Gates (5):** 85 statt höchstens 62 Farb-Literale, 38 statt 26 `fontSize`-Literale, 56 statt 43 Radius-Literale, 5 harte Animationsdauern, 2 Bestands-Schriftgrößen.
  - **Spielende (2):** Zwei Tests, die das Projektende durchspielen, finden „Projektabschluss“ nicht. Der Rundgang aus Review 9 erreicht das Ende ebenfalls nicht – dass der Abschluss erreichbar ist, ist derzeit unbelegt.
  - **Weitere Befunde (10):** Emoji-Gate UI-07, FIX-01 (Review-Anfrage nach Merge), B1 (zwei „Weiter“-Knöpfe statt einem), B8 (Situationskarte am Starttag), doppelter Key `rettung-scope`, Finanz-Cockpit (`Bad state: No element`), vier Tristate-Prüfungen (Flutter-Version), Architekturtest (Windows-Pfade).

  Ob die CI mit 3.35.1 genau dieselben Fehler zeigt, ließ sich nicht abrufen. Die versionsunabhängigen Prüfungen (Literal-Zählungen, Emoji-Gate) scheitern aber auf jeder Plattform – die Commits zu Review 8 sind trotzdem auf `main` gelandet.
- **Abnahme:** CI-Job „Gesamt“ grün auf `main`; Branch-Schutz aktiv; Liste der 36 Tests abgearbeitet.
- **Beleg:** u. a. `test/widget/tr01_akademie_widget_test.dart` bis `tr07_tagesaufgabe_widget_test.dart`, `test/unit/tokens_migration_test.dart`, `test/widget/abschluss_erreichbar_test.dart`, `test/widget/konfiguration_wirkt_test.dart`, `test/business/b1_entscheidung_test.dart`, `test/widget/scope_kuerzen_test.dart`, `test/unit/ui_icons_test.dart`.

#### BAU-01 Eine Flutter-Version für alle (Blocker, Muss, Aufwand S)
- **Anforderung:** Die Flutter-Version steht an einer Stelle (z. B. `environment: flutter:` in `pubspec.yaml` oder `.fvmrc`). Alle CI-Jobs lesen sie (`flutter-version-file`), das README nennt sie, lokale Läufe warnen bei Abweichung. Danach wird `dart format` einmal über das ganze Repo laufen gelassen und die Goldens werden einmal bewusst neu erzeugt.
- **Warum:** `ci.yml` und Teile der Matrix nutzen 3.35.1, die Matrix-Jobs Unit/Widget/Layout „stable“ (ungepinnt), lokal läuft 3.47.7. Folgen: Der Stand vor `5a74fd7` kompilierte nicht (`onReorderItem` gibt es erst in neueren Versionen), jetzt meldet `analyze` die Rückumstellung als veraltet. Vier Tests scheitern an der geänderten Tristate-API. Lokal würde `dart format` 306 Dateien umformatieren, die CI nicht.
- **Abnahme:** Alle Workflows referenzieren dieselbe Versionsdatei; `flutter analyze` ohne Hinweise; `dart format --set-exit-if-changed .` lokal und in CI grün.
- **Beleg:** `.github/workflows/ci.yml`, `.github/workflows/test-matrix.yml` (Jobs `unit`, `widget`, `layout` ohne `flutter-version`), `lib/render/code_review_sheet.dart:551`, Commit `5a74fd7`.

#### BAU-02 Release-Pipeline baut wieder (Blocker, Muss, Aufwand S)
- **Anforderung:** Die Versionsnummer hat genau eine Quelle (`pubspec.yaml`). `tool/version.txt` entfällt oder wird erzeugt; `lib/render/version.dart` wird erzeugt oder per Test geprüft. Ein Probelauf des Release-Workflows (`workflow_dispatch`) liefert eine APK.
- **Warum:** Der Schritt „Version prüfen“ vergleicht `pubspec.yaml` (0.3.0) mit `tool/version.txt` (0.1.2) und bricht ab – es entsteht keine APK. Dazu kommen die Versions-Defaults im Hauptmenü (1.0.0) und auf der Über-Seite (0.2.0) aus Review 9 TXT-02.
- **Abnahme:** Release-Workflow grün; APK-Name und Über-Seite zeigen dieselbe Version.
- **Beleg:** `.github/workflows/release.yml` (Schritt „Version pruefen“), `tool/version.txt`, `pubspec.yaml`.

#### PERF-01 Keine Simulation im `build` (Blocker, Muss, Aufwand S)
- **Anforderung:** Beratungen (1.000 Läufe) laufen nie synchron während eines Frames. Sie werden je Schlüssel gecacht, im Isolate gerechnet (wie die Prognose) und zeigen bis dahin einen Platzhalter. Budget: kein Frame über 16 ms durch Simulation.
- **Warum:** `_situationsBeratung` ruft `SimBeratungswerk.berate` direkt beim Aufbau jeder Entscheidungskarte auf – ohne Cache. Eine Beratung dauert gemessen 228–368 ms (Desktop, Dart-VM); auf einem Mittelklasse-Handy eher mehr. Jeder Neuaufbau der Karte (Animation, Toast, Tageswechsel) friert die Oberfläche ein. Planning und Teamwahl cachen, rechnen beim ersten Aufbau aber ebenfalls synchron.
- **Abnahme:** Widget-Test mit Zeitmessung: Aufbau einer Entscheidungskarte unter 16 ms; Profil-Lauf (`flutter run --profile`) ohne Jank-Frames beim Öffnen einer Entscheidung.
- **Beleg:** `lib/spiel/spiel_shell_teil_ansicht.dart:544-559`, `lib/spiel/spiel_shell_teil_overlay.dart:175-230`, `lib/core/sim_beratung.dart:145-190`; Vorbild `lib/render/simulation_skin.dart:127` (Isolate).

#### PERF-02 Auto-Takt pausiert im Hintergrund (Blocker, Muss, Aufwand S)
- **Anforderung:** Geht die App in den Hintergrund (inactive, hidden, paused), pausiert der Auto-Takt sofort und der Puls-Timer wird beendet. Beim Zurückkehren bleibt er pausiert, bis der Spieler ihn wieder startet.
- **Warum:** `didChangeAppLifecycleState` sichert nur den Stand. Der `Timer.periodic` (100 ms) des Auto-Takts läuft weiter, solange der Prozess lebt – die Partie kann im Hintergrund Tage vorrücken, bis hin zur Insolvenz, ohne dass der Spieler zusieht. Außerdem kostet der Timer Akku.
- **Abnahme:** Widget-Test: Auto-Takt an → Lebenszyklus `paused` → 5 s Testzeit → Tag unverändert, Takt pausiert.
- **Beleg:** `lib/spiel/spiel_shell.dart:521-535`, `lib/spiel/spiel_shell_teil_fusszeile.dart:51`.

#### FUN-01 Keine Attrappen in Menü und Einstellungen (Blocker, Muss, Aufwand S)
- **Anforderung:** Jeder sichtbare Schalter und Menüeintrag hat eine Wirkung – oder wird ausgeblendet. Konkret:
  - „Benachrichtigungen an“ wird umgesetzt (Plugin) oder entfernt.
  - „Analyse“ im Hauptmenü zeigt echte Daten oder entfällt (siehe SPS-03).
  - Der Rückkehr-Hinweis bekommt seinen fehlenden Zähler oder wird entfernt.
- **Warum:**
  - Die Shell nutzt fest `BenachrichtigungAus`; auch `BenachrichtigungLokal` ist ein leerer Platzhalter. Der Schalter tut nichts.
  - `_zuletztGesehenerTag` wird laut eigenem Kommentar nie gesetzt; der Rückkehr-Hinweis rechnet immer mit Tag 0.
  - Eine Einstellung ohne Wirkung zerstört Vertrauen in alle anderen.
- **Abnahme:** Widget-Test je Schalter: Umschalten ändert beobachtbares Verhalten; Liste der entfernten Einträge im CHANGELOG.
- **Beleg:** `lib/spiel/spiel_shell.dart:375` und `:539-544`, `lib/render/benachrichtigung_lokal.dart:55-63`, `lib/spiel/app_wurzel.dart:413`.

---

### Welle 2 · Spielbalance und Lerninhalte
Gute Entscheidungen und Lernen zahlen sich sichtbar aus, und die Aufgaben stimmen.

#### BAL-01 Keine Kante zwischen „verliert sicher“ und „gewinnt haushoch“ (Muss, Aufwand M)
- **Anforderung:** Zwischen den Profilen „passiv“ und „planend“ gibt es spielbare Mittelwege. Zwei neue Simulationsprofile („plant manchmal“, „wählt riskant“) landen bei 20–60 % Siegquote. Gewinner enden im Median bei höchstens dem Dreifachen des Kapitalziels. Ein Business-Gate prüft beides.
- **Warum:** Auf `5a74fd7` ist „passiv“ zu 100 % insolvent (Median Tag 15), „planend“ gewinnt zu 80,3 % mit durchschnittlich 120.953 € bei einem Ziel von 20.000 €. Eine einzige Gewohnheit entscheidet alles; danach gibt es keinen Druck mehr, und das Kapitalziel wird bedeutungslos.
- **Abnahme:** `dart run tool/simulation_review7.dart` mit den neuen Profilen erfüllt die Spannen; Gate in `test/business/`.
- **Beleg:** Ausgabe von `tool/simulation_review7.dart` auf `5a74fd7` (siehe Messwerte).

#### BAL-02 Lernen lohnt sich im Spiel (Muss, Aufwand M)
- **Anforderung:** Wer übt (Prognose nutzt, Rätsel löst, Akademie besucht), spielt messbar besser als wer nur plant: mindestens +10 Prozentpunkte Siegquote oder ein klarer Vorteil bei Qualität und Verzug, ohne dass Rätsel wieder zur Geldquelle werden (QA-03 aus Review 8 bleibt).
- **Warum:** Das Profil „geübt“ gewinnt 79,9 % (planend: 80,3 %) und endet mit weniger Kapital (84.043 € statt 120.953 €). Für ein Spiel, das Lernen belohnen will, ist Üben derzeit ein Nachteil. SP-02 aus Review 8 („Wirkung im Projekt statt Bargeld“) kommt in der Simulation nicht an.
- **Abnahme:** Simulation: geübt ≥ planend + 10 pp oder dokumentierter Qualitäts-/Verzugsvorteil; Gate in `test/business/`.
- **Beleg:** `tool/simulation_review7.dart`, `test/business/qa03_oekonomie_gate_test.dart`.

#### BAL-03 Die Beratung zeigt die aktuelle Lage und die Wirkung der Wahl (Muss, Aufwand M)
- **Anforderung:** Die Beratung simuliert ab dem aktuellen Stand (Tag, Kasse, Qualität, Ruf, Team, offene Arbeit) und – in Entscheidungskarten – je Option, damit der Spieler den Unterschied sieht („Mit ‚Kompromiss‘: 22 % Sieg, ohne: 16 %“). Wo das nicht möglich ist, entfällt die Zahl.
- **Warum:** `_standardSimSzenario` startet immer mit Startkapital, Qualität 60, Ruf 50 und Tag 0. Deshalb zeigen Team-Tab, Planning und jede Entscheidung dieselbe Prognose („16 % Sieg, engster Stand −1.155 € an Tag 22“) – an Tag 1 genauso wie an Tag 11 und unabhängig davon, welche Option gewählt wird. Eine Zahl, die sich nie ändert, lehrt nichts und wirkt kaputt.
- **Abnahme:** Unit-Test: zwei Stände mit unterschiedlicher Kasse liefern unterschiedliche Beratungen; Entscheidungskarte zeigt je Option einen eigenen Wert.
- **Beleg:** `lib/spiel/spiel_shell_teil_overlay.dart:164-173`, `lib/spiel/spiel_shell_teil_ansicht.dart:544-559`; Rundgang-Bilder „entscheidung“ und „tag_11“ aus Review 9.

#### BAL-04 Lernbreite in einer Partie (Soll, Aufwand S)
- **Anforderung:** In einer 90-Tage-Partie begegnet ein aktiver Spieler mindestens der Hälfte der Lernthemen. Das Lern-Gate (QA-02) prüft die Themenabdeckung mit Schwelle.
- **Warum:** Die QA-02-Messung zeigt 4 von 18 Themen (22 %) in 45 Tagen – das Gate meldet trotzdem „PASS“, weil die Abdeckung nicht bewertet wird.
- **Abnahme:** `tool/messung_lernen_spass.dart` zeigt ≥ 50 % Themen in 90 Tagen; das Gate scheitert darunter.
- **Beleg:** Ausgabe von `tool/messung_lernen_spass.dart` auf `5a74fd7`.

#### BAL-05 Ereignisse wiederholen sich nicht im Takt (Soll, Aufwand S)
- **Anforderung:** Leichte Hürden haben eine Abklingzeit je Art (z. B. frühestens nach 10 Tagen erneut) und mindestens drei Textvarianten. Eine Hürde, die der Spieler schon kennt, erscheint verkürzt („Wieder unklare Anforderungen – −0,5 Tage“).
- **Warum:** Auf dem Gerät erschien „Vage Anforderung“ an Tag 5, 10, 15, 20, 25 und 30 mit identischem Text (Review 9, Bild 14). Gleichförmige Ereignisse machen aus Spannung Rauschen.
- **Abnahme:** Unit-Test über 90 Tage: keine leichte Hürde gleicher Art im Abstand unter der Abklingzeit; je Art ≥ 3 Texte.
- **Beleg:** `lib/core/huerden.dart:133`.

#### INH-01 Lerninhalte automatisch prüfen und Fehler beheben (Muss, Aufwand S)
- **Anforderung:** Ein Werkzeug führt alle ausführbaren Rätsel (Python, JavaScript, Dart) aus und vergleicht die Ausgabe mit der markierten Antwort; es läuft in der CI (Python, Node.js und Dart sind auf den Ubuntu-Runnern vorhanden). Lücken-Aufgaben müssen eine Lücke („???“) enthalten, die Antwort darf nicht im Code stehen. Die beiden bekannten Fehler werden behoben.
- **Warum:**
  - **Prüfergebnis:** Von 41 ausgeführten Rätseln weicht eines ab.
  - **CR-003:** Der Code gibt `gross` aus, die richtige Antwort lautet „groß“. Wer genau liest, findet seine Lösung nicht.
  - **CR-015:** Eine Lücken-Aufgabe ohne Lücke; die gesuchte Antwort `==` steht schon im Code.
  - **Folge:** Fehler in einer Lern-App untergraben das Vertrauen in alle Erklärungen.
- **Abnahme:** CI-Schritt „Rätsel ausführen“ grün; CR-003 und CR-015 korrigiert.
- **Beleg:** `lib/core/code_raetsel_katalog.dart:77` (CR-003), `:204` (CR-015).

#### INH-02 Alle Aufgabenformate auch im Spiel, mit genug Auswahl (Soll, Aufwand M)
- **Anforderung:** Review-Anfragen im Spiel ziehen aus dem Gesamtkatalog, also auch Ordnen, Lücke, Werte verfolgen, Versionsvergleich und Testauswahl. Je Format gibt es mindestens 15 Aufgaben über die drei Stufen.
- **Warum:** `waehleFuerStory` zieht nur aus `alle` (60 Multiple-Choice-Aufgaben). Die fünf neuen Formate aus Review 8 (AUF-03 bis AUF-07) gibt es je fünfmal und nur in der Akademie. Im Spiel sieht der Spieler weiterhin nur vier Textoptionen – genau das, was Review 8 ändern wollte.
- **Abnahme:** Unit-Test: über 40 Anfragen einer Partie kommen mindestens vier Formate vor; Katalogzählung je Format ≥ 15.
- **Beleg:** `lib/core/code_raetsel_katalog.dart:748-770` (`waehleFuerStory`, Pool `alle`), `:988-1462` (Formatlisten mit je fünf Einträgen).

---

### Welle 3 · Release, Plattform und Absicherung
Die App lässt sich bauen, signieren, rechtssicher verteilen und lokal zuverlässig prüfen.

#### BAU-03 Release-Signatur, App Bundle und Store-Angaben (Muss, Aufwand M)
- **Anforderung:** Release-Builds werden mit einem eigenen Upload-Schlüssel signiert (Keystore nur als CI-Secret, nie im Repo). Die Pipeline baut zusätzlich ein App Bundle (`.aab`). Für eine Store-Veröffentlichung liegen Datenschutzerklärung und Data-Safety-Angaben vor (die App hat Internetzugriff für den Berater).
- **Warum:** `release { signingConfig = signingConfigs.getByName("debug") }` – die APK ist mit dem Debug-Schlüssel signiert. Der Play Store lehnt sie ab; wechselt der Schlüssel später, lassen sich installierte Versionen nicht mehr aktualisieren.
- **Abnahme:** Release-Workflow erzeugt signierte `.apk` und `.aab`; `apksigner verify` zeigt den Upload-Schlüssel; Datenschutzseite verlinkt in der Über-Seite.
- **Beleg:** `android/app/build.gradle.kts:37`, `.github/workflows/release.yml`.

#### BAU-04 Repo-Hygiene (Soll, Aufwand S)
- **Anforderung:** Generierte Dateien werden nicht versioniert: `ios/Flutter/flutter_export_environment.sh` und `ios/Runner/GeneratedPluginRegistrant.*` kommen in `.gitignore` und aus dem Index. `.gitignore` deckt JVM-Absturzprotokolle ab (`hs_err_pid*.log`, `replay_pid*.log`). Die Gradle-Speichereinstellung passt zu üblichen Entwicklerrechnern.
- **Warum:**
  - **Fremde Pfade und alte Version:** `flutter_export_environment.sh` ist versioniert, obwohl die Datei selbst sagt „do not check into version control“. Sie enthält Pfade eines fremden Rechners (`/data/.openclaw/...`) und die Version 0.1.2.
  - **Ständig geändert:** Die Plugin-Registranten ändern sich bei jedem lokalen Build und tauchen im Arbeitsstand als geändert auf.
  - **JVM-Abstürze:** Im Repo-Root lagen mehrere `hs_err`-/`replay`-Protokolle. `org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G` reserviert viel Speicher und ist ein möglicher Auslöser.
- **Abnahme:** `git status` nach einem lokalen Build ist sauber; Gradle-Build mit z. B. `-Xmx4G` erfolgreich.
- **Beleg:** `ios/Flutter/flutter_export_environment.sh`, `.gitignore`, `android/gradle.properties`.

#### BAU-05 Schriftlizenz mitliefern (Muss, Aufwand S)
- **Anforderung:** Die Lizenz (SIL OFL 1.1) jeder gebündelten Schrift liegt neben der Schrift im Repo und wird über `LicenseRegistry.addLicense` registriert; die Über-Seite öffnet `showLicensePage`.
- **Warum:** `assets/fonts/JetBrainsMono-Regular.ttf` wird ohne Lizenztext ausgeliefert. Die OFL verlangt, dass Copyright-Hinweis und Lizenz die Schrift begleiten. Das gilt ebenso für künftige Titelschriften und Grafik-Assets (Review 9 GFX-04).
- **Abnahme:** Widget-Test: die Lizenzseite enthält „JetBrains Mono“; `assets/fonts/OFL.txt` vorhanden.
- **Beleg:** `assets/fonts/`, `pubspec.yaml` (Abschnitt `fonts`), `lib/main.dart`.

#### SIC-01 Berater-Netzwerkzugriff härten (Soll, Aufwand S)
- **Anforderung:** Die Antwort des Beraters wird auf eine Höchstgröße begrenzt (z. B. 256 KB). Der Timeout gilt für die ganze Anfrage einschließlich Lesen des Antworttexts. Fehlermeldungen enthalten nie Token oder Header. Die App erklärt vor dem ersten Senden in einem Satz, welche Daten an welche Adresse gehen.
- **Warum:** `HttpLlmTransport` liest die Antwort mit `transform(utf8.decoder).join()` ohne Größengrenze, und `timeout` gilt nur bis zum Eintreffen der Kopfzeilen. Ein langsamer oder fehlerhafter Server kann die Anfrage beliebig hinhalten oder viel Speicher belegen. Positiv: Nur `https://` (außer localhost) ist erlaubt, und das Token steht nie im Spielstand.
- **Abnahme:** Unit-Tests mit einem Fake-Transport: zu große Antwort → klarer Fehler; langsamer Body → Timeout.
- **Beleg:** `lib/render/llm_http_transport.dart:24-36`, `lib/core/berater.dart:200-211`.

#### QS-02 Goldens lokal ausführbar oder sauber getrennt (Soll, Aufwand S)
- **Anforderung:** Golden-Tests tragen ein Tag (`@Tags(['golden'])`) und laufen lokal standardmäßig nicht mit (`dart_test.yaml`), in der CI immer. Wer sie lokal braucht, nutzt einen dokumentierten Weg (z. B. Docker-Image mit der CI-Schrift).
- **Warum:** Unter Windows scheitern alle 123 Golden-Tests, weil Plattform, Schriften und Flutter-Version abweichen. Wer lokal 159 rote Tests sieht, übersieht die 36 echten.
- **Abnahme:** `flutter test` lokal ohne Golden-Fehler; CI-Golden-Job unverändert aktiv.
- **Beleg:** `test/golden/`, `.github/workflows/test-matrix.yml` (Job `golden`).

#### QS-03 Robuste Tests (Soll, Aufwand S)
- **Anforderung:** Tests finden Elemente über Keys statt über sichtbaren Text, wenn der Text nicht selbst geprüft wird. Pfadvergleiche im Architekturtest normalisieren Trennzeichen. Lazy-Listen werden vor dem Finden in Sicht gescrollt (`scrollUntilVisible`).
- **Warum:**
  - Der Architekturtest scheitert unter Windows an `lib\core\…` statt `lib/core/…`.
  - Mehrere Tests brechen, sobald ein Text wechselt (z. B. die Umlaut-Umstellung aus Review 9) oder zweimal vorkommt („Aufgabe des Tages“).
  - Die Akademie-Tests suchen Elemente, die in einer langen Liste noch nicht gebaut sind.
- **Abnahme:** Architekturtest grün unter Windows und Linux; die Akademie-Tests scrollen.
- **Beleg:** `test/unit/architektur_erreichbarkeit_test.dart`, `test/widget/tr07_tagesaufgabe_widget_test.dart:58`, `test/widget/tr01_akademie_widget_test.dart`.

#### QS-04 CI entdoppeln (Kann, Aufwand S)
- **Anforderung:** Ein Workflow für Pull Requests (Format, Analyse, Unit, Widget, Golden, Business, Rundgang parallel), einer für Releases. Die komplette Suite läuft je Push einmal, nicht zweimal.
- **Warum:** `ci.yml` und der Job „Gesamt“ in `test-matrix.yml` führen beide die ganze Suite aus; dazu kommen sechs Teil-Jobs – acht Jobs je Push, mit unterschiedlichen Flutter-Versionen.
- **Abnahme:** Nur noch ein Lauf der Gesamtsuite je Push; Laufzeit der Pipeline dokumentiert.
- **Beleg:** `.github/workflows/ci.yml`, `.github/workflows/test-matrix.yml`.

---

### Welle 4 · Architektur und Wartbarkeit
Der Code bleibt beherrschbar, Fehler werden sichtbar, die Doku stimmt.

#### ARC-01 Spielzustand aus der Shell lösen (Soll, Aufwand L)
- **Anforderung:** Der Zustand einer Partie (Tag, Takt, Sprung-Zusammenfassung, Meldungs-Feed, Team-Änderungen, Akademie, Beratungs-Caches, offene Dialoge) lebt in einer eigenen Klasse (z. B. `SpielSitzung` als `ChangeNotifier`) mit `toJson`/`fromJson`. Die Shell zeichnet nur. Umbau schrittweise, beginnend mit den Feldern aus SPS-02 und BUG-01.
- **Warum:** `_SpielShellState` hat rund 74 private Felder, verteilt über die Hauptdatei und neun `part`-Dateien mit Erweiterungen auf den State, zusammen über 7.300 Zeilen. Spiellogik (Sprünge, Takt, Personal, Investitionen) steckt in der Oberfläche. Daraus folgen Lücken im Spielstand (SPS-02), nie geleerte Listen (BUG-01) und schwer testbare Abläufe.
- **Abnahme:** Unit-Tests der `SpielSitzung` ohne Widget-Baum; Anzahl privater Felder im State halbiert; Rundreise-Test aus SPS-02 nutzt `SpielSitzung.toJson`.
- **Beleg:** `lib/spiel/spiel_shell.dart` und `lib/spiel/spiel_shell_teil_*.dart`.

#### ARC-02 Schichtregel Kern → Oberfläche als Test (Soll, Aufwand S)
- **Anforderung:** Ein Architekturtest stellt sicher: Dateien unter `lib/core/` importieren weder `lib/ui/`, `lib/render/`, `lib/spiel/` noch `package:flutter` (Ausnahmen begründet in einer Liste). `barrierefreiheit.dart` und `feedback_kanal.dart` wandern aus dem Kern oder in die Ausnahmeliste.
- **Warum:** Auf `5a74fd7` ist der Kern sauber. Die laufenden Änderungen zu Review 9 lassen aber fünf Kern-Dateien `../ui/format.dart` importieren (`abschluss.dart`, `berater.dart`, `buchung_kette.dart`, `geldfluss.dart`, `wissenscheck.dart`). Damit hängt die headless-testbare Engine an der Oberflächenschicht. Der Formatierer gehört in den Kern oder in eine gemeinsame Schicht.
- **Abnahme:** Architekturtest grün; `format.dart` liegt in einer Schicht, die der Kern importieren darf.
- **Beleg:** `lib/core/barrierefreiheit.dart`, `lib/core/feedback_kanal.dart` (importieren Flutter); Arbeitsstand: `lib/core/abschluss.dart:23` u. a.

#### ARC-03 Doppelte Namen und Altlasten bereinigen (Kann, Aufwand S)
- **Anforderung:**
  - Klassennamen sind im Paket eindeutig.
  - Platzhalter-Implementierungen ohne Wirkung werden entfernt oder umgesetzt (siehe FUN-01).
  - Dateien über 1.500 Zeilen werden nach Verantwortung geteilt (z. B. `economy.dart` nach Buchung, Tagesablauf, Bewertung).
- **Warum:**
  - **Doppelte Namen:** Es gibt zwei Klassen `SpeicherImSpeicher` mit unterschiedlichen Schnittstellen (`spielstand.dart`, `spiel_dynamik.dart`) und zwei `ZahlTicker` (`juice_skin.dart`, Kit). Die Fußzeile muss eine davon per `hide` ausblenden.
  - **Große Dateien:** `economy.dart` hat 2.253 Zeilen, fünf weitere Dateien über 1.400.
- **Abnahme:** Analyse-Skript meldet keine doppelten öffentlichen Klassennamen; keine Datei in `lib/` über 1.500 Zeilen.
- **Beleg:** `lib/core/spielstand.dart:1189`, `lib/core/spiel_dynamik.dart:213`, `lib/render/juice_skin.dart:14`, `lib/ui/komponenten/zahl_ticker.dart:29`, `lib/core/economy.dart`.

#### ARC-04 Fehler sichtbar machen, ohne die App zu verlieren (Soll, Aufwand S)
- **Anforderung:** `main.dart` setzt `FlutterError.onError`, `PlatformDispatcher.instance.onError` und `ErrorWidget.builder`. Unerwartete Fehler zeigen eine freundliche Karte („Etwas ist schiefgelaufen – Spielstand ist gesichert“) statt einer grauen Fläche. Die letzten 50 Fehler landen in einem lokalen Protokoll, das Tester über die Über-Seite kopieren können.
- **Warum:** `main.dart` ist eine Zeile (`runApp`). Im Release-Build erscheint bei einer Ausnahme im Aufbau eine graue Fläche, und niemand erfährt, was passiert ist. Tester-Rückmeldungen (wie der Screenshot zu BUG-01) lassen sich so kaum nachvollziehen.
- **Abnahme:** Widget-Test: ein absichtlich werfendes Widget zeigt die Fehlerkarte; das Protokoll enthält den Eintrag.
- **Beleg:** `lib/main.dart`.

#### PERF-03 Dauerläufer drosseln (Kann, Aufwand S)
- **Anforderung:** Leerlauf-Animationen und Timer laufen nur, solange ihr Bereich sichtbar ist (`TickerMode`, Sichtbarkeit), und halten die Einstellung „Bewegung reduzieren“ ein. Die Puls-Abfrage des Auto-Takts läuft nur bei aktivem Takt.
- **Warum:** Im Büro laufen zwei sich wiederholende Leerlauf-Controller (flache und isometrische Szene), dazu die Insolvenz-Pulsation und ein 100-ms-Timer. Ob sie beim Wechsel in andere Bereiche anhalten, ist nicht abgesichert; dauernde Neuzeichnungen kosten Akku.
- **Abnahme:** Widget-Test: nach Wechsel in „Finanzen“ läuft kein Ticker des Büros; Profil-Lauf zeigt im Leerlauf keine dauernden Frames.
- **Beleg:** `lib/render/buero_ansicht.dart:60-67`, `lib/render/buero_szene_iso.dart:969-988`, `lib/spiel/spiel_shell_teil_zustand.dart:286`.

#### DOK-01 README beschreibt das echte Produkt (Soll, Aufwand S)
- **Anforderung:** Das README beschreibt, was die App heute ist und kann: Spielprinzip, Akademie, Architektur mit `lib/core`, `lib/render`, `lib/spiel`, `lib/ui`, die festgelegte Flutter-Version, Rundgang, Simulationswerkzeuge und Release. Geplante Funktionen stehen getrennt unter „Roadmap“.
- **Warum:** Das README verspricht, echte GitHub-Repositories per REST-API abzufragen, und nennt Flame als Grafikbasis. Im Code gibt es weder einen GitHub-Zugriff noch Flame. Die Architekturübersicht kennt nur `core` und `render`, das Vorschaubild fehlt (Review 9 GFX-11).
- **Abnahme:** Jede Aussage im README lässt sich im Code oder per Befehl nachvollziehen.
- **Beleg:** `README.md` (Abschnitte „Projekt-Vision“, „Architekturübersicht“, „Architektur-Hinweise“).

#### DOK-02 CHANGELOG und Review-Status nachführen (Kann, Aufwand S)
- **Anforderung:** Das CHANGELOG bekommt einen Abschnitt „Unreleased“ mit den Reviews 6 bis 10. Jede Review-Datei führt ihren Erledigt-Zähler mit; ein Commit „Review N / ID“ hakt die ID ab. Verweise auf Pfade stimmen.
- **Warum:**
  - Das CHANGELOG endet bei 0.3.0 vom 13. Oktober und nennt `lib/ui/kit/`, das es nicht gibt (heute `lib/ui/komponenten/`).
  - Review 7 und 8 stehen bei „0 von N erledigt“, obwohl ihre Anforderungen committet sind.
  - Ohne Status ist nicht erkennbar, was offen ist.
- **Abnahme:** CHANGELOG mit „Unreleased“; Zähler in Review 8 und 9 entsprechen den Commits.
- **Beleg:** `CHANGELOG.md`, `docs/CommitCo-Review8-Training.md`.
