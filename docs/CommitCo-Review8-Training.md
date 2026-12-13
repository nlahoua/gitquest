# Commit & Co. – Review 8: Lernen, das sich wie Spielen anfühlt: Programmieraufgaben als Schulung

Stand 21. Oktober 2026 · Code-Stand `0d339c5` · 39 Anforderungen (16 Muss, 20 Soll, 3 Kann) in vier Wellen.

Review 7 hat die Rätsel angeschlossen: Sie zahlen aus, die Antworten sind gemischt, die Auflösung erklärt den Fehler. Damit sind sie aber auch eine Geldmaschine geworden, die das Spiel an Tag 0 entscheidet. Gleichzeitig fehlt ein Ort zum Üben, und die Aufgaben haben mit dem Projekt nichts zu tun. Dieses Review macht aus den Rätseln eine Schulung: abwechslungsreiche Formate, eine Akademie mit Lernpfad und Wiederholung, Aufgaben, die im Projekt wirken, und kurze Momente, die das Spiel auflockern. 39 Anforderungen in vier Wellen.

39 von 39 erledigt · Muss: 16 von 16 erledigt
- Welle 1 · Blocker lösen (9 / 9)
- Welle 2 · Aufgaben, die Spaß machen und wirken (12 / 12)
- Welle 3 · Akademie: Schulung und Training (10 / 10)
- Welle 4 · Auflockern (8 / 8)

## Kurzfassung

1. **Rätsel entscheiden das Spiel an Tag 0.** 26 Rätsel lassen sich vor dem ersten Spieltag hintereinander richtig lösen; die Kasse steigt von 10.000 € auf 20.050 €, das Kapitalziel liegt bei 20.000 €. Der Takt aus Review 6 (eine Anfrage pro Tag, drei pro Sprint) ist programmiert, aber nicht angeschlossen.
2. **Die Aufgaben haben mit dem Projekt nichts zu tun.** Die Anfrage trägt den Namen des letzten PR, die Aufgabe darunter ist eine beliebige Python-, JavaScript- oder Git-Frage. Die Antwort bewegt nur Geld, nichts im Projekt.
3. **Alle Aufgaben fühlen sich gleich an.** Fünf Fragetypen, aber immer vier Textoptionen. Nach sechs richtigen Antworten ist man auf Stufe 3, wo „Was zeigt git log --oneline?“ 450 € bringt; 34 von 60 Aufgaben bekommt man nie zu sehen.
4. **Es gibt keinen Ort zum Üben.** Programmieraufgaben gibt es nur als Review-Anfrage in einer laufenden Partie. Ohne Lernpfad, Lernkarte und Wiederholung ist es ein Quiz, keine Schulung.
5. **Wer lernen will, kommt nicht weit.** „Sprint 1 planen“ führt in eine Ansicht ohne Knöpfe, „Sprint starten“ liegt außer Sicht, und auch ein planender Spieler ist an Tag 19 insolvent. Die Teamsimulation zeigt 0 % bei Tag 45.

### Was gelungen ist und bleibt:
- Rätsel-Sheet mit Zeilennummern und Syntaxfarben
- Auflösung mit Erklärung und Fehlschluss je Antwort
- Gemischte Antworten (VER-02)
- Heute-Karte mit „Sprint 1 planen“
- Reichweite-Chip in der Kopfzeile
- Team und Firma mit Untertabs
- Bildschirm-Rundgang des Teams (QA-01)

## So wurde geprüft
Gespielt auf einer Wegwerf-Kopie des Repos (Stand 0d339c5, gleich mit dem Remote), mit Flutter 3.47.7 aus C:\src\flutter und echter Schrift bei 393 × 852 dp. Am Repo wurde nichts geändert.
- **Rundgang des Teams:** `flutter test tool/rundgang/rundgang_test.dart` auf 0d339c5: 54 Bilder, passive Partie bis zur Insolvenz an Tag 19.
- **Rätsel am Stück:** eigener Widget-Test: an Tag 0 jede Anfrage öffnen und richtig beantworten, Kasse nach jedem Rätsel mitschreiben.
- **Planender Spieler:** eigener Widget-Test: jeden Sprint mit „Vorschlag übernehmen“ planen, in Entscheidungen die mittlere Option wählen. Insolvenz an Tag 19.
- **Teamsimulation:** `dart run tool/simulation_review7.dart`: je 1.000 Läufe für passiv, planend und geübt; 0 % erreichen Tag 45.
- **Grenzen:** Die Läufe spielen wie ein einfacher Testspieler, nicht wie ein Mensch mit Strategie. Animationen laufen im Testtakt, Ton und Haptik fehlen.

