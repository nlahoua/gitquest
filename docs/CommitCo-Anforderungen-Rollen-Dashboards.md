# Commit & Co. – Anforderungen: Rollen-Perspektiven, Dashboards und situative Aufgaben

Stand 23. Oktober 2026 · Code-Stand Review 14 · **22 von 22 Anforderungen erledigt** (16 Muss, 4 Soll, 2 Kann) in vier Wellen.

**Idee:** Der Spieler wählt eine Perspektive – von der Entwicklerin über Product Owner, F&E-Leitung und CTO bis zum CEO. Die App zeigt dann nur, was diese Rolle braucht:
- **Lagebild:** ein Dashboard mit wenigen, nach Dringlichkeit geordneten Kennzahlen.
- **Aufgaben:** situative Aufgaben, die direkt in die passende Funktion führen.

Heute sieht jeder Spieler alles gleichzeitig. Die Perspektive soll die Informationsflut ordnen, ohne Spielmechanik oder Determinismus zu ändern.

Die Anforderungen übertragen ein allgemeines Konzept (rollenspezifische C-Level-Dashboards mit automatischer Neuanordnung und aufpoppenden Aufgaben) auf das, was Commit & Co. heute schon hat. Vorhanden sind Kennzahlen, ein Aufgabensystem mit sieben Arten, ein Rollenkatalog mit 15 Rollen, fünf Bereiche und rund 34 Ansichten. Nichts davon wird ersetzt; es wird nach Rolle gefiltert, geordnet und verknüpft.

**22 von 22 erledigt · Muss: 16 von 16 erledigt ✅**
- Welle 1 · Grundlagen: Rollenmodell, Perspektivwahl, klare Kennzahlen (**5 / 5 ✅** – `DSH-01`, `ROL-01`, `ROL-02`, `ROL-03`, `ROL-06`)
- Welle 2 · Rollen-Dashboards (**5 / 5 ✅** – `DSH-02`, `DSH-03`, `DSH-04`, `DSH-05`, `DSH-06`)
- Welle 3 · Situative Aufgaben je Rolle (**6 / 6 ✅** – `AFG-01`, `AFG-02`, `AFG-03`, `AFG-04`, `AFG-05`, `AFG-06`)
- Welle 4 · Ordnung, Lernen und Absicherung (**6 / 6 ✅** – `DSH-07`, `DSH-08`, `DSH-09`, `DSH-10`, `ROL-04`, `ROL-05`)

## Umsetzungs-Nachweis (Review 14)

