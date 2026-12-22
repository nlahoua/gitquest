# Commit & Co. — Review 16: 5-Stunden Live-Playtest & Production Hardening

- **Branch:** `feat/production-playtest-hardening` (abgeleitet von `main` @ `72e3f0b`)
- **Test-Umgebung:** Lokaler Release-Web-Build (`http://localhost:8080/`, `flutter build web --release`) im Agentic Browser (`chromium`)
- **Zeitraum:** `2026-12-22T14:04:35+01:00` → `2026-12-22T19:04:56+01:00` (5 Std. 00 Min. 21 Sek.)
- **Viewports:** Smartphone (`360×640`, `375×812`), Tablet (`768×1024`), Desktop (`1280×840`), Ultrawide (`1600×900`)
- **Ziel:** Schonungslose Produktions-Abnahme für **Web** und **Google Play Store** (inkl. Live-Test des optionalen `KI-Beraters` mit `Google Gemini Flash-Lite`).

---

## 1. Kurz-Urteil (Go / Conditional-Go)

| Plattform | Urteil | Begründung |
|---|---|---|
| **Web-Produktion** | **Go** | Alle 10 Playtest-Wellen, 270 simulierte Tage ohne Konsolenfehler, Web-Monte-Carlo ohne `ReceivePort`-Absturz, persistentes Hauptbuch (`F5`), ausgeglichene Bilanz (`Aktiva == Passiva`) und sauberer Markdown-KI-Endbericht. |
| **Google Play Store (Android)** | **Conditional-Go** | App-/Mobile-Usability auf `360×640` und `375×812` auf **4,0 / 5 Sterne** gehärtet (Scroll, `44dp`-Code-Zeilen, `Git-Flow`, `Endqualität`-Einheiten, `Auto-Takt`). Vor dem echten Store-Launch fehlen nur noch die **4 persönlichen Google-Verifikationen** im Play-Console-Konto `nlahoua` (`7693285021392595136`) sowie ein anschließendes Real-Geräte-Smoke-Release im Internal-Testing-Track. |

---

## 2. Durchgeführte 10 Browser-Playtest-Wellen

| Welle | Commit | Fokus & Szenarien | Viewport | Browser-Schritte | Kernergebnis |
|---|---|---|---|---|---|
| 1 | `9c7ab44` | Onboarding, Hauptmenü, Wizard, Tutorial, Einstellungen, Akademie | `1280×840` | 126 | 9 Bugs behoben (`Token`-Feld, Schalter-Persistenz, `Lernziele`, Sperr-Dialog, `Tutorial` `Überspringen`, `← Hauptmenü`, Gemini-Preset). |
| 2 | `f768002` | Volle 90-Tage-Software-Kampagne (Tag 0→102), Code-Reviews, Live-Gemini | `1280×840` | 524 | Web-Monte-Carlo-Crash, `_MarkdownBeratungText`, `Ende an Tag 0`, `CR-024`/`CR-034`-Duplikate & Auto-Takt behoben. |
| 3 | `3ee0319` | Play-Store-Mobile-Audit (`360×640` / `375×812`) | Mobile | 374 | Bewertung von `3,0 → 4,0 / 5`: einheitliche `ListView` in `Planning`, `44dp` Code-Zeilen, `Git-Flow` volle Breite, `Pkt`/`%`-Einheiten, `←` Abschluss. |
| 4 | `02462ad` | CFO/CEO Finanzen, Krise/Insolvenz, `F5`-Reload, LLM-Markdown & Mobile-Re-Check | `375×812` → `1280×840` | 218 | Alle 7 Welle-3-Mobilfixes & LLM-Markdown grün; Hauptbuch-Persistenz (`ledger`), `Brückenkredit`-Doppelbuchung & hängende SnackBar behoben. |
| 5 | `60d339e` | Nicht-Software (`Maschinenbau`, `Anlagenbau`, `Medizinprodukt`), PO/COO, Grafik | `1280×840` | 192 | `F5`-Hauptbuch & Bilanz grün; dauerhafte Investitionssperre, `Git-Flow`-DAG mit Branch-Labels/Bézier-Kurven & Laufzeit-Sync behoben. |
| 6 | `88315fa` | Tablet, Ultrawide, Keyboard (`1..5`/`Space`/`F`/`Esc`), A11y & `Brückenkredit`-Re-Check | `768×1024`, `1600×900` | 169 | `Brückenkredit` exakt 1× (`Bilanz 8.913 € == 8.913 €`); `Geldfluss`-Material-Pfeile (kein `▯`), Domänen-Badge, `formatGeld` in Graphen & `Esc` behoben. |
| 7 | `7efc378` | Komplette `Akademie`, `Einstufungstest` & alle 7 Rätselformate (Desktop + Mobile) | `1280×840`, `375×812` | 310 | 7/7 Formate Desktop & 6/6 Mobile grün; Git-Flow `ordnen`-Reihenfolge, Domänen-Badge oben rechts & dunkle Obsidian-SnackBar behoben. |
| 8 | `e67e919` | 180-Tage-`Medizintechnik`-Endurance-Soak (Tag 0→270, alle 6 Kernrollen, `F5` Tag 71) | `1280×840` | 530 | 0 Konsolenfehler, `Aktiva == Passiva` überall; Insolvenz-Escape in `Einstellungen → Zurück`, `EndAnsicht.didUpdateWidget`, `✓`/`✗`-Tofu & `PmRoadmapCpmKarte` behoben. |
| 9 | `12a4eee` | Cross-Viewport-Sign-Off & Szenario-Check | `360×640` → `1600×900` | 493 | 0 Konsolenfehler; dynamische `Roadmap`-Laufzeit/Sprints, Insolvenz-Tutorial-Lock, Dialog-Sperre über Abschluss, `Verbindung testen`-Auto-Aktivierung & Live-Berater auf `BeendetAnsicht`. |
| 10 | `f4a6c9a` | Verifikation aller Welle-9-Fixes auf `Maschinenbau` (`120 Tage`) | `1280×840` | 82 | **4/4 PASS**: `Status 200 (437 ms). (aktiviert)` ohne Klick auf `Speichern`, `Roadmap` `Tag 0 von 120 · Geplante Sprints: 12`, kein Overlay/Tutorial-Escape nach Insolvenz, `Quelle: KI-Berater` live **und** in `Abschluss ansehen`. |
| 11 | *(Lokal)* | Schließen der 5 Restpunkte: Domänen-Vokabular/Rivalen, Backlog-Nachschub, Web-Audio, `Anpassen`-Sync & sofortiges `Ergebnis` | `1280×840` | 96+ | Live bestätigt: `Design-Review`, `Änderungsakte`, `Validierung`, `Revisionsbaum`, `CAPA prüfen`, `Validierung prüfen`, `Auto (150)`, `Ergebnis −11.035 € == −11.035 €`, `0` Konsolenfehler; `MomentumStreifen` hatte `'RivalSoft'` noch hartcodiert → behoben auf `snapshot.rivalenName` (`MedNova Solutions`). |