## Was ein Spieler sieht
- **Bild 1 · Review-Anfrage an Tag 0:** Noch kein Merge, trotzdem eine Anfrage „Auth-Flow“ mit +150 €; darüber „Noch keine Daten“.
- **Bild 2 · Rätsel-Sheet:** Klarer Code mit Zeilennummern. Die Fehlerzeile wählt man aber als Text „Zeile 2“ statt im Code.
- **Bild 3 · Auflösung:** Gute Erklärung samt Fehlschluss; eine Auszeichnung legt sich darüber, „gewaehlt“ ohne Umlaut.
- **Bild 4 · Tag 0 nach 26 Rätseln:** Kasse 20.050 €, Kapitalziel 20.000 €, und der erste Spieltag hat noch nicht begonnen.
- **Bild 5 · Stufe 3:** Nach sechs richtigen Antworten: „Was zeigt git log --oneline?“ für 450 €; „Aenderungen“.
- **Bild 6 · Rundgang (QA-01):** Ohne Monospace-Schrift erscheint Code als Kästchen; Aufgaben lassen sich so nicht prüfen.
- **Bild 7 · Heute-Karte, Tag 0:** Gelungen: Die Karte nennt die nächste Handlung „Sprint 1 planen“.
- **Bild 8 · Nach dem Tipp:** Werkzeuge › Planung zeigt 0 / 32 P ohne Knöpfe; planen lässt sich erst nach Weiter.
- **Bild 9 · Planning, Tag 1:** „Vorschlag übernehmen“ füllt 26 / 32 P; „Sprint starten“ liegt unter vier Karten außer Sicht.
- **Bild 10 · Insolvenz an Tag 19:** Trotz Sprint-Planung und mittlerer Optionen. Die Auszeichnung liegt über dem Dialog.

## Anforderungen

### Welle 1 · Blocker lösen
Aufgaben lassen sich nicht mehr ausnutzen, Planung funktioniert vom ersten Tipp an, und die erste Partie hat eine Chance.

#### FIX-01 Review-Aufgaben im Spiel takten (Blocker, Muss, Aufwand S)
- **Anforderung:** Review-Aufgaben im Spiel entstehen nur nach einem gemergten PR und folgen dem Takt aus `reviewAnfrageTage`: höchstens eine pro Spieltag, drei pro Sprint. Eine offene Anfrage verfällt nach drei Spieltagen. Ohne offene Anfrage zeigt Entwicklung › Code-Review einen Leerzustand („Nächste Review-Anfrage nach dem nächsten Merge“) mit einem Knopf zur Akademie (TR-01), wo man frei üben kann.
- **Warum:** An Tag 0 lassen sich 26 Rätsel hintereinander lösen. Die Kasse steigt dabei von 10.000 € auf 20.050 €; das Kapitalziel (20.000 €) ist erreicht, bevor der erste Spieltag beginnt. Das entwertet Planung, Entscheidungen und Ökonomie.
- **Abnahme:** Widget-Test: an Tag 0 ohne Merge keine Anfrage; nach einem Merge genau eine; die nächste frühestens am Folgetag; nach drei im Sprint keine weitere bis zum nächsten Sprint.
- **Beleg:** `lib/render/tool_skin_2.dart:115-160` zeigt immer eine Anfrage; `reviewAnfrageTage` (`lib/core/code_review.dart:36`) wird nur im Unit-Test aufgerufen. Bilder 1 und 4.