| ID | Titel | Status | Zentrale Dateien & Tests |
|---|---|---|---|
| **DSH-01** | Ein Name je Kennzahl | ✅ Erledigt | `lib/core/kennzahlen.dart` (37 Kennzahlen, Trennung `reputation` vs. `stimmung`), `lib/render/kennzahl_info.dart`, `test/unit/rollen_dashboard_kern_test.dart` |
| **ROL-01** | Rollenkatalog mit drei Ebenen im Kern | ✅ Erledigt | `lib/core/perspektive.dart` (14 Rollen über Führung, Leitung, Umsetzung; Projektart-Varianten für F&E-Leitung), `test/unit/rollen_dashboard_kern_test.dart` |
| **ROL-02** | Perspektive wählen und jederzeit wechseln | ✅ Erledigt | `lib/render/start_auswahl.dart` (`rolle-start-*`), `lib/spiel/spiel_shell_kopf.dart` (`kopf-rolle-chip`), `lib/render/rollen_dashboard.dart`, `test/widget/rollen_dashboard_test.dart` |
| **ROL-03** | Die Perspektive ist eine Linse, keine Regeländerung | ✅ Erledigt | `lib/core/lagebild.dart`, `lib/core/heute.dart`, 100-Tage-Determinismus-Test in `test/unit/rollen_dashboard_kern_test.dart` |
| **ROL-06** | Rolle wird gespeichert | ✅ Erledigt | `lib/core/spielstand.dart` (`spielstandVersion = 5`, `migration4zu5`), `lib/spiel/spiel_sitzung.dart`, `lib/render/settings_skin.dart`, `test/unit/spielstand_migration_test.dart` |
| **DSH-02** | Lagebild je Rolle als Startseite | ✅ Erledigt | `lib/render/rollen_dashboard.dart` (`RollenDashboardAnsicht`), `lib/spiel/spiel_shell_teil_ansicht.dart` (`_bueroAnsicht`), `test/widget/rollen_dashboard_test.dart` |
| **DSH-03** | Ein Widget-Katalog für alle Dashboards | ✅ Erledigt | `lib/ui/komponenten/dashboard_bausteine.dart` (`RisikoAmpelBadge`, `DashboardFortschrittsBalken`, `DashboardMiniVerlauf`, `DashboardTop3Liste`, `DashboardKennzahlKachel`, `DashboardAufgabenKarte`) |
| **DSH-04** | Priorisierung und automatische Anordnung | ✅ Erledigt | `lib/core/lagebild.dart` (`LagebildRechner.berechne`, stabile Reihenfolge je Spieltag, `GlobalesWarnsignal`), `test/unit/rollen_dashboard_kern_test.dart` |
| **DSH-05** | Rolleninhalte nach Katalog | ✅ Erledigt | `lib/core/lagebild.dart`, `lib/core/perspektive.dart`, `test/unit/rollen_dashboard_kern_test.dart` |
| **DSH-06** | Weniger gleichzeitig sichtbar – messbar | ✅ Erledigt | `lib/render/rollen_dashboard.dart` (≤ 6 Kennzahlen, ≤ 3 Aufgaben, ≤ 12 tippbare Elemente), `lib/spiel/spiel_shell_kopf.dart` (`kopf-rollen-kennzahl`), `test/widget/rollen_dashboard_test.dart` |
| **AFG-01** | Aufgabenmodell mit Zuständigkeit | ✅ Erledigt | `lib/core/heute.dart` (`OffeneSache` mit `zustaendigeRollen`, `dringlichkeit`, `ursache`, `fristTage`, `folgeBeimIgnorieren`), `test/unit/rollen_dashboard_kern_test.dart` |
| **AFG-02** | Neue Aufgaben aus vorhandenen Spielsignalen | ✅ Erledigt | `lib/core/heute.dart` (`SituativesSignal`, `situativeSignalAufgaben`), `test/unit/rollen_dashboard_kern_test.dart` |
| **AFG-03** | Jede Aufgabe führt zur lösenden Funktion | ✅ Erledigt | `lib/core/heute.dart`, `lib/spiel/spiel_shell_teil_ansicht.dart` (`_heuteAktion`, `_kennzahlAktion`), `test/widget/rollen_dashboard_test.dart` |
| **AFG-04** | Eskalation über die Hierarchie | ✅ Erledigt | `lib/core/heute.dart` (`eskaliertAufNaechsteEbene`, `aufgabenFuerRolle`), `test/unit/rollen_dashboard_kern_test.dart` |
| **AFG-05** | Takt und Begrenzung der Aufgaben | ✅ Erledigt | `lib/core/heute.dart` (`RollenAufgabenAuswahl`, ≤ 3 sichtbar + `+N weitere`), `lib/render/rollen_dashboard.dart`, `test/widget/rollen_dashboard_test.dart` |
| **AFG-06** | Wer hat was offen? | ✅ Erledigt | `lib/core/heute.dart` (`offenImTeamUebersicht`), `lib/render/rollen_dashboard.dart` (`dashboard-offen-im-team`, `offen-im-team-sheet`), `test/widget/rollen_dashboard_test.dart` |
| **DSH-07** | Bereiche und Werkzeuge nach Rolle ordnen | ✅ Erledigt | `lib/spiel/spiel_shell.dart` (`aktiveTools`, `_badgeZahlen`, `_bereichWaehlen`), `lib/core/perspektive.dart` (`bevorzugtePhasen`, `ersterUntertabJePhase`), `test/widget/rollen_dashboard_test.dart` |
| **DSH-08** | Analyse nach Rolle filtern | ✅ Erledigt | `lib/render/analyse_seite.dart` (`aktiveRolle`, `analyse-rollen-hinweis`, `analyse-weitere-diagramme`), `test/widget/rollen_dashboard_test.dart` |
| **DSH-09** | Darstellung, Zugänglichkeit und Leistung | ✅ Erledigt | `lib/ui/komponenten/dashboard_bausteine.dart`, `lib/render/rollen_dashboard.dart` (360×640 @ 130 % ohne Overflow, Rollenwechsel < 100 ms), `test/widget/rollen_dashboard_test.dart` |
| **DSH-10** | Tests und Messung der Übersichtlichkeit | ✅ Erledigt | `.github/workflows/test-matrix.yml` (Job `perspektiven`), `test/unit/rollen_dashboard_kern_test.dart`, `test/widget/rollen_dashboard_test.dart` |
| **ROL-04** | Rollen erklären und lehren | ✅ Erledigt | `lib/core/perspektive.dart` (`RollenKarte`, `rolleFuerLernziel`), `lib/render/rollen_dashboard.dart` (`rollen-karte-dialog`), `lib/render/menue_seiten.dart` (`lernziel-rolle-*`), `test/widget/rollen_dashboard_test.dart` |
| **ROL-05** | Einstieg je Rolle im Tutorial | ✅ Erledigt | `lib/render/tutorial_inhalt.dart` (`kapitelFuerRolle`), `lib/render/tutorial_skin.dart` (`tutorial-kapitel-rolle-*`), `test/widget/rollen_dashboard_test.dart` |

## Ausgangslage
Gemessen auf `2d61481` (Code-Lektüre und Klick-Crawler aus Review 12/13):

| Bereich | Heute |
|---|---|
| Ansichten im Spiel | 5 Bereiche; 6 Phasen mit 25 Untertabs (davon Finanzen 5), dazu Team 4, Firma 4 und Büro – zusammen rund 34 Ansichten, alle für jeden Spieler gleich |
| Startbildschirm Büro | Heute-Karte, Büro-Szene, 7 Kennzahl-Kacheln, Rivalen-Karte, Kaffeepause – alles gleichzeitig |
| Tippbare Elemente je Bildschirm | 20–28 (Crawler) |
| Analyse | 12 Diagramme auf einer Seite |
| Aufgaben („Heute“) | 7 Arten (`OffeneArt`): Reichweite, Sprint, Entscheidung, Release, Hotfix, Rätsel, Pipeline; jede springt direkt in Phase und Untertab (VK-01) |
| Rollen im Spiel | 15 Rollen im Katalog: Praktikum, Werkstudium, Junior, Entwickler, Senior, Softwarearchitekt, Testleitung, Maschinenbau-, Elektroingenieur, Physiker, Inbetriebnehmer, Verfahrenstechniker, Klinischer Nachweis, Qualitätsmanagement, Regulatory Affairs – heute nur als Personal, nicht als Perspektive |
| Kennzahlen im Kern | Kapital, Firmenwert, Schulden, Reputation, Qualität, Tech-Debt, offene Bugs, Merges, Reverts, Reviews, CI-Status, Hürden, Verzug, Burn-Rate/Reichweite, Kundenlaune, Marktrennen, Akademie-Fortschritt |
| Begriffe | Derselbe Wert `reputation` heißt in Entscheidungs-Chips „Moral“, in der Büro-Kachel „Reputation“, in deren Erklärung „Ruf am Markt“ |

