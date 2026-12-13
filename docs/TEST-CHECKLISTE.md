# Test-Checkliste — Commit & Co. v0.1.0

Für den Handytest. Geh die Punkte durch und schick mir, was abweicht.
Dauer: etwa 5 Minuten. Kein Fachwissen nötig — nur hinschauen und antippen.

## A. Installation (einmalig)

- [ ] **A1** App „Commit & Co." ist installiert und hat ein Icon
- [ ] **A2** App startet ohne Absturz

## B. Startauswahl

- [ ] **B1** Titel „Commit & Co." und Claim „Euer Repo ist eine Firma." sind da
- [ ] **B2** Zwei Wege sichtbar: „Sofort spielen" und „Firma einrichten"
- [ ] **B3** „Sofort spielen" ist **vorausgewählt** (Punkt im Kreis)
- [ ] **B4** Klick auf „Firma einrichten" zeigt Namensfeld + drei Stil-Karten
- [ ] **B5** Eigener Name wird übernommen (z. B. „Test GmbH")
- [ ] **B6** Leeres Namensfeld → App nimmt „Unsere Firma"

## C. Rahmen (Kopf- und Fußzeile)

- [ ] **C1** Kopfzeile: Firmenname links, Geldbetrag in Gold, „T0/90" rechts
- [ ] **C2** Alles in der Kopfzeile ist **vollständig sichtbar** (nichts abgeschnitten)
- [ ] **C3** Phasenleiste darunter ist **waagerecht scrollbar**, alle sechs Namen erreichbar
- [ ] **C4** Fußzeile: gelber Knopf „Nächster Tag (0/90)"

## D. Tagesablauf

- [ ] **D1** Ein Klick auf „Nächster Tag" ändert Zähler auf „T1/90"
- [ ] **D2** ⚠️ **Bekannt:** Der **erste** Klick verändert den Geldbetrag **nicht**.
      Erst der **zweite** Klick bewegt ihn. Bitte bestätigen, ob das bei dir auch so ist.
- [ ] **D3** Nach zwei Klicks ist der Betrag ein **anderer** als 45000 EUR

## E. Die sechs Werkzeug-Ansichten

Tippe jede Phase an. Für alle gilt: **nichts abgeschnitten, nichts leer.**

- [ ] **E1** **Planung** → Board mit Spalten Backlog/In Arbeit/Review/Fertig und Tickets
- [ ] **E2** **Entwicklung** → PR-Liste mit Nummern (#1041 …) und „Checks ✓"
- [ ] **E3** **Integration** → Pipeline mit Run #142 und Stufen Build/Test/Analyse/Deploy
- [ ] **E4** **Betrieb** → Monitoring-Kacheln: Uptime, Offene Bugs, Latenz p95, Fehlerrate
- [ ] **E5** **Kommunikation** → Chat mit Kanälen (#standup, #retro) und Namen
- [ ] **E6** **Finanzen** → Hauptbuch mit Buchungen (T1, T2 …) und Beträgen

## F. Kritisch: Handy-Layout

Das ist der wichtigste Block. Wir haben zwei Layout-Fehler **auf Verdacht**
behoben — bitte prüfen, ob sie wirklich weg sind.

- [ ] **F1** Keine gelb-schwarzen **„OVERFLOW"**-Streifen am Bildrand
- [ ] **F2** Werkzeug-Tabs (Backlog/Board/…) sind **scrollbar**, nicht abgeschnitten
- [ ] **F3** In der Büro-/Stimmungszeile bricht der Text **um**, statt rauszulaufen
- [ ] **F4** Nichts überlappt sich, nichts ist unlesbar klein

## G. Drehen und Skalieren

- [ ] **G1** Handy **quer** halten → App bleibt bedienbar (oder stürzt sauber ab)
- [ ] **G2** Schriftgröße im System auf „groß" stellen → App bleibt lesbar

## H. Was fehlt (bekannt, keine Meldung nötig)

Diese Dinge sind absichtlich noch nicht drin:

- Kein Spielstand nach dem Schließen (Persistenz fehlt)
- Keine echte Git-Anbindung (Signale sind simuliert)
- Keine Sounds, keine Animationen
- „Einstellungen" ist ein Platzhalter

## Wie du zurückmeldest

Am hilfreichsten:

1. **Screenshot** bei allem, was komisch aussieht
2. **Welche Nummer** (z. B. „F2 kaputt")
3. **Welches Handy** (Hersteller + Android-Version)

Kurz reicht: „D2 ja, F2 abgeschnitten, Rest ok."
