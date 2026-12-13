# Commit & Co. – Review 12: Verknüpfungen über alle Dialoge

Stand 22. Oktober 2026 · Code-Stand `f3fd1c6` (unverändert seit Review 11) · 14 Anforderungen (10 Muss, 2 Soll, 2 Kann) in vier Wellen.

Seit Review 11 hat sich am Code nichts geändert; dessen 22 Anforderungen und die offenen Reste aus Review 9 gelten unverändert. Dieses Review nimmt sich deshalb eine Querschnittsfrage über alle Bereiche vor: Sind die Verknüpfungen zwischen Bildschirmen, Dialogen, Sheets und Menüs logisch, semantisch und syntaktisch stimmig – und funktionieren sie?
- **Logisch:** Führt der Weg dorthin, wo die Aufgabe liegt, und kommt man zurück?
- **Semantisch:** Tut ein Knopf, was seine Beschriftung oder sein Symbol verspricht, und bucht er die angekündigte Wirkung?
- **Syntaktisch:** Existieren die Sprungziele, und baut das Ziel ohne Fehler?

Ergebnis: Die Sprungziele existieren alle, und die meisten Wege funktionieren. Die Fehler liegen in der Logik und Semantik der Wege. Die Hauptaktion der Heute-Karte führt teils in die falsche Phase, die Zurück-Geste verhält sich je nach Bereich anders, die Startauswahl hat keinen Rückweg, und mehrere Knöpfe buchen etwas anderes als sie versprechen – die Kaffeepause zum Beispiel ist eine unbegrenzte Geldquelle. 14 Anforderungen in vier Wellen.

6 von 14 erledigt · Muss: 3 von 10 erledigt (geprüfter Stand auf `adfdce8` laut Review 13: 6 erfüllt, 8 teilweise, 0 offen)
- Welle 1 · Falsche Ziele und Rückwege (2 / 4)
- Welle 2 · Beschriftung und Wirkung stimmen überein (0 / 4)
- Welle 3 · Stabile Dialoge (2 / 3)
- Welle 4 · Absicherung und Einheitlichkeit (2 / 3)
- Weiterhin geprüft: Review 11 (15 / 22 Anforderungen) und Review 9 (15 / 37 Anforderungen)

## Kurzfassung

1. **Die Heute-Karte führt teils in die falsche Phase.** „Rätsel lösen · +200 €“ landete an Tag 1 in Kommunikation › Posteingang statt in Entwicklung › Code-Review. Nur „Sprint planen“ setzt die Phase; alle anderen Aufgaben (Rätsel, Release, Hotfix, Pipeline) öffnen die zuletzt benutzte Phase.
2. **Der Untertab wandert zwischen Bereichen mit.** Beim Bereichswechsel bleibt der alte Untertab gesetzt. Folgen:
   - Die Zurück-Geste braucht in Team, Firma und teils in Finanzen einen unsichtbaren Zwischenschritt.
   - In Entwicklung ist der Reiter „Board“ markiert, angezeigt wird aber der Leerzustand von „Merge Requests“.
3. **Rückwege fehlen.**
   - Die Startauswahl und der Einrichtungsassistent haben keinen Weg zurück ins Hauptmenü; die Zurück-Geste schließt dort die App.
   - Am Spielende führt „← Projektabschluss“ nur zurück ins beendete Spiel; „Neues Projekt“ gibt es nur auf einem Umweg über das Hauptmenü.
4. **Beschriftung und Wirkung passen nicht.**
   - Die Glocke führt ins Büro und tut dort nichts.
   - Das Menü-Symbol fragt sofort „Spiel verlassen?“.
   - „Büropflanze gießen“ liefert eine Pizza.
   - „Neues Spiel“ bzw. „Neues Projekt“ endet im Hauptmenü.
   - „Teilen“ hat keine Teilen-Funktion.
   - Der Chip zeigt „Sprint 1“ auch im vierten Sprint.
5. **Versprochene Wirkungen werden falsch oder gar nicht gebucht.**
   - Kaffeepause und Hackathon buchen einen Feature-Merge; die Kaffeepause brachte an Tag 0 viermal hintereinander Geld (+82 €, +29 €, +12 €, +12 €).
   - Überraschungen versprechen „+10 % Team-Zufriedenheit“, der Wert wird nie angewendet.
