# Issue-Liste — GitQuest-Review 2 (Spielspaß, Grafik, Spielende)

Quelle: `CommitCo-Review2-Spielspass-Grafik-Spielende.pdf` (34 Anforderungen, 4 Blöcke).
Stand: 2026-10-04. Branch: `feature/review2-spielspass-grafik`.

Abarbeitung **der Reihe nach**, alles komplett (inkl. Grafik/Assets als eigene
Umsetzung). Grafik-Stil-Entscheidung: **programmatisch gezeichnet (CustomPainter,
Vektor/Pixel-Art im Code), konsistente eigene Palette** — keine externen Assets.

Status: `neu` (fehlt), `teil` (Grundlage da), `da` (fertig), `blockiert` (extern).
Aufwand: S/M/L.

---

## Reihenfolge (Wellen)

- **Welle 1 — Spielende hart machen (SE, Muss):** SE-01, SE-02, SE-03, SE-04,
  SE-05, SE-06, SE-07
- **Welle 2 — Ziel/Sieg/Ende (ZE, Muss):** ZE-01, ZE-02, ZE-03
- **Welle 3 — Spielspaß-Kern (SP, Muss):** SP-01, SP-02, SP-03
- **Welle 4 — Grafik-Kern (GR, Muss):** GR-01, GR-02, GR-03
- **Welle 5 — Spielspaß Vertiefung (SP, Soll):** SP-04, SP-05, SP-06, SP-07, SP-08
- **Welle 6 — Grafik Vertiefung (GR, Soll):** GR-04, GR-05, GR-06, GR-07, GR-08
- **Welle 7 — Ziel/Kampagne (ZE, Soll):** ZE-04, ZE-05
- **Welle 8 — Extras (Kann):** SP-09, SP-10, GR-09, GR-10, ZE-06

---

## Block: Spielende (SE)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| SE-01 · Jede Partie endet garantiert | Muss | neu | M | Harte Obergrenze `geplanteTage × 1.5` + höchstens eine Rettung; danach immer Abschluss (Sieg/Niederlage). |
| SE-02 · Rettungen wirken oder beenden ehrlich | Muss | neu | M | Kredit hebt Eigenkapital real (Investor gegen Anteile) ODER Insolvenz prüft Liquidität; „Scope kürzen" kürzt Umfang/Kosten statt Tage; jede Rettung einmal pro Projekt; zweite Insolvenz beendet. |
| SE-03 · Insolvenz hält alles an | Muss | neu | S | Auto-Takt, „bis nächstes Ereignis", „bis nächste Entscheidung" stoppen am Insolvenztag. |
| SE-04 · Genau ein Insolvenz-Dialog | Muss | neu | S | Insolvenz-Dialog mit derselben Sperre wie Entscheidungs-/Ereignis-Dialoge. |
| SE-05 · Der Abschluss wird immer gebaut | Muss | neu | S | Nach jeder Rettungswahl Projektende erneut prüfen; „Abschluss ansehen" baut Report falls fehlt. |
| SE-06 · Ende wird gespeichert | Muss | teil | S | „Firma schließen" + reguläres Projektende markieren Spielstand beendet; nächster Start zeigt Abschluss, dann „Neues Projekt". |
| SE-07 · „Endet immer" im Release-Gate | Soll | neu | M | Balance-Gate spielt Partien bis Ende inkl. Insolvenzpfaden und App-Neustart. |

## Block: Spielspaß (SP)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| SP-01 · Weniger, aber größere Entscheidungen | Muss | neu | L | Max. 2 Entscheidungs-Situationen/Sprint (+ Planning+Review); Tagesfragen (merge, Bug, Review) werden zu einmal festgelegten, jederzeit änderbaren Team-Regeln. |
| SP-02 · Situationen mit Geschichte | Muss | neu | L | Katalog ≥ 30 Situationen, je Titel + kurze Szene + 3 Optionen mit Risiko. |
| SP-03 · Spannungsbogen pro Sprint und Projekt | Muss | teil | M | Sichtbares Sprintziel + Countdown + Review-Höhepunkt (Kunde reagiert mit Bonus/Abzug); 3 Akte: Aufbau, Krise (Meilenstein-Hürde), Endspurt. |
| SP-04 · Ein Team aus Figuren | Soll | teil | M | 4–6 Figuren (Name/Rolle/Stärke/Stimmung); Entscheidungen treffen Figuren; Müdigkeit, Lob, Kündigung. Basis `team.dart`. |
| SP-05 · Gegenspieler mit Gesicht | Soll | neu | M | Kunde mit Gesicht + Laune + Sprechblasen; Rivale mit Fortschrittsbalken; wer zuerst releast bekommt Markt-Bonus. |
| SP-06 · Zufall mit sichtbaren Chancen | Soll | teil | M | Riskante Optionen zeigen Erfolgschance; Qualität/Upgrades erhöhen Chance; positive Überraschungen; seed-reproduzierbar (SIM-01). |
| SP-07 · Investieren zwischen den Sprints | Soll | neu | M | Nach jedem Review kurzer Einkauf (Testautomatisierung, CI-Server, Senior, Stühle, Kaffeemaschine); Wirkung + sichtbar im Büro. |
| SP-08 · Das Büro läuft von selbst | Soll | teil | S | Auto-Takt ist Standard; 90-Tage-Projekt in 10–15 Min. |
| SP-09 · Serien und Boni | Kann | neu | M | Serien belohnen (3 Sprints im Rahmen → Moral; 10 Tage CI grün → Ruf) mit sichtbarer Serienanzeige. |
| SP-10 · Mini-Spiele für Schlüsselmomente | Kann | neu | L | Optionale, überspringbare 15-Sek-Spiele (Bug-Jagd, Fehlersuche, Planning Poker). |

