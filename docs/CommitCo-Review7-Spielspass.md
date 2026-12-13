# Commit & Co. – Review 7: Spielspaß zuerst

Stand 19. Oktober 2026 · Code-Stand `8b5b7eb` · 28 Anforderungen (14 Muss, 12 Soll, 2 Kann) in vier Wellen.

## Kurzfassung

1. **Die zwei neuen Spielideen spielen noch nicht.** Das Rätsel-Sheet meldet die Antwort nicht zurück: kein Bonus, keine Stufe, die Anfrage bleibt stehen. In 59 von 60 Rätseln ist A richtig. Die Git-Flow-Aktionen gibt es nur im Kern, ohne Knopf; der Graph zeigt Punkte ohne Namen und ohne Verbindungen.
2. **Die erste Partie ist nach einer Woche vorbei.** Im Rundgang ging die Firma passiv an Tag 18 pleite, mit Sprint-Planung und den hervorgehobenen Optionen an Tag 9. Das Spiel zeigt selbst „8 % Sieg“.
3. **Das Spiel sagt nicht, was jetzt zu tun ist.** An Tag 0 meldet die Heute-Karte „Kein offener Punkt“, obwohl kein Sprint geplant ist. Im Planning zeigen die Karten keine Titel, und der Hauptknopf liegt außer Sicht.
4. **Die Zahlen widersprechen sich.** „T12/104“, „bis Tag 90“, „Tag 0/90“ und „Noch 78 Tage“ stehen gleichzeitig da. In Finanzen steht „Reichweite 2 Tage“ neben „im Plus – kein Countdown“.
5. **Review 6 ist bei Team, Firma und Werkzeugleiste nur halb angekommen.** Team und Firma öffnen alte Overlays statt Untertabs, die Werkzeugleiste enthält Büro und Finanzen doppelt, und auf jedem Untertab steht „Datenquelle aktiv“.

## Review 6: geplant und im Spiel gesehen

| Anforderung | Im Spiel gesehen | Folge | Beleg |
|---|---|---|---|
| CR-05 Bonus-Buchung | Sheet ohne Rückmeldung, keine Buchung | Rätsel bringen kein Geld | `tool_skin_2.dart:167` |
| CR-08 Antworten mischen | 59 von 60 Rätseln: A richtig; kein Mischen | Immer A tippen gewinnt | `code_raetsel_katalog.dart:689` |
| CR-04/06/07 Takt, Bonus, Stufe | Stufe fest 1, Basis fest 1.000 €, kein Takt | Keine Steigerung | `tool_skin_2.dart:106-112` |
| GF-06 Graph mit Detail | Punkte auf fünf Linien, ohne Namen, Verbindungen, Tipp | Verlauf nicht lesbar | `git_flow_ansicht.dart:300-353` |
| GF-07 Git-Flow-Aktionen | Nur im Kern, kein Knopf | Spieler arbeitet nicht nach Git Flow | `git_flow.dart:318` |
| NAV-05/TAB Team und Firma | Alte Overlays mit Zurück-Pfeil, Symbolknöpfe | Zwei Bereiche ohne Untertabs | `spiel_shell_kopf.dart:214-391` |
| TAB-06 Finanzen an einem Ort | Finanzen und Büro auch in der Werkzeugleiste | Doppelte Wege | `spiel_shell_kopf.dart:578` |
| NAV-06 Heute-Karte | Tag 0 „Kein offener Punkt“; Knopftext = Titel | Karte führt nicht | `heute_karte.dart:76-101` |
| QA-02 Bedienweg-Test | Prüft eine Tabelle, tippt nichts an | Lücken bleiben unentdeckt | `test/unit/bedienweg_test.dart` |

## Belegbilder

Die Bilder liegen auf der Review-Seite; hier nur die Beschreibung, damit „Bild n“ in den Belegen lesbar bleibt.

- **Bild 1 · Neues Spiel:** Vier Projektarten, zwei Szenarien und eine Kampagne vor dem ersten Zug; Fachbegriffe wie „Fund.“ und „Abnahme-Macht“, gekürzte Texte.
- **Bild 2 · Büro, Tag 0:** „Kein offener Punkt“, obwohl kein Sprint geplant ist; „+10000 €“ ist das Startkapital, keine Tagesbilanz. Zwei Bilder füllen den Rest.
- **Bild 3 · Sprint-Planning:** Der Fächer zeigt Kartenrücken ohne Titel. Ein Tipp verändert sichtbar nichts.
- **Bild 4 · Planning, weiter unten:** „Erst Stories ziehen“, „Tutorial überspringen“ ohne Tutorial, und in Rot „8 % Sieg“.
- **Bild 5 · Entscheidung (gelungen):** Optionskarten mit Wirkungs-Chips machen Abwägungen greifbar. Darunter wieder die rote 8-%-Box.
- **Bild 6 · Büro, Tag 7:** „Tag 0/90“ in der Firmenzeile; „Entscheidung wartet“ steht als Titel, als Listenpunkt und als Knopf.
- **Bild 7 · Code-Rätsel:** A ist richtig, wie in 59 von 60 Rätseln. Danach keine Erklärung, kein Bonus; die Kasse bleibt bei 8.610 €.
- **Bild 8 · Versionsverlauf:** Punkte auf fünf Linien, ohne Bahn-Namen, Abzweige und Merges. Darüber „Datenquelle aktiv“, „Boards …“, „Iteratio…“.
- **Bild 9 · Branches:** Nur Namen, kein Status, keine Aktion; Namen wie „feature/feature-1-3“ und „feature/patch-5“.
- **Bild 10 · Finanzen:** „Reichweite 2 Tage“ und darunter grün „im Plus – kein Countdown“; „33735 EUR“ ohne Beschriftung neben 1.875 € Kasse.
- **Bild 11 · Team:** Keine Untertabs, sondern das alte Overlay mit Zurück-Pfeil; „Aenderung(en)“; rote 8-%-Box.
- **Bild 12 · Firma:** Drei Symbolknöpfe statt Untertabs; die Zielliste endet mitten im Satz, darunter ein Buchungs-Feed.
- **Bild 13 · Kommunikation:** Zuerst eine Kanal-Statistik; jede Nachricht von „Team“; „Groesse 1“.
- **Bild 14 · Toast und Werkzeugleiste:** Auszeichnung in Debug-Optik über dem Weiter-Knopf; Büro und Finanzen in der Werkzeugleiste, Schrift verschieden groß; „T12/104“ neben „bis Tag 90“.
- **Bild 15 · Insolvenz an Tag 9:** Aktiver Rundgang: Kasse −1.885 €. Jede Option steht zweimal da, als Karte und als Knopf.

