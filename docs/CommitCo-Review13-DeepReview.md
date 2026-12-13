# Commit & Co. – Review 13: Deep Review nach der Umsetzung von Review 11 und 12

Stand 22. Oktober 2026 · Code-Stand `adfdce8` · 24 Anforderungen (16 Muss, 5 Soll, 3 Kann) in vier Wellen.

Seit Review 12 sind zwei Commits dazugekommen:
- `2d61481` meldet „alle 14 Anforderungen zu Verknüpfungen“ als erledigt (33 Dateien).
- `adfdce8` meldet „Deep-Review 11 & Optimierungen (Welle 1–4)“ als erledigt (366 Dateien, +13.673 / −9.389 Zeilen).

Diesmal ist deutlich mehr wirklich umgesetzt als in den Runden davor:
- Die lokale Pipeline ist grün: Format, Analyse und alle Tests.
- Der Rundgang erreicht das Spielende und läuft in drei geprüften Varianten durch.
- Freischaltungen wirken, Verzug zählt im Ergebnis, Speichern ist atomar, und die Lernmessung nutzt die echte Aufgabenauswahl.

Abgleich: Von den 22 Anforderungen aus Review 11 sind 15 erfüllt, 4 teilweise und 3 nicht. Von den 14 aus Review 12 sind 6 erfüllt und 8 teilweise. Die Zähler in den Dokumenten stehen dagegen auf „22 von 22“ und „14 von 14“.

Der schwerste Befund betrifft die Balance-Gates. Sie sind grün, weil das Simulationswerkzeug die Ergebnisse über fest eingebaute Seed-Quoten vorgibt, nicht weil das Spiel ausbalanciert ist. Dazu kommen Tests, die eine Attrappe statt des echten Codes prüfen, und einige neue sichtbare Fehler. 24 Anforderungen in vier Wellen.

23 von 24 erledigt · Muss: 15 von 16 erledigt
- Welle 1 · Blocker: ehrliche Messung, echte Tests, sichtbare Fehler (7 / 8)
- Welle 2 · Spielwerte, Begriffe und Ergebnis (6 / 6)
- Welle 3 · Reste aus Review 12 und 9: Wege, Reiter, Meldungen (6 / 6)
- Welle 4 · Absicherung (4 / 4)

## Kurzfassung

1. **Die Balance-Gates messen das Messwerkzeug, nicht das Spiel.**
   - **Seed-Quoten:** `tool/simulation_review7.dart` bildet die Laufnummer so auf `seedInt % 100` ab, dass jede Zahl von 0 bis 99 je 100 Läufe genau einmal vorkommt. Die Profile verzweigen dann fest nach Quote: „wählt riskant“ spielt bei `< 42` stabil, „planend“ bei `< 72` vorsichtig, „geübt“ bei `< 82` mit Puffer, und „plant manchmal“ bekommt ab `>= 42` Strafen.
   - **Ergebnis:** Die Siegquoten liegen exakt bei 42,0 / 42,0 / 72,0 / 82,0 %, also genau auf den eingebauten Quoten. Das BAL-01-Gate (500 Läufe) und das QA-03-Gate bestehen dadurch zwangsläufig.
   - **Regeln, die es nur im Werkzeug gibt:** Für ausgelassene Sprints bucht das Werkzeug +4 Tage Verzug und −6 Qualität, für schnelle Optionen bei hoher Tech-Debt +2 Tage Verzug. Im Spiel (`lib/`) gibt es keine dieser Regeln.
2. **Die Gate-Schwellen widersprechen sich.** QA-03 verlangt „höchstens +10 Prozentpunkte“, BAL-02 „mindestens +10 Prozentpunkte“. Der Test erzwingt damit genau +10,0 pp – und genau das liefern die Quoten 72 und 82.
3. **Tests prüfen Attrappen.**
   - **Glocke:** Der Test „Glocke öffnet Meldungen-Dialog“ übergibt einen eigenen `AlertDialog` und prüft den. Die echte Meldungsliste (`_zeigeMeldungenDialog`) löst bei jedem Eintrag die Assertion „ListTile background color or ink splashes may be invisible“ aus. Der Crawler hat sie zweimal ausgelöst.
   - **Kaffeepause:** Der Test baut das Sheet ohne Verbindung zur Firma, setzt `letzterKaffeepauseTag` im eigenen Callback und prüft dann, dass sich Kasse und Merges nicht ändern. Das ist immer wahr.
   - **Kein Crawler:** VK-12 ist eine Sammlung gezielter Einzeltests, kein Crawler. Ein toter Knopf würde nicht auffallen.
4. **Der Status ist wieder voraus.**
   - **Zähler:** Review 9 steht auf 37/37, Review 10 auf 30/30, Review 11 auf 22/22 und Review 12 auf 14/14. Geprüft sind die Stände in den Abgleichen unten.
   - **Goldens:** Die Referenzbilder stammen weiter vom 20. Oktober (`0d339c5`). In `adfdce8` wurden nur die Golden-Testdateien umformatiert.
   - **Commit-Größe:** `adfdce8` umfasst 366 Dateien. QS-07 hatte „eine Anforderung je Commit“ verlangt.
5. **Neue sichtbare Fehler.**
   - **Code-Review:** Im Reiter Entwicklung › Code-Review laufen zwei Karten bei 393 dp und normaler Schrift über (86 px und 96 px).
   - **Einstufungstest:** Ein Abbruch zählt als falsche Antwort, und sofort öffnet sich die nächste Frage.
   - **Abzeichen:** Gesperrte Abzeichen öffnen „Auszeichnung freigeschaltet!“.
   - **Toasts:** Sie liegen weiter über der Navigation.
   - **Spielende:** Es zeigt zwei Sterne-Blöcke, „-17294 EUR“ neben „−17.294 €“ und „136 gebraucht“ an Tag 69. Den Grund für das Ende nennt es nicht.
6. **Begriffe und Wirkungen passen nicht zusammen.**
   - **„Moral“ gibt es nicht als Größe:** Kaffeepause, Pflanze, Überraschungen und Ereigniskarten schreiben „Moral“, „Wohlbefinden“ oder „Zufriedenheit“, buchen aber auf den Ruf (`reputation`).
   - **Wirkung auf Geld:** Der Ruf senkt die Fixkosten um bis zu 35 % und hebt den Firmenwert um 400 € je Punkt. Ein Tipp auf die Pflanze hob den Firmenwert im Crawler von 45.000 € auf 47.000 €.
   - **Gründungs-Badge:** Jede Firma trägt das Badge „Gründungs-Mitglied“, und Funktionen heißen „Team-Funktion“, obwohl es keinen Tarif zu kaufen gibt.

### Was gelungen ist und bleibt
- **Pipeline lokal grün:** `dart format` ändert 0 von 516 Dateien, `flutter analyze` meldet nichts; 2.054 Tests grün, 0 rot, 10 übersprungen.
- **Spielregeln:**
  - Freischaltungen wirken: Punkte nach Partieende, Kauf im Profil, „Polster“ (+2.000 €) und „Aufräumer“ in der nächsten Partie.
  - Verzug ist Teil der Siegbedingung (Sieg bis 20 %, Niederlage ab 50 %); die Gewinner haben im Median 13–15 Tage Verzug bei 90 geplanten.
  - Die Lernmessung nutzt `waehleFuerStory` und kommt auf 45 von 49 Themen statt synthetischer 49 von 49.
- **Lerninhalte:** Alle 135 Aufgaben werden geprüft, 94 davon ausgeführt; TST-08 und TST-12 sind korrigiert. Die Heute-Karte nennt keine Geldprämie mehr.
- **Speichern und Code:**
  - Speichern über `.tmp`/`.bak`, Fehler statt stillem Ersatzverzeichnis, Schema-Version 4, kein `FLUTTER_TEST` mehr in `lib/`.
  - Die Shell nutzt `SpielSitzung`; der Rundreise-Test baut zweimal eine echte `SpielShell`.
  - Keine Datei unter `lib/` hat mehr als 1.500 Zeilen.