## Rollenmodell (Zielbild)
Drei Ebenen; jede Rolle beantwortet eine Kernfrage. Die Datenquellen existieren bereits.

| Ebene | Rolle | Kernfrage | Kennzahlen im Lagebild (max. 6) | Typische Aufgaben | Datenquelle |
|---|---|---|---|---|---|
| Führung | CEO / Geschäftsführung | Gewinnen wir das Projekt? | Sterne/Ziele, Kapital vs. Ziel, Firmenwert, Verzug, Kundenlaune, Marktrennen | große Entscheidungen, Top-Risiko, Insolvenzgefahr | `progression.dart`, `economy.dart`, `gegenspieler.dart` |
| Führung | CFO | Reicht das Geld? | Kasse, Reichweite, Ergebnis (Monat), offene Forderungen, Schulden/Zinsen, Kosten je Punkt vs. Preis je Punkt | Reichweite kritisch, Forderung offen, Investition prüfen | `dynamik.dart` (BurnRate), `finanz_cockpit.dart`, `angebot.dart`, `investitionen.dart` |
| Führung | COO | Liefern wir pünktlich? | Sprint-Punkte, Auslastung, Verzug, Release-Termin, Hürden, Teamleistung (P/Tag) | Sprint planen, Release abschließen, Verzug abfangen | `scrum.dart`, `planung.dart`, `huerden.dart`, `firma.dart` |
| Führung | CTO | Ist das Produkt technisch gesund? | Qualität, Tech-Debt, offene Bugs, CI-Status, Reverts, Review-Quote | Pipeline rot, Hotfix, Refactoring einplanen | `economy.dart`, `git_flow.dart`, `code_review.dart` |
| Führung | CMO / Kunde & Markt | Bleibt der Kunde, und liegen wir vorn? | Reputation (Ruf), Kundenlaune, Meilensteine/Abnahmen, Marktrennen, Kundenforderungen | Abnahme vorbereiten, Kunde beruhigen, Rivale holt auf | `kunde.dart`, `gegenspieler.dart` |
| Führung | People / Personal | Hält das Team durch? | Besetzung, Stimmung, Einarbeitung, Team-Änderungen im Sprint, Weiterbildung, Akademie-Stand | Einarbeitung begleiten, Überlast, Weiterbildung buchen | `team.dart`, `teamwahl.dart`, `akademie.dart` |
| Leitung | F&E-Leitung | Bauen wir das Richtige auf solidem Fundament? | Roadmap/Fundament, Qualität vs. Tempo, Tech-Debt-Trend, Weiterbildung; bei Maschinen-/Anlagenbau Hardware-Meilensteine, bei Medizintechnik Zulassung | Architekturentscheidung, Fundament vor Funktion | `backlog.dart`, `projektart.dart`, `situationen.dart` |
| Leitung | Product Owner | Was ist als Nächstes am wertvollsten? | Backlog (Muss/Fundament), Sprintziel, Schätzgenauigkeit, Kundenforderungen | Backlog verfeinern, Sprint planen, Abnahme | `backlog.dart`, `schaetzung.dart`, `kunde.dart` |
| Leitung | Scrum Master / Teamleitung | Was hält das Team auf? | Hürden (Impediments), Zeremonien heute, Team-Regeln, Verzug | Hürde lösen, Retro halten, Regel anpassen | `huerden.dart`, `scrum.dart`, `team_regeln.dart` |
| Leitung | QA-/Testleitung | Wie viele Fehler gehen raus? | offene Bugs, Bug-Alter, Review-Urteile, Qualität | Bug-Jagd, Review-Anfrage, Testauswahl | `code_review.dart`, `bug_jagd.dart` |
| Leitung | DevOps-/Release-Lead | Läuft die Auslieferung? | CI-Status, Pipelines, Releases, Hotfix, Incidents (Betrieb) | Pipeline reparieren, Release, Hotfix | `git_flow.dart`, `werkzeug_untertabs.dart` (Integration, Betrieb) |
| Umsetzung | Softwarearchitekt/in | Hält die Struktur? | Tech-Debt, Fundament-Stories, Reverts, Architektur-Rätsel | Refactoring, Architektur-Review | `backlog.dart`, `code_raetsel_katalog.dart` |
| Umsetzung | Entwickler/in (Senior, Mid) | Was mache ich heute? | eigene Board-Karten, Merge Requests, Review-Anfragen, Bugs | Rätsel lösen (Review), Bug fixen, Aufgabe des Tages | `scrum.dart`, `code_review.dart`, `akademie.dart` |
| Umsetzung | Junior / Lernende (Praktikum, Werkstudium) | Was lerne ich gerade? | Lernpfad, Aufgabe des Tages, Wiederholungsstapel, Hinweise | Lernkarte, Training, Mentoring anfragen | `akademie.dart`, `lernziele.dart` |

