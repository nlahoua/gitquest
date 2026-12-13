# Business-Test-Suite: Baseline-Bewertung "Commit & Co." (gitquest)

Diese Test-Suite bewertet das Produktversprechen von **Commit & Co.** (Spielspaß, Lerneffekt, kommerzieller Erfolg) auf Basis des AKTUELLEN Standes des Repositories (`/data/.openclaw/workspace/gitquest`).

Die Suite testet nicht die Code-Korrektheit (dafür existieren 93 Tests in `test/unit`, `test/widget`, `test/golden`), sondern misst schonungslos die wirtschaftliche und spielmechanische Reife. Alle Tests sind deterministisch aufgebaut und laufen über `flutter test test/business/`.

---

## Übersicht der 7 Blöcke

| Block | Schwelle | Ist-Wert | Verdikt | Beleg (Datei:Zeile) |
|---|---|---|---|---|
| **B1: Entscheidung** | ≥ 1 echte Wahl / Woche | 0 Wahlmöglichkeiten im UI | **ROT** | `lib/main.dart:45-180` |
| **B2: Spieltiefe & Dichte** | ≥ 70 % Tage mit Ereignis | 8 / 90 Tage (8,89 %) | **ROT** | `lib/main.dart:186-235` |
| **B3: Progression / Können** | Endwert-Delta > 0 EUR | Delta = 0,00 EUR im UI | **ROT** | `lib/main.dart:40` |
| **B4: Lerneffekt / Feedback** | Formeln sichtbar, UI dynamisch | Formeln versteckt, Skins hartcodiert | **ROT** | `lib/render/tool_skin.dart:315`<br>`lib/render/tool_skin_2.dart:12` |
| **B5: Balance & Risiko** | Insolvenzgefahr vorhanden & steuerbar | Insolvenzquote = 0,0 % | **ROT** | `lib/core/economy.dart:82` |
| **B6: Anti-Gaming (SIM-03)** | Kein Exploit pro Codezeile | Mini-PR 11,6x Ertrag/Zeile | **ROT** | `lib/core/economy.dart:73-82` |
| **B7: KPI-Bindung** | 5 / 5 KPIs mit Code-Mechanik | 0 / 5 KPIs mit Code-Mechanik | **ROT** | `docs/product/kpis.md:8-17` |

---

## Detaillierte Befunde nach Blöcken

### B1: Entscheidung & North-Star-Konformität
- **Anforderung / Schwelle:** Einhaltung der North Star Metric ("Wöchentlich aktive Firmen mit mind. 1 Besuch UND 1 Entscheidung").
- **Ist-Wert:** 0 interaktive Entscheidungselemente im Spiel-Widget-Baum (`SpielShell`). Die einzigen Buttons betreffen Tab-Wechsel (Navigation) und "Nächster Tag" (linearer Skriptfortlauf).
- **Verdikt:** **ROT**. Das Spiel ist aktuell eine reine Diashow ohne Spieler-Mitmachmöglichkeit.

### B2: Spieltiefe & Ereignisdichte
- **Anforderung / Schwelle:** ≥ 70 % der Tage (≥ 63 von 90 Tagen) enthalten mindestens 1 Ereignis.
- **Ist-Wert:** Exakt 8 von 90 Tagen (8,89 %) enthalten Signale in `demoTag()`. An den Tagen 9 bis 90 passiert absolut nichts (`[]`).
- **Verdikt:** **ROT**. 91,1 % der Simulationszeit sind inaktiv und erzeugen Langeweile.

### B3: Progression durch Können
- **Anforderung / Schwelle:** Unterschiedliche Spielerstrategien müssen zu signifikant unterschiedlichen Unternehmensergebnissen führen.
- **Ist-Wert:** Im Produkt-UI erzielen alle Strategien exakt denselben Endwert (`firmenwertDelta = 0,00 EUR`), da der Spieler keine Handlungsoptionen hat. Zwar unterstützt die `EconomyEngine` im Core unterschiedliche Verläufe, diese sind im UI jedoch nicht erreichbar.
- **Verdikt:** **ROT**. Kein Einfluss von Spieler-Können im Produkt.

### B4: Lerneffekt & Ursache-Wirkung
- **Anforderung / Schwelle:** Die UI muss wirtschaftliche Konsequenzen transparent erklären (`LedgerEntry.formula`) und dynamisch auf Engine-Zustände reagieren.
- **Ist-Wert:** `FinanzSkin` unterdrückt die Erklärformel `l.formula` (`lib/render/tool_skin.dart:315`). Sämtliche Werkzeug-Skins sind hartcodiert statt aus der Engine gespeist (PR-Liste in `lib/render/tool_skin_2.dart:12`, Ticket-Board in `lib/render/tool_skin.dart:167`, Chat in `lib/render/tool_skin_2.dart:141`).
- **Verdikt:** **ROT**. Fehlender Lerneffekt und Entkopplung von Simulation und Darstellung.