#### FIX-02 Ende des Aufgabenvorrats sauber behandeln (Blocker, Muss, Aufwand S)
- **Anforderung:** Eine beantwortete Aufgabe erscheint nie als neue Anfrage, solange es unbeantwortete gibt; die Auswahl weicht dann auf andere Themen oder Stufen aus. Ist alles gelöst, steht dort „Alle Review-Aufgaben gelöst“ und der Weg in die Akademie.
- **Warum:** Ist der Vorrat einer Stufe leer, liefert `waehle` wieder bereits beantwortete Rätsel. Im Test kam CR-060 nach dem 26. Rätsel 44-mal zurück: Die Karte bleibt stehen, ein Tipp bringt nichts, die Anfrage verschwindet nie.
- **Abnahme:** Unit-Test: `waehle` liefert nie eine beantwortete ID, solange unbeantwortete existieren; bei leerem Vorrat null und der Leerzustand erscheint.
- **Beleg:** `lib/core/code_raetsel_katalog.dart:697-698` (Rückfall auf den ganzen Pool).

#### FIX-03 Stufen nach Schwierigkeit, nicht nach Serie (Blocker, Muss, Aufwand M)
- **Anforderung:** Jede Aufgabe bekommt ihre Stufe nach dem, was sie verlangt: Stufe 1 ein Konzept, Stufe 2 zwei Konzepte oder eine Falle, Stufe 3 Kombination und Fehlersuche. Die Spielerstufe steigt höchstens eine Stufe pro Sprint, und innerhalb einer Stufe sieht der Spieler zuerst alle Themen, bevor es aufwärts geht. Der Katalog wird einmal nach diesen Regeln durchgesehen.
- **Warum:** Nach sechs richtigen Antworten ist der Spieler auf Stufe 3; 34 der 60 Rätsel (17 auf Stufe 1, 17 auf Stufe 2) bekommt ein guter Spieler nie zu sehen. Als Stufe 3 erscheint „Was zeigt git log --oneline?“ für 450 €.
- **Abnahme:** Unit-Test mit lauter richtigen Antworten: im ersten Sprint höchstens Stufe 2; über 60 Antworten erscheint jede Aufgabe genau einmal. Prüfliste: jede Stufe-3-Aufgabe verlangt mindestens zwei Konzepte.
- **Beleg:** `RaetselStufe.meldeAntwort` (`lib/core/code_review.dart`): drei richtige in Folge heben die Stufe. Bild 5.

#### FIX-04 „Sprint 1 planen“ führt ins echte Planning (Blocker, Muss, Aufwand S)
- **Anforderung:** Der Knopf der Heute-Karte öffnet an Tag 0 direkt das Planning mit „Vorschlag übernehmen“ und „Sprint starten“. Werkzeuge › Planung › Sprint zeigt dasselbe Planning mit seinen Knöpfen, solange es offen ist.
- **Warum:** Heute führt der Knopf nach Werkzeuge › Planung in eine Ansicht ohne Knöpfe („Das Planning ist abgeschlossen“, 0 / 32 P). Planen lässt sich erst, nachdem man Weiter gedrückt hat und am Tag 1 das Overlay erscheint. Die wichtigste erste Handlung endet in einer Sackgasse.
- **Abnahme:** Widget-Test: Tag 0, Tipp auf „Sprint 1 planen“, danach ist vorschlag-uebernehmen ohne Weiter-Tipp erreichbar.
- **Beleg:** `lib/render/planung_skin.dart:330-360` (`w.abgeschlossen` blendet die Knöpfe aus). Bilder 7 und 8.

#### FIX-05 „Sprint starten“ fest am unteren Rand (Blocker, Muss, Aufwand S)
- **Anforderung:** Solange das Planning offen ist, stehen „Vorschlag übernehmen“ und „Sprint starten (24 P)“ in einer festen Leiste über der unteren Navigation. Das Schätz-Diagramm erscheint erst, wenn es Daten hat.
- **Warum:** START-04 aus Review 7 verlangt den Knopf fest verankert. Er steht aber am Ende einer Liste, die nur ein Drittel der Bildschirmhöhe hat; nach „Vorschlag übernehmen“ liegen vier Story-Karten davor.
- **Abnahme:** Widget-Test: nach vorschlag-uebernehmen ist planung-abschliessen ohne Scrollen antippbar.
- **Beleg:** `lib/render/planung_skin.dart:330-360`. Bild 9.