## Offene Entscheidungen
1. **Linse oder Befugnis?** Vorschlag für V1: Die Perspektive filtert und ordnet nur (Linse); alle Aktionen bleiben erreichbar. Befugnisse, z. B. dass eine Entwicklerin kein Budget freigeben kann, wären eine spätere Spielvariante.
2. **Standardrolle:** Vorschlag: „Gründer/in (CEO)“ als Start, da die Partie heute aus dieser Sicht gebaut ist; Wechsel jederzeit.
3. **Umfang V1:** Vorschlag: CEO, CFO, COO, CTO, Product Owner, Entwickler/in (6 Rollen); die übrigen 8 in V2.
4. **Büro-Szene:** als kleiner Kopf des Lagebilds behalten oder in einen eigenen Reiter „Büro“ verschieben?
5. **Domänenrollen** (Maschinenbau, Anlagenbau, Medizintechnik): in V1 nur als Varianten der F&E-Leitung oder als eigene Rollen?

## Anforderungen

### Welle 1 · Grundlagen: Rollenmodell, Perspektivwahl, klare Kennzahlen
Ohne eindeutige Kennzahlen und ein festes Rollenmodell würde jedes Dashboard die bestehende Verwirrung nur neu anordnen.

#### DSH-01 Ein Name je Kennzahl (Voraussetzung, Muss, Aufwand S)
- **Anforderung:** Jede Kennzahl hat genau einen Namen, ein Symbol, eine Einheit und eine Erklärung, an einer Stelle im Kern definiert (z. B. `lib/core/kennzahlen.dart`). Alle Ansichten, Chips und Dashboards beziehen sich darauf. Wird ein Teamwert „Moral/Stimmung“ gebraucht, ist er eine eigene Kennzahl mit eigener Buchung.
- **Warum:** `reputation` heißt heute in Entscheidungs-Chips „Moral“, in der Büro-Kachel „Reputation“ und in der Erklärung „Ruf am Markt“. Kaffeepause und Überraschungen buchen ihren „Moral“- und „Zufriedenheits“-Bonus ebenfalls auf `reputation`. Rollen-Dashboards zeigen Kennzahlen getrennt nach Zuständigkeit (Ruf für CMO, Stimmung für People) – mit Doppelnamen wäre das falsch.
- **Abnahme:** Unit-Test: jede in Widgets angezeigte Kennzahl stammt aus dem Katalog; kein Chip „Moral“ zeigt `reputation`.
- **Beleg:** `lib/render/ereignis_karte.dart:96`, `lib/render/buero_ansicht.dart:200` und `:312-316`, `lib/render/kennzahl_info.dart`.

#### ROL-01 Rollenkatalog mit drei Ebenen im Kern (Muss, Aufwand M)
- **Anforderung:** Ein headless Katalog (`lib/core/perspektive.dart`) definiert je Rolle:
  - Name, Ebene (Führung, Leitung, Umsetzung) und Kernfrage,
  - Kennzahlen mit Priorität und zuständige Aufgabenarten,
  - bevorzugte Bereiche und Phasen sowie zugeordnete Lernziele.

  Umfang laut Tabelle „Rollenmodell“. Projektarten können Varianten liefern, etwa F&E-Leitung mit Zulassung bei Medizintechnik.
- **Warum:** Die Rollen existieren nur als Personal (`RollenKatalog`) mit Stundensatz und Leistung. Für Perspektiven braucht es dieselbe Struktur als Sichtweise – testbar und ohne UI-Abhängigkeit (Schichtentest ARC-02).
- **Abnahme:** Unit-Test: jede Rolle hat Kernfrage, 3–6 Kennzahlen, mindestens eine Aufgabenart und mindestens einen Zielbereich; alle referenzierten Kennzahlen existieren (DSH-01).
- **Beleg:** `lib/core/vertrag.dart:137-240` (RollenKatalog), `lib/core/heute.dart:25-33` (OffeneArt).

#### ROL-02 Perspektive wählen und jederzeit wechseln (Muss, Aufwand S)
- **Anforderung:**
  - **Beim Start:** Die Startauswahl bekommt einen Schritt „Aus welcher Rolle spielst du?“ mit Vorschlag (siehe offene Entscheidung 2).
  - **Im Spiel:** In der Kopfzeile zeigt ein Chip die aktive Rolle (Symbol und Kürzel, z. B. „CFO“); ein Tipp öffnet die Rollenauswahl, ein zweiter wählt. Der Wechsel wirkt sofort, ohne Ladezeit, und wird kurz bestätigt („Ansicht: CFO“).
  - **Keine neue Ebene:** Die Perspektive ist ein Filter auf den bestehenden Bereichen (Review 9 UX-03).
- **Warum:** Die Kopfzeile bietet heute Tag, Kasse, Glocke, Ziel und Menü für alle gleich; ein Rollenwechsel muss ohne Umweg über Einstellungen gehen, sonst wird er nicht genutzt.
- **Abnahme:** Widget-Test: Rollenwechsel in höchstens zwei Tipps aus jedem Bereich; Crawler (VK-12) findet den Chip in allen Bereichen.
- **Beleg:** `lib/spiel/spiel_shell_kopf.dart`, `lib/render/start_auswahl.dart`.

#### ROL-03 Die Perspektive ist eine Linse, keine Regeländerung (Muss, Aufwand S)
- **Anforderung:** Der Rollenwechsel ändert nur, was gezeigt, wie es geordnet und welche Aufgaben hervorgehoben werden. Simulation, Zufall, Buchungen und Siegbedingungen bleiben identisch (SIM-01). Jede Funktion bleibt aus jeder Rolle erreichbar, notfalls über „Weitere“.
- **Warum:** Sonst würde die Wahl der Rolle das Spielergebnis beeinflussen, und die Balance-Gates (BAL-01, QS-06) wären je Rolle neu zu kalibrieren.
- **Abnahme:** Business-Test: dieselbe Partie mit 100 Spieltagen und Rollenwechsel an jedem Tag ergibt bitgleich denselben Spielstand wie ohne Wechsel.
- **Beleg:** `lib/core/economy.dart`, `test/business/`.