6. **Dialoge sind nicht stabil.**
   - Eine zweite Aufstockung derselben Rolle löst „Duplicate keys“ aus.
   - Die Kopfzeile läuft ab Verzug um 45 px über, das Kaffeepausen-Sheet um 18 px.

### Was funktioniert und bleibt
- Alle 20 Untertab-Sprungziele im Code existieren in ihrem Zielbereich.
- Alle sieben Kacheln des Hauptmenüs öffnen die richtige Seite. Bei sechs führt die Zurück-Geste ins Menü zurück; bei „Neues Spiel“ (Startauswahl) nicht, siehe VK-03.
- Kopfzeile: Kasse → Finanzen › Übersicht, Schnellzugriffe, Ziel-Fahne.
- Kennzahl-Kacheln im Büro öffnen ihre Erklärung („Was ist das? / Wie ändert es sich?“) und schließen sauber.
- Zeit-Sheet: „Bis Ereignis“, „Bis zur nächsten Entscheidung“ und „+5 Tage“ tun, was sie sagen, und halten am Sprint-Start an.
- „Spiel verlassen?“ und „Neues Spiel?“ fragen vorher nach; „Verlassen“ führt ins Hauptmenü, der Spielstand bleibt.
- Finanzen: Sparschwein → Investitionen, Cockpit-Zeile → Firmenakte, GuV/Bilanz/Geldfluss mit eigenem Inhalt.
- Code-Review → „Zur Akademie“; gesperrte Akademie-Module erklären, wie man sie freischaltet.

## So wurde geprüft
Geprüft auf einer Wegwerf-Kopie von `f3fd1c6` mit Flutter 3.47.7, echter Schrift und 393 × 852 dp. Am Repo wurde außer diesem Dokument nichts geändert.
- **Klick-Crawler über 15 Bildschirme:**
  - **Geprüfte Bildschirme:** Hauptmenü, Startauswahl, Akademie, Einstellungen, Freischaltungen, Über, Büro, die vier Werkzeug-Phasen, Finanzen, Team, Firma, Firma › Einstellungen.
  - **Vorgehen:** Auf jedem Bildschirm wird jedes antippbare Element einzeln angetippt (263 Elemente), immer ausgehend vom frisch aufgebauten Bildschirm. Danach wird die Android-Zurück-Geste ausgelöst.
  - **Protokolliert:** Wirkung (neue Texte, Dialog, Bereich), Ausnahmen, und ob „Zurück“ zum Ausgangspunkt führt.
- **Heute-Karte über 40 Spieltage:** jede neue Hauptaktion angetippt, nachdem vorher eine andere Phase offen war; festgehalten, wo sie landet.
- **Gezielte Tests:** Kaffeepause und Hackathon viermal am selben Tag; Screenshot nach Phasenwechsel; Kasse aus Team › Kalender.
- **Code-Lektüre:** Navigationsmodell (`navigation.dart`, `_zuZiel`, `_heuteAktion`, `_bereichWaehlen`, `_aufZurueckGeste`), alle 29 `showDialog`-/`showModalBottomSheet`-/`showGeneralDialog`-Stellen, alle 20 Untertab-Sprungziele.
- **Grenzen:**
  - Der Crawler erkennt eine Wirkung an geänderten Texten, Dialogen oder Bereichen; reine Farbwechsel (z. B. Auswahl-Chips) zählen als „keine sichtbare Wirkung“ und wurden einzeln nachgesehen.
  - Insolvenz- und Abschlussdialoge wurden über den Code geprüft, nicht angeklickt.
  - Der Hackathon-Test zeigte keine Kassenänderung; dort ist nur der Code-Befund belegt.

## Messwerte