#### FIX-06 START-01 abschließen, bevor neue Inhalte kommen (Blocker, Muss, Aufwand L)
- **Anforderung:** START-01 aus Review 7 bleibt die Voraussetzung: Spielerprofil „planend“ erreicht Tag 45 in mindestens 80 % der Läufe und gewinnt in mindestens 40 %. Aufgaben dürfen dafür nicht der Rettungsanker sein (FIX-01, QA-03).
- **Warum:** Die Teamsimulation zeigt für alle drei Profile 0 % bei Tag 45 (Insolvenz im Median an Tag 7 bis 9). Im Rundgang ging auch ein planender Spieler mit mittleren Optionen an Tag 19 pleite. Wer nach einer Woche verliert, sieht weder Akademie noch Hackathon.
- **Abnahme:** `dart run tool/simulation_review7.dart` erfüllt die Schwellen; der Rundgang mit Planung erreicht Tag 45.
- **Beleg:** Ausgabe von `tool/simulation_review7.dart` auf 0d339c5. Bild 10.

#### FIX-07 Eigene Monospace-Schrift für Code (Blocker, Soll, Aufwand S)
- **Anforderung:** Die App bringt eine freie Monospace-Schrift mit (z. B. JetBrains Mono oder Fira Code, beide OFL) und nutzt sie im Codeblock. Der Bildschirm-Rundgang lädt dieselbe Schrift.
- **Warum:** `code_block.dart` verlangt `fontFamily: 'monospace'`. Das ist kein garantierter Schriftname: Android bildet ihn ab, auf iOS ist er nicht zuverlässig vorhanden, dann erscheint Code in Proportionalschrift und Einrückungen verrutschen. Im Rundgang aus QA-01 ist Code nur als Kästchen zu sehen, so lassen sich Aufgaben nicht prüfen.
- **Abnahme:** Golden-Test und Rundgang-Bild zeigen Code in Monospace; Einrückung in einer Python-Aufgabe ist sichtbar.
- **Beleg:** `lib/ui/komponenten/code_block.dart:59, 69`; `pubspec.yaml` ohne Schriften; `tool/rundgang/rundgang_test.dart` lädt nur Roboto und Material-Icons. Bild 6.

#### FIX-08 Meldungen verdecken keine Auflösung (Blocker, Soll, Aufwand S)
- **Anforderung:** Toasts warten, solange ein Sheet oder Dialog offen ist, und erscheinen danach. Nie über einer Auflösung, einem Entscheidungs- oder Insolvenz-Dialog.
- **Warum:** „Auszeichnung freigeschaltet“ legt sich über die Erklärung im Rätsel-Sheet und über den Insolvenz-Dialog. Die Lernstelle wird genau dann verdeckt, wenn sie zählt.
- **Abnahme:** Widget-Test: eine Auszeichnung während eines offenen Sheets erscheint erst nach dem Schließen.
- **Beleg:** `_toastZeigen` (`lib/spiel/spiel_shell_teil_zustand.dart`). Bilder 3 und 10.

#### QA-03 Ökonomie-Gate für Aufgaben (Prüfung, Muss, Aufwand S)
- **Anforderung:** Ein Business-Gate prüft: Wer alle verfügbaren Aufgaben richtig löst, erhöht die Siegquote um höchstens 10 Prozentpunkte und gewinnt an Tag 0 höchstens einen Tagessatz der Personalkosten.
- **Warum:** Ohne Gate kommt das Ausnutzen bei jeder Änderung an Katalog oder Bonus zurück.
- **Abnahme:** Test in `test/business/` mit einem Profil „löst alles“ gegen „löst nichts“.

---

### Welle 2 · Aufgaben, die Spaß machen und wirken
Abwechslungsreiche Formate, die aus dem Projekt kommen und im Projekt etwas bewirken.

- **AUF-01 Ein Aufgaben-Sheet für alle Formate (Muss, Aufwand M)**
- **AUF-02 Fehlerzeile direkt im Code antippen (Muss, Aufwand S)**
- **SP-01 Die Aufgabe kommt aus der Story (Muss, Aufwand M)**
- **SP-02 Wirkung im Projekt statt Bargeld (Muss, Aufwand M)**
- **SP-03 Folgen sichtbar machen (Soll, Aufwand S)**
- **AUF-03 Zeilen in die richtige Reihenfolge bringen (Soll, Aufwand M)**
- **AUF-04 Lücke mit Bausteinen füllen (Soll, Aufwand M)**
- **AUF-05 Werte Schritt für Schritt verfolgen (Soll, Aufwand M)**
- **AUF-06 Welche Version würdest du mergen? (Soll, Aufwand S)**
- **AUF-08 Git-Aufgaben aus der echten Git-Flow-Lage (Soll, Aufwand S)**
- **AUF-07 Welcher Test findet den Fehler? (Kann, Aufwand S)**
- **QA-01 Rundgang deckt Aufgaben und Akademie ab (Muss, Aufwand S)**