#### ROL-06 Rolle wird gespeichert (Muss, Aufwand S)
- **Anforderung:** Die aktive Rolle steht im Spielstand (je Partie), die bevorzugte Rolle im Spielerprofil (Vorgabe für neue Partien). Die Spielstand-Version wird erhöht, ältere Stände laden mit der Standardrolle.
- **Warum:** Wer als CFO spielt, will nach dem Fortsetzen nicht wieder im CEO-Lagebild landen.
- **Abnahme:** Rundreise-Test: Rolle wählen → speichern → neu laden → gleiche Rolle; Migrationstest von der aktuellen Version.
- **Beleg:** `lib/core/spielstand.dart` (`spielstandVersion`), `lib/spiel/spieler_profil.dart`.

---

### Welle 2 · Rollen-Dashboards
Jede Rolle startet im eigenen Lagebild; es zeigt wenige Kennzahlen, das Dringendste zuerst, und jede Kachel führt zur passenden Funktion.

#### DSH-02 Lagebild je Rolle als Startseite (Muss, Aufwand L)
- **Anforderung:** Der Bereich „Büro“ wird zum „Lagebild“ der aktiven Rolle. Oben steht die Rollen-Kernfrage mit einer Ampel (z. B. CFO: „Reicht das Geld? – Ja, 37 Tage“). Darunter folgen höchstens 6 Kennzahl-Widgets und höchstens 3 Aufgaben, ohne Scrollen sichtbar auf 393 × 852 dp. Die Büro-Szene bleibt als kompakter Kopf erhalten (siehe offene Entscheidung 4).
- **Warum:** Das Büro zeigt heute Heute-Karte, Szene, 7 Kennzahl-Kacheln, Rivalen-Karte und Kaffeepause gleichzeitig, für alle gleich. Der Spieler muss selbst filtern, was zählt.
- **Abnahme:** Widget-Test je Rolle aus V1: sichtbare Widgets entsprechen dem Katalog, ≤ 6 Kennzahlen, ≤ 3 Aufgaben ohne Scrollen; Rundgang fotografiert jedes Lagebild.
- **Beleg:** `lib/render/buero_ansicht.dart`, `lib/spiel/heute_karte.dart`.

#### DSH-03 Ein Widget-Katalog für alle Dashboards (Muss, Aufwand M)
- **Anforderung:** Feste Bausteine im Design-System:
  - **Bausteine:** Kennzahl-Kachel (Wert, Trend gegenüber gestern, Ziel, Ampel), Fortschrittsbalken (Ist/Soll), Mini-Verlauf (Sparkline 14 Tage), Top-3-Liste, Aufgaben-Karte, Risiko-Ampel.
  - **Datenquelle:** Jeder Baustein bekommt seine Daten aus dem Kennzahl-Katalog (DSH-01) und formatiert über `core/format.dart`.
  - **Tipp:** Er öffnet die Detail-Funktion (Phase und Untertab nach VK-01-Regel) oder die Kennzahl-Erklärung.
- **Warum:** Ohne festen Katalog entstehen je Rolle neue Einzelanfertigungen mit eigenen Formaten. Genau das ist bei Geldbeträgen passiert („45000 EUR“ neben „10.000 €“, Review 9 TXT-04).
- **Abnahme:** Golden- oder Widget-Test je Baustein in Normal-, Warn- und Kritisch-Zustand; Crawler: jede Kachel hat eine Wirkung.
- **Beleg:** `lib/ui/komponenten/kennzahl.dart`, `lib/render/kennzahl_info.dart`, `lib/core/format.dart`.

#### DSH-04 Priorisierung und automatische Anordnung (Muss, Aufwand M)
- **Anforderung:** Die Reihenfolge im Lagebild folgt festen Regeln:
  1. Kennzahlen im kritischen Zustand,
  2. die Kernkennzahlen der Rolle nach Priorität,
  3. der Rest.

  **Globale Warnsignale** (Reichweite < 5 Tage, Insolvenzgefahr, Pipeline rot vor Release, Kunde kurz vor Kündigung) erscheinen in jeder Rolle oben, mit Hinweis auf die zuständige Rolle.

  **Stabile Anordnung:** Innerhalb eines Spieltags bleibt die Reihenfolge stabil, damit nichts unter dem Finger springt; neu sortiert wird beim Tageswechsel. Die Regeln sind deterministisch und testbar.
- **Warum:** Das Konzept verlangt eine Neuanordnung je Situation. In einer Simulation mit schnellem Takt (Auto-Takt, Zeitsprünge) würde eine Sortierung bei jeder Änderung das Bild unruhig machen.
- **Abnahme:** Unit-Test der Sortierfunktion mit Zuständen (alles grün, CFO-kritisch, CTO-kritisch); Widget-Test: Reihenfolge ändert sich während eines Tages nicht.
- **Beleg:** `lib/core/heute.dart` (Prioritäten der offenen Sachen), `lib/core/juice.dart` (`warnStufe`).