## Anforderungen

### Welle 1: Versprechen einlösen

Ziel: Was Review 6 versprochen hat, ist im Spiel bedienbar und wirkt.  
Gate: Der Bildschirm-Rundgang (QA-01) zeigt: ein gelöstes Rätsel erhöht die Kasse, eine Git-Flow-Aktion lässt sich ausführen, Team und Firma haben Untertabs.

#### QA-01 · Bildschirm-Rundgang mit echter Schrift

Bereich: Prüfung · Priorität: Muss · Aufwand: S · Status: Offen

- **Anforderung:** Ein Test unter `tool/rundgang/` lädt Roboto und die Material-Icons aus dem Flutter-Cache (`bin/cache/artifacts/material_fonts`) und spielt eine Partie: Start, jeder Bereich und jeder Untertab, 30 Spieltage mit Sprint-Planung, ein Rätsel, eine Entscheidung, Spielende. Er legt nummerierte PNGs bei 393 × 852 dp unter `build/rundgang/` ab; das CI hängt sie als Artefakt an.
- **Warum:** Die Golden-Bilder zeigen Text als Blöcke (Testschrift). Deshalb blieben der Toast in Debug-Optik, die veraltete Tagesanzeige und die abgeschnittenen Chips unentdeckt. Der Bedienweg-Test QA-02 aus Review 6 prüft nur eine Zuordnungstabelle und tippt nichts an.
- **Abnahme:** Ein Lauf erzeugt mindestens 40 lesbare Bilder; ein Reviewer kann jede Anforderung dieser Liste an einem Bild prüfen.
- **Beleg:** Für dieses Review wurde genau so ein Rundgang in einer Wegwerf-Kopie gebaut (Flutter 3.47.7 aus `C:\src\flutter`); alle Bilder dieser Seite stammen daraus. `test/unit/bedienweg_test.dart` prüft nur `zielNavigation()`.

#### VER-01 · Code-Rätsel zahlen sich wirklich aus

Bereich: Versprechen einlösen · Priorität: Muss · Aufwand: M · Status: Offen

- **Anforderung:** Das Rätsel-Sheet meldet die Antwort an das Spiel zurück; das Spiel ruft `beantworteRaetsel` mit echten Werten auf. Stufe aus `RaetselStufe` (im Spielstand gespeichert), Bonus aus den echten Tages-Personalkosten, Auswahl über Seed und Spieltag, Takt über `reviewAnfrageTage` (höchstens eine Anfrage pro Tag, drei pro Sprint). Eine beantwortete Anfrage verschwindet aus dem Untertab und aus der Heute-Karte.
- **Warum:** Der Geldbonus ist der Grund, warum ein Spieler ein Rätsel überhaupt löst. Heute bleibt die Kasse gleich, die Anfrage bleibt stehen, und die Stufe steigt nie.
- **Abnahme:** Widget-Test: Rätsel öffnen, richtig antworten, Kasse steigt um den angezeigten Betrag, eine `reviewBonus`-Buchung steht im Hauptbuch; falsch antworten ändert die Kasse nicht; dasselbe Rätsel ist danach nicht mehr offen. Nach drei richtigen Antworten zeigt die nächste Anfrage Stufe 2.
- **Beleg:** `lib/render/tool_skin_2.dart:101-172`: `stufe: 1` und `seed: 'dev'` fest (Z. 106-107), `tagesPersonalkosten: 1000` fest (Z. 112), `RaetselSheet` ohne `onAntwort` (Z. 167). `beantworteRaetsel` (`economy.dart:1568`) wird nur aus Tests aufgerufen. Bild 7.

#### VER-02 · Antworten mischen und Lösung erklären

Bereich: Versprechen einlösen · Priorität: Muss · Aufwand: S · Status: Offen

- **Anforderung:** Die vier Antworten werden je Rätsel deterministisch gemischt (Seed + Rätsel-ID), sodass die richtige Antwort gleichmäßig auf A bis D fällt. Nach dem Tipp zeigt das Sheet die Auflösung: richtige Antwort grün, gewählte falsche rot, darunter die Erklärung und der Fehlschluss der gewählten Option. Bei richtiger Antwort fliegt der Betrag sichtbar zur Kasse (bestehender Moment aus UI-02). Ein Knopf „Weiter“ schließt das Sheet.
- **Warum:** Im Katalog steht die richtige Antwort in 59 von 60 Rätseln auf Position A. Wer immer A tippt, gewinnt fast immer. Ohne Auflösung lernt der Spieler auch aus einem Fehler nichts.
- **Abnahme:** Unit-Test: über alle 60 Rätsel liegt die richtige Antwort auf jeder Position mindestens zwölfmal. Widget-Test: nach falscher Antwort sind Erklärung und Fehlschluss sichtbar.
- **Beleg:** `lib/core/code_raetsel_katalog.dart`: 59-mal `richtig = 0`, einmal `1`; `waehle()` (Z. 689) mischt nicht. Im Rundgang war in vier von vier Rätseln A richtig. Bild 7.