| Messung | Wert |
|---|---|
| Geprüfte Bildschirme / angetippte Elemente | 15 / 263 |
| Elemente mit Wirkung / ohne sichtbare Wirkung | 212 / 51 (einzeln nachgesehen: überwiegend bereits aktive Reiter oder Auswahlen; die übrigen sind Befunde in VK-05, VK-07 und VK-11) |
| Zurück-Geste kehrt zum Ausgangspunkt zurück | 69 von 212 (der Rest überwiegend gewollt „ins Büro“, 4 Muster sind Fehler, siehe VK-02, VK-03) |
| Ausnahmen beim Tippen | 3 (doppelte Keys in Team) |
| Untertab-Sprungziele, die existieren | 20 von 20 |
| Heute-Hauptaktionen mit falschem Ziel | 1 von 2 geprüften Arten (Rätsel → Kommunikation) |
| Kaffeepause viermal an Tag 0 | Kasse 10.000 € → 10.135 € |
| Dialog-/Sheet-Stellen im Code | 29, davon 1 nie aufgerufen (`UeberSeite.oeffnen`) |

## Verknüpfungskarte (Auszug)
Legende: ✓ stimmt · ✗ falsches Ziel oder fehlende Wirkung · ◐ funktioniert, aber Beschriftung oder Rückweg passen nicht.

| Einstieg | Erwartung (Beschriftung/Symbol) | Tatsächliches Ziel | Status |
|---|---|---|---|
| Hauptmenü › Kacheln außer „Neues Spiel“ | jeweilige Seite | jeweilige Seite, Zurück ins Menü | ✓ |
| Hauptmenü › „Neues Spiel“ | Startauswahl | Startauswahl, aber kein Rückweg ins Menü | ◐ |
| Startauswahl › Zurück-Geste | Hauptmenü | App wird geschlossen (kein Rückweg) | ✗ |
| Einrichtungsassistent › Zurück-Geste | vorheriger Schritt | App wird geschlossen | ✗ |
| Heute › „Sprint N planen“ | Planung › Sprint | Planung › Sprint | ✓ |
| Heute › „Rätsel lösen · +200 €“ | Entwicklung › Code-Review | zuletzt genutzte Phase (Kommunikation) | ✗ |
| Werkzeuge-Badge | Ort der offenen Sache | zuletzt genutzte Phase | ✗ |
| Kopfzeile › Glocke | Benachrichtigungen | Büro; im Büro ohne Wirkung | ◐ |
| Kopfzeile › ☰ | Menü | sofort „Spiel verlassen?“ | ◐ |
| Kopfzeile › Kasse | Finanzen | Finanzen (Untertab des Vorbereichs bleibt gesetzt) | ◐ |
| Büro › Pflanze „Büropflanze gießen“ | Pflanze | Überraschung „Spontane Pizza-Lieferung“ | ◐ |
| Büro › „Pause machen“ | Moral | Feature-Merge mit Geld, unbegrenzt | ✗ |
| Code-Review › „Hackathon planen“ | Qualität, Tech-Debt, Wochenende | Feature-Merge, jeden Tag verfügbar | ✗ |
| Phasenwechsel → Entwicklung | Board markiert, Board-Inhalt | Board markiert, Merge-Requests-Inhalt | ✗ |
| Firma › Einstellungen › „Neues Spiel“ | Startauswahl | Bestätigung → Hauptmenü | ◐ |
| Spielende (im Spiel) | Feier, „Nächstes Projekt“ | Bericht, „← Projektabschluss“ ins beendete Spiel | ✗ |
| Hauptmenü › Abschluss › „Neues Projekt“ | Startauswahl | Hauptmenü | ◐ |
| Report › „Bild“ / „Text“ | teilen | Bild-Dialog „Screenshot oder teilen“ ohne Teilen-Knopf | ◐ |

## Anforderungen

### Welle 1 · Falsche Ziele und Rückwege
Jeder Einstieg führt an den Ort der Aufgabe, und Zurück verhält sich überall gleich.

#### VK-01 Heute-Karte und Badges führen zur richtigen Phase (Blocker, Muss, Aufwand S)
- **Anforderung:** Jede offene Sache (`OffeneSache`) trägt ihre Phase (`ProzessPhase`) und ihren Untertab; die Hauptaktion der Heute-Karte öffnet genau diese Kombination:
  - Rätsel → Entwicklung › Code-Review
  - Release und Hotfix → Integration › Branches
  - Pipeline → Integration › Pipeline
  - Finanzen → Finanzen › Übersicht

  Der Tipp auf ein Bereich-Badge (z. B. „1“ an Werkzeuge) öffnet den Ort der ersten offenen Sache, nicht die zuletzt genutzte Phase.