#### DSH-05 Rolleninhalte nach Katalog (Muss, Aufwand M)
- **Anforderung:** Die Lagebilder der V1-Rollen zeigen die Kennzahlen aus der Tabelle „Rollenmodell“, jeweils mit Ziel- oder Grenzwert, soweit das Spiel einen kennt:
  - **CEO:** Sterne/Ziele, Kapital vs. Ziel, Firmenwert, Verzug, Kundenlaune, Marktrennen
  - **CFO:** Kasse, Reichweite, Ergebnis, Forderungen, Schulden, Kosten vs. Preis je Punkt
  - **COO:** Sprint-Punkte, Auslastung, Verzug, Release-Termin, Hürden, Teamleistung
  - **CTO:** Qualität, Tech-Debt, Bugs, CI, Reverts, Review-Quote
  - **Product Owner:** Backlog, Sprintziel, Schätzgenauigkeit, Kundenforderungen
  - **Entwickler/in:** eigene Karten, Merge Requests, Review-Anfragen, Bugs, Aufgabe des Tages

  Beispiele für Ziel- oder Grenzwerte: Kapitalziel, Qualität ≥ 58, Reichweite > 5 Tage.
- **Warum:** Die Zuordnung macht aus vorhandenen Daten eine Antwort auf die Kernfrage der Rolle, statt alle Werte allen zu zeigen.
- **Abnahme:** Unit-Test: jede Rolle liefert ihre Kennzahlen mit korrekten Werten aus einem festen Spielstand (Snapshot); Abweichung vom Katalog lässt den Test scheitern.
- **Beleg:** siehe Spalte „Datenquelle“ im Rollenmodell.

#### DSH-06 Weniger gleichzeitig sichtbar – messbar (Muss, Aufwand S)
- **Anforderung:** Je Bildschirm gelten Obergrenzen, die ein Test misst:
  - **Lagebild:** ≤ 6 Kennzahlen, ≤ 3 Aufgaben, ≤ 12 tippbare Elemente ohne Scrollen.
  - **Kopfzeile:** Tag, Kasse und eine rollenrelevante Kennzahl (z. B. CTO: Qualität statt Reichweite).

  Alles andere liegt hinter „Mehr“ oder in den Bereichen.
- **Warum:** Heute zählt der Crawler 20–28 tippbare Elemente je Bildschirm; die Kopfzeile ist so voll, dass sie Text verkleinert oder überläuft (Review 11 UX-14, Review 12 VK-10).
- **Abnahme:** Test zählt sichtbare Kennzahlen, Aufgaben und tippbare Elemente im Lagebild jeder V1-Rolle und scheitert über den Grenzen.
- **Beleg:** `lib/spiel/spiel_shell_kopf.dart`, Crawler-Ergebnisse Review 12/13.

---

### Welle 3 · Situative Aufgaben je Rolle
Aufgaben entstehen aus der Lage im Spiel, landen bei der zuständigen Rolle und führen mit einem Tipp zur Funktion, die sie löst.

#### AFG-01 Aufgabenmodell mit Zuständigkeit (Muss, Aufwand M)
- **Anforderung:** Eine offene Sache trägt zusätzlich zuständige Rolle(n), Dringlichkeit (Info, Wichtig, Kritisch), Ursache (Kennzahl oder Ereignis), Frist in Spieltagen und die Folge beim Ignorieren. Die sieben heutigen Arten werden zugeordnet:

  | Aufgabenart | Zuständige Rollen |
  |---|---|
  | Reichweite | CFO, CEO |
  | Sprint | Product Owner, Scrum Master, COO |
  | Entscheidung | je Kategorie der Situation (Kunde → CMO, Technik → CTO, Team → People, Wachstum → CEO) |
  | Release | DevOps, COO |
  | Hotfix | DevOps, CTO, Entwickler |
  | Rätsel | Entwickler, QA |
  | Pipeline | DevOps, Entwickler, CTO |
- **Warum:** Heute erscheinen alle Aufgaben für alle gleich in einer Heute-Karte; welche Rolle handeln müsste, bleibt offen.
- **Abnahme:** Unit-Test: jede `OffeneArt` hat mindestens eine zuständige Rolle; jede Rolle aus V1 hat mindestens eine Aufgabenart.
- **Beleg:** `lib/core/heute.dart:25-60`, `lib/core/situationen.dart` (Kategorien).

#### AFG-02 Neue Aufgaben aus vorhandenen Spielsignalen (Muss, Aufwand M)
- **Anforderung:** Weitere Aufgabenarten entstehen nur aus Zuständen, die das Spiel bereits berechnet – kein neuer Zufall:

  | Signal (Auslöser) | Rolle | Aufgabe |
  |---|---|---|
  | Tech-Debt über Schwelle | CTO, Architekt | Refactoring einplanen |
  | Bug älter als N Tage | QA | Bug-Jagd |
  | Kundenlaune fällt | CMO, Product Owner | Abnahme oder Gespräch vorbereiten |
  | Auslastung > 100 % | Scrum Master, COO | Umfang kürzen oder aufstocken |
  | Einarbeitung läuft | People, Senior | Mentoring |
  | Rivale führt im Marktrennen | CEO, CMO | Gegenmaßnahme wählen |
  | Forderung offen | CFO | Abnahme oder Rechnung nachhalten |
  | Hürde eingetreten | Scrum Master | Impediment lösen |
  | Zulassungs-Meilenstein (Medizintechnik) | F&E-Leitung | Nachweis vorbereiten |
  | Aufgabe des Tages offen | Junior | Lernkarte |

  Jede Aufgabe verweist auf eine bestehende Funktion (Team-Regel, Investition, Aufstocken, Planning, Release, Hotfix, Bug-Jagd, Weiterbildung, Akademie).