#### VER-03 · Git-Flow-Aktionen als Knöpfe

Bereich: Versprechen einlösen · Priorität: Muss · Aufwand: M · Status: Offen

- **Anforderung:** Im Untertab Branches stehen die vier Aktionen „Release-Branch erstellen“, „Release abschließen“, „Hotfix starten“, „Hotfix abschließen“, jeweils nur aktiv, wenn `aktionErlaubt` es zulässt; deaktiviert mit dem Grund („erst ein Feature nach develop mergen“). Vor dem Ausführen eine Vorschau der Wirkung (Kosten, Zeit, Risiko). Jeder Zweig in der Liste zeigt Status (offen/gemergt), Alter in Tagen und Pipeline-Ergebnis. Die Heute-Karte schlägt eine Aktion vor, wenn sie fällig ist („Release 1.0 abschließen – Abnahme wartet“).
- **Warum:** Review 6 verlangt, dass der Spieler nach Git Flow arbeitet. Heute sieht er eine Namensliste und kann nichts tun.
- **Abnahme:** Widget-Test: nach dem ersten Feature-Merge ist „Release-Branch erstellen“ aktiv; Tipp erzeugt `release/…` im Graphen; „Hotfix starten“ ist ohne Produktionsvorfall deaktiviert und nennt den Grund.
- **Beleg:** `GitFlowAktion` und `aktionErlaubt` (`lib/core/git_flow.dart:225`, `:318`) werden in `lib/render` und `lib/spiel` nicht verwendet. Bild 9.

#### VER-05 · Team und Firma mit echten Untertabs

Bereich: Versprechen einlösen · Priorität: Muss · Aufwand: M · Status: Offen

- **Anforderung:** Team bekommt die Untertabs Besetzung, Regeln, Kalender, Zeremonien; Firma bekommt Ziele, Analyse, Prognose, Einstellungen, beide mit derselben Reiterleiste wie die Werkzeuge. Die Team-Regel-Chips ziehen nach Team › Regeln, die Symbolknöpfe (Fahne, Analyse, Zahnrad, Kalender) entfallen. Ein Bereich zeigt auf oberster Ebene keinen Zurück-Pfeil.
- **Warum:** Review 6 (NAV-05, TAB) verlangt Untertabs für alle Bereiche. Heute öffnen Team und Firma die alten Vollbild-Overlays mit Zurück-Pfeil; der Spieler weiß nicht, wohin „zurück“ führt.
- **Abnahme:** Widget-Test tippt jeden der acht Untertabs an und findet seinen Key; kein `UnterKopf` mit Zurück-Pfeil auf Bereichsebene.
- **Beleg:** `SpielShellBereichsAktionen` (`lib/spiel/spiel_shell_kopf.dart:214-391`) zeigt Symbolknöpfe. Bilder 11 und 12.

#### KLAR-04 · Toast reparieren

Bereich: Klarheit · Priorität: Muss · Aufwand: S · Status: Offen

- **Anforderung:** Der Toast für Auszeichnungen und Meldungen bekommt einen `Material`- bzw. `DefaultTextStyle`-Vorfahren, steht oberhalb der unteren Leiste, verdeckt nie den Weiter-Knopf und verschwindet nach höchstens vier Sekunden oder beim nächsten Tag. Emojis nur, wenn die Schrift sie sicher darstellt; sonst ein Icon.
- **Warum:** Heute erscheint der Text in Monospace mit gelber Doppel-Unterstreichung (Flutters Hinweis „Text ohne Material“) und liegt tagelang über dem wichtigsten Knopf. Das wirkt wie ein Absturz.
- **Abnahme:** Rundgang-Bild nach einer Auszeichnung: normale Schrift, kein Unterstrich, Weiter-Knopf frei.
- **Beleg:** `_toastZeigen` schiebt einen `OverlayEntry` ohne Material ein (`lib/spiel/spiel_shell_teil_zustand.dart:283`). Bild 14.

### Welle 2: Die ersten zehn Minuten

Ziel: Eine erste Partie ist verständlich und überlebt die erste Woche.  
Gate: Spielerprofil „planend“ (QA-02) erreicht Tag 45 in mindestens 80 % der Läufe; die Heute-Karte nennt an jedem Tag eine konkrete nächste Handlung.

#### START-01 · Die erste Partie überlebt die erste Woche

Bereich: Einstieg · Priorität: Muss · Aufwand: L · Status: Offen

