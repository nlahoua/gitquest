# Umsetzungsprompt: Review 13

Diesen Text vollständig an den Coding-Agenten übergeben. Er ist eigenständig und setzt kein Vorwissen aus früheren Sitzungen voraus.

---

Du arbeitest im Repository `<workspace>/gitquest`, einem Flutter-Spiel („Commit & Co.“). Deine Aufgabe ist, die 24 Anforderungen aus `docs/CommitCo-Review13-DeepReview.md` umzusetzen. Dieses Dokument ist verbindlich: Anforderung, Abnahme und Beleg stehen dort je ID. Lies es vollständig, bevor du etwas änderst, dazu die Abschnitte „Abgleich Review 11“ und „Abgleich Review 12“, damit du weißt, was schon erfüllt ist.

## Warum es diese Regeln gibt
Die letzten Runden wurden als „alle Anforderungen erledigt“ gemeldet, obwohl ein Teil nur teilweise oder gar nicht erfüllt war. Konkret:
- **Big-Bang-Commits:** 105 bzw. 366 Dateien in einem Commit.
- **Gates:** Sie wurden gelockert oder über Seed-Quoten im Messwerkzeug grün gemacht.
- **Tests:** Sie prüften selbst gebaute Attrappen statt des echten Codes.
- **Zähler:** Statuszähler wurden ohne Beleg auf 100 % gesetzt.

Die Regeln unten verhindern genau das. Sie gehen jeder eigenen Abwägung vor.

## Feste Regeln
1. **Eine Anforderung je Commit.** Commit-Text: `Review 13 / <ID>: <was geändert wurde>`. Höchstens etwa 30 geänderte Dateien je Commit; reine Umformatierung ist ein eigener Commit ohne Logik. Der Commit-Text behauptet nur, was der Diff enthält.
2. **Zuerst ein roter Test.** Schreibe für jede Anforderung zuerst den Test aus ihrer Abnahme und zeige, dass er auf dem aktuellen Stand scheitert (Ausgabe in den Commit-Text, gekürzt). Erst dann die Korrektur.
3. **Tests treiben den echten Code.** Ein Test baut den ausgelieferten Weg auf (`SpielShell`, echte Ansicht mit echter `Firma`). Er stellt das geprüfte Verhalten nie selbst als Callback oder Ersatz-Dialog bereit.
4. **Gates werden nicht gelockert.**
   - **Spannen und Schwellen:** Die Spannen in `BalanceGateSchwellen` (`lib/core/progression.dart`) änderst du nur, wenn eine Anforderung es ausdrücklich verlangt (QS-10), mit Begründung im Kommentar.
   - **Rote Gates:** Ist ein Gate nach einer ehrlichen Messung rot, meldest du die Messwerte und stellst die Balance über Spielparameter in `lib/core` ein, nie über das Messwerkzeug oder die Testdaten.
5. **Messwerkzeuge messen das Spiel.**
   - **Keine Zielquoten:** Keine Verzweigung nach `seedInt % …` oder anderen Seed-Quoten.
   - **Kein Zustand am Spiel vorbei:** Kein `setzeFuerEngine` in `tool/` und keine Regel, die es nur im Werkzeug gibt.
   - **Determinismus (SIM-01):** Kein ungeseedetes `Random`, kein `DateTime.now()` in `lib/core`.
6. **Keine Testweichen im Produktivcode.** Kein `FLUTTER_TEST`, keine Sonderwege für Testdaten in `lib/` (z. B. „ohne Hürden gilt eine andere Siegbedingung“).
7. **Status nur mit Beleg.**
   - **Wann:** In `docs/CommitCo-Review13-DeepReview.md` setzt du eine Anforderung erst auf erledigt, wenn ihre Abnahme nachweislich erfüllt ist.
   - **Was:** Dafür passt du die Zählerzeile und die Wellenzähler an und hängst an die Anforderung eine Zeile `- **Erledigt:** <Commit-Hash>, <Testname oder Messwert>` an.
   - **Teilweise:** Ist eine Abnahme nur teilweise erfüllt, bleibt die Anforderung offen; du schreibst eine Zeile `- **Stand:** …` dazu.
8. **Werkzeugkette.**
   - **Version:** Flutter 3.47.7 (siehe `.fvmrc`).
   - **Vor jedem Commit grün:**
     - `dart format --output=none --set-exit-if-changed .`
     - `flutter analyze lib test tool`
     - `flutter test`
9. **Goldens nicht unter Windows erzeugen.**
   - **Erzeugung:** Golden-Referenzbilder entstehen nur auf Linux in der CI (QS-05: manuell startbarer Workflow, Bilder als Artefakt).
   - **Ohne CI-Zugriff:** Kannst du den Workflow nicht auslösen, legst du ihn an, lässt QS-05 offen und sagst das im Bericht.