- **Warum:** Das Konzept verlangt, dass Aufgaben „in der jeweiligen Situation aufpoppen“ und „mit den Funktionen verknüpft“ sind. Die Signale und Funktionen existieren, sind aber nicht als Aufgaben sichtbar.
- **Abnahme:** Unit-Test je Signal: Zustand herstellen → Aufgabe erscheint bei der richtigen Rolle; Zustand beheben → Aufgabe verschwindet; Determinismus-Test über 90 Tage.
- **Beleg:** `lib/core/economy.dart` (`techDebt`, `openBugs`), `lib/core/gegenspieler.dart:68` (Kundenlaune) und `:214` (MarktRennen), `lib/core/team.dart`, `lib/core/huerden.dart`, `lib/core/kunde.dart`.

#### AFG-03 Jede Aufgabe führt zur lösenden Funktion und erledigt sich selbst (Muss, Aufwand S)
- **Anforderung:** Der Tipp auf eine Aufgabe öffnet genau die Funktion, die sie löst (Bereich, Phase, Untertab, ggf. vorausgewählte Aktion – nach der VK-01-Regel). Ist die Ursache behoben, verschwindet die Aufgabe ohne eigenes Abhaken und wird kurz als erledigt gemeldet. Aufgaben ohne lösende Funktion gibt es nicht.
- **Warum:** Erst die Verknüpfung macht aus einer Meldung eine Handlung. Review 12 hat gezeigt, wie leicht Sprungziele falsch landen (Rätsel → Kommunikation).
- **Abnahme:** Verknüpfungs-Test (VK-12-Muster) für jede Aufgabenart: Ziel stimmt; nach Lösen ist die Aufgabe weg.
- **Beleg:** `lib/spiel/spiel_shell_teil_ansicht.dart` (`_heuteAktion`), `test/widget/verknuepfungen_test.dart`.

#### AFG-05 Takt und Begrenzung der Aufgaben (Muss, Aufwand S)
- **Anforderung:**
  - **Anzahl:** Je Rolle sind höchstens 3 offene Aufgaben sichtbar (die dringendsten); weitere zählt ein Hinweis („+2 weitere“).
  - **Dialoge:** Als Dialog unterbricht höchstens eine kritische Aufgabe pro Spieltag. Alle anderen erscheinen nur im Lagebild, in der Glocke und als Badge (Review 9 UX-02: eine Karte zur Zeit).
  - **Kein Geld:** Aufgaben bringen kein Geld außerhalb der regulären Buchungen; das Ökonomie-Gate (Review 11 QS-06) prüft das.
- **Warum:** Mehr Aufgaben ohne Takt würden die Informationsflut, die das Konzept beseitigen soll, nur verlagern. Die Kaffeepause hat gezeigt, wie schnell ein Spielelement zur Geldquelle wird (Review 12 VK-06).
- **Abnahme:** Business-Test über 90 Tage: nie mehr als ein Aufgaben-Dialog je Tag; Widget-Test: höchstens 3 Aufgaben je Rolle sichtbar; Ökonomie-Gate grün.
- **Beleg:** `lib/spiel/spiel_shell_teil_overlay.dart` (Dialog-Warteschlange), `test/business/qa03_oekonomie_gate_test.dart`.

#### AFG-04 Eskalation über die Hierarchie (Soll, Aufwand M)
- **Anforderung:** Eine Aufgabe, die bis zu ihrer Frist nicht gelöst ist, steigt eine Ebene höher (Umsetzung → Leitung → Führung). Dort wird sie als „eskaliert“ markiert, mit der eingetretenen oder drohenden Folge („Pipeline seit 3 Tagen rot – Release in Gefahr“). Wer in der höheren Rolle spielt, sieht so, welche Probleme von unten kommen; wer unten spielt, sieht, wann es ernst wird.
- **Warum:** Das macht den Lerneffekt des Rollenmodells spielbar: Probleme wandern in echten Firmen genau so nach oben. Es nutzt nur vorhandene Fristen und Folgen.
- **Abnahme:** Unit-Test: Aufgabe ungelöst über die Frist → erscheint bei der nächsthöheren Rolle als eskaliert; nach Lösung verschwindet sie auf allen Ebenen.
- **Beleg:** `lib/core/heute.dart`, ROL-01 (Ebenen).

#### AFG-06 Wer hat was offen? (Kann, Aufwand S)
- **Anforderung:** Für die Führungsrollen gibt es eine Übersicht „Offen im Team“: je Rolle die Anzahl offener und eskalierter Aufgaben, ein Tipp wechselt in diese Perspektive.
- **Warum:** CEO und COO brauchen den Blick über die Ebenen, ohne jede Rolle einzeln zu öffnen.
- **Abnahme:** Widget-Test: Zählung stimmt mit den Aufgaben je Rolle überein; Tipp wechselt die Perspektive.
- **Beleg:** AFG-01.

---

### Welle 4 · Ordnung, Lernen und Absicherung
Bereiche und Analyse folgen der Rolle, Rollen werden erklärt, und alles hält auf kleinen Geräten und unter Tests.

#### DSH-07 Bereiche und Werkzeuge nach Rolle ordnen (Soll, Aufwand M)
- **Anforderung:**
  - **Reihenfolge:** Phasen und Untertabs erscheinen je Rolle in sinnvoller Reihenfolge (CFO: Finanzen zuerst; Entwickler/in: Entwicklung › Code-Review zuerst; DevOps: Integration › Pipeline zuerst).
  - **Weitere:** Für die Rolle nachrangige Phasen liegen unter „Weitere“, bleiben aber mit einem Tipp erreichbar (ROL-03).
  - **Badges:** Bereich-Badges zählen nur Aufgaben der aktiven Rolle plus globale Warnsignale.