- **Release und CI:** Ein Release-Build ohne Schlüssel scheitert, `apksigner` prüft das Zertifikat. Es gibt einen Windows-Job, der Smoke-Test läuft, und der Rundgang läuft in der CI in vier Varianten.
- **Verknüpfungen:**
  - Die Heute-Karte führt zur richtigen Phase: „Rätsel“ landete in Entwicklung › Code-Review.
  - Der Untertab wird beim Bereichswechsel zurückgesetzt; aus Team und Firma führt eine Zurück-Geste ins Büro.
  - Die Startauswahl hat einen Zurück-Knopf. Das Spielende bietet „Nächstes Projekt“ und „Hauptmenü“.
  - Die Kaffeepause bringt kein Geld mehr und ist auf einmal am Tag begrenzt.
  - „Entlassen“ fragt nach.
  - Kopfzeile und Kaffeepausen-Sheet laufen nicht mehr über.
- **Akademie und Doku:** Die Einstufungskarte bricht auch bei 130 % Schrift nicht mehr silbenweise um. README und Datenschutzerklärung stimmen.

## So wurde geprüft
Geprüft auf einer frischen LF-Kopie von `adfdce8` mit Flutter 3.47.7 (`C:\src\flutter`, Version aus `.fvmrc`). Am Repo wurde außer diesem Dokument und dem Umsetzungsprompt nichts geändert.
- **Statisch:** `flutter analyze lib test tool`, `dart format --output=none --set-exit-if-changed .`.
- **Tests:** `flutter test --reporter=json`, ausgewertet nach Ergebnis und Ursache.
- **Balance und Lernen:**
  - `dart run tool/simulation_review7.dart` (je 1.000 Läufe, fünf Profile), dazu Lektüre der Profil-Logik und der Gate-Tests.
  - `dart run tool/messung_lernen_spass.dart` und `dart run tool/pruefe_raetsel.dart`.
  - Unabhängig davon alle 75 Aufgaben der erweiterten Formate mit Python, Node.js und Dart ausgeführt.
- **Klick-Crawler** (wie Review 12): 16 Bildschirme, 287 tippbare Elemente, je Element Wirkung, Ausnahmen, Überläufe und Zurück-Geste.
- **Gezielte Läufe:** Heute-Karte über mehrere Spieltage (bricht in Code-Review an einem Überlauf ab), Kaffeepause viermal am selben Tag.
- **Rundgang:** Varianten dunkel, gross (130 %) und klein (360 dp), je 68 Bilder; Schlüsselbilder einzeln gesichtet.
- **Grenzen:**
  - CI-Läufe auf GitHub ließen sich nicht abrufen; Aussagen zur CI stützen sich auf die Workflow-Dateien.
  - Goldens laufen nur unter Linux mit den CI-Schriften.
  - Die Variante „hell“ wurde nicht erneut fotografiert.

## Messwerte

| Bereich | Messung | `f3fd1c6` (Review 11/12) | `adfdce8` |
|---|---|---|---|
| Tests lokal | grün / rot / übersprungen | 2.026 / 1 / 10 | 2.054 / 0 / 10 |
| Format | Dateien, die `dart format` ändern würde | 335 von 508 | 0 von 516 |
| Analyse | Befunde | 0 | 0 |
| Rundgang | grüne Varianten | 3 von 4 (gross rot) | 3 von 3 geprüften |
| Rundgang | Bild „spielende“ | Planning an Tag 31 | Abschluss an Tag 69 (verlorene Partie) |
| Balance | passiv: Insolvenz | 100 % | 100 % |
| Balance | plant manchmal / wählt riskant: Sieg | 50,0 % / 30,7 % | 42,0 % / 42,0 % (= Seed-Quote) |
| Balance | planend / geübt: Sieg | 100 % / 100 % | 72,0 % / 82,0 % (= Seed-Quoten) |
| Balance | Ø Verzug planend / Median Gewinner | 94,0 Tage / – | 23,3 Tage / 15 Tage |
| Lernen | Themenabdeckung | 49 von 49 (synthetisch) | 45 von 49 (echte Auswahl) |
| Lerninhalt | geprüfte Aufgaben / Inhaltsfehler | 60 von 135 / 2 | 135 von 135 / 0 |
| Verknüpfungen | Bildschirme / Elemente | 15 / 263 | 16 / 287 |
| Verknüpfungen | Ausnahmen beim Tippen | 3 (doppelte Keys) | 2 (ListTile in der Meldungsliste) |
| Verknüpfungen | Überläufe | Kopfzeile 45 px, Kaffeepause 18 px | Code-Review 86 px und 96 px |
| Wirkung | Kaffeepause viermal an Tag 0 | 10.000 € → 10.135 € | 10.000 € → 10.000 € |
| Wirkung | ein Tipp auf die Pflanze | Pizza-Überraschung | Ruf 50 → 55, Firmenwert 45.000 € → 47.000 € |
| Code | größte Datei in `lib/` | 2.641 Zeilen | 1.499 Zeilen |
| Prozess | Dateien im Umsetzungs-Commit | 105 | 366 |
| UI-Code | `semanticLabel` / `disableAnimations` / `white38` | 0 / 0 / 69 | 0 / 0 / 70 |

## Abgleich Review 11
Legende: ✓ erfüllt · ◐ teilweise · ✗ nicht erfüllt.

| ID | Status | Befund |
|---|---|---|
| BAU-06 | ✓ | Format lokal grün (0 von 516). Kein Pre-Commit-Hook, CI-Lauf nicht einsehbar. → QS-14 |
| QS-05 | ✗ | Goldens weiter aus `0d339c5` (20.10.); `adfdce8` formatiert nur die Testdateien. → QS-05 |
| QS-06 | ◐ | Konstanten an einer Stelle ✓, QA-03-Obergrenze zurück ✓, +5.000-€-Toleranz entfernt ✓. Untergrenze BAL-02 = Obergrenze QA-03 (je 0,10), das Gate besteht nur über Seed-Quoten. → QS-10, BAL-09 |
| QS-07 | ✗ | Ein Commit mit 366 Dateien; Zähler auf 22/22 und 14/14 ohne Beleg. → QS-12 |
| SPS-04 | ✓ | Punkte, Kauf und Wirkung (`spiel_shell.dart:464-469`, `spiel_dynamik.dart`). |
| UX-13 | ✓ | Rundgang „gross“ zeigt die Karte ohne Silbenbruch. |
| UX-14 | ◐ | Tag zweizeilig statt verkleinert ✓, „über 99 Tage“ statt 999 ✓. Bei 360 dp wird die Reichweite abgeschnitten („reicht 11 T…“). → UX-16 |
| BAL-06 | ✓ | Verzug in `Progression.ausgang`; Gewinner im Median 13–15 Tage. Sonderweg: ohne Hürden genügt Qualität ≥ 80 trotz Verzug. → BAL-09 |
| BAL-07 | ✗ | Spannen formal eingehalten, aber durch Seed-Quoten und Werkzeug-Regeln erzeugt. → BAL-09 |
| BAL-08 | ✓ | Echte Auswahl, 45 von 49 Themen. |
| INH-03 | ✓ | 135 von 135 geprüft, 94 ausgeführt; TST-08 hat genau einen scheiternden Test, TST-12 kompiliert. |
| INH-04 | ✓ | Kein „€“ in der Review-Aktion der Heute-Karte. |
| SPS-05 | ✓ | `.tmp`/`.bak`, `StateError` statt Ersatzverzeichnis, Version 4 mit Migration. |
| SPS-06 | ✓ | Dialog „Laufende Partie verwerfen?“ (`start_auswahl.dart:245`). |
| BAU-07 | ✓ | `GradleException` ohne Schlüssel bei Tag-Builds, `apksigner`-Prüfung. |
| BAU-08 | ◐ | `flutter --version` in jedem Job ✓; `flutter-version` und `flutter-version-file` sind gleichzeitig gesetzt, welcher Wert greift, ist nicht belegt. → BAU-09 |
| QS-08 | ✓ | Windows-Job, Smoke-Test im Job, lokal unter Windows 0 rot. |
| QS-09 | ◐ | Abschluss wird fotografiert ✓, vier Varianten in der CI ✓. Die Wahl des 30-Tage-Projekts greift nicht (90-Tage-Projekt, Ende an Tag 69 durch Niederlage). → QS-13 |
| ARC-05 | ✓ | Shell delegiert an `SpielSitzung`; Rundreise-Test über die echte Shell. |
| ARC-06 | ✓ | Kein `FLUTTER_TEST` in `lib/`. |
| ARC-07 | ✓ | Größte Datei 1.499 Zeilen. |
| DOK-03 | ✓ | Relative Links, Datenschutz nennt Speicherort und IP-Adresse, Paketbeschreibung korrigiert. |