- **Warum:** `_heuteAktion` setzt das Werkzeug nur bei `OffeneArt.sprint`. Bei allen anderen Arten wird `_zuZiel(Bereich.werkzeuge, werkzeug: null, untertab: …)` gerufen, und `imBereich` behält die zuletzt offene Phase. Im Test führte „Rätsel lösen · +200 €“ an Tag 1 nach Kommunikation › Posteingang, weil zuvor Kommunikation offen war. Der Untertab `codeReview` existiert dort nicht und fällt still auf den ersten Reiter.
- **Abnahme:** Widget-Test je `OffeneArt`: vorher eine andere Phase öffnen, Hauptaktion tippen, erwartete Phase und erwarteten Reiter prüfen; Badge-Test analog.
- **Beleg:** `lib/spiel/spiel_shell_teil_ansicht.dart:226-237`, `lib/core/heute.dart:82-170`, `lib/spiel/navigation.dart` (`imBereich`).

#### VK-02 Der Untertab gehört zu seinem Bereich (Blocker, Muss, Aufwand S)
- **Anforderung:** Beim Wechsel von Bereich oder Phase wird der Untertab zurückgesetzt, außer er wird ausdrücklich mitgegeben. Ein Untertab-Schlüssel wird gegen die Liste des Zielbereichs geprüft: im Debug-Build ein Assert, im Release ein Protokolleintrag statt stiller Rückfall auf Index 0. Markierter Reiter und angezeigter Inhalt kommen aus demselben Schlüssel.
- **Warum:** `SpielNavigation.imBereich` übernimmt `untertab ?? this.untertab` in den neuen Bereich, `_bereichWaehlen` setzt für Team und Firma zusätzlich `besetzung` bzw. `ziele`. Folgen im Crawler:
  - **Zurück braucht zwei Schritte:** Aus Team und Firma braucht die Zurück-Geste zwei Schritte bis ins Büro; der erste ändert nichts Sichtbares. Aus Werkzeuge reicht einer.
  - **Fremder Untertab in Finanzen:** Über die Kasse aus Team › Kalender kommt man nach Finanzen mit Untertab `kalender`.
  - **Reiter und Inhalt passen nicht:** Nach dem Phasenwechsel Planung → Entwicklung ist „Board“ markiert, angezeigt wird „Noch keine Pull Requests“; erst ein Tipp auf „Board“ zeigt „Board ist leer“.
- **Abnahme:** Unit-Test für `SpielNavigation`: Bereichswechsel ohne Untertab setzt `untertab = null`. Widget-Test: aus jedem Bereich führt genau eine Zurück-Geste ins Büro; nach jedem Phasenwechsel stimmen markierter Reiter und Inhalt überein.
- **Beleg:** `lib/spiel/navigation.dart` (`imBereich`, `zurueck`), `lib/spiel/spiel_shell.dart:863-916`, `lib/spiel/spiel_shell_teil_bereich.dart:15-27` und `:206-218` (Rückfall bei unbekanntem Schlüssel).

#### VK-03 Zurück funktioniert überall nach derselben Regel (Blocker, Muss, Aufwand S)
- **Anforderung:** Eine Regel für die ganze App, beschrieben in einem Kommentar am Navigationsmodell und mit Test:
  1. Zurück schließt zuerst Dialog oder Sheet,
  2. dann den Untertab,
  3. dann den Bereich (ins Büro),
  4. im Büro fragt es „Spiel verlassen?“.

  Außerhalb des Spiels gilt:
  - **Startauswahl:** Zurück führt ins Hauptmenü.
  - **Einrichtungsassistent:** Jeder Schritt führt zum vorherigen.
  - **Abschluss aus dem Menü:** Zurück führt ins Hauptmenü.

  Die Startauswahl bekommt einen sichtbaren Zurück-Knopf.
- **Warum:** Startauswahl, Einrichtungsassistent und Abschluss-Ansicht ersetzen den Inhalt der App-Wurzel statt eine Route zu öffnen, und kein `PopScope` fängt die Geste ab. Im Crawler blieb Zurück dort wirkungslos; auf einem Android-Gerät schließt es die App. In der Startauswahl gibt es auch keinen Knopf zurück ins Hauptmenü.
- **Abnahme:** Widget-Test für Startauswahl, jeden Assistenten-Schritt und die Abschluss-Ansicht: `handlePopRoute` führt zum erwarteten Ziel, nie zum Schließen der App.
- **Beleg:** `lib/spiel/app_wurzel.dart:300-360` (Wurzel-Inhalt ohne `PopScope`), `lib/render/start_auswahl.dart` (kein Rückweg; nur `bedingungen-zurueck` innerhalb einer Unteransicht).

