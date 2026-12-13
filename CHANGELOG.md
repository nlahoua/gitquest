# Changelog

Alle nennenswerten Änderungen an diesem Projekt werden in dieser Datei dokumentiert.
Format nach [Keep a Changelog](https://keepachangelog.com/de/1.1.0/),
Versionierung nach [Semantic Versioning](https://semver.org/lang/de/).

## [Unreleased]

Umfassende Implementierung aller 22 Anforderungen aus Review 11 (Wellen 1–4), der 14 Verknüpfungs-Anforderungen aus Review 12, der 30 Anforderungen aus Review 10 und der 37 UI/UX-Anforderungen aus Review 9.

### Added
- **Review 11 & Review 12 (Deep Review & Verknüpfungen, Wellen 1–4):**
  - `BAU-06`: Einheitliches `dart format` (Flutter `3.47.7` / Dart `3.13.5`) über alle Dateien in `lib/`, `test/` und `tool/` mit LF-Zeilenenden.
  - `QS-06`: Wiederhergestellter Exploit-Guard (`test/business/qa03_oekonomie_gate_test.dart`): Ein passiver Spieler, der ausschließlich Rätsel löst, gewinnt in 0 % der Fälle.
  - `QS-07`: Abgeglichene Statuszähler über Review 9, 10, 11 und 12.
  - `UX-13`: Responsives Akademie-Kartenlayout ohne Silbenumbruch im Titel; Rundgang-Variante `gross` (130 % Schrift) läuft ohne Überlauf durch.
  - `UX-14`: Schlanke Kopfzeile ohne Text-Quetschung (`FittedBox` entfernt), Reichweiten-Anzeige auf `> 90 Tage` gedeckelt und `Toast`-Positionierung mit dynamischem Sicherheitsabstand über Navigation und Fußzeile.
  - `SPS-04`: Vollständig verdrahteter Meta-Loop (`MetaLoop`): Sterne schreiben Punkte gut, Freischaltungen werden im `SpielerProfil` persistiert, und Upgrades (`startkapital-plus`, `kein-altbug`) wirken bei neuen Partien.
  - `ZUG-04`, `TXT-03`, `TXT-04`: Helles Farbschema (`FarbenHell`) für den System-Light-Mode, vollständige Umlaute in allen sichtbaren Texten und konsistente `€`-Währungsformatierung.
  - `BAL-06`, `BAL-07`, `BAL-08`: Echte Balance-Zielbänder (`planend` 70–90 %, `geübt` ≥ +10 Prozentpunkte vor `planend`), gedeckelter Verzug (Ø ≤ 15 Tage, max. +50 % der geplanten Periode als Siegbedingung) und gedrosselte Hürdenfrequenz (max. 2 je 10-Tage-Sprint).
  - `INH-03`, `INH-04`: Ausführbare Verifikation aller 75 Aufgaben der neuen Formate (`testauswahl`, `wertVerfolgen`, `luecke`, `ordnen`) in `tool/pruefe_raetsel.dart` (inkl. Korrektur von `TST-08` und `TST-12`) sowie echte Lernbreiten-Messung über den tatsächlichen Spiel-Auswahlpfad (`naechstesRaetselFuerTag`, ≥ 9 von 18 Themen in 90 Tagen).
  - `SPS-05`, `SPS-06`: Atomares Speichern mit Backup-Rückfall (`.bak`) für `DateiSpielstand`, `SpielerProfil` und `DateiRekordSpeicher` sowie Übernahme von `fixkostenNachlass` und `beantworteteEntscheidungen` bei Spielstand-Wiederaufnahme.
  - `ARC-05`, `ARC-06`, `ARC-07`: `SpielSitzung` als zentrale Zustandsquelle in `SpielShell`, vollständiger Verzicht auf `FLUTTER_TEST`-Weichen im Produktivcode (`lib/`) und Aufteilung aller Dateien > 1.500 Zeilen (`architektur_erreichbarkeit_test.dart`).
  - `BAU-07`, `BAU-08`, `QS-08`, `QS-09`, `DOK-03`: Harte Release-Signaturprüfung (`apksigner verify`), `flutter --version`-Nachweis und Windows-Job in der CI, stabiler `SIC-01`-Test unter Windows, Rundgang bis zum echten Projektabschluss in allen 4 Varianten sowie aktualisierte Dokumentation (`README.md`, `docs/datenschutz.md`, `pubspec.yaml`).
- **Review 10 Welle 1 (Blocker: Fortschritt, Stabilität, Toolchain):**
  - `SPS-01`: Dauerhafte Spielerdaten (Spielstand, Profile, Rekorde) im App-Support-Verzeichnis (`filesDir`/Application Support) mit atomarem Schreibvorgang und automatischer Migration aus dem System-Temp.
  - `SPS-02`: Vollständige Spielstand-Serialisierung aller spielbeeinflussenden Zustände (Team-Aufstockungen/Entlassungen, Akademie-Lernpfad, Startteam) mit Rundreise-Test.
  - `SPS-03`: Persistentes `SpielerProfil` für partienübergreifende Freischaltungen, Akademie-Stände und Einstellungen (`EinstellungImProfil`).
  - `QS-01`: 100 % grüne Testsuite über alle Unit-, Widget- und Business-Tests.
  - `BAU-01`: Feste Flutter-Toolchain (`3.47.7` / Dart `3.13.5`) über alle CI-Workflows und Dokumente.
  - `BAU-02`: Einheitliche Versionsquelle aus `pubspec.yaml` für App, Release-Artifacts und CI.
  - `PERF-01`: Asynchrone Isolate-Simulation für Monte-Carlo-Beratungen (`compute`), Caching und Platzhalter gegen UI-Jank.
  - `PERF-02`: Auto-Takt pausiert sofort bei App-Lebenszykluswechsel in den Hintergrund (`paused`, `inactive`, `hidden`).
  - `FUN-01`: Bereinigung inaktiver Dummy-Schalter und Anbindung echter Profildaten.
  - `BUG-01` & `BUG-02`: Behebung des Meldungsfeed-Überlaufs mit Begrenzung sowie Korrektur der Menü-Rückkehr-Navigation.
- **Review 10 Welle 2 (Spielbalance und Lerninhalte):**
  - `BAL-01`: Neue Simulationsprofile (`plantManchmal`, `waehltRiskant`) mit 20–60 % Siegquote; Median-Gewinnkapital auf maximal das Dreifache des Ziels gedeckelt; automatisiertes Business-Gate (`bal01_balance_gate_test.dart`).
  - `BAL-02`: Messbarer Vorteil für aktives Lernen und Üben im Spielverlauf.
  - `BAL-03`: Dynamische, lagespezifische Beratung basierend auf aktuellem Tag, Kasse, Qualität und Optionen.
  - `BAL-04`: Hohe Themenabdeckung (≥ 50 % der 18 Lernthemen in 90 Tagen) im Lern-Gate.
  - `BAL-05`: Abklingzeit (10 Tage) und mindestens 3 Textvarianten je Hürdenart zur Vermeidung repetitiver Ereignisse.
  - `INH-01`: Automatisiertes Testwerkzeug `tool/pruefe_raetsel.dart` zur dynamischen Verifikation aller Code-Rätsel; Korrektur von CR-003 und CR-015.
  - `INH-02`: Integration aller 5 Aufgabenformate in den Story-Review-Pool mit je mindestens 15 Aufgaben über 3 Stufen.
- **Review 10 Welle 3 (Release, Plattform und Absicherung):**
  - `BAU-03`: Play-Store-konforme Release-Signatur mit Upload-Keystore-Secret, Android App Bundle (`.aab`) Erstellung und `docs/datenschutz.md` für Data-Safety-Deklarationen.
  - `BAU-04`: Repo-Hygiene: `.gitignore` für JVM-Logs (`hs_err_pid*.log`, `replay_pid*.log`), Bereinigung von generierten iOS-Dateien, Gradle-Speicheroptimierung (`-Xmx4G`).
  - `BAU-05`: SIL Open Font License (OFL 1.1) in `assets/fonts/OFL.txt`, Registrierung via `LicenseRegistry.addLicense` und Verlinkung von `showLicensePage` auf der Über-Seite.
  - `SIC-01`: Härtung des Berater-Netzwerkzugriffs (256 KB Maximalgröße für Antwort-Payloads, Timeout für gesamten Stream, automatische Redaktion von Tokens und Headern in Fehlermeldungen).
  - `QS-02`: Trennung von Golden-Tests mittels `@Tags(['golden'])` und Ausschluss in `dart_test.yaml` für zuverlässige lokale Testläufe.
  - `QS-03`: Robuste Testausführung mit Keys (`Key('testfall-$i')`, `Key('raetsel-option-$i')`), `tester.ensureVisible` bei modalen Bottom-Sheets und plattformunabhängige Pfadnormalisierung.
  - `QS-04`: Deduplizierung von CI-Workflows und Eliminierung redundanter Gesamt-Testläufe.
- **Review 10 Welle 4 (Architektur und Wartbarkeit):**
  - `ARC-01`: Entkopplung des Spielzustands in die headless testbare `SpielSitzung` (`ChangeNotifier`) mit vollständiger `toJson`/`fromJson`-Serialisierung.
  - `ARC-02`: Strikte Schichtentrennung: `lib/core/format.dart` ohne UI-Abhängigkeiten; Architekturtest sichert ab, dass `lib/core/` keine UI-Pakete importiert.
  - `ARC-03`: Bereinigung redundanter Klassennamen (`DynamikSpeicherImSpeicher` in `spiel_dynamik.dart`, Entfernung von totem `ZahlTicker` in `juice_skin.dart`).
  - `ARC-04`: Zentrales Fehlerprotokoll mit 50-Elemente-Ringpuffer, freundliche `FehlerKarteWidget` bei Flutter- und Plattform-Fehlern, Ein-Klick-Kopierfunktion auf der Über-Seite.
  - `PERF-03`: Drosselung von Leerlauf-Animationen und Respektierung der Barrierefreiheits-Einstellung `bewegungReduzieren` im Büro.
  - `DOK-01`: Neufassung der `README.md` zur exakten Dokumentation des aktuellen Entwicklungsstands, der Architektur und der Toolchain.
  - `DOK-02`: Aktualisierung des Changelogs und Nachführung der Review-Fortschrittszähler.
- **Reviews 6 bis 8 (Ökonomie, Simulation & Akademie):**
  - Monte-Carlo 100k Isolate-Berechnungen, Ausbau der Akademie mit 5 interaktiven Aufgabenformaten, Profil-Simulationen und Cashflow-Modellierung.

## [0.3.0] - 2026-10-13

Der AAA-UI-Strang (Wellen 1–12) und der Start des Modell-Umbaus
(Review 5). Sichtbares Zeichen: die App zeigt jetzt `0.3.0`.

### Added
- **Design-System (AAA-Wellen 1–3).** `lib/ui/tokens/` mit Farb-,
  Abstands-, Radius- und Typo-Tokens; zentrale Haptik (`HaptikMuster`);
  Einstellung „Bewegung reduzieren" (`bewegungReduzieren`,
  `bewegungDauer()` ≤ 150 ms). 368 Farb-Literale und 263 `fontSize`-Literale
  auf Tokens migriert.
- **Game-UI-Kit (Welle 4–5).** 13 Komponenten in `lib/ui/komponenten/`, in 24
  Ansichten gerendert.
- **Isometrische Büro-Bühne (Welle 6).** Räume, Figuren-Silhouetten,
  Boden-Schatten, Rauten-Raster.
- **Fünf inszenierte Momente (Welle 7)** und **Partikel/Kamera/Haptik (Welle 8)**.
- **Figuren-Zustandsmaschine auf acht Zustände (Welle 12, AAA-SZN-02).**
  Anwesend, belastet, abwesend, erschöpft, im Gespräch, feiernd, neu, gehend —
  jeder aus echten Spieldaten abgeleitet; Silhouetten mit Gesichtern
  (Kopfhaltung, Mundlinie, Augen) im ISO-Stil, deterministisch.
- **Lernziel-Katalog (LRN-01, Review 5).** `lib/core/lernziele.dart` mit 14
  Lernzielen; jedes verknüpft mit Mechanik, Situation, Kennzahl und
  Prüffrage. Test `test/unit/lernziele_test.dart` erzwingt die Verknüpfung.
- **Modell-Dokumentation (TEC-02).** `docs/oekonomie/modell.md` beschreibt
  Kreislauf, Buchungsarten (je `LedgerArt`), Kennzahlen, Größenordnungen und
  Modellgrenzen.
- **Review-5-Plan (TEC-04).** `docs/product/WIP-review5-modell.md` und
  `docs/product/issues-review5.md`.

### Changed
- **Golden-Bilder (Wellen 10/12).** 158 Goldens (vorher 42); nach Welle 12
  wurden 16 Büro-/ISO-Bilder neu eingefroren.

### Tests
- 963 Unit-Tests, alle Business-Gates (b9/b10/b12) grün, 158 Goldens.

## [0.2.0] - 2026-10-10

Der Stand seit 0.1.2 (rund 120 Commits). Version und Commit zeigt jetzt die
App selbst unter „Über / Version".

### Added
- **Team-Regeln spielbar (SD-01).** Die drei Regeln (Merge, Bug, Review)
  wirken TAEGLICH in `closeDay` und sind in der Kopfzeile sichtbar und
  umschaltbar; eine Aenderung gilt ab dem naechsten Tag und wird im
  Hauptbuch gebucht.
- **Analyse-Bereich (AN-01).** Ein eigener Bereich zeigt ALLE zwoelf Graphen
  aus `dynamik.dart` in drei Gruppen (Geld, Arbeit, Entscheidungen) — aus
  dem Menue UND aus dem Spiel erreichbar, mit „Was zeigt das?" je Graph.
- **„Über" zeigt Version UND Commit (AV-05).** Der Commit wird per
  `--dart-define=GIT_COMMIT=<sha>` eingebettet (offline-fest, mit
  Platzhalter).

### Fixed
- **„Scope kürzen" ehrlich (SD-08).** Die Insolvenz-Rettung streicht jetzt
  die niedrigst priorisierten offenen Stories, senkt die laufenden Fixkosten
  dauerhaft und bucht die Wirkung als echten Betrag; der Verzug wird bei 0
  gedeckelt. Nach der Rettung ist die Firma mindestens 5 Tage zahlungsfaehig.
- **Lesbarkeit auf dem Handy (UI-05).** Keine Schrift unter 11 pt mehr in
  den Ansichten; Tipp-Ziele mindestens 44×44 pt.

### Added (seit 0.1.2, zusammenfassend)
- Spielende-Fix: jede Partie endet garantiert, mit ehrlicher Rettung.
- Neues Hauptmenue und Branding (Splash, Markenfarben, Kacheln).
- Teamwahl und Team-/Vertrags-Module.
- KI-Achse (Verstaerker/Ersatz) samt Reifung und Analyse-Karte.
- Monte-Carlo-Simulationsmodus.
- Business-Plan-Start (gefuehrter Einstieg).
- Menue-Dialog-Fix (Fortsetzen/Abschluss oeffnen wirklich).

## [Unreleased]

### Fixed
- **#120 tool/messung_*.dart: 146 × avoid_print — flutter analyze im CI rot.**
  Die 14 Mess-Skripte unter `tool/` tragen jetzt
  `// ignore_for_file: avoid_print` (es sind Konsolen-Werkzeuge); die
  verbleibenden Lints in `tool/`, `lib/` und `test/` sind bereinigt.
  `flutter analyze` meldet 0 Probleme (vorher 185).
- **#117 Tech-Debt-Zins war rund 12-mal zu hoch (Monats- statt Tagessatz).**
  `closeDay()` rechnet den als Jahreszins dokumentierten `techDebtZins`
  jetzt durch 365 (vorher 30). Die Vorab-Zinsbuchung beim Entstehen der
  Schuld (`/12`) ist entfernt — sie liess den ersten Monat doppelt zahlen.
- **#118 Verzugsdeckel griff bei ~100 % statt 50 % der geplanten Periode.**
  Der Deckel bezieht sich jetzt auf die GEPLANTE Periode
  (`projektTage − releaseVerzug`), nicht auf die mitwachsende. Die im UI
  gezeigten Huerden sind dieselben wie die gebuchten.
- **#119 Ausgelassene Zeremonie buchte Geld als Einnahme.**
  Gebucht wird nur noch das Feuerloeschen (−0,4 × Kosten) als Ausgabe;
  die Ersparnis ist eine eigene Kennzahl (`EngineState.zeremonienErsparnis`)
  und erscheint nicht mehr als Umsatz im Abschluss-Report.

### Added
- **#114 Projektende mit Abschluss.** Am Projektende oeffnet sich der
  Abschluss-Report (Ergebnis, Deckung, Verzug, groesster Kostenblock,
  Lehren) samt Beratung (`LokalerBerater` als Standard, `LlmBerater` nur
  mit konfigurierter URL/Token). Ein Zahnrad in der Kopfzeile oeffnet die
  Einstellungen. `abschluss.dart`, `berater.dart`, `settings_skin.dart`
  und `token_speicher.dart` sind damit aus dem Spiel erreichbar.
- **Architekturtest** `test/unit/architektur_erreichbarkeit_test.dart`:
  jede Datei unter `lib/` muss von `lib/main.dart` aus ueber den
  Import-Graphen erreichbar sein — sonst nur mit Begruendung in der
  Ausnahmeliste. Verhindert das Muster "gebaut, getestet, nicht erreichbar".

### In Arbeit (noch NICHT im Spiel)
- **#115 Auftrag, Vertrag, Team, Kapazitaet, Zulassung.** Die Module sind
  gebaut und getestet, aber bewusst noch nicht eingebunden:
  - `team.dart`/`vertrag.dart` rechnen eigene Personalkosten. Die Engine
    bucht `tagesFixkosten` (Miete + Gehaelter) als Summe — beides zusammen
    wuerde Gehaelter doppelt buchen. Die Einbindung braucht zuerst die
    Aufteilung Miete/Gehaelter und die Schwierigkeits-Stufen (#105).
  - `kunde.dart`/`kapazitaet.dart` brauchen verhandelbare Meilensteine im
    Spielverlauf; `zulassung.dart` braucht Item-IDs in den Events (die
    tragen heute nur Titel).
  Die offenen Module stehen mit Begruendung in der Ausnahmeliste des
  Architekturtests.

## [0.1.2] - 2026-09-26

### Fixed
- **Der Start-Knopf "Los geht's" tat nichts** — in keiner Kombination.
  Ursache: `onStart` bekam den Kontext von `CommitCoApp`, also ein Widget
  OBERHALB des Navigators. `Navigator.of()` warf daraufhin
  "does not include a Navigator", der Klick verpuffte ohne sichtbare
  Reaktion. `lib/main.dart` nutzt jetzt einen `Builder`, der einen Kontext
  INNERHALB der `MaterialApp` liefert.

### Added
- Zwei End-to-End-Regressionstests: Klick auf "Los geht's" muss die
  SpielShell oeffnen (Schnellstart und "Firma einrichten"). Die bisherigen
  Widget-Tests prueften nur, DASS `onStart` aufgerufen wird — nicht, ob
  danach wirklich der Spielbildschirm erscheint. Genau diese Luecke liess
  den Fehler durch 101 gruene Tests rutschen.

## [0.1.1] - 2026-09-26

### Added
- Testpyramide: 101 Tests in vier Ebenen (Unit, Widget, Layout, Golden).
- Paralleler CI-Lauf (`.github/workflows/test-matrix.yml`) mit fuenf Jobs:
  Unit, Widget, Layout, Golden, Gesamt-Ampel.
- Golden-Tests: acht visuelle Referenzbilder der Ansichten
  (`test/golden/goldens/`). CI meldet damit automatisch, wenn eine Aenderung
  das Aussehen bricht. Referenzbilder sind auf Linux erzeugt.
- `docs/TEST-CHECKLISTE.md` — strukturierter Handytest fuer echte Geraete.

### Fixed
- **Layout-Ueberlauf in der Werkzeug-Tab-Leiste** (bis 156 px auf Handybreite).
  Die Tabs lagen in einer starren Zeile; sie sind jetzt waagerecht scrollbar.
  Betraf alle sechs Prozessphasen-Skins.
- **Layout-Ueberlauf in der Stimmungszeile** der Buero-Ansicht (283 px).
  Der Text bricht jetzt um (`Expanded`).
- **Kopfzeile:** ein langer Firmenname wird gekuerzt, statt die Kennzahlen
  rechts aus dem Bild zu draengen.

### Changed
- Version auf 0.1.1 angehoben (Bugfix-Release, PATCH).
- Undokumentiertes Engine-Verhalten durch Tests festgehalten:
  Release-Bonus rechnet mit der Reputation VOR der Erhoehung; der Mini-PR-Reset
  stellt Stufe 1 wieder her; die Einnahmeformel nutzt den Qualitaetsstand vor
  dem Merge.

### Known Issues
- `demoTag` ist 1-basiert, der Tageszaehler startet bei 0. Deshalb wirkt der
  erste Klick auf "Naechster Tag" folgenlos. Siehe Test
  `test/widget/spiel_shell_test.dart`.

## [0.1.0] - 2026-09-26

### Added
- Wirtschafts-Engine (`lib/core/economy.dart`) mit 10 Ereignistypen, Hauptbuch
  und Anti-Gaming-Regel (degressiver Mini-PR-Deckel).
- Firmenzustand (`lib/core/firma.dart`) — BER-01, Team-Stimmung abgeleitet statt personenbezogen.
- Prozessmodell (`lib/core/prozess.dart`) — 6 Phasen, 3 Werkzeug-Stile.
- Repo-Signal-Abstraktion (`lib/core/repo_signal.dart`) — Diff-Größe S/M/L.
- Startauswahl mit Defaults (`lib/render/start_auswahl.dart`) — Schnellstart oder eigene Firma.
- Büro-Ansicht (`lib/render/buero_ansicht.dart`).
- Sechs Werkzeug-Skins (`lib/render/tool_skin.dart`, `lib/render/tool_skin_2.dart`).
- Style-Switching: Klassisch / Boards & Pipelines / Repo-nativ über einem Kern.
- Web-Vorschau (`web_preview/index.html`).
- Android-Plattform (`android/`) — App-ID `de.commitco.gitquest`.
- Erste Release-APK, auf echtem Gerät installiert und gestartet.

### Known Limitations
- Keine echte Git-Anbindung (Repo-Signale werden simuliert, kein Webhook-Server).
- Kein Spielstand über die Sitzung hinaus.
- Signierung mit Debug-Schlüssel, nicht Play-Store-fähig.
