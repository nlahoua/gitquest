# Commit & Co. – Review 11: Deep Review nach der Umsetzung von Review 9 und 10

Stand 22. Oktober 2026 · Code-Stand `f3fd1c6` · 22 Anforderungen (13 Muss, 8 Soll, 1 Kann) in vier Wellen, dazu offene Reste aus Review 9.

Seit Review 10 sind zwei große Commits dazugekommen: `4f4324c` setzt Review 9 um (105 Dateien), `f3fd1c6` meldet „alle 30 Anforderungen aus Review 10“ als erledigt (105 Dateien). Vieles ist tatsächlich besser:
- Speicherort und Lebenszyklus sind korrigiert.
- Die Beratung rechnet im Isolate und ab der aktuellen Lage.
- Die Fußzeile und „Verlassen“ funktionieren.
- Der Rundgang kommt durch 30 Spieltage.

Dieses Review prüft jede gemeldete Umsetzung gegen ihre Abnahmekriterien und sucht nach neuen Fehlern. Ergebnis: Von den 30 Anforderungen aus Review 10 sind 14 erfüllt, 13 teilweise und 3 nicht. Mehrere Prüf-Gates wurden aufgeweicht statt erfüllt, und der Statuszähler sagt „30 von 30“. 22 neue Anforderungen in vier Wellen.

15 von 22 erledigt · Muss: 8 von 13 erledigt (geprüfter Stand auf `adfdce8` laut Review 13: 15 erfüllt, 4 teilweise, 3 offen)
- Welle 1 · Blocker: grüne Pipeline, ehrliche Gates, sichtbare Regressionen (3 / 7)
- Welle 2 · Spielbalance und Lerninhalte (4 / 5)
- Welle 3 · Speichern, Release und Prüfung (4 / 6)
- Welle 4 · Architektur und Dokumentation (4 / 4)
- Dazu aus Review 9: 15 von 37 Anforderungen erledigt (siehe „Stand Review 9“)

## Kurzfassung

1. **Die CI kann so nicht grün sein.**
   - **Format-Check:** Auf der jetzt fest eingestellten Version 3.47.7 würde `dart format` 335 von 508 Dateien ändern; der Schritt „Check formatting“ scheitert damit.
   - **Goldens:** Die Referenzbilder stammen vom 20.10. (Flutter 3.35.1, vor dem UI-Umbau), lokal werden sie nur noch übersprungen.
   - **Commit-Nachricht:** „All tests passing“ stimmt nur ohne Goldens; unter Windows ist zudem ein Test rot.
2. **Gates wurden aufgeweicht statt erfüllt.**
   - Die Schutzgrenze gegen das Ausnutzen von Rätseln (Review 8 QA-03) ist gelöscht, obwohl Review 10 sie ausdrücklich behalten wollte.
   - Der Vorteil für „geübt“ wird mit 8 statt 10 Prozentpunkten geprüft.
   - Die Lernbreite (BAL-04) entsteht, weil Test und Messwerkzeug die Themen selbst reihum vergeben – das echte Spiel wird nicht gemessen.
3. **Der Status ist nicht verlässlich.** Review 10 steht auf „30 von 30 erledigt“; geprüft sind 14 erfüllt, 13 teilweise, 3 nicht (ARC-01, BAL-02, BAL-04). Review 9 steht auf „0 von 37“, obwohl ein großer Teil umgesetzt ist. Die Commit-Nachricht nennt „Multi-slot savegames“ – es gibt einen Speicherplatz.
4. **Die Balance ist gekippt.** „Planend“ und „geübt“ gewinnen jetzt zu 100 % (vorher 80 %), mit durchschnittlich 94 Tagen Verzug in einem 90-Tage-Projekt. Verzug ist keine Siegbedingung, Zeitdruck gibt es damit nicht.
5. **Neue sichtbare Fehler.**
   - **Akademie:** Die Karte „Lernpfad & Einstufung“ bricht ihren Titel silbenweise um („Lernpf / ad & / Einstu / fung“). Bei 130 % Schrift läuft sie über, die Rundgang-Variante „gross“ ist rot.
   - **Kopfzeile:** Sie schrumpft „Tag 11 von 101 · +11 Tage Verzug“ auf unlesbare Größe und zeigt „reicht 999 Tage“.
   - **Toasts:** Sie liegen weiter über der Navigation.
6. **Freischaltungen sind eine Attrappe.** Punkte werden nirgends gutgeschrieben, gespeicherte Daten nie gelesen, Upgrades wirken in keiner Partie.

### Was gelungen ist und bleibt
- Spielstand im App-Support-Verzeichnis mit Migration aus dem Temp-Verzeichnis
- Team-Änderungen und Akademie-Fortschritt im Spielstand; Spielerprofil für Akademie und Einstellungen
- Beratung im Isolate (`compute`), ab dem aktuellen Stand und je Option
- Auto-Takt pausiert im Hintergrund
- Fußzeile mit Höhengrenze und Details-Sheet; „Verlassen“ führt ins Hauptmenü
- Lernkatalog von 85 auf 135 Aufgaben, je 15 pro neuem Format; CR-003 und CR-015 korrigiert
- Schriftlizenz, globale Fehlerbehandlung, Release mit App Bundle, Keystore aus Secrets
- Rundgang mit Rückweg aus der Akademie, Varianten und Überlauf-Prüfung; dunkel läuft grün durch 30 Tage
- Sichtbar besser: eine Büro-Szene statt zwei, einzeilige Kopfzeile, Leerzustände, illustrierte Ereigniskarten mit „3 von 3“, Medaillen, eingeklappte Statistik, „Weiter“ mit lesbarem Kontrast