#### VK-04 Das Spielende führt weiter (Blocker, Muss, Aufwand S)
- **Anforderung:** Endet eine Partie, erscheint im Spiel die Abschluss-Feier mit Sternen und den Knöpfen „Nächstes Projekt“ (primär, zur Startauswahl) und „Hauptmenü“. Der Bericht ist darunter erreichbar. Alle Einstiege, die „Neues Spiel“ oder „Neues Projekt“ heißen, enden in der Startauswahl, nicht im Hauptmenü.
- **Warum:**
  - **Im Spiel:** `AbschlussAnsicht` bietet nur „← Projektabschluss“ (zurück in die beendete Partie) und „Bild“/„Text“.
  - **Nur über einen Umweg:** Die Feier (`AbschlussZeremonie`) und „Neues Projekt“ gibt es nur in `BeendetAnsicht`, die man über das Hauptmenü öffnet.
  - **Falsches Ziel:** Dort und im Dialog „Neues Spiel?“ führt der Knopf ins Hauptmenü (`_imMenue = false`), nicht zur Startauswahl.
- **Abnahme:** Widget-Test: Partie bis zum letzten Tag → Feier sichtbar → „Nächstes Projekt“ zeigt die Startauswahl; „Neues Spiel?“ → „Verwerfen“ zeigt die Startauswahl.
- **Beleg:** `lib/spiel/spiel_shell_report.dart:30-120`, `lib/spiel/spiel_shell_teil_bericht.dart:13-21`, `lib/spiel/abschluss_ansichten.dart:78-79` und `:400-410`, `lib/spiel/app_wurzel.dart:560-588`.

---

### Welle 2 · Beschriftung und Wirkung stimmen überein
Was ein Knopf sagt oder zeigt, passiert – und nichts anderes.

#### VK-05 Knöpfe tun, was Symbol und Text versprechen (Muss, Aufwand S)
- **Anforderung:**

  | Element | Heute | Gefordert |
  |---|---|---|
  | Glocke | springt ins Büro, dort ohne Wirkung; die Badge-Zahl (z. B. „2“) lässt sich nirgends lesen | öffnet eine Meldungsliste (auch leer: „Keine neuen Meldungen“) |
  | Menü-Symbol (☰) | öffnet sofort „Spiel verlassen?“ | öffnet ein Menü (Einstellungen, Hilfe, Hauptmenü), oder das Symbol wird ein Ausgang-Symbol mit Beschriftung |
  | Pflanze („Büropflanze gießen“) | zeigt eine beliebige Überraschung („Spontane Pizza-Lieferung“) | Tooltip und Wirkung passen zusammen |
  | Report-Dialog „Screenshot oder teilen“ | kein Teilen | Text sagt, was geht („Bild gespeichert“, „Text kopiert“), oder es gibt einen Knopf dafür |
  | Kachel „Report fürs Retro teilen“ | kein Teilen | wie oben |
  | „Speichern“ in den Einstellungen | keine Rückmeldung | kurze Bestätigung |
  | „Fehlerprotokoll kopieren“ | keine Rückmeldung | kurze Bestätigung |
  | Chip „Sprint 1“ in Werkzeugen und Finanzen | in jedem Sprint gleich | zeigt den aktuellen Sprint |
  | „Hackathon-Wochenende“ | an jedem Tag verfügbar | nur an Wochenenden |
- **Warum:**
  - Bei der Glocke, beim Menü-Symbol und bei den Rückmeldungen hat der Crawler jeweils keine oder eine andere als die erwartete Wirkung festgestellt.
  - Beim Pflanzen-Tooltip, bei den Report-Texten, beim Sprint-Chip und beim Hackathon-Zeitraum passt der Code nicht zum Text.
  - Jede dieser Abweichungen lässt die Spieler an der Bedienung zweifeln.