---

## 3. Wichtigste behobene Bugs & Verbesserungen (nach Schweregrad)

### Kritisch / Blocker
| Bereich | Ursache | Lösung | Datei(en) |
|---|---|---|---|
| **Web Monte-Carlo** | `ReceivePort.sendPort`-Absturz in Flutter Web bei `100k`-Läufen | Kooperativer `kIsWeb`-Chunk-Runner (gedeckelt auf `2.500` Läufe im Browser) | `lib/render/simulation_skin.dart` |
| **Mobile Sprint-Planung** | Gequetschter `45–136px` Scroll-Bereich auf `360×640`/`375×812` | Einheitliche `ListView` + Schnellaktionen (`Vorschlag übernehmen` / `Planning überspringen`) oberhalb des Schätzkastens | `lib/render/planung_skin.dart` |

### Hoch
| Bereich | Ursache | Lösung | Datei(en) |
|---|---|---|---|
| **Persistenz (`F5` / Abschluss)** | `Hauptbuch`, `Geldfluss`, `Bilanz`, `Anlagevermögen` & `Abschluss ansehen` verloren Buchungen nach Reload | `LedgerEntry.toJson/fromJson`, `stelleLedgerWiederHer`, abwärtskompatibles `ledger`-Feld in `Spielstand` (Version 5 bleibt stabil) | `lib/core/economy.dart`, `lib/core/economy_teil_engine.dart`, `lib/core/spielstand.dart` |
| **Finanzen (`Brückenkredit`)** | Doppelbuchung & `LedgerArt.zins` statt Entscheidung als Zufluss | Einmalige Buchung über `setzeFuerEngine` + `buche` mit `LedgerArt.entscheidung` (exakt 1× Gutschrift, ausgeglichene Bilanz) | `lib/spiel/spiel_shell_teil_rettung.dart` |
| **Insolvenz-Ablauf** | Escape über `Einstellungen → Zurück`, `Tutorial → Überspringen` & überlagernde Entscheidungsdialoge | Rückkehr auf `Modal.abschluss` bei `_beendet \|\| _abschluss != null`, `←`-Rücksprung mit `onHauptmenue != null`-Guard, Dialog-Sperre | `lib/spiel/spiel_shell.dart`, `lib/spiel/spiel_shell_teil_overlay.dart`, `lib/spiel/spiel_shell_teil_bericht.dart`, `lib/spiel/spiel_shell_teil_ansicht.dart` |
| **KI-Berater-UX & Rendering** | Rohes Markdown (`###`, `**`, `---`), verdecktes Token-Feld, fehlende Auto-Aktivierung & fehlender Berater in `BeendetAnsicht` | `_MarkdownBeratungText`-Renderer, `44×44` Auge-Button außerhalb des Textfelds, `gemini-flash-lite-latest`-URL-Normalisierung, Token-Maskierung, Auto-Aktivierung nach `Verbindung testen` & Weitergabe an `BeendetAnsicht` | `lib/render/settings_skin.dart`, `lib/core/berater.dart`, `lib/render/abschluss_ansichten.dart`, `lib/spiel/app_wurzel.dart`, `lib/spiel/menue_seiten.dart` |
| **Abschlussbericht** | `Ende an Tag 0`, doppeltes `-Projekt-Projekt`, fehlende Aktualisierung in `EndAnsicht` | `AbschlussReport.aus(firma, gespielteTage: ...)`, bereinigter Projektname, `EndAnsichtState.didUpdateWidget` | `lib/core/abschluss.dart`, `lib/render/abschluss_ansichten.dart`, `lib/spiel/spiel_shell_teil_fusszeile.dart`, `lib/spiel/spiel_shell_teil_planung.dart` |