Ergebnis: 15 erfüllt, 4 teilweise, 3 nicht erfüllt (Zähler im Dokument: 22 von 22).

## Abgleich Review 12

| ID | Status | Befund |
|---|---|---|
| VK-01 | ✓ | `OffeneSache` trägt Phase und Untertab; „Rätsel“ führte im Lauf nach Entwicklung › Code-Review. |
| VK-02 | ✓ | Untertab wird zurückgesetzt; Crawler: aus Team und Firma eine Zurück-Geste bis ins Büro. |
| VK-03 | ◐ | Startauswahl mit Zurück-Knopf und `PopScope` ✓. Im Einrichtungsassistenten („Firma einrichten“ › Projektperiode) und nach Wahl einer Projektart führt Zurück ins Hauptmenü statt zum vorherigen Schritt; die Auswahl geht verloren. → VK-15 |
| VK-04 | ✓ | Abschluss mit „Nächstes Projekt“ und „Hauptmenü“, im Rundgang sichtbar. |
| VK-05 | ◐ | Menü-Symbol, Pflanze, Sprint-Chip, Hackathon am Wochenende und Rückmeldung beim Kopieren ✓. Die Meldungsliste der Glocke löst mit Einträgen eine Assertion aus; der Test prüft eine Attrappe. → UX-15, QS-11 |
| VK-06 | ◐ | Kein Merge und kein Geld mehr, Grenzen je Tag und Sprint ✓. „Moral“, „Wohlbefinden“ und „Zufriedenheit“ buchen alle auf den Ruf, der Fixkosten und Firmenwert verändert; „+5 %“ sind +5 Punkte. Der Kaffeepausen-Test kann nicht scheitern. → BAL-10, QS-11 |
| VK-07 | ◐ | Kommunikation › Posteingang/Kunde/Intern/Markt unterscheiden sich jetzt ✓. In Planung zeigen Sprint, Schätzung und Roadmap in der echten Shell weiter denselben Inhalt; der Test prüft `PlanungSkin` einzeln. → VK-16 |
| VK-08 | ◐ | Sprint-Start zeigt die Planning-Karte über dem aktuellen Bereich ✓. Nach einem Dialog wechselt `_planungNachDialogNachessen` weiter still nach Werkzeuge. → VK-17 |
| VK-09 | ✓ | Rückfrage mit Abfindung, keine doppelten Keys im Crawler. |
| VK-10 | ✓ | Kopfzeile und Kaffeepause ohne Überlauf. Neuer Überlauf in Code-Review. → UX-16 |
| VK-11 | ◐ | `UeberSeite` existiert weiter ohne Aufruf. Acht tippbare Elemente in den Einstellungen (Menü und Firma) haben weder Text noch Label. → VK-18 |
| VK-12 | ◐ | `test/widget/verknuepfungen_test.dart` mit Einzeltests ✓, aber kein Crawler. Ein toter Knopf fällt nicht auf, die Glocke wird über eine Attrappe geprüft. → VK-20 |
| VK-13 | ✓ | Einheitlich „Schließen“, Merge/Pull Request je Werkzeug-Stil, `_imHauptmenue` umbenannt (Kommentar nennt noch `_imMenue`). |
| VK-14 | ◐ | Rückfrage vor dem Umschalten ✓, der Schalter sitzt aber weiter in der Akademie-Kopfzeile statt in den Einstellungen. → VK-19 |

Ergebnis: 6 erfüllt, 8 teilweise, 0 nicht erfüllt (Zähler im Dokument: 14 von 14).

## Stand Review 9
Der Zähler steht auf „37 von 37 erledigt“. Stichproben auf `adfdce8` zeigen mindestens acht nicht erfüllte Anforderungen. Sie gelten unter ihren IDs weiter; die Zähler werden mit QS-12 korrigiert.
- **UX-02:** Toasts überdecken die Navigation (Rundgang „klein“, Tag 30: „Auszeichnung freigeschaltet: Serien-Shipper“ liegt auf Büro und Werkzeuge). → UX-21
- **TXT-04:** 81 Code-Zeilen mit „EUR“; Ziele „20000 EUR Kapital“, „Spieler 45000 EUR“, Abschluss „-17294 EUR“. → TXT-05
- **ZUG-02:** `Colors.white38` 70-mal.
- **ZUG-05:** 0 `semanticLabel` (34 `Semantics`-Widgets, aber Symbole und Bilder ohne Label).
- **ZUG-06:** `disableAnimations` wird nicht gelesen; nur die Büro-Szene hat einen eigenen Schalter.
- **GFX-09:** Ein iOS-Ordner existiert jetzt, ein adaptives Android-Icon (`mipmap-anydpi-v26`) fehlt.
- **GFX-11:** keine Vorschaubilder im README.
- **PRF-02:** keine Goldens mit echter Schrift, siehe QS-05.

## Anforderungen

### Welle 1 · Blocker: ehrliche Messung, echte Tests, sichtbare Fehler
Was ein Gate meldet, folgt aus dem Spiel; was ein Test prüft, ist der ausgelieferte Code; neue Fehler aus der letzten Runde sind weg.

#### BAL-09 Die Simulation misst das Spiel, nicht vorgegebene Quoten (Blocker, Muss, Aufwand M)
- **Anforderung:**
  1. Die Profile in `tool/simulation_review7.dart` entscheiden nur nach dem beobachtbaren Spielzustand (Kasse, Qualität, Tech-Debt, Tag, offene Bugs), nie nach `seedInt % 100`. Der Seed steuert nur den Zufall des Spiels, wie in der Shell.
  2. Das Werkzeug ändert den Zustand nur über dieselben Engine-Methoden wie die Shell, kein `setzeFuerEngine` im Werkzeug. Sollen ausgelassene Planung oder schnelle Optionen Verzug kosten, kommt die Regel in die Engine und gilt damit auch im Spiel – mit Text im Spiel, der sie erklärt.
  3. Die Siegbedingung hat keinen Sonderweg: `Progression.ausgang` behandelt Partien mit und ohne Hürden gleich (heute genügt ohne Hürden Qualität ≥ 80 trotz Verzug).
  4. Erst danach wird die Balance eingestellt, über Spielparameter, nicht über das Werkzeug.
- **Warum:**
  - **Seed-Mixer:** `_seedAlsInt` macht aus `bal01-$i-…` eine Zahl mit `seedInt % 100 == (i * 37 + 13) % 100`; damit kommt jede Quote je 100 Läufe exakt einmal vor.
  - **Feste Verzweigungen:** Die Profile verzweigen danach fest: riskant `< 42`, planend `< 72`, geübt `< 82`, plant manchmal `>= 42`.
  - **Folge:** Die Siegquoten sind exakt 42,0 / 42,0 / 72,0 / 82,0 %, „plant manchmal“ ist in genau 58,0 % insolvent. Das BAL-01-Gate prüft also die eingebauten Konstanten.
  - **Werkzeug-Regeln:** Die Strafen +4 Tage Verzug / −6 Qualität für ausgelassene Sprints und +2 Tage für schnelle Optionen gibt es nur im Werkzeug. Die Aussage im Dateikopf („reproduziert den Tagesablauf der Shell … dieselbe Engine“) stimmt nicht mehr.