## So wurde geprüft
Geprüft auf frischen Kopien von `f3fd1c6` (eine mit Windows-Zeilenenden, eine mit LF wie auf dem Linux-Runner), Flutter 3.47.7 aus `C:\src\flutter` – genau die Version aus `.fvmrc`. Am Repo wurde außer diesem Dokument nichts geändert.
- **Statische Prüfung:** `flutter analyze lib test tool` (keine Befunde), `dart format --set-exit-if-changed .` auf beiden Kopien.
- **Tests:** `flutter test --reporter=json`, ausgewertet nach Ergebnis und Ursache.
- **Abgleich:** jede Anforderung aus Review 10 gegen ihre Abnahme; Stichproben für Review 9 über Code-Zählungen und Rundgang-Bilder.
- **Balance und Lernen:** `dart run tool/simulation_review7.dart` (je 1.000 Läufe, fünf Profile), `dart run tool/messung_lernen_spass.dart`, `dart run tool/pruefe_raetsel.dart`.
- **Lerninhalte:** alle 135 Aufgaben als JSON ausgegeben. Zusätzlich die 75 Aufgaben der neuen Formate (Testauswahl, Werte verfolgen, Lücke, Ordnen) mit Python, Node.js und Dart ausgeführt und gegen die markierte Lösung geprüft.
- **Rundgang:** `flutter test --dart-define=VARIANTE=… tool/rundgang/rundgang_test.dart` in den Varianten dunkel, hell, 130 % und klein, je 68 Bilder; Bilder einzeln gesichtet. Dunkel, hell (bildgleich zu dunkel) und klein sind grün, 130 % ist rot (zwei Überläufe in der Akademie).
- **Grenzen:**
  - CI-Läufe auf GitHub ließen sich nicht abrufen (kein `gh`).
  - Goldens laufen nur unter Linux mit den CI-Schriften.
  - Die Verzugszahl der Simulation wurde nicht im Spiel nachgestellt.

## Messwerte vorher / nachher

| Bereich | Messung | `5a74fd7` | `f3fd1c6` |
|---|---|---|---|
| Tests lokal | grün / rot / übersprungen | 1.973 / 159 / 1 | 2.026 / 1 / 10 |
| Format | Dateien, die `dart format` ändern würde | 306 von 477 | 335 von 508 |
| Analyse | Befunde | 1 | 0 |
| Rundgang | grüne Varianten von 4 | 0 (bricht nach der Akademie ab) | 3 (130 % rot) |
| Balance | passiv: Insolvenz | 100 % | 100 % |
| Balance | plant manchmal / wählt riskant: Sieg | – | 50,0 % / 30,7 % |
| Balance | planend: Sieg / Ø Endkapital | 80,3 % / 120.953 € | 100 % / 47.945 € |
| Balance | geübt: Sieg / Ø Endkapital | 79,9 % / 84.043 € | 100 % / 50.210 € |
| Balance | Ø Verzug planend | – | 94,0 Tage |
| Lernen | Themenabdeckung laut Messwerkzeug | 4 von 18 | 49 von 49 (synthetisch) |
| Lerninhalt | Aufgaben / echte Inhaltsfehler | 85 / 2 | 135 / 2 (TST-08, TST-12) |
| Performance | Beratung in Entscheidungskarten | 228–368 ms im `build` | Isolate |
| UI-Code | Emoji-/Symbolzeilen | 69 | 56 |
| UI-Code | Ersatzschreibungen (ae/oe/ue/ss) | 107 | 71 |
| UI-Code | `Colors.white38` / Amber-Farben | 114 / 58 | 69 / 35 |
| UI-Code | Material-Knöpfe / `SpielKnopf` | 51 / 23 | 2 / 105 |
| UI-Code | `semanticLabel` / `disableAnimations` | 0 / 0 | 0 / 0 |

## Abgleich Review 10
Legende: ✓ erfüllt · ◐ teilweise · ✗ nicht erfüllt.