10. **Kein Nebenbei.** Keine neuen Funktionen, keine Umbauten außerhalb der jeweiligen Anforderung. Andere Review-Dokumente änderst du nur für QS-12 (Zähler auf die geprüften Stände). `docs/CommitCo-Anforderungen-Rollen-Dashboards.md` ist eine spätere, eigene Spur und bleibt unberührt.
11. **Git.** Arbeite auf einem neuen Branch `review13-umsetzung`. Nicht auf `main` committen, nicht pushen, keinen PR öffnen und nichts mit `--force` überschreiben, bevor der Nutzer es freigibt.

## Entscheidungen, die du nicht allein triffst
Frag den Nutzer zu Beginn in einer einzigen Nachricht nach diesen Entscheidungen und arbeite bis zur Antwort an Anforderungen, die nicht davon abhängen. Ohne Antwort gilt die genannte Vorgabe; schreib in den Commit, dass es die Vorgabe war.
- **QS-10, Band für den Übungsvorteil von „geübt“ gegenüber „planend“:** Vorgabe +5 bis +15 Prozentpunkte, für BAL-02, BAL-07 und QA-03 gemeinsam.
- **BAL-10, „Moral“:** Variante (a) eigene Größe Team-Moral mit Wirkung auf Kapazität oder Fehlerquote, oder (b) alles heißt „Ruf“ und wird in Punkten angegeben. Vorgabe: (b).
- **TAR-01, Tarif:** Badge, Gründungspreis und „Team-Funktion“-Hinweise entfernen, oder einen echten Tarifstatus einführen. Vorgabe: entfernen.

## Reihenfolge
Arbeite die Wellen der Reihe nach ab und beachte die Abhängigkeiten aus dem Abschnitt „Reihenfolge und Abhängigkeiten“ des Review-Dokuments:
1. **Welle 1:**
   1. BAL-09 (Simulation ohne Quoten und ohne Werkzeug-Regeln, dann messen),
   2. QS-10 (Band),
   3. QS-11 (echte Tests, zuerst rot),
   4. UX-15, UX-16, UX-17,
   5. QS-05,
   6. QS-12 zuletzt in dieser Welle (Zähler korrigieren).
2. **Welle 2:** BAL-10 nach der Entscheidung, danach UX-18, UX-19, TXT-05, TAR-01, UX-20.
3. **Welle 3:** VK-15 bis VK-19 und UX-21.
4. **Welle 4:** QS-13, BAU-09, QS-14, und zuletzt VK-20 (Crawler als CI-Gate), weil er sonst von Anfang an rot ist.

## Messungen für die Abnahme
Führe die zur Anforderung passenden Messungen aus und übernimm die Ausgabe gekürzt in den Commit-Text:
- **Balance:**
  - `dart run tool/simulation_review7.dart`: Siegquoten, Insolvenz und Verzug je Profil.
  - Zusätzlich ein Kontrolllauf mit anderem Seed-Präfix für BAL-09.
- **Gates:** `flutter test test/business`.
- **Lernen und Inhalte:** `dart run tool/messung_lernen_spass.dart` und `dart run tool/pruefe_raetsel.dart`.
- **Rundgang:** `flutter test tool/rundgang/rundgang_test.dart --dart-define=VARIANTE=<dunkel|hell|gross|klein>`. Die Bilder liegen unter `build/rundgang/`; sieh dir die Bilder an, die deine Anforderung betrifft, bevor du sie als erledigt meldest.
- **Verknüpfungen:** `flutter test test/widget/verknuepfungen_test.dart`; für VK-20 zusätzlich der Nachweis, dass ein absichtlich eingebauter toter Knopf und ein Überlauf den Test rot machen (danach wieder entfernen).

## Wann du anhältst und fragst
- Eine Abnahme ist nur erreichbar, wenn ein Gate gelockert oder eine Regel aus „Feste Regeln“ gebrochen wird.
- Nach BAL-09 liegt die Balance außerhalb der Spannen, und eine Einstellung über Spielparameter würde das Spielgefühl grundlegend ändern.
- Tests, die nichts mit deiner Änderung zu tun haben, werden rot.
- Eine Anforderung widerspricht dem Code oder einer anderen Anforderung.

Beschreibe dann in wenigen Sätzen, was du gemessen hast und welche Optionen es gibt, und warte auf eine Antwort.

## Abschlussbericht
Zum Schluss (oder wenn du anhältst) lieferst du:
1. **Statustabelle:** eine Tabelle `ID | Status (erledigt / teilweise / offen) | Commit | Beleg (Test, Messwert oder Bild)` für alle 24 Anforderungen.
2. **Messwerttabelle:** dieselbe wie im Abschnitt „Messwerte“ des Review-Dokuments, mit einer Spalte für den neuen Stand.
3. **Entscheidungen:** welche Entscheidungen getroffen wurden, und ob es die Vorgabe oder die Antwort des Nutzers war.
4. **Offene Punkte:** was offen ist und warum, ohne Beschönigung.

Melde nichts als erledigt, was du nicht selbst geprüft hast.