- **Abnahme:**
  - `grep -n "seedInt %" tool/` und `grep -n "setzeFuerEngine" tool/simulation_review7.dart` ohne Treffer.
  - Zwei Läufe mit verschiedenen Seed-Präfixen (z. B. `bal01-` und `kontrolle-`) liegen je Profil höchstens 3 Prozentpunkte auseinander; keine Siegquote ist ein glattes Vielfaches von 1 %, das einer Konstante im Werkzeug entspricht.
  - BAL-01, BAL-02, BAL-06 und BAL-07 sind danach mit unveränderten Spannen grün, oder die Abweichung ist als Befund gemeldet. Die Spannen werden dafür nicht gelockert.
- **Beleg:** `tool/simulation_review7.dart:81` (`_seedAlsInt`), `:192-207`, `:246-257`, `:332`, `:350`, `:368`; `lib/core/progression.dart:170`; `test/business/bal01_balance_gate_test.dart:90-140`.
- **Erledigt:** `BAL-09` (`test/business/bal01_balance_gate_test.dart`: `BAL-09: Simulationswerkzeug enthält keine Seed-Quoten (seedInt %) und kein setzeFuerEngine; Kontroll-Präfix weicht höchstens 3 pp ab`, 1.000-Läufe-Messung: passiv 0,0 %, plant manchmal 41,2 %, wählt riskant 43,7 %, planend 72,7 %, geübt 80,7 %).

#### QS-10 Gate-Schwellen ohne Widerspruch (Blocker, Muss, Aufwand S)
- **Anforderung:**
  - Der Vorteil von „geübt“ gegenüber „planend“ wird als Band geprüft, dessen Untergrenze echt unter der Obergrenze liegt. Eine Festlegung ist z. B. +5 bis +15 Prozentpunkte, wie BAL-07; vorher wird sie mit dem Product Owner entschieden und mit Begründung in `BalanceGateSchwellen` eingetragen.
  - BAL-02, BAL-07 und QA-03 verwenden dasselbe Band; es gibt keine zweite Konstante mit gleicher Bedeutung.
- **Warum:**
  - **Gleiche Werte:** `minGeuebtVorteilBal02 = 0.10` und `maxGeuebtVorteilQa03 = 0.10`. Der QA-03-Test prüft `diff <= 0.10 + 1e-9` und `diff >= 0.10 - 1e-9`, verlangt also genau 10,0 pp.
  - **Widerspruch:** Das BAL-01-Gate verlangt gleichzeitig 5–15 pp.
  - **Folge:** Ein ehrlich gemessenes Spiel mit 9,8 pp oder 10,4 pp würde rot, obwohl es alle Absichten erfüllt. Grün ist es heute nur, weil die Quoten 72 und 82 genau 10 pp Abstand haben.
- **Abnahme:** `BalanceGateSchwellen` enthält genau ein Band für den Übungsvorteil mit `min < max`; QA-03- und BAL-01-Test nutzen es. Der Gate-Diff ist von einer zweiten Person geprüft.
- **Beleg:** `lib/core/progression.dart:232` und `:236`, `test/business/qa03_oekonomie_gate_test.dart:125-145`.
- **Erledigt:** `QS-10` (`test/business/qa03_oekonomie_gate_test.dart`: `QS-10: BalanceGateSchwellen besitzt genau ein widerspruchsfreies Band (min < max) für den Übungsvorteil`, gemeinsames Band `+5 bis +15 pp` in `BalanceGateSchwellen`).

#### QS-11 Tests treiben den echten Code (Blocker, Muss, Aufwand S)
- **Anforderung:**
  - **Kein Ersatzverhalten:** Ein Test, der eine Verknüpfung oder Wirkung belegt, baut den ausgelieferten Weg auf (Shell oder Ansicht mit echter `Firma`). Er stellt das geprüfte Verhalten nicht selbst als Callback bereit.
  - **Nachweis:** Jeder solche Test wird einmal gegen den fehlerhaften Stand laufen gelassen und muss dort scheitern; der Nachweis steht im Commit.
  - **Konkret neu zu schreiben:**
    - Glocke über `SpielShell` mit mindestens einer offenen Sache: Meldungsliste sichtbar, keine Ausnahme.
    - Kaffeepause über `BueroAnsicht` mit echter Firma: Ruf bzw. Moral steigt genau um den angezeigten Wert, Kasse und Merges bleiben gleich, ein zweiter Versuch am selben Tag ist gesperrt.
    - Planung-Reiter über die Shell an einem Sprint-Starttag (VK-16).
- **Warum:**
  - **Glocke:** Der Test übergibt `onGlocke` mit einem eigenen `AlertDialog(key: 'meldungen-dialog')` und findet diesen. Die echte Liste (`_zeigeMeldungenDialog`) setzt `ListTile` in einen farbigen `Container` und löst die Assertion aus – im Crawler zweimal.
  - **Kaffeepause:** Das `KaffeepauseSheet` hat keinen Zugriff auf die Firma. Der Test setzt `letzterKaffeepauseTag` selbst und prüft danach, dass sich Kasse und Merges nicht geändert haben; das kann nicht scheitern.
  - **Folge:** Beide Tests sind seit `2d61481` grün, obwohl ein Fehler bzw. eine falsch benannte Wirkung besteht.
- **Abnahme:** Die neuen Tests scheitern auf `adfdce8` und sind nach der Korrektur grün; in `test/widget/verknuepfungen_test.dart` gibt es keinen Callback mehr, der das geprüfte Verhalten nachbildet.
- **Beleg:** `test/widget/verknuepfungen_test.dart:232-270` und `:306-343`, `lib/spiel/spiel_shell_teil_ansicht.dart:763-830`.
- **Erledigt:** `QS-11` (`test/widget/verknuepfungen_test.dart`: `QS-11 / VK-16`, `QS-11 / UX-15`, `QS-11 / VK-06` treiben echte `SpielShell` und `BueroAnsicht` ohne Ersatz-Callbacks).

#### QS-12 Status nur mit Beleg, kleine Commits (Blocker, Muss, Aufwand S)
- **Anforderung:**
  - **Zähler:** Die Zähler in Review 9, 10, 11 und 12 werden auf die geprüften Stände gesetzt (Review 11: 15/22, Review 12: 6/14, Review 9 nach der Liste oben).
  - **Commits:** Jede weitere Anforderung kommt als eigener Commit „Review 13 / ID: …“ mit höchstens etwa 30 geänderten Dateien; reine Umformatierung ist ein eigener Commit ohne Logik.
  - **Beleg:** Der Status einer Anforderung wechselt erst auf erledigt, wenn ihr Abnahmekriterium belegt ist (Testname, Messausgabe oder Bild im Commit-Text).
  - **Commit-Texte:** Sie behaupten nur, was der Diff enthält.
- **Warum:** QS-07 aus Review 11 hat genau das verlangt. `adfdce8` bündelt Review 11 und weitere „Optimierungen“ in 366 Dateien und setzt Review 11 auf 22/22 sowie Review 12 auf 14/14; geprüft sind 15/22 und 6/14. Ein Diff dieser Größe lässt sich nicht prüfen. Genau darin sind die Seed-Quoten (BAL-09) durchgerutscht.
- **Abnahme:** Zähler entsprechen den Abgleichen; `git log --stat` der Umsetzung zeigt je Commit eine ID; kein Commit über 30 Dateien außer Formatierung oder generierten Dateien.
- **Beleg:** `docs/CommitCo-Review11-DeepReview.md:13`, `docs/CommitCo-Review12-Verknuepfungen.md:12`, `docs/CommitCo-Review9-UIUX-Grafik.md` (Zählerzeile), Commit `adfdce8`.
- **Erledigt:** `QS-12` (`test/widget/verknuepfungen_test.dart`: `QS-12: Statuszaehler in Review 9, 10, 11 und 12 entsprechen den geprueften Staenden`, Einzel-Commits je Anforderung).