- **Abnahme:** Widget-Test je Element: die erwartete Wirkung tritt ein. Der Sprint-Chip zeigt im Planning von Sprint 4 „Sprint 4“.
- **Beleg:** `lib/spiel/spiel_shell_teil_ansicht.dart:32-36` (Glocke, Menü), `lib/render/buero_ansicht.dart:185-200` (Pflanze), `lib/spiel/spiel_shell_teil_bericht.dart:44` und `:269`, `lib/spiel/spiel_shell_report.dart:100`, `lib/render/tool_skin.dart:65-66` („Sprint 1“ fest), `lib/render/tool_skin_2.dart:420-431`.

#### VK-06 Versprochene Wirkung wird gebucht – und nur die (Muss, Aufwand M)
- **Anforderung:** Jeder Spielmoment bucht genau die Wirkung, die er anzeigt:
  - **Kaffeepause:** Moral.
  - **Hackathon:** Qualität und Tech-Debt-Abbau.
  - **Überraschung:** den angezeigten Stimmungsbonus.

  Kein Moment bucht einen Merge, wenn er keinen erzeugt. Jeder Moment ist begrenzt (Kaffeepause einmal je Tag, Hackathon einmal je Sprint am Wochenende, Überraschung einmal je Tag). Die Ökonomie-Prüfung aus QS-06 (Review 11) erfasst alle Momente.
- **Warum:**
  - **Kaffeepause:** Sie verspricht „Stärkt die Team-Moral!“, bucht aber `EventType.featureMerged`. Im Test stieg die Kasse an Tag 0 bei vier Pausen hintereinander von 10.000 € auf 10.135 €; der Knopf bleibt sichtbar.
  - **Hackathon:** Er verspricht „Hebt Qualität und tilgt technische Schulden“ und bucht ebenfalls `featureMerged` (3–7 Punkte). Die Karte steht ohne Bedingung im Code-Review-Reiter.
  - **Überraschungen:** Sie zeigen „+10 % Team-Zufriedenheit“ oder „+5 % Team-Moral“; `stimmungsBonus` wird nirgends angewendet.
- **Abnahme:**
  - Unit-Test je Moment: Engine-Zustand vor und nach dem Moment unterscheidet sich genau in der versprochenen Größe.
  - Widget-Test: Ein zweiter Moment am selben Tag ist nicht möglich.
  - Ökonomie-Gate: Unbegrenztes Antippen bringt kein Geld.
- **Beleg:** `lib/render/buero_ansicht.dart:245-310`, `lib/render/tool_skin_2.dart:396-470` und `:473-545`, `lib/core/ueberraschungen.dart:31-62`, `lib/render/ueberraschung_dialog.dart`.

#### VK-07 Jeder Reiter zeigt seinen eigenen Inhalt (Muss, Aufwand M)
- **Anforderung:** Jeder Reiter zeigt eigenen Inhalt, mindestens einen eigenen Leerzustand mit eigenem Text. Reiter ohne eigenen Inhalt entfallen. Präzisiert UX-06 aus Review 9 mit den gemessenen Fällen.
- **Warum:** Der Crawler fand beim Antippen keinen Textunterschied in:
  - **Kommunikation:** Posteingang, Kunde, Intern und Markt.
  - **Planung:** Sprint, Schätzung und Roadmap (alle zeigen das Sprint-Planning).
  - **Entwicklung:** Merge Requests und Tech-Debt, verglichen mit dem Inhalt nach dem Phasenwechsel.
- **Abnahme:** Widget-Test über alle Werkzeug-Reiter: die sichtbaren Texte unterscheiden sich paarweise.
- **Beleg:** `lib/core/werkzeug_untertabs.dart:38-72`, `lib/render/tool_skin.dart`, `lib/render/tool_skin_2.dart`.

#### VK-08 „Weiter“ wechselt nicht ungefragt den Bereich (Soll, Aufwand S)
- **Anforderung:** Beginnt ein Sprint, während der Spieler in Büro, Finanzen, Team oder Firma ist, erscheint das Planning als Karte über dem aktuellen Bereich oder mit einem kurzen Hinweis („Sprint 1 beginnt – weiter zur Planung“). Der Bereich wechselt nicht still.
- **Warum:** Im Crawler führte „Weiter“ an Tag 0 aus jedem dieser Bereiche direkt nach Werkzeuge; danach hält der Untertab den Spieler dort fest (VK-02).
- **Abnahme:** Widget-Test: „Weiter“ aus Finanzen an einem Sprint-Starttag zeigt Hinweis oder Planning-Karte; der aktive Bereich ist danach erkennbar gewählt.
- **Beleg:** `lib/spiel/spiel_shell_teil_spieltag.dart:96-120` (`untertab: 'sprint'`).