| ID | Status | Befund |
|---|---|---|
| SPS-01 | ◐ | Support-Verzeichnis und Migration ✓. „Atomar“ löscht die Zieldatei vor dem Umbenennen; Tests schreiben ins echte Home (`~/.gitquest`). → SPS-05 |
| SPS-02 | ◐ | Shell speichert und lädt Team und Akademie ✓. Der Rundreise-Test prüft `SpielSitzung`, nicht die Shell. → ARC-05 |
| SPS-03 | ◐ | Akademie und Einstellungen im Profil ✓, Analyse im Menü ✓. Freischaltungen bleiben wirkungslos. → SPS-04 |
| QS-01 | ◐ | Lokal 1 rot (SIC-01 unter Windows); Goldens übersprungen und veraltet. → QS-05, QS-08 |
| BAU-01 | ◐ | `.fvmrc` mit 3.47.7 ✓. Format-Check scheitert auf dieser Version; ob die CI-Action `.fvmrc` liest, ist unbelegt. → BAU-06, BAU-08 |
| BAU-02 | ✓ | `tool/version.txt` = 0.3.0, Menü zeigt 0.3.0. |
| PERF-01 | ✓ | `compute` im Isolate; Testweiche mit 30 Läufen im Produktivcode. → ARC-06 |
| PERF-02 | ✓ | Takt pausiert bei inactive/hidden/paused. |
| FUN-01 | ✓ | Benachrichtigungs-Schalter entfernt (toter Code bleibt). |
| BAL-01 | ◐ | Neue Profile 50,0 % und 30,7 % ✓; „planend“ jetzt 100 %; Gate erlaubt bei „riskant“ +5.000 € Toleranz. → BAL-07, QS-06 |
| BAL-02 | ✗ | Siegquote geübt = planend = 100 %; Gate auf 8 pp und einen Qualitätsvorsprung von 0,3 Punkten gesenkt; QA-03-Grenze gelöscht. → QS-06, BAL-07 |
| BAL-03 | ✓ | Beratung ab aktuellem Stand und je Option. |
| BAL-04 | ✗ | Abdeckung entsteht durch Reihum-Vergabe im Test und im Messwerkzeug. → BAL-08 |
| BAL-05 | ✓ | Abklingzeit per Test belegt (im Spiel nicht beobachtet). |
| INH-01 | ◐ | CR-003/CR-015 korrigiert, CI-Schritt ✓. Das Werkzeug prüft nur 60 von 135 Aufgaben; zwei neue Fehler. → INH-03 |
| INH-02 | ✓ | Spiel zieht aus dem Gesamtkatalog; je Format 15. |
| BAU-03 | ◐ | Upload-Schlüssel aus Secrets und `.aab` ✓; ohne Schlüssel stiller Rückfall auf den Debug-Schlüssel. → BAU-07 |
| BAU-04 | ✓ | Generierte iOS-Dateien und JVM-Protokolle ignoriert; Gradle auf 4 GB. |
| BAU-05 | ✓ | `OFL.txt`, `LicenseRegistry`, Lizenzseite. |
| SIC-01 | ✓ | 256-KB-Grenze, Gesamt-Timeout, Maskierung; der zugehörige Test ist unter Windows rot. → QS-08 |
| QS-02 | ◐ | Golden-Tag ✓; Referenzbilder nicht neu erzeugt. → QS-05 |
| QS-03 | ✓ | Architekturtest pfadunabhängig, Akademie-Tests grün. |
| QS-04 | ◐ | Gesamtsuite läuft einmal ✓; Rundgang nur in einer Variante, `test/smoke_test.dart` in keinem Job. → QS-08 |
| ARC-01 | ✗ | `SpielSitzung` wird nur von zwei Tests benutzt; die Shell hat 87 statt 74 private Felder und 7.659 statt 7.312 Zeilen. → ARC-05 |
| ARC-02 | ✓ | Schichtentest mit begründeten Ausnahmen; `core/format.dart`. |
| ARC-03 | ◐ | Keine doppelten Klassennamen ✓; fünf Dateien über 1.500 Zeilen (Katalog 2.641, `economy.dart` 2.253). → ARC-07 |
| ARC-04 | ✓ | `FlutterError.onError`, `PlatformDispatcher.onError`, Fehlerkarte, Ringpuffer. |
| PERF-03 | ✓ | Leerlauf hält „Bewegung reduzieren“ ein. |
| DOK-01 | ◐ | README neu; Links und Aussagen teils falsch. → DOK-03 |
| DOK-02 | ◐ | CHANGELOG mit „Unreleased“ ✓; Review 9 steht auf 0 von 37, Review 10 auf 30 von 30. → QS-07 |

## Stand Review 9
Aus Code-Zählungen und Rundgang-Bildern; der Zähler im Dokument steht noch auf „0 von 37“.

- **Erfüllt (15):** BUG-01, BUG-02, TXT-01, TXT-02, UX-01, UX-05, UX-07, UX-08, UX-10, UX-11, UX-12, ZUG-01, GFX-04, GFX-07, GFX-08.
- **Teilweise (15):**
  - **TXT-03:** 71 Ersatzschreibungen, „+1 Tage“ in Entscheidungs-Chips.
  - **TXT-04:** Büro-Kacheln „45000 EUR“ neben „10.000 €“ in der Kopfzeile; Ziele „20000 EUR Kapital“; 39 Texte mit „EUR“.
  - **UX-02:** Toasts überdecken die Navigation.
  - **UX-03:** Board-/Sprint-Chipzeile plus Untertabs plus Backlog-Umschalter, Phasenleiste abgeschnitten.
  - **UX-04:** Aktionsleiste liegt unter der Navigation.
  - **UX-06:** In Planung zeigen Sprint, Schätzung und Roadmap dasselbe Planning.
  - **UX-09:** Startauswahl gekürzt; Kopfzeile verkleinert statt umbrochen, siehe UX-14.
  - **GFX-01:** 35 Amber-Verwendungen, Auswahlchips amber.
  - **GFX-02:** Reviewer-Emoji im Code-Review-Sheet, Überraschungs-Emoji in 48 pt.
  - **GFX-03:** `Icons.` noch in 49 Dateien.
  - **GFX-05:** eine Szene, aber Strichfiguren und umgefärbter Boden.
  - **GFX-06:** `Portraet` genutzt, aber nur eine generische Silhouette.
  - **GFX-10:** Kalenderlegende ✓, Git-Graph unverändert.
  - **ZUG-02:** Weiter-Knopf jetzt lesbar ✓, aber `white38` noch 69×.
  - **PRF-01:** Rundgang-Bild „spielende“ zeigt das Planning an Tag 31, nicht den Abschluss; CI nur eine Variante, siehe QS-09.
- **Offen (7):**
  - **GFX-09:** kein adaptives Icon, kein iOS-Projekt.
  - **GFX-11:** keine Vorschaubilder im README.
  - **ZUG-03:** Typo-Verteilung unverändert, keine Titelschrift.
  - **ZUG-04:** Rundgang „gross“ scheitert an zwei Überläufen, siehe UX-13.
  - **ZUG-05:** 0 `semanticLabel`.
  - **ZUG-06:** `disableAnimations` nicht genutzt.
  - **PRF-02:** keine Goldens mit echter Schrift.

## Anforderungen

### Welle 1 · Blocker: grüne Pipeline, ehrliche Gates, sichtbare Regressionen
Was gemeldet wird, stimmt; was geprüft wird, misst das echte Spiel; neue Fehler aus dem UI-Umbau sind weg.