- **Anforderung:** Das empfohlene Einstiegsszenario („Erstes Produkt“) wird so eingestellt, dass ein Spieler, der jeden Sprint plant und mittlere Optionen wählt, Tag 45 in mindestens 80 % der Läufe erreicht und in mindestens 40 % gewinnt. Mögliche Hebel, in dieser Reihenfolge zu prüfen: erste Abnahme früher (bis Tag 10), Anzahlung bei Vertragsstart, kleineres Startteam, Schonfrist ohne Hürden in Sprint 1. Ein Spieler, der nichts plant, darf weiterhin scheitern, bekommt aber ab „Reichweite unter 5 Tagen“ eine deutliche Warnung mit Handlungsvorschlag.
- **Warum:** Im Rundgang ging die Firma passiv an Tag 18 pleite, mit Planung und den hervorgehobenen Optionen sogar an Tag 9. Das Spiel zeigt selbst „8 % Sieg“. Eine erste Partie, die nach zwei Minuten verloren ist, wird selten eine zweite.
- **Abnahme:** Monte-Carlo-Bericht je Spielerprofil (QA-02) erfüllt die Schwellen; die bestehenden Business-Gates in `test/business/` bleiben grün oder werden mit Begründung angepasst. Die Zahlen sind ein Vorschlag und werden in der Kalibrierung festgelegt.
- **Beleg:** Startkapital 10.000 €, Tagessatz der Besetzung 1.264 € (Team-Ansicht), Kasse an Tag 12 bei 1.875 €. Bilder 4, 11, 15.

#### START-02 · Die Heute-Karte sagt, was jetzt zu tun ist

Bereich: Einstieg · Priorität: Muss · Aufwand: M · Status: Offen

- **Anforderung:** Feste Vorrangfolge: (1) Reichweite unter 5 Tagen, (2) Sprint nicht geplant, (3) Entscheidung offen, (4) Release oder Hotfix fällig, (5) Rätsel offen. Der Knopf ist ein Verb mit Ziel: „Sprint 1 planen“, „Entscheiden: Zwei Systeme, ein Vertrag“, „Rätsel lösen · +250 €“. Die Liste darunter wiederholt den Titel nicht. Die Tagesbilanz zählt das Startkapital nicht mit.
- **Warum:** An Tag 0 steht „Kein offener Punkt“ und „+10000 €“, obwohl kein Sprint geplant ist und das Geld für acht Tage reicht. Später steht „Entscheidung wartet“ dreimal (Titel, Liste, Knopf).
- **Abnahme:** Unit-Test der Vorrangfolge mit fünf Zuständen; Rundgang-Bild an Tag 0 zeigt „Sprint 1 planen“.
- **Beleg:** `lib/spiel/heute_karte.dart:76` („Kein offener Punkt“), Z. 96-101 (Knopftext = Titel). Bilder 2 und 6.

#### START-03 · Reichweite statt nackter Kasse

Bereich: Einstieg · Priorität: Muss · Aufwand: S · Status: Offen

- **Anforderung:** Die Kopfzeile zeigt neben der Kasse einen Chip „reicht 7 Tage“ (grün ab 15, gelb ab 5, rot darunter). Reichweite und Burn-Rate kommen aus EINER Rechnung; das Finanz-Cockpit, die Burn-Rate-Karte und die Kopfzeile zeigen denselben Wert. Bei negativem Tagesergebnis steht nie „im Plus“.
- **Warum:** In Finanzen steht „Reichweite 2 Tage“ und darunter grün „-804 EUR/Tag im Plus — kein Countdown“. Die wichtigste Zahl eines Wirtschaftsspiels widerspricht sich selbst.
- **Abnahme:** Unit-Test: für einen Spielstand mit negativem Tagesergebnis liefern Cockpit und Burn-Rate dieselbe Reichweite; Widget-Test findet den Chip in der Kopfzeile.
- **Beleg:** `lib/render/dynamik.dart:90` („im Plus — kein Countdown“). Bild 10.

#### START-04 · Sprint-Planning auf einem Bildschirm

Bereich: Einstieg · Priorität: Muss · Aufwand: M · Status: Offen

- **Anforderung:** Oben ein Kapazitätsbalken (24 / 32 P), darunter die Stories als Liste mit Titel, Punkten, Rang und Voraussetzungen; Tipp nimmt eine Story in den Sprint und zurück, mit kurzer Bewegung in den Bereich „Im Sprint“. Unten fest verankert: „Sprint starten (24 P)“. Ein Knopf „Vorschlag übernehmen“ füllt den Sprint auf etwa 85 % nach Rang. Der Kartenfächer bleibt nur als Animation beim Ziehen, nie als einzige Darstellung. Planning Poker ist optional. Das Schätz-Diagramm erscheint erst, wenn es Daten hat. „Tutorial überspringen“ erscheint nur im Tutorial.
- **Warum:** Die Planung ist die wichtigste Handlung des Spiels. Heute zeigt der Fächer Kartenrücken ohne Titel, ein Tipp ändert sichtbar nichts, und der Hauptknopf liegt unter einem leeren Diagramm außer Sicht.
- **Abnahme:** Widget-Test: drei Stories antippen, Balken zeigt die Summe, „Sprint starten“ ist ohne Scrollen sichtbar und schließt das Planning; im Rundgang ist an Tag 1 eine Story im Sprint.
- **Beleg:** Kartenrücken ohne Titel absichtlich, damit Tests nicht doppelte Titel finden (`lib/ui/momente/planung_tisch.dart:229-237`); `planung_skin.dart:381-394`. Bilder 3 und 4.

#### KLAR-01 · Eine Zeitangabe für alles

Bereich: Klarheit · Priorität: Muss · Aufwand: S · Status: Offen

- **Anforderung:** Ein Format überall: „Tag 12 von 104“ mit einem Hinweis „+14 Tage Verzug“, wenn das Projekt länger läuft als geplant. Das Ziel nennt das aktuelle Enddatum. Die Firmenzeile im Büro zeigt den echten Tag oder entfällt. „Quartalsende“ nur, wenn es wirklich ein anderes Datum ist.
- **Warum:** Gleichzeitig sichtbar: „T12/104“, „Ziel: … bis Tag 90“, „Unsere Firma · Tag 0/90“ (an Tag 7) und „Noch 78 Tage bis zum Quartalsende“. Der Spieler weiß nicht, wie viel Zeit bleibt.
- **Abnahme:** Rundgang-Bilder an Tag 0, 12 und 40 zeigen überall dieselbe Tageszahl und dasselbe Enddatum.
- **Beleg:** `lib/render/buero_ansicht.dart:140` (`f.dayOf90`). Bilder 6, 12, 14.