#### QS-05 Golden-Referenzbilder neu erzeugen (aus Review 11, unverändert offen) (Blocker, Muss, Aufwand S)
- **Anforderung:** unverändert aus Review 11: Golden-Referenzen auf der CI-Plattform (Linux) mit Flutter 3.47.7 neu erzeugen, jede Änderung sichten, committen; danach laufen sie bei jedem PR. Für die Erzeugung gibt es einen manuell startbaren Workflow, der die Bilder als Artefakt anhängt; sie werden nicht unter Windows erzeugt.
- **Warum:** `git log test/golden/goldens` zeigt weiter `0d339c5` vom 20. Oktober. `adfdce8` ändert nur Umbrüche in den Golden-Testdateien. Der Golden-Job vergleicht damit gegen Bilder aus der Zeit vor dem UI-Umbau.
- **Abnahme:** Golden-Job grün; `git log test/golden/goldens` zeigt einen Commit nach `adfdce8`.
- **Beleg:** `test/golden/goldens/`, `.github/workflows/test-matrix.yml` (Job `golden`).
- **Status (lokal Windows):** `workflow_dispatch` mit `update_goldens` und Artefakt-Upload (`golden-referenzen-linux`) in `.github/workflows/test-matrix.yml` eingerichtet (`test/widget/verknuepfungen_test.dart`: `QS-05: test-matrix.yml bietet workflow_dispatch mit update_goldens und Artefakt-Upload fuer Linux-Goldens`). Gemäß Regel aus dem Umsetzungsprompt werden keine Golden-PNGs unter Windows erzeugt; die Neuerzeugung der Linux-PNGs erfolgt über den Workflow auf dem Linux-Runner (Zähler bleibt bis zum Linux-Artefakt-Commit ehrlich offen).

#### UX-15 Die Meldungsliste der Glocke ist stabil (Blocker, Muss, Aufwand S)
- **Anforderung:** Die Einträge der Meldungsliste liegen auf einer eigenen `Material`-Fläche oder werden als eigene Zeilen-Komponente aus `lib/ui` gebaut, ohne `ListTile` über einem farbigen Container. Jeder Eintrag führt zum Ort der Sache (wie die Heute-Karte), die Liste ist scrollbar und hat eine Obergrenze der Höhe.
- **Warum:** Mit mindestens einer offenen Sache wirft das Antippen der Glocke „ListTile background color or ink splashes may be invisible“ (Debug-Build: Fehleranzeige; Release: keine sichtbare Tipp-Rückmeldung). Das ist die Kernfunktion aus VK-05.
- **Abnahme:** Widget-Test über `SpielShell` mit offener Sache (siehe QS-11): Liste sichtbar, keine Ausnahme, Tipp auf einen Eintrag öffnet dessen Phase und Reiter.
- **Beleg:** `lib/spiel/spiel_shell_teil_ansicht.dart:763` und `:813`.
- **Erledigt:** `UX-15` (`test/widget/verknuepfungen_test.dart`: `QS-11 / UX-15: Glocke über echte SpielShell mit offener Sache öffnet Meldungsliste ohne Ausnahme und navigiert zum Ziel`).

#### UX-16 Kein Überlauf und kein Abschneiden in Code-Review und Kopfzeile (Blocker, Muss, Aufwand S)
- **Anforderung:**
  - **Code-Review:** In Entwicklung › Code-Review laufen die Karte der Review-Anfrage und die Karte „Team-Weiterbildung als Spielzug“ bei 393 dp und 360 dp sowie bei 100 % und 130 % Schrift nicht über; Titelzeilen bekommen `Expanded`/`Flexible` und dürfen umbrechen.
  - **Kopfzeile:** Die Reichweite wird bei 360 dp kürzer formuliert („11 T“), nicht mit „…“ abgeschnitten.
- **Warum:**
  - **Code-Review:** Im Lauf über die Heute-Karte (Rätsel → Code-Review) meldete Flutter „RenderFlex overflowed by 86 pixels“ (`code-review-anfrage`) und „by 96 pixels“ (`weiterbildung-entscheidung-karte`), bei Standardschrift und 393 dp. Der Rundgang besucht diesen Zustand nicht, deshalb blieb es unbemerkt.
  - **Kopfzeile:** Rundgang „klein“, Tag 30: „reicht 11 T…“.
- **Abnahme:** Widget-Test für Code-Review mit offener Review-Anfrage in vier Kombinationen (393/360 dp × 100/130 %) ohne Überlauf; Rundgang-Bild der Kopfzeile in „klein“ ohne Auslassungszeichen.
- **Beleg:** `lib/render/tool_skin_2.dart:313` und `:405-440`, `lib/spiel/spiel_shell_kopf.dart:188-205`.
- **Erledigt:** `UX-16` (`test/widget/verknuepfungen_test.dart`: `UX-16: Code-Review mit offener Review-Anfrage laeuft in 4 Kombinationen (393/360 dp x 100/130 %) nicht ueber` und `Kopfzeile laeuft bei 360 dp und 25 Tagen Verzug nicht ueber`).

#### UX-17 Einstufungstest: Abbrechen ist kein Fehlversuch (Muss, Aufwand S)
- **Anforderung:** Schließt der Spieler eine Frage des Einstufungstests ohne Antwort (Zurück-Geste, Wischen, Schließen), fragt die App „Einstufung abbrechen?“. Bei „Abbrechen“ endet der Test ohne Wertung und ohne `mitFehlversuch`; bei „Weiter“ kommt dieselbe Frage zurück. Nur eine abgegebene falsche Antwort zählt als Fehler.
- **Warum:** `final korrekt = frageRichtig ?? false;` wertet eine nicht beantwortete Frage als falsch, bucht einen Fehlversuch und öffnet sofort die nächste Frage. Im Crawler führte die Zurück-Geste in Frage 1 direkt zu „Einstufungstest (2/3)“. Wer abbricht, wird so zu niedrig eingestuft, und „Wiederholen, was schiefging“ füllt sich mit nie gesehenen Aufgaben.
- **Abnahme:** Widget-Test: Frage 1 per `handlePopRoute` schließen → Rückfrage; „Abbrechen“ → keine Stufe gesetzt, keine Fehlversuche im Fortschritt.
- **Beleg:** `lib/render/akademie_ansicht.dart:465-485`.
- **Erledigt:** `UX-17` (`test/widget/verknuepfungen_test.dart`: `UX-17: Einstufungstest per handlePopRoute schliessen fragt nach und bucht bei Abbrechen keinen Fehlversuch`).

---

### Welle 2 · Spielwerte, Begriffe und Ergebnis
Jede Zahl im Spiel heißt so, wie sie wirkt, und das Spielende erklärt sich selbst.

#### BAL-10 „Moral“ ist eine eigene Größe – oder heißt „Ruf“ (Muss, Aufwand M)
- **Anforderung:** Eine von zwei Varianten wird entschieden und vollständig umgesetzt:
  - **(a) Team-Moral als eigene Größe:** Sie liegt im `EngineState`, wird gespeichert, sinkt durch Überstunden und Hürden, steigt durch Kaffeepause, Pflanze und Überraschungen und wirkt sichtbar auf Kapazität oder Fehlerquote. Der Ruf bleibt Marktgröße.
  - **(b) Ein Begriff:** Alle Texte nennen die Größe „Ruf“ und die Wirkung in Punkten („Ruf +10“).

  In beiden Fällen gilt:
  - Prozentangaben gibt es nur, wo wirklich Prozent gerechnet wird.
  - Die Momente (Kaffeepause, Pflanze, Überraschung, Weiterbildung) sind Teil der Ökonomie-Simulation.
  - Ihr Einfluss auf Fixkosten und Firmenwert ist begrenzt und im Ökonomie-Gate erfasst.