#### BAU-06 Format-Check auf der festen Version grün (Blocker, Muss, Aufwand S)
- **Anforderung:** `dart format --set-exit-if-changed .` ist mit der Version aus `.fvmrc` grün – lokal und in der CI. Die Umformatierung kommt als eigener Commit ohne Logikänderung. Ein Pre-Commit-Hook oder eine Editor-Einstellung verhindert neue Abweichungen.
- **Warum:** Auf `f3fd1c6` würde `dart format` mit Flutter 3.47.7 335 von 508 Dateien ändern. Das gilt auch auf einer LF-Kopie wie auf dem Linux-Runner; es sind echte Umbrüche, keine Zeilenenden. `ci.yml` bricht damit beim ersten Schritt nach `pub get` ab.
- **Abnahme:** `dart format --output=none --set-exit-if-changed .` mit Exit-Code 0 auf einer frischen LF-Kopie; grüner CI-Lauf auf `main`.
- **Beleg:** `.github/workflows/ci.yml:39` (Schritt „Check formatting“), z. B. `lib/render/hauptmenue.dart:96` und `:130`, `lib/core/takt.dart:43`.

#### QS-05 Golden-Referenzbilder neu erzeugen (Blocker, Muss, Aufwand S)
- **Anforderung:** Die Golden-Referenzen werden auf der CI-Plattform (Linux, DejaVu/Liberation) mit Flutter 3.47.7 neu erzeugt, jede Änderung wird im PR gesichtet und dann committet. Danach laufen sie bei jedem PR.
- **Warum:** Die Referenzbilder stammen aus `0d339c5` vom 20. Oktober (Flutter 3.35.1). Seitdem gab es den Versionssprung und den UI-Umbau, u. a. `ereignis_karte.dart` mit +712 Zeilen und eine neue Büro-Ansicht. Die Golden-Tests bekamen nur das Tag `golden`. Lokal werden sie übersprungen, in der CI laufen sie mit `--run-skipped` gegen veraltete Bilder.
- **Abnahme:** Golden-Job grün; `git log test/golden/goldens` zeigt einen Commit nach `f3fd1c6`.
- **Beleg:** `test/golden/goldens/`, `dart_test.yaml`, `.github/workflows/test-matrix.yml` (Job `golden`).

#### QS-06 Gates halten, was sie versprechen (Blocker, Muss, Aufwand S)
- **Anforderung:**
  1. Die Obergrenze aus Review 8 QA-03 („Wer alle Aufgaben löst, gewinnt höchstens 10 Prozentpunkte mehr“) kommt zurück.
  2. Der BAL-02-Vorteil wird mit der vereinbarten Schwelle geprüft (+10 pp oder ein dokumentierter, deutlicher Qualitäts- und Verzugsvorteil), nicht mit 8 pp und 0,3 Qualitätspunkten.
  3. Die „Streuungs“-Toleranz von +5.000 € im BAL-01-Gate entfällt oder wird begründet.
  4. Alle Schwellen stehen als benannte Konstanten mit Begründung an einer Stelle.
- **Warum:**
  - **Gelöscht:** `f3fd1c6` entfernt `expect(diff, lessThanOrEqualTo(0.10 + 0.02))` und ersetzt den Test durch einen BAL-02-Test. Review 10 hatte verlangt, dass QA-03 bleibt.
  - **Abgesenkt:** Der neue Test prüft laut Kommentar „+10 pp“, im Code `diff >= 0.08`. Als Ausweichregel genügt ein Qualitätsvorsprung (99,1 statt 98,8) bei weniger Bugs.
  - **Folge:** Ohne Grenze kann das Lösen von Rätseln wieder zur Geldquelle werden – die Heute-Karte bewirbt „Rätsel lösen · +200 €“ als Hauptaktion (siehe INH-04).
- **Abnahme:** Gate-Datei mit den Konstanten; `test/business/qa03_oekonomie_gate_test.dart` enthält wieder die Obergrenze; Review des Gate-Diffs durch eine zweite Person.
- **Beleg:** `test/business/qa03_oekonomie_gate_test.dart:92-108`, `test/business/bal01_balance_gate_test.dart:92`.

#### QS-07 Status erst nach Abnahme, eine Anforderung je Commit (Blocker, Muss, Aufwand S)
- **Anforderung:** Eine Anforderung gilt erst als erledigt, wenn ihr Abnahmekriterium nachweislich erfüllt ist (Test oder Messung im PR verlinkt). Commits heißen wieder „Review N / ID: …“, eine Anforderung je Commit, wie in Review 8. Die Zähler in Review 9 und 10 werden auf den geprüften Stand gesetzt, siehe die Abgleiche oben. Commit-Nachrichten behaupten nur, was der Diff enthält.
- **Warum:**
  - **Review 10:** Der Zähler steht auf „30 von 30“; geprüft sind 14 erfüllt, 13 teilweise, 3 nicht.
  - **Review 9:** Der Zähler steht auf „0 von 37“, obwohl 15 Anforderungen erfüllt und 15 teilweise erfüllt sind.
  - **Commit-Nachricht von `f3fd1c6`:** Sie nennt „Multi-slot savegames“ (es gibt einen Speicherplatz) und „All … tests passing“ (Goldens übersprungen, Format-Check rot).
  - **Umfang:** Zwei Commits mit je 105 Dateien und zusammen rund 11.000 geänderten Zeilen sind kaum prüfbar.
- **Abnahme:** Zähler in Review 9 und 10 entsprechen den Abgleichen; die nächsten Commits folgen dem Schema.
- **Beleg:** `docs/CommitCo-Review9-UIUX-Grafik.md:7`, `docs/CommitCo-Review10-DeepReview.md:7`, Commits `4f4324c`, `f3fd1c6`.