## Block: Grafik & Präsentation (GR)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| GR-01 · Ein lebendes Büro als Hauptbildschirm | Muss | teil | L | 2D-Szene mit Schreibtischen + animierten Figuren, Whiteboard/Sprint-Board, Server-Rack mit CI-Lampe, Fenster mit Tageszeit; Zustände sichtbar (CI rot, Hardware-Ausfall, Krise dimmt). |
| GR-02 · Geld sichtbar fließen lassen | Muss | neu | M | Münzen fliegen zum Kontostand, rote Beträge fallen; Kontostand pulsiert; Krise → roter Rand + dunkler. |
| GR-03 · Ereigniskarten statt Text-Dialoge | Muss | teil | L | Illustrierte Karten (Bild, Titel, 2 Sätze, 3 Optionsknöpfe mit Icon + Wirkungs-Chips), Einflug-Animation + Folge-Animation im Büro. |
| GR-04 · Eigene visuelle Identität | Soll | neu | M | Ein Stil, eigene Palette, eigene Schrift, Icon-Set statt Emojis, App-Icon, Logo. |
| GR-05 · Sound und Haptik | Soll | neu | M | Musik je Phase, Effekte (Münze, Merge, CI-Alarm, Jubel), Vibration bei Hürden; einzeln abschaltbar. |
| GR-06 · Der Release-Tag als Show | Soll | neu | M | Countdown, sichtbare Pipeline (Build/Test/Deploy), Kundenreaktion, Feuerwerk bei Erfolg, Licht aus bei Misserfolg. |
| GR-07 · Das Büro wächst mit der Firma | Soll | teil | M | Szene Garage → Loft → Etage; gekaufte Upgrades sichtbar. Basis Büro-Stufe (GP-RET-01). |
| GR-08 · Diagramme aus dem Spiel nehmen | Soll | neu | M | Kopf zeigt nur 4 Kennzahlen (Geld, Zeit bis Release, Qualität, Moral) als Icon+Balken; ~20 Diagramme in Analyse-Bereich + Abschlussbericht. |
| GR-09 · Übergänge und Mikroanimationen | Kann | neu | M | Weiche Bildwechsel, Karten-Flip, Zahlen-Ticker, Partikel, wackelnde Knöpfe. |
| GR-10 · Tag, Nacht und Wochenende | Kann | neu | S | Licht folgt Tageszeit; Wochenende leeres Büro (außer Überstunden). |

## Block: Ziel, Sieg & Spielende (ZE)

| ID | Prio | Status | Aufwand | Was fehlt |
|---|---|---|---|---|
| ZE-01 · Klare Sieg-/Niederlagebedingungen | Muss | teil | M | Sieg: Release bis Zieltag, Kapital ≥ Zielwert, Kunde zufrieden. Niederlage: 2. Insolvenz, Kunde kündigt, Verzugsgrenze. Beim Start genannt, eigener Bildschirm. |
| ZE-02 · Ein bis drei Sterne | Muss | neu | M | 1★ Release, 2★ im Plus, 3★ ohne Verzug + Qualität ≥ 70; Ziele beim Start und laufend im Kopf. |
| ZE-03 · Das Ende als Feier | Muss | teil | M | Animierter Endbildschirm: Sterne fliegen ein, Konfetti, Firmen-Rang; danach Bericht; „Nächstes Projekt" größter Knopf. |
| ZE-04 · Kampagne als Karte | Soll | neu | M | Szenarien als Weg (Software → Maschinenbau → Anlagenbau → Medizintechnik), Sterne schalten frei. Basis GP-RET-06/GP-RET-01. |
| ZE-05 · Rekorde je Szenario | Soll | neu | M | Bestes Ergebnis, schnellster Release, meiste Sterne je Szenario+Seed, lokal; Rivale als Vergleich. |
| ZE-06 · Vorschau auf das nächste Projekt | Kann | neu | S | Nach dem Ende Karte „Neu: …" für das nächste Projekt. |

---

## Legende
- **neu** — fehlt.
- **teil** — Grundlage da, Anforderung nicht erfüllt.
- **da** — fertig.
- **blockiert** — braucht externe Entscheidung/Ressource.