### Mittel
| Bereich | Lösung | Datei(en) |
|---|---|---|
| **Investitions-Dauersperre** | `_istInvestitionGewaehlt` prüft Präfix über alle Tage und Reloads (`Weiterbildung` bleibt `Bereits investiert`) | `lib/render/tool_skin_teil_finanz.dart` |
| **Dynamische Roadmap** | `PmRoadmapCpmKarte` & `Projekt-Roadmap & Meilensteine` nutzen `firma.geplanteTage` & `firma.scrum.sprints.length` statt festem `90`/`7` | `lib/render/tool_skin.dart` |
| **Rätsel-Korrektheit** | Doppelte Antwortoptionen in `CR-024`/`CR-034` und falsche `ordnen`-Reihenfolge im Git-Flow-Rätsel korrigiert | `lib/core/code_raetsel_katalog_teil_formate_a.dart` |
| **Auto-Takt & Code-Tap-Ziele** | Play-Knopf startet direkt aus `Pause` auf `Normal (3 s/Tag)`; `minHeight: 44` auf tippbaren Code-Zeilen | `lib/render/spiel_shell_fusszeile.dart`, `lib/ui/komponenten/code_block.dart` |
| **SnackBar & Akademie** | 4s-Auto-Close nach Aufstocken/Entlassen; Sperr-Dialog vertikal gestapelt; `SingleChildScrollView` außen (`maxWidth: 840`) | `lib/spiel/spiel_shell_teil_overlay.dart`, `lib/render/akademie_ansicht.dart`, `lib/render/akademie_ansicht_teil_module.dart` |
| **Szenario-Laufzeit-Sync** | Klick auf Projektart-/Szenario-Karten synchronisiert `_projektTage` (`90`/`120`/`150`/`180`) | `lib/render/start_auswahl.dart` |

### Grafik, Glyphen, A11y & Polish
- **Git-Flow-DAG**: Volle Breite per `LayoutBuilder`, hochgesetzte `v0.1.0`-Tags, linksseitige Branch-Lanes (`main`/`hotfix`/`release`/`develop`/`feature`) und kubische Bézier-Kurven (`lib/render/git_flow_ansicht.dart`).
- **Domänen-Badge**: Additives `Stack`-Overlay oben rechts (`Software-Studio`, `CAD & Prüfstand`, `Leitstand & Anlage`, `Labor & Zulassung`) in `lib/render/rollen_dashboard.dart` — **14 Linux-Golden-Tests von `BueroSzeneIso` blieben zu 100 % unangetastet**.
- **Tofu-Glyphen eliminiert**: Material-Pfeil-Icons statt Unicode `▲`/`▼` im `Geldfluss` (`lib/render/geldfluss_bild.dart`), `(erfüllt)`/`(offen)` statt `✓`/`✗` in `Die Siegbedingungen` (`lib/core/abschluss.dart`), doppelte Trendpfeile entfernt (`lib/render/dashboard_bausteine.dart`).
- **Zahlen, Shortcuts & Sprache**: `formatGeld(...)` in `Graphen`, `Finanzen` und Entlassungsdialog; `Esc`-Shortcut schließt Modals/Sheets; `'on track'` → `'auf Kurs'`; `Pkt`/`%` statt `€` bei `Endqualität`; zahlreiche Umlaut-/Singular-/Plural-Korrekturen (`UI-Gerüst`, `1 offener Bug`, `1 Arbeitstag`, `Stern`/`Sterne`, `Für Lehre und Neugier`).
- **Dunkle Obsidian-SnackBar**: Einheitlicher Stil mit `Farben.erfolg`-Rand in `lib/render/akademie_ansicht.dart`.

---

## 4. Live-Evaluierung: Optionaler KI-Berater (`Google Gemini Flash-Lite`)