- **Warum:** Heute sieht jede Rolle dieselben 34 Ansichten in derselben Reihenfolge.
- **Abnahme:** Widget-Test je V1-Rolle: erste Phase und erster Untertab entsprechen dem Katalog; Badge-Zahl entspricht den Aufgaben der Rolle.
- **Beleg:** `lib/core/werkzeug_untertabs.dart`, `lib/spiel/spiel_shell_navigation.dart` (Badges).

#### DSH-08 Analyse nach Rolle filtern (Soll, Aufwand S)
- **Anforderung:** Die Analyse zeigt zuerst die Diagramme der aktiven Rolle (CFO: Kapitalverlauf, Burn-Rate, Geldfluss; CTO: Qualität, Bugs, Tech-Debt). Die übrigen liegen eingeklappt darunter. Die Erklärung „Was zeigt das?“ nennt die Bedeutung aus Sicht der Rolle.
- **Warum:** Die Analyse zeigt heute 12 Diagramme untereinander für alle gleich.
- **Abnahme:** Widget-Test: die ersten sichtbaren Diagramme gehören zur aktiven Rolle.
- **Beleg:** `lib/render/analyse_seite.dart` (12 Diagramm-Karten).

#### DSH-09 Darstellung, Zugänglichkeit und Leistung (Muss, Aufwand S)
- **Anforderung:**
  - **Robust:** Lagebilder und Rollenauswahl laufen bei 360 × 640 dp und 130 % Schrift ohne Überlauf.
  - **Zugänglich:** Jedes Widget hat ein Semantik-Label („Kasse 10.000 Euro, Reichweite 37 Tage, Zustand gut“). Bedeutung trägt nie nur die Farbe (Ampel mit Symbol und Text).
  - **Schnell:** Kein Widget rechnet Simulationen im `build` (PERF-01); ein Rollenwechsel braucht weniger als 100 ms.
- **Warum:** Dashboards verdichten Information; ohne diese Regeln entstehen genau die Überläufe und unlesbaren Verkleinerungen, die Review 11 und 12 in der Kopfzeile gefunden haben.
- **Abnahme:** Rundgang-Varianten „gross“ und „klein“ grün für jedes V1-Lagebild; `labeledTapTargetGuideline` erfüllt; Zeitmessung des Rollenwechsels im Widget-Test.
- **Beleg:** `tool/rundgang/rundgang_test.dart`, `lib/spiel/spiel_beratung_rechner.dart`.

#### DSH-10 Tests und Messung der Übersichtlichkeit (Muss, Aufwand S)
- **Anforderung:** Für jede V1-Rolle laufen in der CI:
  1. **Widget-Test:** Inhalte und Grenzen nach DSH-05 und DSH-06.
  2. **Crawler:** Alle Elemente des Lagebilds wirken, Rückwege stimmen (VK-12).
  3. **Rundgang:** Ein Foto je Lagebild.
  4. **Determinismus-Test:** wie in ROL-03.

  Die Messgrößen (sichtbare Kennzahlen, Aufgaben, tippbare Elemente) stehen im Testprotokoll, damit sich die Übersichtlichkeit über die Zeit vergleichen lässt.
- **Warum:** „Aufgeräumt“ ist sonst Geschmackssache; mit Zahlen lässt sich prüfen, ob die Rollen-Ansicht wirklich weniger zeigt.
- **Abnahme:** CI-Job „Perspektiven“ grün; Protokoll mit den Messgrößen als Artefakt.
- **Beleg:** `.github/workflows/test-matrix.yml`, `test/widget/verknuepfungen_test.dart`.

#### ROL-04 Rollen erklären und lehren (Soll, Aufwand M)
- **Anforderung:** Jede Rolle hat eine kurze Rollenkarte: Verantwortung, Kernfrage, worauf sie achtet, typische Entscheidungen. Sie erscheint beim ersten Wechsel in die Rolle und ist in der Akademie und den Lernzielen verlinkt. Lernziele werden Rollen zugeordnet, z. B. Schätzen → Product Owner, Bilanz lesen → CFO, Code-Review → Entwickler/in.
- **Warum:** Commit & Co. ist eine Lernumgebung; der Wechsel der Perspektive ist selbst ein Lerninhalt – wer CFO spielt, soll verstehen, warum Reichweite wichtiger ist als Qualität, und umgekehrt.
- **Abnahme:** Jede Rolle hat eine Rollenkarte; Widget-Test: erster Wechsel zeigt die Karte, weitere nicht; Lernziele-Seite zeigt je Lernziel die Rolle.
- **Beleg:** `lib/core/lernziele.dart`, `lib/render/akademie_ansicht.dart`.

#### ROL-05 Einstieg je Rolle im Tutorial (Kann, Aufwand S)
- **Anforderung:** Das Tutorial bekommt je V1-Rolle ein kurzes Kapitel „Dein erster Tag als …“ mit drei Schritten (Lagebild lesen, erste Aufgabe lösen, Perspektive wechseln).
- **Warum:** Das Tutorial erklärt heute in 8 Textkapiteln das ganze Spiel auf einmal; ein rollenbezogener Einstieg passt zur reduzierten Ansicht.
- **Abnahme:** Tutorial zeigt das Kapitel der gewählten Rolle zuerst.
- **Beleg:** `lib/render/tutorial_skin.dart`.