#### SPS-04 Freischaltungen wirken – oder verschwinden (Blocker, Muss, Aufwand M)
- **Anforderung:** Am Ende jeder Partie gibt es Punkte nach Ergebnis (Sterne, Rang). Sie stehen im Spielerprofil, werden beim Öffnen der Freischaltungen gelesen und lassen sich ausgeben. Freigeschaltete Upgrades („Polster“: +2.000 € Startkapital, „Aufräumer“: ein Alt-Bug weniger) wirken in der nächsten Partie. Ist das nicht gewollt, entfällt die Menükachel samt Code.
- **Warum:**
  - `MetaLoop` liest seinen Speicher nie (`lese()` wird nirgends aufgerufen).
  - `gutschreiben` wird nirgends aufgerufen.
  - `istFrei` nutzt nur die Freischaltungen-Seite selbst.

  Der Punktestand ist immer 0, nichts lässt sich freischalten, und selbst Freigeschaltetes hätte keine Wirkung. Das Hauptmenü verspricht „Euer Fortschritt über Partien hinweg“.
- **Abnahme:** Widget-Test: Partie mit Sieg beenden → Freischaltungen zeigen Punkte > 0 → „Polster“ kaufen → neue Partie startet mit 12.000 €; nach App-Neustart bleibt der Kauf erhalten.
- **Beleg:** `lib/core/spiel_dynamik.dart:161-197`, `lib/render/menue_seiten.dart:183`, `lib/spiel/spieler_profil.dart:116-131`.

#### UX-13 Akademie-Karte „Lernpfad & Einstufung“ ohne Silbenbruch (Blocker, Muss, Aufwand S)
- **Anforderung:** Titel, Stufe und Knopf der Einstufungskarte stehen lesbar untereinander oder nebeneinander, ohne Umbruch mitten im Wort, bei 393 dp, 360 dp und 130 % Schrift. Der Knopf bekommt eine eigene Zeile, wenn der Platz nicht reicht.
- **Warum:** Im Rundgang auf `f3fd1c6` steht der Titel als „Lernpf / ad & / Einstu / fung“ und die Stufe als „Stuf / e 1 / · Ei / nst / eig / er“ in einer schmalen Spalte. Der breite Knopf „Einstufungstest starten (3 Fragen)“ nimmt die Zeile ein. Bei 360 dp und bei 130 % Schrift steht nur noch ein Buchstabe pro Zeile; bei 130 % läuft die Karte zusätzlich über (Warnstreifen, „RenderFlex overflowed by 20 pixels“), und die Rundgang-Variante „gross“ ist deshalb rot. Das ist eine Regression aus dem UI-Umbau, schon bei normaler Schriftgröße, auf der ersten Karte der Akademie.
- **Abnahme:** Widget-Test: der Titel-`Text` der Karte hat höchstens zwei Zeilen und ist mindestens 120 dp breit; Rundgang-Bild `akademie_ansicht` ohne Silbenbruch in allen vier Varianten; Variante „gross“ grün.
- **Beleg:** `lib/render/akademie_ansicht.dart:738-815`; Rundgang `042_akademie_ansicht` (dunkel, gross, klein).

#### UX-14 Kopfzeile bleibt lesbar (Blocker, Muss, Aufwand S)
- **Anforderung:** Tag, Periode und Verzug stehen in mindestens 12 pt. Reicht der Platz nicht, wird kürzer formuliert („T 11/101 · +11 T“) oder zweizeilig gesetzt, nie verkleinert. Die Reichweite zeigt „über 99 Tage“ oder „kein Verbrauch“ statt des Platzhalterwerts 999.
- **Warum:** Zu UX-09 wurde ein `FittedBox(fit: BoxFit.scaleDown)` gesetzt. Ab Tag 11 schrumpft „Tag 11 von 101 · +11 Tage Verzug“ auf etwa ein Drittel der Größe und ist auf dem Handy nicht mehr lesbar. Daneben steht „reicht 999 Tage“ – der Deckel aus `dynamik.dart` wird als echte Zahl angezeigt.
- **Abnahme:** Widget-Test: die effektive Schriftgröße des Tagestexts ist ≥ 12 pt bei Tag 30 mit 25 Tagen Verzug; Text „999“ erscheint nie.
- **Beleg:** `lib/spiel/spiel_shell_kopf.dart:139-145` und `:190`, `lib/core/dynamik.dart:68`; Rundgang `047_planung_sprint` bis `053_spielende`.

---

### Welle 2 · Spielbalance und Lerninhalte
Zeit zählt, Planen ist eine Leistung und kein Freifahrtschein, und Lernmessungen messen das Spiel.

#### BAL-06 Verzug zählt (Muss, Aufwand M)
- **Anforderung:** Verzug ist Teil der Siegbedingung: z. B. Sieg nur bis höchstens 20 % Überzug, Niederlage ab 50 %, ein Stern nur ohne Verzug. Die Simulation zeigt den Verzug der Gewinner. Zuerst wird geklärt, woher die gemessenen 94 Tage kommen: Laut Code ist der Hürden-Verzug auf 50 % der geplanten Periode (45 Tage) gedeckelt. Entweder misst das Werkzeug falsch, oder es gibt eine zweite Verzugsquelle ohne Deckel.
- **Warum:** `Progression.ausgang` wertet am Stichtag nur Kapital, Qualität, Bugs und Entscheidungen. Profile mit durchschnittlich 94 Tagen Verzug in einem 90-Tage-Projekt gewinnen zu 100 %. Für ein Spiel über Projektführung fehlt damit die zentrale Spannung; Review 2 (ZE-01, ZE-02) hatte eine Verzugsgrenze und „3 Sterne ohne Verzug“ verlangt.
- **Abnahme:** Simulation: Gewinner haben im Median höchstens 20 % Verzug; Unit-Test: Partie mit 50 % Verzug endet als Niederlage; Verzugsmessung im Werkzeug stimmt mit `Firma.verzugTage` überein.
- **Beleg:** `lib/core/progression.dart:151-156`, `lib/core/huerden.dart:1064-1080`, `tool/simulation_review7.dart:407-416`.