#### KLAR-06 · Jede Geldzahl hat eine Beschriftung

Bereich: Klarheit · Priorität: Muss · Aufwand: S · Status: Offen

- **Anforderung:** In Finanzen trägt jede Zahl ein Label („Firmenwert“, „Kasse“, „Eigenkapital“). Farbe nach Bedeutung: eine kritische Kasse ist nie grün. Die Cockpit-Zeile bricht um statt abzuschneiden („Ergebnis (Monat) -“).
- **Warum:** Oben steht groß und golden „33735 EUR“ ohne Label neben einer Kasse von 1.875 €; „Kapital 1875“ ist grün, obwohl die Reichweite zwei Tage beträgt.
- **Abnahme:** Rundgang-Bild Finanzen › Übersicht: keine Zahl ohne Label, keine Ellipse in der Cockpit-Zeile.
- **Beleg:** `SpielShellBereichsAktionen._finanzen` (`spiel_shell_kopf.dart:270-303`). Bild 10.

#### QA-02 · Spielspaß messen: drei Spielerprofile

Bereich: Prüfung · Priorität: Soll · Aufwand: M · Status: Offen

- **Anforderung:** Ein Bericht unter `tool/` spielt drei Profile über je 1.000 Läufe: „passiv“ (plant nicht), „planend“ (plant jeden Sprint, mittlere Optionen) und „geübt“ (plant, wählt nach Prognose, löst Rätsel). Ausgabe: Verteilung des Insolvenztags, Siegquote, Entscheidungen pro Tag, Rätsel pro Sprint, Tage ohne Handlung.
- **Warum:** Spielspaß hängt an Zahlen, die heute niemand misst: wann die erste Partie endet und wie oft der Spieler etwas zu tun hat.
- **Abnahme:** Der Bericht läuft im CI; START-01 nutzt seine Schwellen als Gate.

### Welle 3: Aufräumen

Ziel: Jeder Bildschirm zeigt nur, was der Spieler gerade braucht.  
Gate: Im Rundgang kein Entwickler-Text, keine abgeschnittene Beschriftung, keine Text-Ersatzschreibung (ae/oe/ue).

#### KLAR-02 · Entwickler-Reste entfernen

Bereich: Klarheit · Priorität: Muss · Aufwand: S · Status: Offen

- **Anforderung:** „Datenquelle aktiv: …“ entfällt auf allen Untertabs. Der Stil-Chip („Boards & Pipelines“) und das Iterations-Badge entfallen in der Werkzeugansicht oder werden zu einer vollständig lesbaren Zeile. Der Hinweis „Noch keine Daten …“ erscheint nur, wenn der Untertab wirklich leer ist.
- **Warum:** Diese Zeilen kosten auf jedem Werkzeug-Bildschirm rund 15 % der Höhe und sagen dem Spieler nichts. Auf Planung › Backlog steht „Noch keine Daten“ über einem gefüllten Backlog.
- **Abnahme:** Rundgang: kein Text „Datenquelle“, keine Ellipse in der Werkzeug-Kopfzeile.
- **Beleg:** `lib/render/tool_skin.dart:244-246`. Bilder 8 und 9.

#### VER-06 · Werkzeugleiste nur mit Werkzeugen

Bereich: Versprechen einlösen · Priorität: Soll · Aufwand: S · Status: Offen

- **Anforderung:** Die Leiste im Bereich Werkzeuge zeigt nur Planung, Entwicklung, Integration, Betrieb, Kommunikation, alle in gleicher Schriftgröße, waagerecht scrollbar. Büro und Finanzen stehen nur in der unteren Leiste.
- **Warum:** Heute stehen Büro und Finanzen doppelt, und die Namen schrumpfen unterschiedlich („Kommunikation“ ist kaum lesbar).
- **Abnahme:** Widget-Test: fünf Einträge, gleiche `fontSize`; Rundgang-Bild ohne geschrumpfte Beschriftung.
- **Beleg:** `SpielShellPhasenLeiste` (`spiel_shell_kopf.dart:578-700`). Bilder 8 und 14.

#### KLAR-03 · Eine Leiste unten statt drei

Bereich: Klarheit · Priorität: Soll · Aufwand: M · Status: Offen

- **Anforderung:** Die Werkzeug-Aktion („CI prüfen“, „Standup halten“) wird eine Karte oben im Untertab und erscheint nur, wenn es etwas zu tun gibt; sie nennt ihre Wirkung („kostet 2 h Teamzeit, senkt Bug-Risiko“). Der Weiter-Knopf wandert als runder Hauptknopf in die Mitte der unteren Leiste; das Zeit-Menü öffnet sich per langem Druck oder über einen kleinen Pfeil daneben.
- **Warum:** Drei gestapelte Leisten (Werkzeug-Aktion, Bereiche, Weiter) belegen rund ein Viertel der Höhe. Die Aktion zeigt oft einen grauen Knopf „wartet“, der nichts tut.
- **Abnahme:** Rundgang: unter dem Inhalt höchstens eine Leiste von maximal 88 dp Höhe; kein deaktivierter Knopf ohne Grund.
- **Beleg:** `ToolSkin._aktionLeiste` (`tool_skin.dart:233`, `:273`). Bilder 6, 8, 9.