---

### Welle 3 · Akademie: Schulung und Training
Ein Lernpfad mit Modulen, Lernkarten, Wiederholung und Abzeichen, nutzbar mit und ohne laufende Partie.

- **TR-01 Akademie als eigener Ort (Muss, Aufwand M)**
- **TR-02 Lernpfad mit Modulen und Einstufung (Muss, Aufwand M)**
- **TR-03 Lernkarte vor dem Üben (Muss, Aufwand S)**
- **TR-08 Katalog ausbauen und pflegen (Muss, Aufwand M)**
- **TR-04 Hinweise in zwei Stufen (Soll, Aufwand S)**
- **TR-05 Wiederholen, was schiefging (Soll, Aufwand M)**
- **TR-06 Abzeichen und Fortschrittskarte (Soll, Aufwand S)**
- **TR-07 Aufgabe des Tages (Soll, Aufwand S)**
- **SP-04 Weiterbildung als Spielentscheidung (Soll, Aufwand M)**
- **TR-09 Trainermodus für Schulungen (Kann, Aufwand M)**

---

### Welle 4 · Auflockern
Kurze, humorvolle Momente brechen den Tagesrhythmus auf und verbinden Lernen mit dem Team.

- **SP-05 Teammitglieder stellen die Aufgaben (Soll, Aufwand S)**
- **LO-01 Kaffeepause (Soll, Aufwand M)**
- **LO-02 Hackathon-Wochenende (Soll, Aufwand M)**
- **LO-03 Bug-Jagd (Soll, Aufwand M)**
- **LO-04 Gummiente fragen (Soll, Aufwand S)**
- **LO-05 Sprüche und Reaktionen im Team (Soll, Aufwand S)**
- **LO-06 Kleine Überraschungen (Kann, Aufwand S)**
- **QA-02 Lernen und Spaß messen (Soll, Aufwand M)**

---

## Für OpenClaw
Die Wellen sind die Reihenfolge. Jede Anforderung ist ein Arbeitspaket mit Abnahme. Dazu gelten diese Leitplanken:
- Welle 1 zuerst. Neue Formate und die Akademie erst, wenn FIX-01 bis FIX-06 und QA-03 erledigt sind.
- Nach jeder Welle den Bildschirm-Rundgang (QA-01) laufen lassen und die Bilder dem Commit oder PR beilegen. Eine Anforderung gilt erst als erledigt, wenn ihre Abnahme auf einem Rundgang-Bild zu sehen ist.
- Vorhandenes nutzen: `reviewAnfrageTage`, `RaetselStufe`, `CodeRaetsel.gemischt`, `RaetselSheet`, `GitFlowGraph`, das Glossar und die Lernziele (`LRN-01`). Nicht parallel nachbauen.
- Aufgaben sind Daten: ein Katalog, ein Prüftest, keine Aufgabe ohne Erklärung und Fehlschlüsse.
- Keine neuen Pakete außer einer Monospace-Schrift als Asset (FIX-07). `lib/core` bleibt frei von Flutter-Imports; SIM-01 gilt (kein `Random()` ohne Seed, kein `DateTime.now()` in `lib/core`; die Aufgabe des Tages nimmt das Datum als Eingabe).
- Jeder Geldfluss über `buche(...)`; QA-03 muss nach jeder Änderung an Katalog, Bonus oder Wirkung grün sein.
- Spielertexte auf Deutsch mit echten Umlauten; Farben, Abstände und Schrift nur aus `lib/ui/tokens`.
- Ein Commit je Anforderung, Nachricht beginnt mit „Review 8 / <ID>:“. `flutter analyze` und `flutter test` grün; Flutter liegt unter `C:\src\flutter\bin`.