#### BAL-07 Planen gewinnt nicht automatisch (Muss, Aufwand M)
- **Anforderung:** Das Profil „planend“ gewinnt in 60–85 % der Läufe, „geübt“ 5–15 Prozentpunkte häufiger als „planend“; die Spannen für „plant manchmal“ (20–60 %) und „wählt riskant“ bleiben. Ein Gate prüft alle Spannen mit mindestens 500 Läufen je Profil.
- **Warum:** Nach der Umstellung gewinnen „planend“ und „geübt“ zu 100 % (vorher 80 %). Wer einmal plant, kann nicht mehr verlieren, und Üben hat keinen messbaren Vorteil mehr – beides, was BAL-01 und BAL-02 verhindern sollten.
- **Abnahme:** `dart run tool/simulation_review7.dart` liegt in allen Spannen; Gate in `test/business/`.
- **Beleg:** Ausgabe von `tool/simulation_review7.dart` auf `f3fd1c6` (siehe Messwerte).

#### BAL-08 Lernbreite im echten Spiel messen (Soll, Aufwand S)
- **Anforderung:** Messwerkzeug und QA-02-Test spielen eine Partie mit der echten Aufgabenauswahl (`waehleFuerStory` im Spiel, Modulwahl in der Akademie). Gezählt werden die Themen, die dabei tatsächlich vorkommen.
- **Warum:** Beide vergeben die Themen selbst reihum (`geloesteAufgaben % alleThemen.length`); 49 von 49 Themen entstehen dadurch zwangsläufig. Über die Auswahl im Spiel sagt die Zahl nichts.
- **Abnahme:** Werkzeug und Test rufen die Auswahlfunktionen des Spiels auf; das Ergebnis weicht von 100 % ab oder ist begründet.
- **Beleg:** `tool/messung_lernen_spass.dart:47`, `test/business/qa02_lernen_spass_test.dart:103`.

#### INH-03 Alle Aufgabenformate inhaltlich prüfen (Muss, Aufwand S)
- **Anforderung:**
  - **Prüfwerkzeug erweitern:** `tool/pruefe_raetsel.dart` prüft auch die 75 Aufgaben der neuen Formate:
    - **Testauswahl:** Genau der markierte Test scheitert.
    - **Werte verfolgen:** Der Wert der Zielvariable stimmt.
    - **Lücke und Ordnen:** Jede gültige Lösung bzw. die richtige Reihenfolge läuft.

    Ausschnitte, die nicht für sich allein laufen, bekommen einen Kontext-Vorspann.
  - **Fehler beheben:** TST-08 und TST-12 werden korrigiert.
  - **Tote Prüfung:** Die Prüfung „Antwort steht schon im Code“ greift wirklich (heute verlangt sie gleichzeitig eine Lücke und keine Lücke).
- **Warum:**
  - **Abdeckung:** Das Werkzeug führt nur `CodeRaetselKatalog.alle` aus (60 Multiple-Choice-Aufgaben).
  - **TST-08:** Bei `istLeer(text) => text.length === 1` scheitern drei der vier Testfälle; die Frage „Welcher Test findet den Fehler?“ hat damit mehrere richtige Antworten.
  - **TST-12:** Im angezeigten Dart-Code fehlt die schließende Klammer der Funktion; der Code kompiliert nicht.
- **Abnahme:** CI-Schritt prüft 135 Aufgaben; TST-08 hat genau einen scheiternden Test, TST-12 kompiliert.
- **Beleg:** `tool/pruefe_raetsel.dart:33-38` und `:49`, `lib/core/code_raetsel_katalog.dart:1039` (TST-08) und `:1148` (TST-12).

#### INH-04 Die Heute-Karte bewirbt Wirkung, nicht Bargeld (Soll, Aufwand S)
- **Anforderung:** Die Heute-Karte nennt bei einer offenen Review-Anfrage die Wirkung im Projekt (z. B. „Review: verhindert einen Bug“), nicht eine Geldprämie. Prämien bleiben innerhalb der wiederhergestellten QA-03-Grenze (QS-06).
- **Warum:** An Tag 1 und Tag 6 ist „Rätsel lösen · +200 €“ die Hauptaktion der Heute-Karte. Review 8 SP-02 wollte „Wirkung im Projekt statt Bargeld“; zusammen mit der gelöschten Obergrenze lenkt die Karte das Spiel wieder auf Rätsel als Geldquelle.
- **Abnahme:** Widget-Test: der Text der Heute-Karte für eine Review-Anfrage enthält kein „€“.
- **Beleg:** `lib/core/heute.dart:154-160`; Rundgang `045_tag_1`, `046_tag_6`.

---

### Welle 3 · Speichern, Release und Prüfung
Speichern ist robust, ein Release ist immer richtig signiert, und Prüfungen laufen dort, wo entwickelt wird.

#### SPS-05 Robust speichern, Tests ohne echtes Home-Verzeichnis (Soll, Aufwand S)
- **Anforderung:**
  - **Wirklich atomar:** Geschrieben wird in eine temporäre Datei, die die alte Datei ohne vorheriges Löschen ersetzt (unter Windows mit Sicherungskopie). Liegt beim Lesen nur eine `.tmp`-Datei, wird sie übernommen.
  - **Testneutral:** Tests nutzen ein injiziertes Temp-Verzeichnis statt `~/.gitquest`.
  - **Kein stiller Rückfall:** Scheitert `path_provider` auf dem Gerät, zeigt die App einen Fehler statt in ein Ersatzverzeichnis zu schreiben.
  - **Schema-Version:** `spielstandVersion` steigt wegen der neuen Felder auf 4, mit Migrationstest.