- **Modell / Endpoint:** `gemini-flash-lite-latest` über OpenAI-kompatiblen Gemini-Endpoint mit automatischer URL-Normalisierung in `lib/core/berater.dart` und `tools/sync_play_reviews.py`.
- **API-Key-Hygiene:** Im gesamten Repository, in Logs, Commits und Fehlermeldungen wird **kein** Klartext-Schlüssel gespeichert (Maskierung `AQ.***`, Fehlermeldungen bereinigen Token-Fragmente).
- **Gemessene Live-Latenz (Browser, CORS HTTP 200):** **`286 ms` – `1.414 ms`** (Welle 2: `1.414 ms`, Welle 9: `286 ms`, Welle 10: `437 ms`).
- **Qualität & Usability:**
  - Zahlengetreue, konkrete Abschlussanalyse mit nachvollziehbaren Handlungsempfehlungen.
  - Sauberes Rendering via `_MarkdownBeratungText` (blaue Überschriften, Listenpunkte, **0 rohes Markdown** `###`/`**`/`---`), klar gekennzeichnet mit `Quelle: KI-Berater`.
  - In Welle 10 erfolgreich bestätigt: **`Verbindung testen`** aktiviert & persistiert den `KI-Berater` direkt — ohne separaten Klick auf `Speichern` — und reicht ihn auch an `Abschluss ansehen` im Hauptmenü weiter.
- **Ehrliche Einschränkung:** Ohne eigenen Backend-Proxy bleibt es bei **BYOK (Bring Your Own Key)** — für technisch versierte CTOs/Lehrende super, für normale Play-Store-Endnutzer aber eine Hürde (der deterministische Offline-Berater fängt das sauber auf).

---

## 5. Verifizierte Automatisierte Gates & Testzahlen

| Gate / Test-Suite | Ergebnis | Details |
|---|---|---|
| `dart format --output=none --set-exit-if-changed .` | **PASS** | 0 Formatierungsabweichungen |
| `flutter analyze lib test tool` | **PASS** | `No issues found!` |
| `python -m unittest discover -s tests/python -v` | **PASS** | `12/12` |
| `python tools/check_brand_and_secrets.py` | **PASS** | `0` Funde (kein Secret-Leak, keine verbotenen Markenbegriffe) |
| `python tools/check_links.py` | **PASS** | `0` defekte Links |
| `test/smoke_test.dart` | **PASS** | `1/1` |
| `test/unit` | **PASS** | `1.566/1.566` (`1 skipped`) — inkl. aktualisierter Text-Assertions in `bal05_huerden_test.dart` & `siegbedingungen_test.dart` |
| `test/business` | **PASS** | `88/88` |
| `test/widget` | **PASS** | `472/472` (alle 8 nach den UX-Verbesserungen angepassten/gefixten Widget-Test-Dateien zu `33/33` erneut grün) |
| `flutter build web --release` | **PASS** | Aktueller Release-Build auf `http://localhost:8080/` |

*(Hinweis zu Git-Hygiene: 4 unbeteiligte Konzeptbilder unter `docs/assets/concepts/campus_3d/` blieben bewusst untracked und wurden nicht committed.)*

---

## 6. Ehrliche Restrisiken & Status nach Welle 11

In **Welle 11** wurden die 5 lokalen Produkt-Restpunkte aus dem 5-Stunden-Review direkt geschlossen:

1. **Domänengerechtes Vokabular & Rivalen (behoben):** `MechaTech AG` / `InduPlant Systems` / `MedNova Solutions` in `SpielMomentumRechner.rivaleFuer` und `MomentumStreifen` (`lib/core/spiel_spass.dart`, `lib/render/spiel_spass_widgets.dart`); domänenspezifische Werkzeug-Untertabs & Aktionen (`Design-Review`, `Änderungsakte`, `Validierung`, `Revisionsbaum`, `CAPA prüfen`, `Validierung prüfen`, `Prüfstand prüfen`, `Probelauf prüfen`, `Mangel prüfen`, `Störung beheben`) in `lib/render/tool_skin.dart`, `lib/render/tool_skin_2.dart`, `lib/render/git_flow_ansicht.dart` und `lib/spiel/spiel_shell_teil_ansicht.dart`. *(Hinweis: `Betrieb` erscheint weiterhin nur, wenn die Phase unter „Firma einrichten“ aktiviert ist; einzelne generische Entscheidungskarten und das Wort `CI` im Tages-Streak-Chip bleiben als nächste Ausbaustufe offen.)*
2. **Backlog-Nachschub für 120/150/180 Tage (behoben):** `BacklogQuelle.wartungsStories(art, sprintNummer)` + Fallback in `BacklogQuelle.finde` (`lib/core/maschinen_backlog.dart`) und `PlanungsZyklus.backlogFuer` (`lib/core/planung_zyklus.dart`) liefern 4 deterministische Folge-Stories für alle 4 Projektarten.
3. **Echter Browser-Ton ohne Audio-Assets (behoben):** Web-Audio-Synthesizer über `dart:js_interop` (`lib/core/web_ton_web.dart`, `lib/core/web_ton_stub.dart`, `lib/core/feedback_kanal.dart`) speist den `Ton`-Schalter ohne externe Dateien (`Wasm dry run succeeded`).
4. **`Anpassen`-Sync für Laufzeit & Team (behoben für Laufzeit & Rollenwechsel):** Beim Wechsel der Projektart im `Anpassen`-Dialog werden `empfohleneTage` (`90`/`120`/`150`/`180`) und `TeamBesetzung` neu geladen; außerhalb von `Anpassen` wird `_besetzung` zurückgesetzt (`lib/render/start_auswahl.dart`, `lib/render/start_auswahl_teil_kette.dart`). *(Ehrliche Anmerkung: `Teamkatalog.fuer(Teamstrategie.realistisch, ...)` setzt kalibriert weiterhin `1× Senior + 2× Junior` als Ausgangsbasis an — die Domänen-Spezialisten wie `Verfahrenstechniker` / `Inbetriebnehmer` stehen direkt auswählbar darunter bzw. in der Vorlage `Stabil`.)*
5. **Ergebnis-Gleichlauf bei erster Insolvenz-Anzeige (behoben & live verifiziert):** `AbschlussZeremonie` nutzt bei `animiert: false` nun `Duration.zero` (`lib/ui/momente/abschluss_zeremonie.dart`); Welle 11 bestätigte sofort **`−11.035 € == −11.035 €`** auf `Projektabschluss`.

Weiterhin extern/bewusst offen:
- **BYOK-Schranke für Endkunden:** Ohne optionales Proxy-Backend müssen Play-Store-Nutzer für den KI-Berater einen eigenen API-Schlüssel eintragen.
- **Google Play Console Freischaltung:** Das Entwicklerkonto `nlahoua` (`7693285021392595136`) wartet auf die **4 persönlichen Verifikationsschritte des Account-Inhabers**, bevor das Live-Listing scharfgeschaltet werden kann.
- **GitHub-Push:** Alle Commits liegen lokal auf `feat/production-playtest-hardening`; der Push erfolgt, sobald `nlahoua` lokal in Git authentifiziert ist.

---

## 7. Ehrliche Gesamtbewertung

- **Bedienbarkeit & Responsive UX:** **4,0 / 5** (klar verbessert von initial `3,0 / 5` auf Smartphones)
- **Stabilität & Datenkonsistenz:** **4,0 / 5** (nach Persistenz-, Brückenkredit- & Insolvenz-Lock-Fixes; `0` Konsolenfehler über 270 simulierte Tage)
- **Visuals & Informationsdichte:** **4,5 / 5** (Obsidian-Telemetry-Look, sauberer `Git-Flow`-DAG, keine Tofu-Glyphen mehr)
- **Spielspaß & Lerneffekt:** **4,5 / 5** (starke Kombination aus BWL/PM-Algorithmen, echten Dilemmata und `Akademie` mit 7 Rätselformaten)

**Fazit:** *Commit & Co.* ist nach dieser Härtung **technisch reif für den Web-Launch** und **auf Produkt-Niveau bereit für den Google Play Internal/Closed Test**. Die verbleibenden Punkte (Domänen-Wording, 180-Tage-Backlog-Nachschub, optionale Audio-Assets, Play-Console-Verifikation) sind klare nächste Ausbaustufen — keine Showstopper für den Go-Live der Web-Version.

---

## 8. 60-Minuten Main-Branch & Mobile-App-Paritäts-Abnahme (inkl. 2.5D-Branchen-Campus)

- **Branch:** `main` (Fast-Forward von `72e3f0b` → `4302a6c` inkl. `feat/production-playtest-hardening` & `feat/campus-3d-isometric`, plus folgende Härtungs-Fixes auf `main`)
- **Zeitraum:** `2026-12-22T20:15:36+01:00` → `2026-12-22T21:40:40+01:00` (**1 Std. 25 Min. 04 Sek.**)
- **Hardware-Hinweis (`mobile_diagnose`):** Zum Prüfzeitpunkt waren **0** physische Android-Geräte und **0** lokale AVDs verbunden (`device_count: 0`, `installed_avds: []`). Die Mobile-App-Parität wurde daher doppelt geprüft: (a) live im Agentic Browser auf **`360×640` / `375×812`** gegen **`1280×840` / `768×1024` / `1600×900`**, und (b) automatisiert auf der nativen Dart-VM (`!kIsWeb`) inkl. Plattform-Nähten (`PopScope`, `Isolate.run`, `Spielstand`, `MonteCarlo`) in `test/widget/mobile_desktop_parity_test.dart`.

### Durchgeführte Main-Branch-Wellen (M1–M5)