#### KLAR-05 · Echte Umlaute in allen Spielertexten

Bereich: Klarheit · Priorität: Soll · Aufwand: S · Status: Offen

- **Anforderung:** Alle sichtbaren Texte mit ä, ö, ü, ß. Ein Test durchsucht die Spielertexte (Katalog, Ereignisse, Rätsel, Ansichten) nach Ersatzschreibungen mit einer Ausnahmeliste für Code und Bezeichner.
- **Warum:** Gesehen: „Noch 2 Aenderung(en)“, „Gemergt: … (Groesse 1)“, „Was gehoert in Zeile 1“, „Loeschen von …“, „Aufwaendiger“, „Fleiss“, „Grösster Kostenblock“. Das wirkt unfertig.
- **Abnahme:** Der Test findet keine Ersatzschreibung außerhalb der Ausnahmeliste.
- **Beleg:** Bilder 11 und 13; Rätsel-Erklärungen in `code_raetsel_katalog.dart` („waere“, „faellt“).

#### KLAR-07 · Dialoge ohne Doppelungen

Bereich: Klarheit · Priorität: Soll · Aufwand: S · Status: Offen

- **Anforderung:** In Entscheidungs- und Insolvenz-Dialogen sind die Optionskarten selbst die Knöpfe; die drei zusätzlichen Knöpfe darunter entfallen. Die Prognose-Box zeigt je Option die Änderung der Siegchance („+3 %“) und ist eingeklappt.
- **Warum:** Jede Option steht zweimal da, und unter jeder Entscheidung steht in Rot „8 % Sieg – der Plan braucht einen Puffer“.
- **Abnahme:** Rundgang-Bild Insolvenz: drei antippbare Karten, keine Knopfreihe.
- **Beleg:** Bilder 5 und 15.

#### KLAR-08 · Ziele-Ansicht ohne Überlagerung

Bereich: Klarheit · Priorität: Soll · Aufwand: S · Status: Offen

- **Anforderung:** Firma › Ziele ist eine durchgehend scrollbare Spalte: Status, Quartalsziele mit Fortschritt je Ziel. Der Buchungs-Feed des Tages gehört nach Finanzen › Geldfluss.
- **Warum:** Die Zielliste endet mitten im Satz, darunter beginnt ein Buchungs-Feed; es sieht aus wie zwei übereinanderliegende Fenster.
- **Abnahme:** Rundgang-Bild Firma › Ziele: alle Ziele vollständig lesbar.
- **Beleg:** Bild 12.

### Welle 4: Spannung und Leben

Ziel: Das Spiel belohnt, erzählt und überrascht.  
Gate: Spieltest mit fünf Personen: mindestens vier wollen direkt eine zweite Partie starten.

#### VER-04 · Der Git-Flow-Graph erzählt den Verlauf

Bereich: Versprechen einlösen · Priorität: Muss · Aufwand: M · Status: Offen

- **Anforderung:** Bahn-Namen links fest stehend (main, hotfix, release, develop, feature), Linien für Abzweig und Merge zwischen den Bahnen, Tags als Schild an main, HEAD beschriftet, eine kleine Legende. Tipp auf einen Punkt öffnet ein Sheet mit Titel, Spieltag, auslösendem Ereignis und Geldwirkung (Sprung zur Buchung). Die Höhe passt sich dem Inhalt an.
- **Warum:** Heute sind es Punkte auf fünf farbigen Linien. Ohne Namen und Verbindungen sieht niemand, dass ein Feature in develop gelandet oder ein Hotfix zurückgeflossen ist.
- **Abnahme:** Golden- und Rundgang-Bild mit allen fünf Zweig-Arten; Widget-Test: Tipp auf einen Merge-Punkt öffnet das Detail.
- **Beleg:** `_GitFlowPainter` (`lib/render/git_flow_ansicht.dart:300-353`) zeichnet nur Bahnlinien, Punkte und Tags; feste Höhe 260 (Z. 155); kein `GestureDetector`. Bild 8.

#### GEF-04 · Rätsel mit Spannung

Bereich: Spielgefühl · Priorität: Soll · Aufwand: M · Status: Offen

- **Anforderung:** Sichtbare Serie: drei richtige in Folge geben +50 % Bonus und einen kurzen Stufen-Aufstieg-Moment. Stufe 1 beginnt bei kleinen Fallen (Off-by-one, Ganzzahl-Division) statt bei `x + y`. Optionaler Zeitbonus (in den Einstellungen abschaltbar, aus bei reduzierter Bewegung). Ein „Review des Tages“ in der Heute-Karte.
- **Warum:** Das Rätsel-Sheet sieht gut aus, aber Stufe 1 ist trivial, und es gibt keinen Grund, das nächste Rätsel zu erwarten.
- **Abnahme:** Unit-Test der Serie; Rundgang zeigt nach drei richtigen Antworten den Aufstieg.
- **Beleg:** CR-001: `x = 5`, `y = 3`, `print(x + y)`. Bild 7.

#### GEF-03 · Geschichten statt Platzhalter-Namen

Bereich: Spielgefühl · Priorität: Soll · Aufwand: M · Status: Offen

- **Anforderung:** Pull Requests und Branches heißen wie die Story, aus der sie stammen („feature/warenkorb-summe“, PR „Warenkorb-Summe“). Chat-Nachrichten kommen von benannten Teammitgliedern mit Rolle und Avatar; Kundennachrichten von der Kunden-Persona mit ihrer Laune.
- **Warum:** Heute: „feature/feature-1-3“, „feature/patch-5“, PR „Fix 1-5“, und jede Nachricht stammt von „Team“ mit dem Buchstaben T. Das Spiel erzählt keine Geschichte, obwohl es die Stories kennt.
- **Abnahme:** Rundgang: kein Branch- oder PR-Name der Form „Fix n-m“ oder „feature/feature-…“; mindestens drei verschiedene Absender im Posteingang.
- **Beleg:** Bilder 9 und 13.