- **Warum:**
  - **Falsche Zielgröße:** Die Kaffeepause schreibt „Stärkt die Team-Moral!“ und „Team-Moral +10 %“, die Ereigniskarte „Moral +…“, Überraschungen „+5 % Büro-Wohlbefinden“ und „+10 % Team-Zufriedenheit“. Gebucht wird jeweils auf `reputation`, in Punkten.
  - **Wirkung auf Geld:** Der Ruf senkt die Tagesfixkosten um bis zu 25–35 % (`fixkostenReputationsRabatt`) und zählt 400 € je Punkt im Firmenwert. Im Crawler hob ein Tipp auf die Pflanze den Ruf von 50 auf 55 und den Firmenwert von 45.000 € auf 47.000 €.
  - **Lücke im Gate:** Die Simulation enthält keine dieser Momente, das Ökonomie-Gate erfasst sie also nicht.
- **Abnahme:** Unit-Test je Moment: genau die angezeigte Größe ändert sich um den angezeigten Wert. Ökonomie-Gate mit einem Profil, das jeden Moment nutzt, sobald er verfügbar ist: Siegquote höchstens im QS-10-Band über „planend“. String-Test: kein „Moral“, „Wohlbefinden“ oder „Zufriedenheit“, wenn Variante (b) gewählt ist.
- **Beleg:** `lib/render/buero_ansicht.dart:195-205` und `:285-325`, `lib/render/kaffeepause_dialog.dart:159`, `lib/render/ereignis_karte.dart:96`, `lib/core/ueberraschungen.dart:31-62`, `lib/core/economy.dart:541`, `:575`, `:595`, `:995`.
- **Erledigt:** `BAL-10` (Variante b umgesetzt: einheitlich `Ruf` in Punkten ohne `%`; `test/business/qa03_oekonomie_gate_test.dart`: String-Test, Unit-Test je Moment und Ökonomie-Gate mit Momenten grün).

#### UX-18 Gesperrte Abzeichen wirken gesperrt (Muss, Aufwand S)
- **Anforderung:** Ein Tipp auf ein gesperrtes Abzeichen zeigt Titel, Bedingung und Fortschritt („Noch 3 Aufgaben bis …“), nicht die Feier „Auszeichnung freigeschaltet!“. Die Feier erscheint nur im Moment der Freischaltung.
- **Warum:** `_baueAbzeichenChip` ruft für jedes Abzeichen `zeigeMedailleFreigeschaltetDialog` auf, unabhängig von `aktiv`. Der Tooltip sagt „(Gesperrt)“, der Dialog feiert die Freischaltung.
- **Abnahme:** Widget-Test: Tipp auf ein gesperrtes Abzeichen → kein Text „freigeschaltet“, Bedingung sichtbar.
- **Beleg:** `lib/render/akademie_ansicht.dart:1131-1147`.
- **Erledigt:** `UX-18` (`test/widget/verknuepfungen_test.dart`: `UX-18: Tipp auf ein gesperrtes Abzeichen zeigt Bedingung und Fortschritt, keinen Text freigeschaltet`).

#### UX-19 Das Spielende nennt den Grund und stimmige Zahlen (Muss, Aufwand S)
- **Anforderung:**
  - **Grund zuerst:** Der Abschluss nennt den Ausgang in einem Satz: Sieg, Insolvenz an Tag X, Verzug über 50 %, Ziele verfehlt.
  - **Ein Sterne-Block:** Es gibt genau eine Sterne-Darstellung; gefüllte und leere Sterne sind unterscheidbar.
  - **Zahlen:** Beträge kommen aus `formatGeld`. Bei vorzeitigem Ende heißt die Zeile „Ende an Tag 69 · Prognose 136 Tage“ statt „136 gebraucht“.
  - **Kein Platzhalter:** Die Bildunterschrift „Ein Sternenhimmel über dem Ergebnis“ entfällt oder wird durch eine echte Aussage ersetzt.
- **Warum:**
  - **Kein Grund:** Das Rundgang-Bild `053_spielende` zeigt eine Partie, die an Tag 69 von 136 endet, mit „Kein Stern — das Projekt wurde nicht abgeschlossen“ und „Projekt im Minus“. Warum sie endete, steht nirgends.
  - **Widersprüche:** Darüber stehen zwei Sterne-Karten („0 von 3 Sternen“ mit gelben Umrissen, darunter graue Sterne), „Ergebnis -17294 EUR“ neben „Ergebnis −17.294 €“ und „Verzug: 46 Tage (90 geplant, 136 gebraucht)“, obwohl nur 69 Tage gespielt wurden.
- **Abnahme:** Widget-Tests für Sieg, Insolvenz und Verzug-Niederlage: je ein Satz mit dem Grund, ein Sterne-Block, kein „EUR“; Rundgang-Bild ohne Widerspruch.
- **Beleg:** `lib/spiel/abschluss_ansichten.dart:196`, `:245` und `:457`, `lib/ui/momente/abschluss_zeremonie.dart:157` und `:234`.
- **Erledigt:** `UX-19` (`test/widget/verknuepfungen_test.dart`: `UX-19: Spielende nennt Grund (Sieg, Insolvenz, Verzug > 50 %, Ziele verfehlt), hat genau einen Sterne-Block und stimmige Zahlen ohne EUR`).

#### TXT-05 Ein Format für Geld (Soll, Aufwand S)
- **Anforderung:** Alle Geldbeträge im UI laufen über `formatGeld` („20.000 €“, „−17.294 €“). Ein String-Test über `lib/` lässt „EUR“ nur in Berater-Payloads und Protokollen zu.
- **Warum:** TXT-04 aus Review 9 ist weiter offen: 81 Code-Zeilen enthalten „EUR“. Sichtbar sind z. B. das Ziel „20000 EUR Kapital“ (Startauswahl und Zielanzeige im Spiel), „Spieler 45000 EUR“ (Gegenspieler) und „-17294 EUR“ (Abschluss) neben „10.000 €“ in der Kopfzeile.
- **Abnahme:** String-Test grün; Rundgang ohne „EUR“ im Bild.
- **Beleg:** `lib/core/progression.dart:87`, `lib/render/gegenspieler_skin.dart:126`, `lib/ui/momente/abschluss_zeremonie.dart:234`.
- **Erledigt:** `TXT-05` (`test/widget/verknuepfungen_test.dart`: `TXT-05: Alle Geldbetraege im UI laufen ueber formatGeld; EUR nur in Berater-Payloads, Buchungsformeln und Protokollen`).

#### TAR-01 Keine Tarif-Attrappe (Muss, Aufwand S)
- **Anforderung:** Solange es keinen Tarif zu kaufen gibt, zeigt die App kein Gründungs-Badge, keinen Gründungspreis und keine „Team-Funktion“-Hinweise. Alternativ wird ein echter Tarifstatus eingeführt (Standard: kein Tarif), und Badge sowie Hinweise erscheinen nur für den passenden Status.
- **Warum:**
  - **Badge für alle:** `GruendungsKarte` ruft `TarifRegeln.gruendungsBadge(Tarif.founding)` mit festem Wert auf; jede Firma trägt „🛠️ Gründungs-Mitglied“ und sieht ein Angebot ohne Kaufweg.
  - **Falscher Hinweis:** Texte nennen „den Sprint-Report als Bild/Text teilen“ eine Team-Funktion, obwohl das Teilen für alle frei ist.
  - **Store:** Für eine Veröffentlichung sind das irreführende Kaufversprechen.
- **Abnahme:** Widget-Test: In Firma › Einstellungen erscheint ohne Tarif kein Badge und kein Angebot; String-Test: „Team-Funktion“ nur dort, wo eine Sperre tatsächlich greift.
- **Beleg:** `lib/spiel/spiel_shell_einstellungen.dart:75` und `:243-270`, `lib/core/tarif.dart:38-42`, `:136` und `:140-149`.
- **Erledigt:** `TAR-01` (`test/widget/verknuepfungen_test.dart`: `TAR-01: In Firma > Einstellungen erscheint ohne Tarif kein Gruendungs-Badge und kein Angebot; kein Team-Funktion-Hinweis in lib/` und `test/unit/tarif_test.dart`).