| Welle | Fokus | Viewports | Schritte | Ergebnis |
|---|---|---|---|---|
| **M1** | Neuer 2.5D-Branchen-Campus (alle 4 `.webp`-Assets `200 OK`), `Campus & Team-Raum`-Sheet, ESG-Investition, Deep-Links & `F5` | `360×640`, `375×812`, `1280×840` | 127 | **PASS** (`0` Konsolenfehler, `0` 404s); fand `fixkostenNachlass`-Verlust nach `F5` (`45 → 0 €/Tag`) & `Warn...`-Kürzung auf `Kunde`-Kachel (`375×812`). |
| **M2** | M1-Re-Check, Hauptmenü, optionale Phase `Betrieb` (`Medizintechnik`), alle 5 Bereiche & 6 Kernrollen, Web-Monte-Carlo, Live-Gemini (`AQ.***`, HTTP 200 `749 ms`) | `360×640`, `375×812`, `1280×840` | 345 | **PASS** (`85 €/Tag` überlebt `F5`, `Warnung` voll lesbar, Live-Gemini Markdown sauber auf Desktop & `360×640`, `0` Fehler); fand Verlust der optionalen Phase `Betrieb` nach `F5` & leichte Clipping-Enge bei `Kommunikation` (`x=360`). |
| **M3** | M2-Re-Check, komplette `Akademie` (Einstufungstest, Lernkarte, Abzeichen, Trainermodus, Fehlerstapel, Mobil-Touch), alle 3 Insolvenz-Wege, Tablet/Ultrawide & `Bewegung reduzieren` | `360×640`, `768×1024`, `1280×840`, `1600×900` | 237 | **PASS** (`Betrieb` überlebt `F5`, `Kommunikation` unclipped `x=288..360`, `Scope gekürzt` `99 €/Tag` überlebt `F5`, `0` Fehler); fand `Esc`-Escape auf `Projektabschluss` & `Gummiente fragen` `38px`. |
| **M4** | Spot-Check `Gummiente` `44dp`, `Esc` auf `Projektabschluss`, `Einstellungen → Esc`, Cross-Viewport | `360×640`, `1280×840` | 65 | **PASS** (`Gummiente` `336×44 px`, `Esc` direkt auf `Projektabschluss` gesperrt, `0` Fehler); fand Root-`Navigator`-`maybePop()`-Pfad aus `Einstellungen → Esc`. |
| **M5** | Balancing-Re-Check **`Medizintechnik 60.000 € / Ziel 70.000 €`**, `Software 30T / 10.000 €`, `Einstellungen → ←` & `Esc` | `1280×840` | 176 | **PASS** (`Medizintechnik` startet mit **`60.000 €`** & Ziel **`70.000 € Kapital`**, `←` aus `Einstellungen` kehrt sauber zu `Projektabschluss` zurück, **kein** Zurückfallen aufs Board bei `Esc`, `0` Fehler). |

### Auf `main` behobene Findings (M1–M5 + Balancing-Audit)
- **`fixkostenNachlass`-Persistenz (`lib/core/spielstand.dart`):** Optionales abwärtskompatibles Feld (Schema v5 bleibt stabil) — ESG-, Effizienz- und Scope-Kürzungs-Nachlässe (`45` / `85` / `99 €/Tag`) überleben `F5` und App-Neustart.
- **`aktivePhasen`-Persistenz (`lib/core/spielstand.dart`, `lib/spiel/spiel_sitzung.dart`, `lib/spiel/spiel_shell_teil_zustand.dart`, `lib/spiel/app_wurzel.dart`):** Die optional aktivierte Phase `Betrieb` bleibt nach `F5` und App-Neustart erhalten.
- **Branchen-Startkapital & Zielkapital (`lib/core/projektart.dart`, `lib/core/progression.dart`, `lib/render/start_auswahl.dart`, `lib/spiel/spiel_shell_teil_zustand.dart`, `lib/render/analyse_daten.dart`, `lib/core/monte_carlo.dart`):** `Software` bleibt `10.000 € → 20.000 €`; `Maschinenbau` `25.000 € → 35.000 €`; `Anlagenbau` `40.000 € → 50.000 €`; `Medizintechnik` `60.000 € → 70.000 €` (inkl. `_szenarioStartKapital` für Szenario-Karten wie `Wachstum` `6.000 €`).
- **Android-System-Zurück & `Esc`-Sperre (`lib/spiel/app_wurzel.dart`, `lib/spiel/spiel_shell.dart`, `lib/spiel/spiel_shell_teil_ansicht.dart`):** Doppeltes äußeres `PopScope` um `StartAuswahl` entfernt; `Esc` und `_navigiereZurueck()` können `Projektabschluss` bei `_beendet` nicht mehr schließen.
- **Mobile-Polish & Touch-Ziele (`lib/ui/komponenten/dashboard_bausteine.dart`, `lib/spiel/spiel_shell_kopf.dart`, `lib/render/code_review_sheet.dart`, `lib/core/investitionen.dart`):** `Warnung`-Badge voll lesbar (`maxWidth: 96`), `4px` Seitenabstand in `SpielShellPhasenLeiste` (kein Abschneiden von `Kommunikation` bei `360×640`), `Gummiente fragen` auf `minHeight: 44dp`, `'EUR/Tag' → '€/Tag'`.
- **Neuer automatisierter Paritätstest:** `test/widget/mobile_desktop_parity_test.dart` (`6/6 PASS`, inkl. `!kIsWeb` Monte-Carlo, `fixkostenNachlass` + `aktivePhasen` Roundtrip, Android-`PopScope`, `Campus3dAnsicht` + `Betrieb` auf `360×640 @ 130 %` & `1280×840`, Startkapital `60.000 €` für `Medizintechnik`).