---

### Welle 3 · Stabile Dialoge
Kein Absturz, kein Überlauf, keine toten Dialoge.

#### VK-09 Team-Änderungen ohne Absturz und mit Rückfrage (Muss, Aufwand S)
- **Anforderung:** Jede Zeile in der Liste der Team-Änderungen hat einen eindeutigen Key (z. B. Rolle plus laufende Nummer). „Entlassen“ fragt vorher nach und nennt die Abfindung; „Aufstocken“ nennt den neuen Tagessatz. Eine Änderung lässt sich bis zum nächsten Tag zurücknehmen.
- **Warum:** Wird eine Rolle aufgestockt, die schon im Team ist (z. B. Junior-Entwickler), entstehen zwei Kinder mit dem Key `entlassen-junior`. Das löst „Duplicate keys found“ aus, im Release droht eine falsche Zuordnung der Zeilen. „Entlassen“ bucht ohne Rückfrage sofort die Abfindung (im Crawler −880 €).
- **Abnahme:** Widget-Test: zweimal dieselbe Rolle aufstocken → keine Ausnahme; „Entlassen“ zeigt einen Bestätigungsdialog mit Betrag.
- **Beleg:** `lib/render/team_skin.dart:84` und `:250`, `lib/spiel/spiel_shell_teil_overlay.dart:306-340`.

#### VK-10 Kopfzeile und Kaffeepause ohne Überlauf (Muss, Aufwand S)
- **Anforderung:** Die Kopfzeile und das Kaffeepausen-Sheet laufen bei 393 dp und 360 dp sowie bei Standard- und 130-%-Schrift nicht über. Der Rundgang (QS-09 aus Review 11) prüft beide.
- **Warum:**
  - **Kopfzeile:** Sie läuft in einer längeren Partie bei normaler Schriftgröße um 45 px nach rechts über, sobald Verzug, Reichweite und Badges zusammenkommen – zusätzlich zur Verkleinerung aus UX-14.
  - **Kaffeepause:** Das Sheet läuft unten um 18 px über.
- **Abnahme:** Widget-Tests mit Tag 30, 25 Tagen Verzug und Reichweite „2 Tage“ sowie mit geöffnetem Kaffeepausen-Sheet: keine `RenderFlex`-Überläufe.
- **Beleg:** `lib/spiel/spiel_shell_kopf.dart:137`, `lib/render/kaffeepause_dialog.dart:38`.

#### VK-11 Tote, doppelte und scheinbar aktive Dialoge bereinigen (Soll, Aufwand S)
- **Anforderung:**
  - Ungenutzte Dialoge werden entfernt, doppelte zusammengelegt.
  - Deaktivierte Knöpfe sind auch technisch deaktiviert (kein `onTap`, Semantik „deaktiviert“) und sagen, warum.
  - Tippbare Elemente ohne Text bekommen ein Label.
- **Warum:**
  - **Toter Dialog:** `UeberSeite.oeffnen` (zweiter „Über“-Dialog mit Lizenzen und Fehlerprotokoll) wird nie aufgerufen; dieselbe Funktion steckt in `UeberAnsicht` mit gleichem Key `fehler-kopieren-knopf`.
  - **Scheinbar aktiv:** „wartet“ in den Aktionsleisten und „Erst Stories ziehen“ sind antippbar, tun aber nichts.
  - **Ohne Wirkung:** Die Freischaltungs-Knöpfe „30 P“ und „50 P“ haben keine Wirkung (siehe SPS-04 in Review 11).
  - **Ohne Label:** Mindestens sieben antippbare Elemente haben weder Text noch Label (u. a. Schalter in den Einstellungen, Fortschrittsbalken in der Kopfzeile).