#### GEF-01 · Büro als lebendiges Lagebild

Bereich: Spielgefühl · Priorität: Soll · Aufwand: L · Status: Offen

- **Anforderung:** Die Büroszene zeigt den echten Zustand: Personen an Tischen mit ihrer aktuellen Story, Sprechblasen bei Ereignissen (CI rot, Review wartet, Bug), das Whiteboard als Sprint-Burndown. Tipp auf Person oder Gegenstand springt in den passenden Untertab. Die Szene nimmt höchstens 40 % der Höhe ein, damit Heute-Karte und Tagesrückblick ohne Scrollen sichtbar sind.
- **Warum:** Zwei große, kaum veränderliche Bilder füllen heute rund 70 % des Büros; man kann nichts antippen und erfährt wenig.
- **Abnahme:** Widget-Test: Tipp auf die Person mit „Review wartet“ öffnet Entwicklung › Code-Review; Rundgang-Bild zeigt den Burndown.
- **Beleg:** Bilder 2 und 6.

#### GEF-02 · Tageswechsel mit Rückblick

Bereich: Spielgefühl · Priorität: Soll · Aufwand: M · Status: Offen

- **Anforderung:** Nach jedem Tag ein kurzer Streifen (etwa 1,5 s, abschaltbar): „Tag 7: 2 Merges · 1 Bug · −608 €“ mit dem wichtigsten Ereignis. Am Sprint-Ende der bestehende Review-Moment mit Sternen und Kundenreaktion.
- **Warum:** Der Weiter-Knopf ändert heute still ein paar Zahlen. Ein Spieler merkt nicht, was sein Tag bewirkt hat.
- **Abnahme:** Widget-Test: nach `naechsterTag` erscheint der Streifen mit Geld-Delta; bei reduzierter Bewegung ohne Animation.

#### GEF-05 · Prognose motiviert statt entmutigt

Bereich: Spielgefühl · Priorität: Soll · Aufwand: S · Status: Offen

- **Anforderung:** Die Monte-Carlo-Prognose erscheint als Trend mit Ziel („Siegchance 8 % → 20 % schaffst du mit 3 Tagen Puffer“) und nur dort, wo sie eine Wahl unterstützt; nicht unter jeder Entscheidung und nicht in Rot als Dauerzustand.
- **Warum:** „8 % Sieg“ steht in Rot auf Team, Planning und unter jeder Entscheidung. Das Spiel sagt dem Spieler wiederholt, dass er verliert.
- **Abnahme:** Rundgang: die Prognose-Box erscheint höchstens einmal je Bildschirm und enthält einen konkreten Hinweis.
- **Beleg:** Bilder 4, 5, 11.

#### START-05 · Schnellstart für die erste Partie

Bereich: Einstieg · Priorität: Soll · Aufwand: M · Status: Offen

- **Anforderung:** Ganz oben in „Neues Spiel“ ein großer Knopf „Erste Partie (empfohlen)“, der mit einem Tipp startet. Projektart, Szenario und Kampagne liegen unter „Eigene Partie“. Fachbegriffe („Fund.“, „Abnahme-Macht“, „Lizenzgeschäft“) bekommen eine kurze Erklärung per Tipp; Beschreibungen werden nicht abgeschnitten.
- **Warum:** Vor dem ersten Zug stehen vier Projektarten, zwei Szenarien und eine Kampagne mit Fachbegriffen und gekürzten Texten zur Wahl.
- **Abnahme:** Rundgang: vom Hauptmenü zum ersten Spieltag in zwei Tippern.
- **Beleg:** Bild 1.

#### GEF-06 · Kommunikation als Chat

Bereich: Spielgefühl · Priorität: Kann · Aufwand: M · Status: Offen

- **Anforderung:** Der Posteingang beginnt mit den Nachrichten, nicht mit der Kanal-Statistik; die Statistik wandert in Firma › Analyse. Wichtige Nachrichten lassen sich direkt beantworten (eine der Antwortoptionen der Entscheidung).
- **Warum:** Der Chat ist der natürliche Ort für Persönlichkeit; heute öffnet er mit einem Balkendiagramm.
- **Abnahme:** Rundgang-Bild: erste sichtbare Zeile ist eine Nachricht.
- **Beleg:** Bild 13.

#### GEF-07 · Erfolge sammeln statt überdecken

Bereich: Spielgefühl · Priorität: Kann · Aufwand: S · Status: Offen

- **Anforderung:** Auszeichnungen eines Tages erscheinen gesammelt im Tagesrückblick (GEF-02); im Büro steht ein Regal mit den bisherigen Auszeichnungen.
- **Warum:** Heute überdeckt jede Auszeichnung den Weiter-Knopf; der Erfolg wird zur Störung.
- **Abnahme:** Rundgang: kein Toast über der unteren Leiste; Regal im Büro sichtbar.

## Übersicht