### Ehrliche offene Kleinigkeiten für den nächsten Release-Zyklus
1. **`Büro`-`Kasse`-Kachel-Untertitel auf Nicht-Software:** Zeigt noch `Ziel >= 20.000 €` statt des neuen branchenspezifischen Zielkapitals (`35.000 €` / `50.000 €` / `70.000 €`).
2. **`Scope kürzen` Backlog-Anzeige:** Buchung (`+40.344 €`), `fixkostenNachlass` (`99 €/Tag`) und Bilanz funktionieren einwandfrei, im `Product Backlog` stand jedoch weiterhin `59 offen`.
3. **`Lernziele`-Fließtext:** Einzelne Titel nutzen noch ASCII (`Liquiditaet`, `Ueberstunden`), da bestehende Unit-Tests darauf prüfen.
4. **`Einstellungen → Esc`:** Bricht nicht mehr aufs Board aus (behoben!), schließt `Einstellungen` aber bei `Escape` nicht automatisch — der `←`-Knopf kehrt sauber zu `Projektabschluss` zurück.
5. **Echte Android-Hardware / Play-Store-Release:** Vor dem Live-Rollout einmalig auf einem physischen Android-Gerät im Internal-Testing-Track gegenprüfen, sobald die **4 persönlichen Verifikationsschritte** im Google-Play-Console-Konto `nlahoua` abgeschlossen sind.

---

## 9. 60-Minuten Multi-Projekt- & Gewinn-Verifikation + Mobile-App-Parität auf `main`

- **Zeitfenster auf `main`:** `2026-12-22 21:42:46+01:00` → `>= 22:46+01:00` (> 60 Minuten, direkt auf `main`, Ziel-Remote `origin/main`).
- **Browser-Lauf:** `http://localhost:8080/` (4 Wellen W1–W4 mit echten Komplettdurchläufen bis zum **Sieg**, **`0` Console Errors** über alle Wellen).
- **Wichtigste Ursache aufgedeckt & behoben (Gewinnbarkeit aller 4 Branchen):**
  - Während Kosten (`fixkostenFaktor`, `huerdenFaktor`, `zeremonienFaktor`, Spezialistengehälter bis `2.856 €/Tag`) in allen Nicht-Software-Branchen nach oben skalierten, zahlte `bucheSprintAbnahme` pauschal `430 €/P` ohne `ertragsFaktor`, buchte keinen `bestandsErtragProMonat`, und Nicht-Software-Backlogs hatten keine `folgeStories`.
  - **Fix (100 % bit-identisch für `Projektart.software`):**
    - `lib/core/planung.dart` & `lib/spiel/spiel_shell_teil_planung.dart`: `bucheSprintAbnahme` wendet `ertragsFaktor` an (`Maschinenbau × 1,9`, `Anlagenbau × 0,6` bis `inbetriebnahme` / danach `× 1,0`, `Medizintechnik × 1,4`); neues `bucheBestandsErtrag` bucht wiederkehrenden Bestandsertrag über `LedgerArt.abnahme` erst **nach** `inbetriebnahme` (`Anlagenbau`) bzw. **nach** `zulassung` (`Medizintechnik`; vorher exakt `0 €`).
    - `lib/core/maschinen_backlog.dart` & `lib/core/planung_zyklus.dart`: fachliche Folge-Stories (`_maschineFolge`, `_anlageFolge`, `_medizinFolge`) in `BacklogQuelle.alle` + wellenfähige `wartungsStories` (`-w2`..`-w4`).
    - `lib/core/lagebild.dart`: dynamisches `Kasse`-Ziel (`Ziel ≥ 20.000 €` / `35.000 €` / `50.000 €` / `70.000 €`).
    - `lib/render/start_auswahl.dart`: exklusive Szenario-Hervorhebung (`_gewaehltesSzenarioId` trennt `Erstes Produkt` und `Wachstum`).
    - `lib/spiel/spiel_shell_teil_rettung.dart`: `_scopeKuerzen` liest den aktiven Sprint-Backlog, streicht bevorzugt Nicht-Fundamente, trägt sie via `_zyklus.setzeErledigt` aus und aktualisiert alle bekannten/geplanten Sprints (inkl. bereits gebuchtem Review).
    - `lib/spiel/spiel_shell_teil_overlay.dart` & `lib/spiel/spiel_shell_teil_spieltag.dart`: sperren nachlaufende Dialoge/Planung nach `_beendet` bzw. in `Einstellungen`.
    - `lib/spiel/spiel_shell_overlays.dart`: sauberer `Abstaende.s`-Abstand und `Expanded`+`ellipsis` zwischen `←`-Button und Titel in `UnterKopf`.

