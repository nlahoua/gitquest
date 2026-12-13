# Issue-Liste — GitQuest-Gameplay-Review

Quelle: `GitQuest-Gameplay-Review.pdf` (40 Anforderungen, 5 Blöcke).
Stand: 2026-10-04.

Diese Liste ist die priorisierte Abarbeitungsreihenfolge. Jede Anforderung
wurde gegen den Bestandscode geprüft: **Status** = `da` (bereits umgesetzt),
`teil` (teilweise), `neu` (fehlt). **Aufwand** = S/M/L (grob).

Priorität: **P0** = Kern/Blocker für Beta, **P1** = wichtig, **P2** = später.

---

## Reihenfolge der Abarbeitung (Wellen)

- **Welle A (P0, Onboarding & Kern-Loop):** GP-ONB-04, GP-ONB-03, GP-LOOP-02,
  GP-LOOP-05, GP-ONB-01, GP-ONB-02
- **Welle B (P1, Loop-Vertiefung):** GP-LOOP-03, GP-LOOP-09, GP-LOOP-08,
  GP-LOOP-07, GP-LOOP-06, GP-LOOP-10, GP-ONB-05
- **Welle C (P1, Retention):** GP-RET-01, GP-RET-02, GP-RET-04, GP-RET-05,
  GP-RET-03
- **Welle D (P1, Datenqualität):** GP-LOOP-01, GP-DATA-03, GP-LOOP-04
- **Welle E (P2, Monetarisierung):** GP-PAY-01/02/03/09/10 (Regeln/Gates in App)
- **Welle F (P2, extern blockiert):** GP-PAY-04 (Store), GP-DATA-01/02
  (Telemetrie-Backend), GP-PAY-07/08 (Hosting), GP-DATA-04/05 (A/B, Store-Prompt)

---