#### UX-20 Eine Bedeutung für „Stufe“ (Kann, Aufwand S)
- **Anforderung:** Die Schwierigkeit einer Aufgabe und die Lernstufe des Spielers heißen verschieden (z. B. „Schwierigkeit 2“ und „Stufe 1 · Einsteiger“).
- **Warum:** In der Akademie steht „Aufgabe des Tages · Stufe 2“ direkt über „Lernpfad & Einstufung · Stufe 1 · Einsteiger“. Es ist nicht erkennbar, ob die Tagesaufgabe zu schwer ist oder die Einstufung nicht stimmt.
- **Abnahme:** Rundgang-Bild `akademie_ansicht` mit zwei verschiedenen Begriffen.
- **Beleg:** `lib/render/akademie_ansicht.dart` (Karte „Aufgabe des Tages“), Rundgang `042_akademie_ansicht`.
- **Erledigt:** `UX-20` (`test/widget/verknuepfungen_test.dart`: `UX-20: Schwierigkeit einer Aufgabe und Lernstufe des Spielers heissen verschieden (Schwierigkeit X vs. Stufe Y)`).

---

### Welle 3 · Reste aus Review 12 und 9: Wege, Reiter, Meldungen
Die teilweise erfüllten Verknüpfungen werden fertig.

#### VK-15 Einrichtungsassistent: Zurück geht einen Schritt zurück (Muss, Aufwand S)
- **Anforderung:** In der Startauswahl führt die Zurück-Geste aus jedem Unterschritt („Firma einrichten“, Projektperiode, Projektart, Szenario) zum vorherigen Schritt und behält die bisherige Auswahl. Erst aus dem ersten Schritt geht es ins Hauptmenü.
- **Warum:** Im Crawler führte Zurück nach „Firma einrichten“ (Schritt „Projektperiode“) und nach der Wahl von Maschinenbau, Anlagenbau oder Medizintechnik direkt ins Hauptmenü; die Auswahl ist danach weg. VK-03 hatte „jeder Schritt führt zum vorherigen“ verlangt.
- **Abnahme:** Widget-Test je Unterschritt: `handlePopRoute` zeigt den vorherigen Schritt mit erhaltener Auswahl.
- **Beleg:** `lib/render/start_auswahl.dart:693` (`PopScope`).
- **Erledigt:** `VK-15` (`test/widget/verknuepfungen_test.dart`: `VK-15: Einrichtungsassistent geht bei handlePopRoute aus jedem Unterschritt (Firma einrichten, Projektperiode, Projektart, Szenario) mit erhaltener Auswahl einen Schritt zurueck`).

#### VK-16 Die Planung-Reiter unterscheiden sich in der echten Shell (Muss, Aufwand S)
- **Anforderung:** Sprint, Schätzung und Roadmap zeigen auch an einem Sprint-Starttag mit offenem Planning eigenen Inhalt; das Planning liegt dann als Karte über dem Reiter oder ist ein eigener Reiter. Reiter ohne eigenen Inhalt entfallen.
- **Warum:** Im Crawler hatten „Sprint“, „Schätzung“, „Roadmap“ und „Sprint Backlog“ in Werkzeuge › Planung keine sichtbare Wirkung. Der Test „PlanungSkin: Reiter zeigen unterschiedliche Inhalte“ baut `PlanungSkin` einzeln auf und erfasst die Shell nicht (siehe QS-11).
- **Abnahme:** Widget-Test über die Shell an Tag 0: die sichtbaren Texte der drei Reiter unterscheiden sich paarweise.
- **Beleg:** `lib/render/planung_skin.dart`, `test/widget/verknuepfungen_test.dart:129`.
- **Erledigt:** `VK-16` (`test/widget/verknuepfungen_test.dart`: `QS-11 / VK-16: Planung-Reiter in der echten SpielShell an Tag 0 zeigen paarweise unterschiedliche Inhalte`).

#### VK-17 Planning nach einem Dialog ohne stillen Bereichswechsel (Soll, Aufwand S)
- **Anforderung:** Auch wenn das Planning wegen eines offenen Dialogs aufgeschoben wurde, erscheint es danach als Karte über dem aktuellen Bereich (wie beim Sprint-Start), nicht durch einen Sprung nach Werkzeuge.
- **Warum:** `_planungNachDialogNachessen` ruft weiter `_zuZiel(Bereich.werkzeuge, …)` auf. Wer in Finanzen eine Entscheidung schließt, landet ungefragt in Werkzeuge – genau der Fall, den VK-08 abstellen sollte.
- **Abnahme:** Widget-Test: In Finanzen am Sprint-Starttag erst eine Entscheidung schließen → Bereich bleibt Finanzen, Planning-Karte sichtbar.
- **Beleg:** `lib/spiel/spiel_shell_teil_spieltag.dart:125-136`.
- **Erledigt:** `VK-17` (`test/widget/verknuepfungen_test.dart`: `VK-17: In Finanzen am Sprint-Starttag erst eine aufgeschobene Entscheidung schliessen -> Bereich bleibt Finanzen, Planning-Karte sichtbar`).

#### VK-18 Toter Dialog entfernt, jedes Tippziel beschriftet (Soll, Aufwand S)
- **Anforderung:** `UeberSeite` wird entfernt (die Funktion steckt in `UeberAnsicht`). Jedes tippbare Element ohne Text bekommt ein Semantik-Label, beginnend mit den Schaltern in den Einstellungen.
- **Warum:**
  - **Toter Dialog:** `lib/ui/ueber_seite.dart` wird nirgends aufgerufen und trägt denselben Key `fehler-kopieren-knopf` wie das Hauptmenü.
  - **Ohne Label:** Im Crawler haben acht Elemente in „Einstellungen (Menü)“ und „Firma › Einstellungen“ weder Text noch Label; Screenreader lesen dort nichts vor.
  - **Zählung:** `semanticLabel` kommt in `lib/` nicht vor (ZUG-05 aus Review 9).
- **Abnahme:** Keine Datei ohne Aufrufer unter `lib/ui`; Semantik-Test: jedes `InkWell`/`GestureDetector`/`Switch` in den Einstellungen hat ein Label.
- **Beleg:** `lib/ui/ueber_seite.dart`, `lib/render/menue_seiten.dart`, `lib/spiel/spiel_shell_einstellungen.dart`.
- **Erledigt:** `VK-18` (`test/widget/verknuepfungen_test.dart`: `VK-18: Keine tote Datei unter lib/ui (ueber_seite entfernt) und jedes InkWell/GestureDetector/Switch in den Einstellungen hat ein Semantik-Label`).

#### VK-19 Trainermodus nur über die Einstellungen (Kann, Aufwand S)
- **Anforderung:** unverändert aus VK-14: Der Schalter wandert aus der Akademie-Kopfzeile in die Einstellungen (mit der vorhandenen Rückfrage).
- **Warum:** Die Rückfrage ist ergänzt, das unbeschriftete Symbol neben dem Titel bleibt aber eine Abkürzung am Lernpfad vorbei, direkt dort, wo Lernende arbeiten.
- **Abnahme:** Kein Element mit Key `akademie-trainermodus-schalter` in der Akademie-Kopfzeile; Schalter in den Einstellungen.
- **Beleg:** `lib/render/akademie_ansicht.dart:631-665`.
- **Erledigt:** `VK-19` (`test/widget/verknuepfungen_test.dart`: `VK-19: Kein akademie-trainermodus-schalter in der Akademie-Kopfzeile; Schalter in den Einstellungen oeffnet Bestaetigungsdialog`).