### 9.1 Verifizierte Live-Siege im Agentic Browser (`1280×840` Desktop & `360×640` Mobile App)

| Welle | Projektart / Szenario | Endtag (Verzug) | Endkapital | Ergebnis (Deckung) | Sterne | Qualität / Ruf / Bugs | Bilanz (`Aktiva == Passiva`) | Rivalen- & Sonderprüfung |
| --- | --- | --- | ---: | ---: | --- | --- | --- | --- |
| **W1** | **Software-Projekt** (90 T, `10.000 €`) | Tag 99 (`+9 T`) | `54.939 €` | `+44.129 €` (`138 %`) | `2 / 3` | Q `78` · Ruf `96` · `2` Bugs | `54.939 € = 54.939 €` | `Erstes Produkt` vs. `Wachstum` exklusiv; `360×640` `0` Overflow |
| **W2a** | **Maschinenbau** (120 T, `25.000 €`) | Tag 129 (`+9 T`) | `181.774 €` | `+155.154 €` (`190 %`) | `2 / 3` | Q `99` · Ruf `99` · `2` Bugs | `181.774 € = 181.774 €` | `Ziel ≥ 35.000 €`, `MechaTech AG`, Werk-Campus `1,9x`, `360×640` sauber |
| **W2b** | **Anlagenbau** (150 T, `40.000 €`, `Betrieb`) | Tag 162 (`+12 T`) | `77.077 €` | `+37.077 €` (`119 %`) | `2 / 3` | Q `89` · Ruf `100` · `0` Bugs | `77.077 € = 77.077 €` | `Ziel ≥ 50.000 €`, `InduPlant Systems`, `F5`-Reload bei Tag 41 / `34.167 €` hält `Betrieb`-Tab |
| **W3** | **Medizintechnik** (180 T, `60.000 €`, 4er-Spezialistenteam) | Tag 190 (`+10 T`) | `289.816 €` | `+229.816 €` (`172 %`) | `2 / 3` | Q `100` · Ruf `100` · `0` Bugs | `289.816 € = 289.816 €` | `Ziel ≥ 70.000 €`, `MedNova Solutions`, Live-Gemini (`AQ.***`, `Status 200`, `437 ms`, `Quelle: KI-Berater`) sauber gerendert |

- **Alle 4 Live-Läufe:** `Siegbedingungen` `4 von 5 erfüllt` (`Geliefert`, `Tragfähig`, `Zahlungsfähig`, `Handwerklich`; `Termingerecht` wegen `+9..+12 T` Hürden-Verzug offen → fair und anspruchsvoll).
- **Welle W4 (Szenarien & 5-Viewport-Sweep):** `Tutorial`, Sprint-1-Feier, `Akademie` (7 Module), `Team` (`Besetzung`/`Regeln`/`Kalender`), `Firma → Prognose` (Monte-Carlo auf Web ohne Freeze/`ReceivePort`-Crash) sowie `0` Overflow/Clipping auf `360×640`, `375×812`, `768×1024`, `1280×840`, `1600×900`.
- **Automatisierter 4-Branchen-Beweis (`test/business/all_projects_winnable_test.dart`):** `15/15 PASS` (Schnellstart + Fach-Startteam + `Wachstum` gewinnen; passiv gewinnt in keiner Projektart; tägliche Bilanz `Aktiva == Passiva`; `0 €` Bestandsertrag vor `inbetriebnahme` bzw. `zulassung`).
- **Offene Beobachtungen für spätere Iterationen (nicht release-blockierend):**
  - `Kundenlaune` lag am Projektende trotz Sieg bei `33–43/100`, da der Verzug (`+9..+12 T`) stark dämpft.
  - Im `Anlagenbau`-EVM-Chart extrapolierte `EAC` auf `1.921.293 €` (Kalibrierung der `EV`-Bewertung für bestandsgetragene Langläufer).
  - Ein physischer Android-Gerätetest im Play-Store Internal-Testing-Track bleibt nach Abschluss der Play-Console-Verifikation sinnvoll (`mobile_diagnose`: `0` verbundene Geräte auf diesem Windows-Host).