## Block: Onboarding (GP-ONB)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| GP-ONB-01 · Save and resume | P0 | **da** | — | Auto-Save nach Tag/Entscheidung + Resume beim Start ist gebaut (`spielstand.dart`, `main.dart` `_standPruefen`). **Offen:** mind. 1 Save-Slot im Free-Tier explizit als Slot zeigen. |
| GP-ONB-02 · Guided first sprint → Win | P0 | **da** | — | Startoption „Geführter Sprint": Sprint 1 mit tragfähig vorbelegter Planung (`PlanungsZyklus.gefuehrterPlan`), positives Review bei Befolgung. Commit `5d689c7`. |
| GP-ONB-03 · „Play to next decision" | P0 | **teil** | S | Auto-Takt pausiert bei Entscheidung/Ereignis (`takt.dart`). Es fehlt ein **Ein-Knopf-Vorrücken bis zur nächsten Entscheidung** + Tages-Zusammenfassung. |
| GP-ONB-04 · One clear goal per project | P0 | **teil** | S | `ziel_skin.dart` + Sprint-Ziel existieren. Es fehlt die **Sieg-Bedingung beim Start** („Release bis Tag 90 mit ≥ 5.000 € Eigenkapital") + Fortschrittsbalken im Header. |
| GP-ONB-05 · Plain-language help per number | P1 | **da** | — | Tap-to-explain-Katalog (`kennzahl_info.dart`) für Firmenwert/Kapital/Schulden/Reputation/Qualität; tappbar in Büro-Ansicht und Kopfzeile. Commit `2e8c62f`. |
| GP-ONB-06 · Repo connection after first win | P1 | **da** | — | Der Abschluss-Report (nach dem ersten Win) bietet den Repo-Anschluss an — nicht auf dem Startscreen. Commit `fbc335e`. |
| GP-ONB-07 · English option | P2 | **neu** | L | Nur Deutsch. Vollständige EN-Übersetzung. |

## Block: Core Loop (GP-LOOP)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| GP-LOOP-01 · Planning every sprint | P1 | **da** | — | Erfahrung wächst je Sprint (`uebernimmErfahrung`); Regression über alle Punkte verengt das Intervall mit n. Test `schaetzung_sprint_test.dart`. Commit `ddbbd30`. |
| GP-LOOP-02 · Hurdles as reaction cards | P0 | **teil** | M | `Huerde` + `Entscheidung`-Modul da, aber Hürden sind noch keine **Reaktionskarte mit 2–3 Optionen + sichtbarem Trade-off**. |
| GP-LOOP-03 · Ceremonies booked, once | P1 | **da** | — | Genau-einmal-Guard in der Engine (Schlüssel Tag:Art), gesichert im Spielstand. Test `zeremonie_buchung_test.dart`. Commit `546111e`. |
| GP-LOOP-04 · Balance so good play wins | P1 | **da** | — | Gate `b10_toleranz_gate_test.dart`: 50-%-Spanne um das Sieg-Ziel, geführter Sprint ≥70 % positiv, Passiv gewinnt nie. Commit `0353ae3`. |
| GP-LOOP-05 · Insolvency fail state + rescue | P0 | **teil** | M | `insolvent` existiert; es fehlt der **Pause-Moment mit Rettungswahl** (Brückenkredit / Scope kürzen / schließen). |
| GP-LOOP-06 · Seeded variation | P1 | **da** | — | Optionaler Seed verschiebt Auswahl/Streuung der Hürden (Dichte/Meilensteine stabil); läuft von Startauswahl bis Spielstand. Test `seed_test.dart`. Commit `d543b7a`. |
| GP-LOOP-07 · Project type changes economics | P1 | **da** | — | Hürdenkosten (Maschine 1.6×, Anlage 1.9×, Medizin 2.4×) UND Tagesfixkosten skalieren jetzt mit der Projektart in der Engine. Commits `9a09b91`, `0dcf80e`. |
| GP-LOOP-08 · Every tool tab offers an action | P1 | **da** | — | Jedes der sechs Werkzeuge hat eine phasen-gebundene Aktion (Refinement/Bug-Triage/CI-Check/Hauptbuch/Qualitätsrunde/Standup), gebucht im Hauptbuch. Commit `751ff4f`. |
| GP-LOOP-09 · Repo activity drives revenue | P1 | **da** | — | Report weist `repoUmsatzAnteil` aus (Merges/Bugfixes/Releases), `repoTraegt` prüft ≥ 50 %. Test `abschluss_test.dart`. Commit `2db94ed`. |
| GP-LOOP-10 · Feedback & juice | P1 | **teil** | S | Tages-Zusammenfassungs-Chip (`TagesZusammenfassung.aus`) + Zähler-Animation da. **Offen:** optionale Haptik (braucht Vibrations-Plugin). Commit `ec7c5da`. |
| GP-LOOP-11 · Difficulty levels | P2 | **da** | — | Drei Stufen (Leicht/Standard/Hart): Startkapital 15k/10k/6k, Fixkosten/Zins über `Balancing.leicht/standard/hart`, Hürrendichte 0.7/1.0/1.4. Test `schwierigkeit_test.dart`. Commit `f5536b9`. |

## Block: Retention (GP-RET)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| GP-RET-01 · Company outlives project | P1 | **da** | — | `Firmenfortsetzung` leitet aus Ruff/Kapital/Projekten den Folgeauftrag ab (Büro-Stufe, Team, Umfang, Startkapital); Übergabe-Satz im Report. Test `firmenfortsetzung_test.dart`. Commit `1046a1e`. |
| GP-RET-02 · One sprint, one session | P1 | **da** | — | Review endet mit Teaser auf den nächsten Sprint (Starttag, ziehbare Stories, Ziel); am letzten Sprint Release-Hinweis. Test `review_teaser_test.dart`. Commit `3cfbecd`. |
| GP-RET-03 · Opt-in return notifications | P1 | **da** | — | `RueckkehrHinweise.faellig` entscheidet Flutter-frei (Entscheidung > Planning > Einladung); die Shell prüft beim Resume, respektiert den Schalter. Commits `59095b6`. |
| GP-RET-04 · Sprint report for retro | P1 | **teil** | M | Markdown-Export (`report_export.dart`) + PNG-Bild via RepaintBoundary im Abschluss-Screen. **Offen:** echtes PDF (braucht Druck-Paket). Commit `e00ee3c`. |
| GP-RET-05 · Achievements | P1 | **da** | — | Acht Auszeichnungen, idempotent verliehen, in der Ziel-Ansicht sichtbar und im Spielstand gesichert. Test `achievements_test.dart`. Commit `45547cb`/`d543b7a`. |
| GP-RET-06 · Scenario library | P1 | **da** | — | Fünf Szenarien (`szenario.dart`) über die echten Kataloge Kunde/Vertrag/Team/Scrum; Szenario-Streifen auf der Startauswahl setzt Art + Periode. Tests `szenario_test.dart` + Widget-Tests. Commits `07b0557`, `d2b6acb`. |
| GP-RET-07 · Weekly team challenge | P2 | **neu** | L | Braucht Server/Leaderboard → blockiert (ADR-0001). |

## Block: Free/Paid (GP-PAY)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| GP-PAY-01 · Free/paid boundary | P2 | **da** | — | `tarif.dart`: Slots (1 vs. 5), Retro-Export und Projekt-Verlauf als Team-Funktionen. Test `tarif_test.dart`. Commit `2c5cc8e`. |
| GP-PAY-02 · Paywall moments | P2 | **da** | — | Vier Momente definiert (nach 1. Projekt, 2. Slot, Retro-Export, Projekt-Verlauf); keiner im ersten Projekt. Commit `2c5cc8e`. |
| GP-PAY-03 · 14-day Team trial | P2 | **da** | — | `TarifRegeln.trialEnde`/`trialLaeuft`: 14 Tage ab erstem Report. Commit `2c5cc8e`. |
| GP-PAY-04 · Store subscriptions | P2 | **blockiert** | L | Braucht Google Play / App Store Konten (extern). |
| GP-PAY-05 · Founding offer | P2 | **da** | — | `Tarif.founding` + Angebots-Text + Gründungs-Badge. Commit `2c5cc8e`. |
| GP-PAY-06 · Content cadence | P2 | **blockiert** | L | Redaktionsprozess nach Launch. |
| GP-PAY-07 · Course licence | P2 | **blockiert** | L | Dozenten-View + Backend. |
| GP-PAY-08 · Hosted AI advisor | P2 | **blockiert** | M | Braucht Hosting. |
| GP-PAY-09 · Upgrade screen states outcome | P2 | **da** | — | `TarifRegeln.nutzenText` formuliert den Nutzen, nicht den Preis. Commit `2c5cc8e`. |
| GP-PAY-10 · „No surveillance" guarantee | P2 | **da** | — | `DatenschutzZusage` (vier Punkte) — vor Repo-Verbindung gezeigt; kurz-Text für den Verbinden-Knopf. Commit `2c5cc8e`. |

## Block: Analytics (GP-DATA)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| GP-DATA-01 · Opt-in telemetry | P2 | **blockiert** | M | Events definiert; braucht Backend (oder lokale Pufferung). |
| GP-DATA-02 · KPI funnel dashboard | P2 | **blockiert** | L | Braucht Analytics-Backend. |
| GP-DATA-03 · Balance tests as release gate | P1 | **da** | — | Eigener CI-Job „Balance (Release-Gate)" führt `test/business`; der Gesamt-Job hängt davon ab. Commit `7371d57`. |
| GP-DATA-04 · Local A/B flags | P2 | **da** | — | `ab_test.dart`: stickige Zuordnung aus Geräte-Kennung, serialisierbar, ohne Backend. Test `ab_test_test.dart`. Commit `b76e3c0`. |
| GP-DATA-05 · Feedback & store prompts | P2 | **da** | — | `FeedbackRegel`: nur nach gutem Projekt, nie bei Krise, 30 Tage Mindestabstand. Nativer Store-Prompt bleibt extern. Test `feedback_regel_test.dart`. Commit `6e46c40`. |

---

## Legende

- **da** — im Code vorhanden und getestet.
- **teil** — Grundlage da, Anforderung nicht erfüllt.
- **neu** — fehlt vollständig.
- **blockiert** — braucht externe Entscheidung/Ressource (Store, Backend, Hosting).