### B5: Balance & Insolvenzrisiko
- **Anforderung / Schwelle:** Das Spiel muss ein realistisches Insolvenzrisiko aufweisen, das durch schlechte Entscheidungen eingegangen und durch gute abgewendet werden kann.
- **Ist-Wert:** Über 81 Parameter-Kombinationen liegt die Insolvenzquote bei 0,0 %. Da ab Tag 9 keine Events mehr auftreten und keine automatischen laufenden Fixkosten (Gehälter, Mieten, laufende Kreditzinsen) existieren, kann das Kapital nach Tag 8 nicht mehr sinken.
- **Verdikt:** **ROT**. Keine wirtschaftliche Herausforderung.

### B6: Anti-Gaming (SIM-03 Mini-PR-Deckel)
- **Anforderung / Schwelle:** Verhindern von Exploits durch Mini-PR-Spam.
- **Ist-Wert:** Auf reiner Event-Ebene greift der degressive Deckel (5 Mini-PRs bringen 58,58 EUR vs 1 großer PR 282,00 EUR). Bezogen auf den realen Arbeitsaufwand (Diff-Zeilen) bringt ein Mini-PR jedoch **8,22 EUR / Zeile** vs **0,705 EUR / Zeile** bei großen PRs (11,6-facher Ertrag). Zudem setzt ein dazwischengeschalteter Medium-PR den Streak-Zähler komplett zurück, womit sich der Deckel leicht umgehen lässt.
- **Verdikt:** **ROT**. Gravierender Inzentivierungs-Fehler gegen gute Engineering-Praxis.

### B7: KPI-Bindung (docs/product/kpis.md)
- **Anforderung / Schwelle:** Alle 5 dokumentierten Kern-KPIs (North Star, Aktivierung, Bindung, Conversion, NRR) müssen durch Code-Mechaniken gestützt werden.
- **Ist-Wert:** 0 von 5 KPIs besitzen eine Messung oder Mechanik im Code. Es existieren weder Telemetrie, noch Persistence, noch Payment-/Freemium-Funktionen.
- **Verdikt:** **ROT**. Das Produkt ist blind bezüglich seiner eigenen Ziel-Metriken.

---

## Aus den roten Befunden abgeleitete Feature-Tickets

Sortiert nach Auswirkung auf den **kommerziellen Erfolg** (Conversion & Retention):

1. **FT-01: Interaktiver Entscheidungs-Hub & Event-Reaktionskarten (Behebt B1, B3)**
   - *Wirkung:* **Sehr hoch** (Voraussetzung für North Star, Retention & Produktnutzen).
   - *Beschreibung:* Einführung von wöchentlichen/täglichen Entscheidungs-Prompts (z.B. Tech-Debt abbauen vs. Feature pushen, Code-Review erzwingen, Incident-Investment). Verbindet UI mit den vorhandenen APIs der `EconomyEngine`.

2. **FT-02: Dynamischer Event-Generator für volle 90 Tage (Behebt B2, B5)**
   - *Wirkung:* **Hoch** (Verhindert Stagnation ab Tag 9 & schafft Langzeitbindung).
   - *Beschreibung:* Ersetzung des hartcodierten `demoTag()` (Tag 1-8) durch einen prozeduralen/historischen Simulator oder GitHub-Import-Stream für alle 90 Tage.

3. **FT-03: Laufende Betriebskosten & Insolvenz-Mechanik (Behebt B5)**
   - *Wirkung:* **Hoch** (Erzeugt echten Spiel-Nervenkitzel & Lernkurve).
   - *Beschreibung:* Einführung von täglichen Fixkosten (Mieten, Gehälter, laufende Zinsen). Erfordert intelligentes Cashflow-Management zur Vermeidung von Bankrott.

4. **FT-04: Transparente Ledger-Formelanzeige & Dynamische Skins (Behebt B4)**
   - *Wirkung:* **Mittel-Hoch** (Sichert den pädagogischen Lerneffekt).
   - *Beschreibung:* Einblenden der Formel `l.formula` bei Ledger-Einträgen im FinanzSkin. Anbindung von `EntwicklungSkin`, `PlanungSkin` und `KommunikationSkin` an den echten State von `Firma` und `EconomyEngine`.

5. **FT-05: Diff-Zeilen-basierte Revenue-Formel & Streak-Hardening (Behebt B6)**
   - *Wirkung:* **Mittel** (Verhindert unfaire Spielweisen und falsche Lernanreize).
   - *Beschreibung:* Umstellung von `_revenue()` von reinem `size`-Enum auf kontinuierliche Diff-Line-Skalierung. Beheben des Streak-Reset-Exploits.