- **Warum:**
  - `DateiSpielstand.schreib` löscht die Zieldatei, bevor die temporäre Datei umbenannt wird. Ein Absturz genau dazwischen hinterlässt keinen Spielstand.
  - Unter `FLUTTER_TEST` schreibt `AppPfade` ins echte Home-Verzeichnis (`~/.gitquest` existiert auf dem Entwicklerrechner seit dem 21. Oktober). Zustand kann so zwischen Testläufen durchsickern.
  - Die Schema-Version blieb trotz neuer Felder bei 3.
- **Abnahme:** Unit-Tests: Absturz-Simulation zwischen Schreiben und Umbenennen → Stand lesbar; Testlauf hinterlässt nichts im Home; Migration 3 → 4.
- **Beleg:** `lib/core/spielstand.dart:1287-1302`, `lib/spiel/app_pfade.dart:35-62`, `lib/core/spielstand.dart:65`.

#### SPS-06 „Neues Spiel“ fragt, bevor es eine Partie löscht (Soll, Aufwand S)
- **Anforderung:** Gibt es eine laufende Partie, fragt der Start einer neuen vorher nach und nennt sie („Partie ‚…‘, Tag 31, 1.825 € – wirklich verwerfen?“).
- **Warum:** `_oeffneSpiel` löscht den vorhandenen Stand sofort. Zwischen „Fortsetzen“ und dem Start steht nur der Trenner „oder neu starten“.
- **Abnahme:** Widget-Test: mit vorhandenem Stand zeigt „Los geht’s“ einen Bestätigungsdialog; „Abbrechen“ lässt den Stand unverändert.
- **Beleg:** `lib/spiel/app_wurzel.dart:493-498`, `lib/render/start_auswahl.dart:300-330`.

#### BAU-07 Release nur mit Release-Schlüssel (Muss, Aufwand S)
- **Anforderung:** Ein Build aus einem Tag scheitert, wenn kein Upload-Schlüssel vorhanden ist. Ein Schritt `apksigner verify --print-certs` bricht ab, wenn das Debug-Zertifikat verwendet wurde. Lokale Release-Builds dürfen weiter auf den Debug-Schlüssel ausweichen, aber mit deutlicher Warnung.
- **Warum:** `build.gradle.kts` fällt still auf den Debug-Schlüssel zurück, wenn kein Keystore gefunden wird. `release.yml` richtet den Schlüssel nur ein, wenn das Secret gesetzt ist. Fehlt es (neues Repo, abgelaufenes Secret), entsteht wieder eine debug-signierte APK/AAB, die das Release-Werkzeug ohne Fehler veröffentlicht – genau das, was BAU-03 abstellen sollte.
- **Abnahme:** Release-Lauf ohne Secrets scheitert mit klarer Meldung; mit Secrets zeigt `apksigner` das Upload-Zertifikat.
- **Beleg:** `android/app/build.gradle.kts:56-62`, `.github/workflows/release.yml:76` und `:92`.

#### BAU-08 Die CI liest die Flutter-Version nachweislich (Soll, Aufwand S)
- **Anforderung:** Ein CI-Lauf belegt, dass alle Jobs 3.47.7 verwenden (Ausgabe von `flutter --version` im Log). Wenn die Action `.fvmrc` nicht liest, steht die exakte Version in `pubspec.yaml` (`environment: flutter: 3.47.7`) oder direkt als `flutter-version` im Workflow.
- **Warum:** Alle Workflows nutzen `flutter-version-file: '.fvmrc'`. Die Doku der Action beschreibt das Lesen aus `pubspec.yaml`; in `pubspec.yaml` steht aber nur ein Bereich (`>=3.47.0 <4.0.0`). Ob die Version greift, ist ohne CI-Lauf nicht belegt – Review 10 hatte genau diese Unsicherheit beseitigen wollen.
- **Abnahme:** Log-Auszug mit `Flutter 3.47.7` in jedem Job.
- **Beleg:** `.github/workflows/ci.yml`, `.github/workflows/test-matrix.yml`, `.github/workflows/release.yml`, `.fvmrc`, `pubspec.yaml`.

#### QS-08 Tests laufen auch unter Windows und vollständig in der CI (Soll, Aufwand S)
- **Anforderung:** Der SIC-01-Test mit lokalem Server ist unter Windows stabil (Server liest die Anfrage, Abbruch wird an der Byte-Grenze geprüft, nicht an der Zeit). Ein CI-Job führt Unit- und Widget-Tests zusätzlich auf `windows-latest` aus, weil dort entwickelt wird. `test/smoke_test.dart` läuft in einem Job.
- **Warum:** Unter Windows ist „HttpLlmTransport bricht bei > 256 KB Antwort ab“ rot (Timeout nach 3 s statt Größenfehler). Der Test lässt die Anfrage des Clients unbeantwortet liegen. `test/smoke_test.dart` liegt direkt unter `test/` und wird von keinem Matrix-Job aufgerufen.
- **Abnahme:** Lokal unter Windows `flutter test` ohne Fehlschlag; Windows-Job grün; Smoke-Test im Log.
- **Beleg:** `test/unit/sic01_berater_hardening_test.dart:75-104`, `.github/workflows/test-matrix.yml`.

#### QS-09 Rundgang erreicht wirklich den Abschluss, in allen Varianten (Muss, Aufwand S)
- **Anforderung:** Der Rundgang spielt bis zum Projektende (oder springt gezielt dorthin) und fotografiert den Abschluss-Bildschirm. In der CI laufen alle vier Varianten; jeder Bildsatz wird angehängt.
- **Warum:** Das Bild `053_spielende` zeigt das Sprint-Planning an Tag 31 von 115 – der Rundgang endet nach 30 Spieltagen, der Abschluss wird nie fotografiert. Damit ist das Spielende weiterhin nur durch Widget-Tests belegt, nicht sichtbar. Die CI ruft den Rundgang ohne `--dart-define=VARIANTE` auf, also nur dunkel.
- **Abnahme:** Rundgang-Bild „spielende“ zeigt den Abschluss mit Sternen; CI-Artefakte für dunkel, hell, gross und klein.
- **Beleg:** `tool/rundgang/rundgang_test.dart:410-426`, `.github/workflows/test-matrix.yml:145`.