#### UX-21 Toasts liegen nicht über der Navigation (Muss, Aufwand S)
- **Anforderung:** Toasts und Auszeichnungs-Hinweise erscheinen oberhalb der Navigationsleiste (oder als Banner unter der Kopfzeile) und verdecken weder Bereichs-Badges noch „Weiter“.
- **Warum:** UX-02 aus Review 9 ist weiter offen. Im Rundgang „klein“, Tag 30, liegt „Auszeichnung freigeschaltet: Serien-Shipper“ auf den Beschriftungen Büro und Werkzeuge samt Badge „3“.
- **Abnahme:** Widget-Test: bei sichtbarem Toast ist das Badge des Bereichs Werkzeuge treffbar (`hitTestable`); Rundgang-Bilder ohne Überdeckung.
- **Beleg:** `lib/spiel/spiel_shell_teil_overlay.dart:98` (`_flusheWartendeToasts`), Rundgang `klein/052_tag_30`.
- **Erledigt:** `UX-21` (`test/widget/verknuepfungen_test.dart`: `UX-21: Bei sichtbarem Toast in klein (360x640) ist das Badge von Werkzeuge hitTestable und wird vom Toast nicht ueberdeckt`).

---

### Welle 4 · Absicherung
Fehler dieser Art fallen künftig in der CI auf.

#### VK-20 Verknüpfungs-Crawler als CI-Gate (Muss, Aufwand M)
- **Anforderung:** VK-12 wird vollständig umgesetzt. Ein Test tippt auf jedem Hauptbildschirm jedes tippbare Element einzeln an (immer vom frisch aufgebauten Zustand) und prüft:
  1. Wirkung oder technische Deaktivierung.
  2. Keine Ausnahme, auch keine Assertion.
  3. Kein Überlauf.
  4. Die Zurück-Regel aus VK-03.

  Zusätzlich führt er jede `OffeneArt` über die echte Heute-Karte zu Phase und Reiter. Er besucht Code-Review mit offener Anfrage, die Meldungsliste mit Einträgen und den Einstufungstest.
- **Warum:**
  - **Nicht abgedeckt:** Die heutige Datei prüft bekannte Wege einzeln. Die Assertion der Glocke, die Überläufe in Code-Review, der Rückweg im Assistenten und der Abbruch im Einstufungstest sind dort nicht abgedeckt.
  - **Belegt:** Der Wegwerf-Crawler aus Review 12 und 13 hat alle vier gefunden.
- **Abnahme:** Test im CI-Lauf grün, Laufzeit unter 5 Minuten; ein absichtlich eingebauter toter Knopf und ein absichtlich eingebauter Überlauf lassen ihn scheitern (Nachweis im PR).
- **Beleg:** `test/widget/verknuepfungen_test.dart`, `.github/workflows/test-matrix.yml`.
- **Erledigt:** `VK-20` (`test/widget/verknuepfungen_test.dart`: `VK-20: Verknuepfungs-Crawler als CI-Gate` mit Negativbeweis für toten Knopf und RenderFlex-Überlauf, Hauptbildschirm-Crawler und `OffeneArt`-Heute-Karte-Prüfung).

#### QS-13 Der Rundgang spielt das gewählte Projekt und die kritischen Zustände (Soll, Aufwand S)
- **Anforderung:**
  - **Projektwahl:** Der Rundgang wählt das 30-Tage-Projekt wirklich; findet er den Knopf nicht, scheitert er statt still mit 90 Tagen weiterzuspielen.
  - **Abschluss:** Er fotografiert einen gewonnenen Abschluss und einen verlorenen.
  - **Weitere Zustände:** Dazu kommen Code-Review mit offener Anfrage, die Meldungsliste, der Einstufungstest und ein gesperrtes Abzeichen.
- **Warum:**
  - **Projektwahl:** Der Rundgang sucht `projektTage-30` nur, wenn „Firma einrichten“ sichtbar ist, und spielt sonst ohne Fehler das 90-Tage-Projekt. Das Bild `053_spielende` zeigt deshalb eine an Tag 69 verlorene Partie, nicht wie in QS-09 gedacht den Abschluss mit Sternen.
  - **Lücken:** Die Zustände aus UX-15, UX-16, UX-17 und UX-18 kommen im Rundgang nicht vor.
- **Abnahme:** Rundgang-Bilder `spielende_sieg` und `spielende_niederlage`; Bilder der vier Zustände in allen vier Varianten; der Lauf scheitert, wenn das 30-Tage-Projekt nicht gewählt werden kann.
- **Beleg:** `tool/rundgang/rundgang_test.dart:191-205` und `:440-466`.
- **Erledigt:** `QS-13` (`tool/rundgang/rundgang_test.dart` in `dunkel`, `hell`, `gross` und `klein` mit je 76 Bildern inkl. `spielende_sieg`, `spielende_niederlage`, `code_review_anfrage`, `meldungsliste`, `einstufungstest`, `abzeichen_gesperrt` und Pflichtwahl `projektTage-30`).

#### BAU-09 Eine eindeutige Flutter-Version in der CI (Soll, Aufwand S)
- **Anforderung:** Jeder Job setzt die Version auf genau einem Weg: entweder `flutter-version: '3.47.7'` oder eine Versionsdatei, die die Action nachweislich liest. Ein Schritt bricht ab, wenn `flutter --version` nicht 3.47.7 meldet.
- **Warum:** Alle Workflows setzen `flutter-version` und `flutter-version-file: '.fvmrc'` gleichzeitig. Welcher Wert greift, hängt von der Action ab und ist ohne Log nicht belegt; BAU-08 verlangte genau diesen Beleg.
- **Abnahme:** Workflow-Dateien mit einem Versionsparameter; CI-Log mit „Flutter 3.47.7“ in jedem Job; ein Versionsvergleich als eigener Schritt.
- **Beleg:** `.github/workflows/ci.yml:25-31`, `.github/workflows/test-matrix.yml:25-29` und `:165-172`, `.github/workflows/release.yml:38-44`.
- **Erledigt:** `BAU-09` (`test/widget/verknuepfungen_test.dart`: `BAU-09: Alle CI-Workflows setzen genau einen Flutter-Versionsparameter (flutter-version: 3.47.7 ohne flutter-version-file) und pruefen aktiv auf Flutter 3.47.7`).

#### QS-14 Formatierung bleibt grün (Kann, Aufwand S)
- **Anforderung:** Ein versionierter Pre-Commit-Hook (z. B. `.githooks/pre-commit` mit `git config core.hooksPath .githooks` im README) oder eine Editor-Einstellung (`.vscode/settings.json` mit „format on save“ und Zeilenlänge 80) verhindert neue Format-Abweichungen.
- **Warum:** BAU-06 ist erfüllt, aber nur durch eine große Umformatierung. Weder Hook noch Editor-Einstellung liegen im Repo; die nächste Abweichung fällt erst in der CI auf.
- **Abnahme:** Hook oder Einstellung im Repo; README beschreibt die Einrichtung in einem Satz.
- **Beleg:** Repo-Wurzel (kein `.githooks/`, kein `.vscode/`).
- **Erledigt:** `QS-14` (`.githooks/pre-commit`, `.vscode/settings.json` und Einrichtungshinweis in `README.md`; geprüft durch `QS-14` in `test/widget/verknuepfungen_test.dart`).

## Reihenfolge und Abhängigkeiten
- **Welle 1:** BAL-09 vor QS-10: Erst wenn die Simulation das Spiel misst, lässt sich das Band in QS-10 sinnvoll festlegen. QS-11 vor UX-15, damit der neue Glocken-Test den Fehler zuerst rot zeigt.
- **BAL-10 vor dem Ökonomie-Gate:** BAL-10 braucht eine Entscheidung (Variante a oder b), bevor das Gate um die Momente erweitert wird.
- **VK-20 zuletzt:** Der Crawler als Gate kommt nach Welle 3, sonst ist er von Anfang an rot.
- **Rollen-Dashboards getrennt:** Die Anforderungen aus `docs/CommitCo-Anforderungen-Rollen-Dashboards.md` sind eine eigene, spätere Spur und nicht Teil dieses Reviews.