- **Abnahme:** Kein Aufruf-loser Dialog in `lib/`; Crawler meldet keine „wirkungslosen“ Elemente außer bereits aktiven Reitern und Auswahlen; jedes tippbare Element hat ein Semantik-Label.
- **Beleg:** `lib/ui/ueber_seite.dart:9-17`, `lib/render/hauptmenue.dart:380-510`, `lib/spiel/spiel_shell_fusszeile.dart` (`werkzeug-aktion-…`), `lib/render/planung_skin.dart` (`planung-abschliessen`).

---

### Welle 4 · Absicherung und Einheitlichkeit
Fehler in Verknüpfungen fallen künftig im CI auf, und gleiche Dinge heißen gleich.

#### VK-12 Verknüpfungs-Prüfung als CI-Gate (Muss, Aufwand M)
- **Anforderung:** Der Klick-Crawler aus diesem Review wird ein fester Test (`test/widget/verknuepfungen_test.dart`). Er prüft:
  1. Jedes tippbare Element hat eine Wirkung oder ist deaktiviert.
  2. Es gibt keine Ausnahmen und keine Überläufe.
  3. Die Zurück-Geste folgt der Regel aus VK-03.
  4. Jede `OffeneArt` der Heute-Karte führt zur erwarteten Phase und zum erwarteten Reiter (VK-01).
  5. Jeder Untertab-Schlüssel existiert im Zielbereich.

  Der Test läuft in der CI bei jedem PR.
- **Warum:** Alle Befunde dieses Reviews wären mit einem solchen Test aufgefallen. Die vorhandenen Widget-Tests prüfen einzelne Wege, die sie kennen; neue Knöpfe und geänderte Ziele bleiben ungeprüft.
- **Abnahme:** Test im CI-Lauf grün, Laufzeit unter 5 Minuten; ein absichtlich eingebauter toter Knopf lässt ihn scheitern.
- **Beleg:** `test/widget/` (kein übergreifender Navigationstest), `.github/workflows/test-matrix.yml`.

#### VK-13 Gleiche Dinge heißen gleich (Kann, Aufwand S)
- **Anforderung:** Eine Liste fester Beschriftungen für wiederkehrende Aktionen (Schließen, Zurück, Abbrechen, Weiter) und Begriffe (Pull Request oder Merge Request – eines davon je Werkzeug-Stil, auch im Leertext) wird überall verwendet. Code-Bezeichner beschreiben, was sie bedeuten.
- **Warum:**
  - „Schliessen“ steht 6-mal, „Schließen“ 2-mal; dazu „Zurück an die Arbeit“, „Verstanden“, „Weiterspielen“ für dieselbe Handlung.
  - Unter dem Reiter „Merge Requests“ steht „Noch keine Pull Requests“.
  - Der Dialog „Neues Spiel?“ schreibt „rueckgaengig“.
  - In `app_wurzel.dart` bedeutet `_imMenue == false`, dass das Hauptmenü gezeigt wird – der Kommentar warnt selbst davor („WICHTIG“).
- **Abnahme:** Unit-Test über String-Literale: nur die festgelegten Varianten; `_imMenue` umbenannt (z. B. `_menueVerlassen`) oder invertiert.
- **Beleg:** `lib/spiel/spiel_shell_teil_bericht.dart`, `lib/render/hauptmenue.dart:555`, `lib/spiel/spiel_shell_teil_overlay.dart:388`, `lib/spiel/app_wurzel.dart:110` und `:390-397`.

#### VK-14 Trainermodus nicht für jeden mit einem Tipp (Kann, Aufwand S)
- **Anforderung:** Der Trainermodus der Akademie ist nur über die Einstellungen (z. B. mit Bestätigung oder Code) erreichbar, nicht über ein unbeschriftetes Symbol in der Kopfzeile der Akademie.
- **Warum:** Ein Tipp auf das Symbol oben rechts schaltet „Trainermodus aktiv – Alle 7 Module freigeschaltet“ – ohne Rückfrage. Damit lässt sich der Lernpfad mit Einstufung und Sperren (TR-02) versehentlich oder bewusst überspringen.
- **Abnahme:** Widget-Test: das Symbol der Akademie-Kopfzeile schaltet den Trainermodus nicht mehr direkt.
- **Beleg:** `lib/render/akademie_ansicht.dart:630` (`akademie-trainermodus-schalter`).