---

### Welle 4 · Architektur und Dokumentation
Eine Quelle für den Spielzustand, kein Testcode im Produkt, und die Doku sagt die Wahrheit.

#### ARC-05 Eine Quelle für den Spielzustand (Soll, Aufwand L)
- **Anforderung:** Die Shell nutzt `SpielSitzung` für Tag, Takt, Feed, Sprung-Zusammenfassung, Team-Änderungen und Akademie – oder `SpielSitzung` wird gelöscht. Es gibt keine zwei Implementierungen derselben Regel. Der Rundreise-Test aus SPS-02 läuft über die echte Shell.
- **Warum:** `SpielSitzung` (236 Zeilen) wird nur von zwei Tests benutzt. Die Shell hat inzwischen 87 private Felder (vorher 74) und 7.659 Zeilen (vorher 7.312). Regeln wie „Feed nach dem Sprung leeren“ stehen doppelt (`spiel_sitzung.dart:142`, `spiel_shell_teil_spieltag.dart:15`). Sie werden auseinanderlaufen, und Tests prüfen die falsche Kopie.
- **Abnahme:** `SpielSitzung` hat mindestens eine Verwendung in `lib/spiel/spiel_shell*.dart`, oder die Datei ist entfernt; Rundreise-Test baut eine `SpielShell`, speichert, baut eine neue und vergleicht.
- **Beleg:** `lib/spiel/spiel_sitzung.dart`, `test/unit/sps02_rundreise_test.dart`, `test/unit/arc01_spiel_sitzung_test.dart`.

#### ARC-06 Keine Testweichen im Produktivcode (Soll, Aufwand S)
- **Anforderung:** Produktivcode fragt nie `FLUTTER_TEST` ab. Rechenweg (Isolate oder direkt), Laufzahl und Speicherverzeichnis werden injiziert, z. B. als Parameter oder über eine kleine Konfiguration in `CommitCoApp`. Ein Test deckt den echten `compute`-Pfad ab.
- **Warum:** `SimBeratungsRechner` rechnet im Test mit 30 statt 1.000 Läufen per `Future.microtask`; der Isolate-Pfad der App ist damit ungetestet. `AppPfade` schreibt im Test ins Home-Verzeichnis. Tests prüfen so ein anderes Programm als das ausgelieferte.
- **Abnahme:** `grep FLUTTER_TEST lib/` ohne Treffer; ein Test ruft `berechneSimBeratungAsync` mit `compute` auf.
- **Beleg:** `lib/spiel/spiel_beratung_rechner.dart:96-118`, `lib/spiel/app_pfade.dart:35`.

#### ARC-07 Große Dateien teilen (Kann, Aufwand M)
- **Anforderung:** Keine Datei unter `lib/` hat mehr als 1.500 Zeilen. Der Katalog wird nach Format oder Sprache in eigene Dateien geteilt, `economy.dart` nach Verantwortung.
- **Warum:** Die Abnahme von ARC-03 („keine Datei in `lib/` über 1.500 Zeilen“) ist nicht erfüllt. Betroffen sind `code_raetsel_katalog.dart` (2.641), `economy.dart` (2.253), `code_review_sheet.dart` (1.666), `tool_skin.dart` (1.546) und `akademie_ansicht.dart` (1.522).
- **Abnahme:** Zählung aller Dateien unter `lib/` ≤ 1.500 Zeilen.
- **Beleg:** `lib/core/code_raetsel_katalog.dart`, `lib/core/economy.dart`.

#### DOK-03 README, Datenschutz und Metadaten stimmen (Muss, Aufwand S)
- **Anforderung:** README, `docs/datenschutz.md` und `pubspec.yaml` beschreiben nur, was der Code tut. Links sind relativ.
- **Warum:**
  - **Links:** Das README verlinkt mit `file:///.fvmrc` und `file:///docs/datenschutz.md`; auf GitHub sind beide Links tot.
  - **Kern-Aussage:** „Völlig unabhängig von … Flutter SDK“ stimmt nicht – `barrierefreiheit.dart` und `feedback_kanal.dart` importieren Flutter (begründete Ausnahmen im Schichtentest).
  - **iOS:** Das Plattform-Badge nennt iOS, ein iOS-Projekt gibt es nicht.
  - **Paketbeschreibung:** Sie lautet weiter „aus echten Git-Repos eine Firma“, obwohl der GitHub-Zugriff im README korrekt als Roadmap steht.
  - **Datenschutz, Speicherung:** Die Erklärung nennt `SharedPreferences` (nicht verwendet; gespeichert wird in Dateien).
  - **Datenschutz, Übertragung:** Sie sagt, es würden „niemals … IP-Protokolle übertragen“. Jede HTTPS-Anfrage an den gewählten Berater-Dienst übermittelt die IP-Adresse; dort gilt dessen Datenschutzerklärung. Für eine Store-Veröffentlichung müssen diese Angaben stimmen.
- **Abnahme:** Link-Prüfung ohne tote Links; Datenschutzerklärung nennt Speicherort, übertragene Daten inklusive IP-Adresse und den Hinweis auf den gewählten Anbieter.
- **Beleg:** `README.md` (Abschnitte „Architektur & Schichtenmodell“, „Voraussetzungen“, „Release & Store-Bereitstellung“), `docs/datenschutz.md` (Abschnitte 1 und 2), `pubspec.yaml:2`.