| ID | Anforderung | Welle | Priorität | Aufwand | Status |
|---|---|---|---|---|---|
| QA-01 | Bildschirm-Rundgang mit echter Schrift | 1 | Muss | S | Offen |
| VER-01 | Code-Rätsel zahlen sich wirklich aus | 1 | Muss | M | Offen |
| VER-02 | Antworten mischen und Lösung erklären | 1 | Muss | S | Offen |
| VER-03 | Git-Flow-Aktionen als Knöpfe | 1 | Muss | M | Offen |
| VER-05 | Team und Firma mit echten Untertabs | 1 | Muss | M | Offen |
| KLAR-04 | Toast reparieren | 1 | Muss | S | Offen |
| START-01 | Die erste Partie überlebt die erste Woche | 2 | Muss | L | Offen |
| START-02 | Die Heute-Karte sagt, was jetzt zu tun ist | 2 | Muss | M | Offen |
| START-03 | Reichweite statt nackter Kasse | 2 | Muss | S | Offen |
| START-04 | Sprint-Planning auf einem Bildschirm | 2 | Muss | M | Offen |
| KLAR-01 | Eine Zeitangabe für alles | 2 | Muss | S | Offen |
| KLAR-06 | Jede Geldzahl hat eine Beschriftung | 2 | Muss | S | Offen |
| QA-02 | Spielspaß messen: drei Spielerprofile | 2 | Soll | M | Offen |
| KLAR-02 | Entwickler-Reste entfernen | 3 | Muss | S | Offen |
| VER-06 | Werkzeugleiste nur mit Werkzeugen | 3 | Soll | S | Offen |
| KLAR-03 | Eine Leiste unten statt drei | 3 | Soll | M | Offen |
| KLAR-05 | Echte Umlaute in allen Spielertexten | 3 | Soll | S | Offen |
| KLAR-07 | Dialoge ohne Doppelungen | 3 | Soll | S | Offen |
| KLAR-08 | Ziele-Ansicht ohne Überlagerung | 3 | Soll | S | Offen |
| VER-04 | Der Git-Flow-Graph erzählt den Verlauf | 4 | Muss | M | Offen |
| GEF-04 | Rätsel mit Spannung | 4 | Soll | M | Offen |
| GEF-03 | Geschichten statt Platzhalter-Namen | 4 | Soll | M | Offen |
| GEF-01 | Büro als lebendiges Lagebild | 4 | Soll | L | Offen |
| GEF-02 | Tageswechsel mit Rückblick | 4 | Soll | M | Offen |
| GEF-05 | Prognose motiviert statt entmutigt | 4 | Soll | S | Offen |
| START-05 | Schnellstart für die erste Partie | 4 | Soll | M | Offen |
| GEF-06 | Kommunikation als Chat | 4 | Kann | M | Offen |
| GEF-07 | Erfolge sammeln statt überdecken | 4 | Kann | S | Offen |

## Für OpenClaw

Die Wellen sind die Reihenfolge, innerhalb einer Welle gilt die Reihenfolge oben. Leitplanken:

- Nach jeder Welle den Bildschirm-Rundgang (QA-01) laufen lassen und die Bilder dem Commit oder PR beilegen. Eine Anforderung gilt erst als erledigt, wenn ihre Abnahme auf einem Rundgang-Bild zu sehen ist.
- Logik nicht neu erfinden: `beantworteRaetsel`, `RaetselStufe`, `reviewAnfrageTage`, `aktionErlaubt` und `GitFlowGraph` existieren bereits; die Arbeit ist das Anschließen an die Oberfläche.
- Keine neuen Pakete. `lib/core` bleibt frei von Flutter-Imports. SIM-01: kein `Random()` ohne Seed, kein `DateTime.now()` in `lib/core`.
- Jeder Geldfluss über `buche(...)` mit einer `LedgerArt`; keine Zahl doppelt berechnen (Reichweite, Kasse, Firmenwert aus einer Quelle).
- Farben, Abstände, Schrift nur aus `lib/ui/tokens`. Spielertexte auf Deutsch mit echten Umlauten.
- Tests nicht abschwächen, um grün zu werden. Wenn ein Test eine Darstellung erzwingt, die dem Spieler schadet (Beispiel: Kartenrücken ohne Titel, damit Titel nur einmal im Baum stehen), den Test anpassen, nicht die Darstellung verschlechtern.
- Ein Commit je Anforderung, Nachricht beginnt mit „Review 7 / <ID>:“. `flutter analyze` und `flutter test` grün; Flutter liegt unter `C:\src\flutter\bin`.

Auftrag zum Kopieren:

```text
Du arbeitest im Repo gitquest (Flutter, Spiel "Commit & Co.").
Setze die Anforderung <ID> aus CommitCo-Review7-Spielspass.md um.
Lies zuerst "Für OpenClaw" (Leitplanken) und die Belege der Anforderung.
Schreibe für jedes Abnahmekriterium einen Test.
Führe flutter analyze, flutter test und den Rundgang (QA-01) aus.
Commit-Nachricht: "Review 7 / <ID>: <Titel>".
Ändere nichts außerhalb des Umfangs dieser Anforderung.
```

## Offene Fragen

- **Schwierigkeit der ersten Partie:** Soll die erste Partie für die meisten gewinnbar sein (Vorschlag START-01: 40 % Siegquote bei solidem Spiel), oder ist ein frühes Scheitern Teil der Lektion?
- **Kartenfächer im Planning:** Behalten als Animation (Vorschlag START-04) oder ganz entfernen?
- **Zeitbonus bei Rätseln:** Erwünscht als Spannung (GEF-04, abschaltbar) oder nicht, weil Lernen ohne Zeitdruck besser funktioniert?
- **Weiter-Knopf in der unteren Leiste:** Einverstanden mit dem runden Hauptknopf in der Mitte (KLAR-03), oder soll die Fußzeile bleiben?
- **Spieltest:** Wer spielt die erste Partie zur Abnahme von Welle 4 (fünf Personen, die das Spiel nicht kennen)?
