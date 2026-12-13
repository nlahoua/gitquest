# Commit & Co. – Review 9: UI/UX und Grafik aus einem Guss

Stand 21. Oktober 2026 · Code-Stand `0f11f81`, Nachtrag BUG-01/BUG-02 auf `5a74fd7` plus nicht committeten Änderungen · 37 Anforderungen (22 Muss, 12 Soll, 3 Kann) in fünf Wellen.

Review 8 hat das Lernen spielbar gemacht. Inhaltlich steckt viel im Spiel, aber Oberfläche und Grafik sehen noch nach Prototyp aus: zwei Büro-Szenen in zwei Stilen, Strichfiguren, Emojis als Avatare, Ereigniskarten ohne Bild, bis zu fünf Navigationsebenen und Texte mit „ae“ statt „ä“. Dieses Review sammelt, was fehlt, damit Commit & Co. wie ein fertiges Spiel wirkt: klare Navigation, ein Design-System, das überall greift, und Grafiken in einem einheitlichen, professionellen Stil. Dazu kommen zwei Blocker, die die App unbedienbar machen bzw. den Spieler im Spiel festhalten. 37 Anforderungen in fünf Wellen.

15 von 37 erledigt · Muss: 10 von 22 erledigt (geprüfter Stand auf `adfdce8` laut Review 13: 15 erfüllt, 15 teilweise, 7 offen)
- Welle 1 · Blocker und sofort sichtbare Fehler (6 / 10)
- Welle 2 · Navigation und Bildschirmaufteilung (4 / 10)
- Welle 3 · Design-System: Farbe, Schrift, Symbole (2 / 5)
- Welle 4 · Professionelle Grafiken (2 / 8)
- Welle 5 · Zugänglichkeit und Absicherung (1 / 4)

## Kurzfassung

0. **Zwei Blocker.** Nach einem Zeitsprung legen sich die Meldungen der einzelnen Tage in die Fußzeile, wachsen ohne Grenze und schieben Inhalt, Navigation und „Weiter“ aus dem Bild – die App ist nicht mehr bedienbar (BUG-01). „Verlassen“ im Dialog „Spiel verlassen?“ tut nichts; der Spieler kommt nicht zurück ins Menü (BUG-02).
1. **Die Grafik wirkt wie ein Platzhalter.** Der Büro-Bereich zeigt dasselbe Büro zweimal in zwei Stilen, mit Strichmännchen und einem umgefärbten Boden als Zustandsanzeige. Reviewer sind Emojis, Teamreaktionen Initialen-Kreise, Ereigniskarten haben nur einen Symbol-Kreis, Abzeichen sind graue Chips. Eine Art-Bible gibt es nicht; die Komponente `Portraet` wird nirgends verwendet.
2. **Zu viele Ebenen, zu wenig Platz.** Werkzeuge › Planung stapelt fünf Navigationsebenen; Büro und Finanzen stehen doppelt. Oben und unten fressen feste Leisten die Höhe: auf 393 × 852 dp bleibt dem Planning etwa ein Viertel, auf 360 × 640 dp eine Zeile.
3. **Texte und Zahlen sind uneinheitlich.** „Tages-Challenge starten (RaetselSprache.dart)“, drei verschiedene Versionsnummern, rund 100 Texte mit „fuer/ueber/Aenderung“, „10000 €“ neben „10.000 EUR“.
4. **Überlagerungen und Reiter verwirren.** Zwei Ereigniskarten und zwei Toasts liegen übereinander; GuV, Bilanz und Geldfluss zeigen denselben Inhalt; Statusmeldungen widersprechen dem, was darunter steht.
5. **Zugänglichkeit bricht an mehreren Stellen.** Der helle Modus macht die Büro-Kopfzeile unlesbar, gedämpfter Text liegt bei 3,5 : 1, der Weiter-Knopf im Rätsel bei 1,9 : 1. 572 von rund 620 Schriftgrößen liegen zwischen 11 und 13 pt; bei 130 % Schrift läuft die Akademie über.

### Was gelungen ist und bleibt
- Token-System (`lib/ui/tokens/`) mit Farbrollen, Abständen, Radien und Typostufen als Grundlage
- Code-Block mit JetBrains Mono, Zeilennummern und Syntaxfarben
- Leerzustand in Entwicklung › Code-Review (Symbol, Titel, Erklärung, Knopf) – Vorbild für UX-08
- Heute-Karte mit genau einer nächsten Handlung
- Wirkungs-Chips mit Symbol und Farbe in Entscheidungen
- Hauptmenü-Kacheln mit Symbol, Titel und Untertitel
- Pipeline-Ansicht Build › Test › Analyse › Deploy
- Untere Navigation mit fünf klaren Bereichen und Zähler-Badge

## So wurde geprüft
Geprüft auf einer Wegwerf-Kopie des Repos (`git clone`, Stand `0f11f81`) mit Flutter aus `C:\src\flutter` und echter Schrift. Am Repo wurde außer diesem Dokument nichts geändert.
- **Rundgang des Teams:** `flutter test tool/rundgang/rundgang_test.dart`. Auf `0f11f81` bricht er nach dem Akademie-Bild ab (siehe PRF-01). In der Kopie wurde der Rückweg aus der Akademie ergänzt und der Lauf über `--dart-define=VARIANTE=` in vier Varianten gestartet: dunkel (393 × 852 dp), hell (Systemeinstellung), 130 % Schrift, kleines Gerät (360 × 640 dp). Je 69 Bilder, beim kleinen Gerät 45.
- **Bildprüfung:** jedes Bild auf Überlauf-Warnstreifen durchsucht; Screens einzeln gesichtet.
- **Code-Zählungen:** Emojis, Farb-Literale, Schriftgrößen, Icons, Knopf-Typen und Semantics per Suche über `lib/`.
- **Kontraste:** nach WCAG 2.1 aus den Token-Werten berechnet.
- **Blocker BUG-01/BUG-02:** Gemeldet vom Spieler mit Screenshot vom Gerät (Bild 14). Die Ursache wurde im Code auf `5a74fd7` und im aktuellen Arbeitsstand nachvollzogen; beide Fehler stecken schon in `0f11f81`. Die nicht committeten Änderungen, die bereits an Review-9-Punkten arbeiten (u. a. `lib/ui/format.dart`, `lib/ui/komponenten/leer_zustand.dart`), wurden nicht erneut bewertet; die Erledigt-Zähler oben sind noch nicht nachgeführt.
- **Grenzen:** Die Testumgebung hat keine Emoji-Schrift; Emojis und einige Unicode-Zeichen erscheinen in den Bildern als leere Kästchen. Auf Geräten erscheinen sie als System-Emoji, je Hersteller anders – die Anforderung GFX-02 gilt trotzdem (Stilbruch, Uneinheitlichkeit). Die Rätsel-Formate rendert der Rundgang mit `ThemeData.dark()` statt Marken-Theme; lila Knöpfe dort sind kein Befund. Kein echtes Gerät, kein iOS.

## Was ein Spieler sieht
Die Bildnamen entsprechen den Dateien des Rundgangs (`build/rundgang/…`); nach PRF-01 lassen sie sich jederzeit neu erzeugen.
- **Bild 1 · Büro, Tag 0 (`buero_tag0`):** Zwei Szenen desselben Büros untereinander, oben flach, unten isometrisch; die isometrische liegt halb unter der Navigation. Darüber eine zweite Titelleiste „← Unsere Firma · Tag 0 vo…“ mit leerem Symbol.
- **Bild 2 · Werkzeuge › Planung (`bereich_werkzeuge`):** Fünf Ebenen: Navigation, Phasenleiste mit Büro und Finanzen, „Boards …“/„Iteratio…“, Untertabs, Backlog-Umschalter. „Noch keine Daten“ über einem gefüllten Planning; drei gleich starke Umrissknöpfe.
- **Bild 3 · Finanzen › Bilanz (`finanzen_untertab_2`):** Derselbe Inhalt wie GuV und Geldfluss. „Datenquelle aktiv: Bilanz“. Kopf „10000 €“, darunter „10.000 EUR“ und „Firmenwert 45000 EUR“.
- **Bild 4 · Firma › Analyse (`firma_untertab_1`):** „Keine laufende Partie“ während einer Partie; Zurück-Pfeil innerhalb eines Reiters.
- **Bild 5 · Akademie (`akademie_ansicht`):** Knopf „Tages-Challenge starten (RaetselSprache.dart)“; 14 Abzeichen als identische graue Chips mit Schloss.
- **Bild 6 · Entscheidung, Tag 1 (`entscheidung`):** „Der Grossauftrag“ mit Drei-Linien-Symbol statt Bild; ein Monte-Carlo-Kasten mit „p10–p90“ und „1000 Läufe“ in der Karte.
- **Bild 7 · Tag 11 (`tag_11`):** Zwei Ereigniskarten übereinander, zwei Toasts übereinander über „Weiter“. Ab hier sind alle Rundgang-Bilder bis „spielende“ gleich.
- **Bild 8 · Rätsel-Auflösung (`format_multiple_choice_aufloesung`):** „Weiter“ weiß auf Hellblau; Gummiente als Kästchen; Teamreaktion mit Initialen-Kreis „RO“.
- **Bild 9 · Startauswahl (`startauswahl`):** Titel amber statt weiß wie im Menü; „Aufwaendiger — a…“, „der Kunde k…“ abgeschnitten; Kampagnen-Sterne als Kästchen.
- **Bild 10 · Heller Modus (`hell/buero_tag0`):** Die App bleibt dunkel; nur die Büro-Titelleiste wird dunkel auf dunkel und unlesbar.
- **Bild 11 · 130 % Schrift (`gross/akademie_ansicht_3`):** Modulkarte „Bedingungen & Verzweigungen“ läuft über (Warnstreifen).
- **Bild 12 · 360 × 640 dp (`klein/werkzeug_entwicklung_tab_2`):** „Zur Akademie“ liegt hinter der Aktionsleiste und lässt sich nicht antippen; das Planning ist eine Zeile hoch.
- **Bild 13 · App-Icon (`mipmap-xxxhdpi/ic_launcher.png`):** Gabelung nach links verschoben, grüne Balken am rechten Rand abgeschnitten.
- **Bild 14 · Gerät, Tag 31 nach einem Zeitsprung (Screenshot aus dem Spiel):** Die untere Navigation ist unter die Kopfzeile gerutscht, der Inhaltsbereich ist verschwunden. Darunter stehen „9 Tage · Sprint-Planning steht an“ und sieben Tagesmeldungen, sechsmal „Vage Anforderung“ mit identischem Text. „Weiter“ liegt unterhalb des Bildschirms.

## Reihenfolge und Abhängigkeiten
- **BUG-01 und BUG-02 vor allem anderen:** Beide blockieren das Spielen auf dem Gerät.
- **PRF-01 direkt danach:** Fast jede Abnahme stützt sich auf Rundgang-Bilder.
- **GFX-04 vor GFX-05 bis GFX-08:** Ohne Art-Bible und Entscheidung zur Asset-Pipeline entstehen wieder Einzelstücke.
- **GFX-03 vor GFX-02:** Erst die Icon-Familie festlegen, dann Emojis ersetzen.
- **UX-03 vor UX-04 und UX-05:** Erst Ebenen streichen, dann Leisten und Titel aufräumen.
- **ZUG-01 sofort:** Den hellen Modus abschalten ist eine Zeile; der echte helle Modus folgt nach GFX-01 und ZUG-02.

## Offene Entscheidungen
1. **Asset-Pipeline (GFX-04):** (a) Vektorgrafik als SVG mit `flutter_svg`, (b) PNG-Sprites in 1×/2×/3× unter `assets/`, (c) weiter `CustomPainter`, aber nach Art-Bible. (a) und (b) brauchen eine ausdrückliche Freigabe, weil das Projekt Pakete und externe Assets bisher ausschließt.
2. **Herkunft der Grafiken:** Illustrator:in beauftragen, lizenzfreie Sets nutzen (z. B. Kenney-Assets für isometrische Büros und Open Peeps für Figuren, beide CC0) oder selbst zeichnen. Die Lizenz jedes Assets wird in der Art-Bible festgehalten.
3. **Heller Modus:** dauerhaft weglassen oder nach GFX-01/ZUG-02 nachrüsten.
4. **iOS:** im Umfang (dann GFX-09 mit Xcode-Projekt, Icon und Startbildschirm) oder vorerst aus README und Badge streichen.

## Anforderungen

### Welle 1 · Blocker und sofort sichtbare Fehler
Die App bleibt immer bedienbar, der Spieler kommt jederzeit ins Menü zurück, und nichts sieht mehr nach Debug-Ausgabe, Tippfehler oder kaputtem Zustand aus.

#### BUG-01 Tagesmeldungen überdecken nie die App (Blocker, Muss, Aufwand S)
- **Anforderung:** Nach einem Zeitsprung („Bis zur nächsten Entscheidung“, „Bis Ereignis“, „+5 Tage“) zeigt die Fußzeile genau eine kompakte Zeile, z. B. „9 Tage · Sprint-Planning steht an · +6.494 €“, mit einem Knopf „Details“. Die Meldungen der einzelnen Tage öffnen sich nur auf Tipp in einem Bottom-Sheet: scrollbar, höchstens 70 % der Bildschirmhöhe, schließbar per Wischen und ×. Gleiche Meldungen werden zusammengefasst („Vage Anforderung · 6× zwischen Tag 5 und 30“), der Text wiederholt den Titel nicht. Zusammenfassung und Feed verschwinden mit dem nächsten „Weiter“ oder nach dem Schließen; der Feed enthält nur die Meldungen seit dem letzten Sprung. Die Fußzeile hat eine feste Maximalhöhe; Inhalt, untere Navigation und „Weiter“ bleiben immer sichtbar und bedienbar.
- **Warum:** Die Fußzeile ist eine `Column` ohne Höhengrenze. Nach einem Sprung legt sie die Zusammenfassung, alle leichten Hürden und den Buchungsflug untereinander. Der Feed `_leichteHuerdenFeed` wird nie geleert, sammelt also die leichten Hürden der ganzen Partie. Die Zusammenfassung `_sprungZusammenfassung` wird nur durch einen weiteren Sprung ersetzt und bleibt sonst stehen. Ab etwa sechs Einträgen ist die Fußzeile höher als der freie Platz: der `Expanded`-Inhalt schrumpft auf null, die untere Navigation rutscht direkt unter die Kopfzeile, und „Weiter“ liegt unterhalb des Bildschirms. Damit ist die App nicht mehr bedienbar (Bild 14). Gleiche Meldungen tragen außerdem denselben Key `leichte-huerde-<art>`; im Debug-Build löst das den Fehler „Duplicate keys found“ aus.
- **Abnahme:** Widget-Test: Nach einem Sprung mit 30 leichten Hürden ist `naechsterTag` ohne Warnung antippbar, der Inhaltsbereich hat mindestens 50 % der Höhe und die Fußzeile bleibt unter ihrer Maximalhöhe. Nach einem „Weiter“ ist der Feed leer. Das Details-Sheet zeigt gleiche Meldungen als eine Zeile mit Anzahl. Der Rundgang (PRF-01) fotografiert die Fußzeile nach einem Sprung über 30 Tage.
- **Beleg:** `lib/spiel/spiel_shell_fusszeile.dart:98-129` (`for (final h in leichteHuerdenFeed)` ohne Grenze), `lib/spiel/spiel_shell.dart:196` (Feed, nirgends geleert), `lib/spiel/spiel_shell_teil_overlay.dart:40-46` (Dubletten nur je Tag erkannt), `lib/spiel/spiel_shell_teil_spieltag.dart:428` (einzige Zuweisung der Zusammenfassung), `lib/render/juice_skin.dart:150` (Key je Art statt je Eintrag), `lib/spiel/spiel_shell.dart:681-718` (Fußzeile unter dem `Expanded`-Inhalt). Bild 14.

#### BUG-02 „Verlassen“ führt zurück ins Hauptmenü (Blocker, Muss, Aufwand S)
- **Anforderung:** Im Dialog „Spiel verlassen?“ schließt „Verlassen“ die Spiel-Shell und zeigt das Hauptmenü, egal wie das Spiel geöffnet wurde (Neues Spiel, Fortsetzen, Direkteinstieg). Der Spielstand bleibt erhalten, wie der Dialog verspricht; „Fortsetzen“ im Menü führt in dieselbe Partie zurück. Gelöscht wird nur über „Neues Spiel“ mit eigener Bestätigung. Der Dialogtext nennt das Hauptmenü, nicht die „Startauswahl“. Zusätzlich gibt es einen sichtbaren Weg ins Menü (z. B. Menü-Symbol in der Kopfzeile oder Eintrag in Firma › Einstellungen), nicht nur die Android-Zurück-Geste.
- **Warum:** „Neues Spiel“ und „Fortsetzen“ öffnen die Shell per `Navigator.push`, ohne `onNeuesSpiel` mitzugeben. Nach „Verlassen“ prüft die Shell `widget.onNeuesSpiel != null`, findet nichts und tut nichts: Der Dialog schließt, der Spieler bleibt im Spiel. `PopScope(canPop: false)` verhindert zusätzlich das normale Zurück, der Spieler sitzt fest. Der einzige Weg mit Callback (Direkteinstieg) löscht den Spielstand (`_speicher.loesch()`), obwohl der Dialog sagt „Der laufende Spielstand bleibt erhalten“. Außerdem setzt er nur den Zustand der App-Wurzel und schließt keine gepushte Route.
- **Abnahme:** Widget-Test für jeden der drei Einstiege: Zurück-Geste im Büro → „Verlassen“ → Hauptmenü sichtbar, keine `SpielShell` mehr im Baum, Spielstand gespeichert; „Fortsetzen“ öffnet dieselbe Partie (gleicher Tag, gleiche Kasse). Ein zweiter Test prüft den sichtbaren Menü-Weg.
- **Beleg:** `lib/spiel/app_wurzel.dart:440-455` und `:460-472` (`push` ohne `onNeuesSpiel`), `:477-485` (`_neuesSpielAusShell` löscht den Stand), `lib/spiel/spiel_shell.dart:891-926` (`_aufZurueckGeste`, Bedingung in Zeile 922), `:720` (`PopScope(canPop: false)`).

#### TXT-01 Keine Entwicklertexte in der Oberfläche (Fehler, Muss, Aufwand S)
- **Anforderung:** Kein sichtbarer Text enthält Enum-Namen, Dateinamen, interne Schlüssel oder technische Statusmeldungen. Der Knopf heißt „Tages-Challenge starten (Python)“ mit dem Anzeigenamen der Sprache. Das Banner „Datenquelle aktiv: …“ entfällt ersatzlos. Die Zier-Chips „Boards & Pipelines“ und „Iteration 3“ entfallen oder zeigen echte Werte (an Tag 0 „Sprint 1“, nicht „Iteration 3“).
- **Warum:** „(RaetselSprache.dart)“ ist eine `toString()`-Ausgabe. „Datenquelle aktiv“ beschreibt Technik, nicht das Spiel. „Iteration 3“ widerspricht „Sprint 1“ auf demselben Screen; beide Chips sind zudem abgeschnitten.
- **Abnahme:** Widget-Test: Die Akademie zeigt keinen Text mit „RaetselSprache.“; Werkzeuge und Finanzen zeigen keinen Text „Datenquelle aktiv“. Prüfung über alle Rundgang-Screens: kein sichtbarer Text der Form `Wort.wort`.
- **Beleg:** `lib/render/akademie_ansicht.dart:956`, `lib/render/tool_skin.dart:244`, `lib/render/tool_skin.dart:65-68`. Bilder 2, 3, 5.

#### TXT-02 Eine Versionsnummer, eine Quelle (Fehler, Muss, Aufwand S)
- **Anforderung:** Hauptmenü-Kachel, Fußzeile und Über-Seite lesen `appVersion`/`appBuild` aus `lib/render/version.dart`. Widgets haben keine eigenen Versions-Defaults.
- **Warum:** Das Hauptmenü zeigt „Commit & Co. 1.0.0“, `pubspec.yaml` und `version.dart` sagen 0.3.0+5, die Über-Seite hat mit 0.2.0 einen dritten Default. Mit falscher Versionsnummer sind Rückmeldungen von Testern kaum zuzuordnen.
- **Abnahme:** Widget-Test: Hauptmenü und Über-Seite zeigen `versionText`. Keine Versions-Literale in `lib/render/hauptmenue.dart`.
- **Beleg:** `lib/render/hauptmenue.dart:183` (`'1.0.0'`), `:364` (`'0.2.0'`), `lib/render/version.dart:21`.

#### TXT-03 Umlaute, ß und saubere Pluralformen (Fehler, Muss, Aufwand S)
- **Anforderung:** Alle sichtbaren Texte schreiben ä, ö, ü und ß. Pluralformen laufen über einen Helfer (1 Tag / 2 Tage, 1 Änderung / 2 Änderungen) statt „(en)“. Vergleiche stehen in Klartext („mindestens 58“) statt „>= 58“. Begriffe einheitlich groß („Erst Refactoring“).
- **Warum:** Rund 100 Textliterale enthalten Ersatzschreibungen. Sichtbar sind u. a. „Noch 2 Aenderung(en)“, „Quartal im Ueberblick“, „Aufwaendiger“, „Der Grossauftrag“, „Fleiss“, „+1 Tage“, „Qualität >= 58“, „Erst refactoring“ – oft direkt neben korrekt geschriebenen Texten.
- **Abnahme:** Unit-Test durchsucht String-Literale unter `lib/` (ohne Kommentare, Keys und Rätsel-Code) nach einer Liste typischer Ersatzschreibungen: 0 Treffer. Unit-Test für den Plural-Helfer.
- **Beleg:** `lib/render/team_skin.dart:220`, `lib/render/kalender_skin.dart:275`, `lib/core/projektart.dart:60`, `lib/core/szenario.dart:93-99`, `lib/core/team_regeln.dart:58`, `lib/core/progression.dart:94`, `lib/core/glossar.dart` (über 15 Stellen), `lib/core/backlog.dart:535-751`, `lib/core/economy.dart:2083`, `lib/core/planung.dart:404`. Bilder 6, 9.

#### TXT-04 Ein Format für Geld, Zahlen und Einheiten (Fehler, Muss, Aufwand M)
- **Anforderung:** Ein zentraler Formatierer (z. B. `lib/ui/format.dart`) für Geld (10.000 €, −1.155 €, +1.500 €), große Zahlen (100.000 Läufe), Prozent (16 %) und Tage. Überall „€“ statt „EUR“, echtes Minuszeichen, Tausenderpunkt. Alle lokalen Formatierer leiten darauf um.
- **Warum:** Auf einem Screen stehen „10000 €“ (Kopfzeile), „10.000 EUR“ (Firmenakte), „Firmenwert 45000 EUR“ und „Ziel: 20000 EUR“. Im Code gibt es mindestens acht eigene Formatierer; 51 Literale enden auf „EUR“, 8 auf „€“.
- **Abnahme:** Unit-Tests für den Formatierer. Rundgang-Prüfung: kein Betrag ab 1000 ohne Tausenderpunkt, kein „EUR“ in sichtbarem Text.
- **Beleg:** `lib/spiel/spiel_shell_kopf.dart:154` und `:326` (`toStringAsFixed(0)`); eigene Formatierer in `abschluss.dart`, `berater.dart`, `buchung_kette.dart`, `geldfluss.dart`, `wissenscheck.dart`, `finanz_cockpit.dart`, `sim_beratung_skin.dart`, `teamwahl_skin.dart`. Bild 3.

#### UX-01 Statusmeldungen passen zum Inhalt (Fehler, Muss, Aufwand S)
- **Anforderung:** Ein Hinweis auf fehlende Daten erscheint nur, wenn der Bereich wirklich leer ist, und nur einmal (nicht Banner plus Leertext). Die Analyse erkennt die laufende Partie. Der Kalender sagt an Tag 0 „Sprint 1 beginnt nach dem Planning“.
- **Warum:** „Noch keine Daten — dieser Untertab füllt sich im Spielverlauf.“ steht über einem gefüllten Planning und über dem Code-Review-Leerzustand. Firma › Analyse meldet „Keine laufende Partie“ während einer Partie. Team › Kalender meldet an Tag 0 „Kein Sprint aktiv — das Quartal ist durchgeplant“.
- **Abnahme:** Widget-Tests für die drei Fälle.
- **Beleg:** `lib/render/tool_skin.dart:239-247`, `lib/render/analyse_seite.dart:246`, `lib/render/kalender_skin.dart:208`, `lib/render/tool_skin.dart:507`. Bilder 2, 4.

#### UX-02 Immer nur eine Karte und eine Meldung (Fehler, Muss, Aufwand M)
- **Anforderung:** Ereignis- und Entscheidungskarten laufen über eine Warteschlange: eine Karte zur Zeit, mit Hinweis „1 von 2“. Toasts ebenso: einer zur Zeit, nie über unterer Navigation oder „Weiter“, höchstens drei Sekunden; mehrere Auszeichnungen eines Tages werden in einer Meldung zusammengefasst.
- **Warum:** An Tag 11 liegen „Die ausgelassene Retro“ und „Team umgebaut“ sichtbar übereinander; zwei „Auszeichnung freigeschaltet“-Toasts überdecken sich und den Weiter-Knopf. Der Rundgang kommt an dieser Stelle nicht weiter (Bilder ab `tag_11` identisch). FIX-08 aus Review 8 regelte nur Toasts über Sheets.
- **Abnahme:** Widget-Test: zwei gleichzeitige Ereignisse → genau eine `EreignisKarte` im Baum; zwei Auszeichnungen → ein Toast, „Weiter“ bleibt antippbar.
- **Beleg:** `lib/spiel/spiel_shell_teil_overlay.dart`, `lib/spiel/spiel_shell_overlays.dart`, `_toastZeigen` in `lib/spiel/spiel_shell_teil_zustand.dart`. Bild 7.

#### ZUG-01 Heller Modus: ganz oder gar nicht (Fehler, Muss, Aufwand S)
- **Anforderung:** Solange Flächen und Texte nicht vollständig über Farbrollen laufen, startet die App fest im dunklen Modus (`ThemeMode.dark`). Der helle Modus kommt erst zurück, wenn jede Rolle je Modus aufgelöst wird und der Rundgang „hell“ ohne dunkle Flächen und mit Kontrast ≥ 4,5 : 1 läuft.
- **Warum:** Mit Systemeinstellung „Hell“ bleibt die App dunkel (131× `Colors.white`, 114× `white38`, 111× `white70` fest im Code); nur die Büro-Titelleiste übernimmt die helle Textfarbe und wird dunkel auf dunkel. Die Primärfarbe des hellen Themes (#6FC3FF auf #F4F6FB) erreicht nur 1,8 : 1.
- **Abnahme:** Rundgang „hell“ zeigt eine lesbare Büro-Kopfzeile (heute: fester Dunkelmodus). Golden des Büros, sobald der helle Modus zurückkommt.
- **Beleg:** `lib/spiel/app_wurzel.dart:256-258`, `lib/render/theme.dart:75-89`, `lib/render/buero_ansicht.dart:152`. Bild 10.

#### PRF-01 Rundgang läuft bis zum Spielende, in vier Varianten (Prüfung, Muss, Aufwand S)
- **Anforderung:** Der Rundgang kehrt über `akademie-zurueck` aus der Akademie zurück, räumt jede Karte ab (auch gestapelte), erreicht Tag 30 und den Abschluss-Bildschirm. Über `--dart-define=VARIANTE=` läuft er zusätzlich hell, mit 130 % Schrift und auf 360 × 640 dp; eine Überlauf-Warnung lässt den Lauf scheitern. Das CI hängt alle vier Bildsätze an.
- **Warum:** Auf `0f11f81` bricht der Rundgang nach dem Akademie-Bild ab (`bereich-werkzeuge` nicht gefunden, weil die Akademie als eigene Seite ohne Navigation öffnet). Mit Rückweg bleiben die Bilder ab Tag 11 gleich; das Spielende wurde nie fotografiert. Ohne Bilder lässt sich kaum eine Anforderung dieses Reviews abnehmen.
- **Abnahme:** Alle vier Läufe grün, je mindestens 60 Bilder, Bild „spielende“ zeigt den Abschluss.
- **Beleg:** `tool/rundgang/rundgang_test.dart:247-260`.

---

### Welle 2 · Navigation und Bildschirmaufteilung
Jeder Bereich hat eine klare Struktur, und der Inhalt bekommt den Platz.

#### UX-03 Höchstens drei Navigationsebenen (Muss, Aufwand L)
- **Anforderung:** Ebene 1 ist die untere Navigation, Ebene 2 eine Reiterzeile, Ebene 3 der Inhalt. In Werkzeuge entfallen Büro und Finanzen aus der Phasenleiste (beide stehen schon unten). Die Phasenleiste wird die einzige Reiterzeile; die Untertabs einer Phase werden Abschnitte oder ein Umschalter im Inhalt. Team › Kalender bekommt keine eigenen Reiter „Kalender/Zeremonien/Bilanz“, Kommunikation keinen zweiten „Team“-Reiter.
- **Warum:** Werkzeuge › Planung stapelt untere Navigation, Phasenleiste (sechs Einträge, „Kommunikation“ in kleinerer Schrift, rechts abgeschnitten), Stil-Kopf, Untertabs und Backlog-Umschalter – fünf Ebenen. Dieselben Begriffe (Büro, Finanzen, Team, Zeremonien) stehen auf mehreren Ebenen.
- **Abnahme:** Navigationskarte als Diagramm in diesem Dokument nachgetragen. Widget-Test: je Bereich höchstens eine Reiterzeile sichtbar; Phasenleiste ohne Büro und Finanzen.
- **Beleg:** `lib/render/tool_skin.dart`, `lib/spiel/spiel_shell_teil_ansicht.dart`, `lib/render/kalender_skin.dart`. Bild 2.

#### UX-04 Mehr Platz für den Inhalt (Muss, Aufwand M)
- **Anforderung:** Über der unteren Navigation steht höchstens eine feste Leiste: „Weiter“ und die Aktionsleiste („Backlog verfeinern – wartet“) werden zusammengelegt. Die Kopfzeile ist einzeilig (Tag, Kasse, Glocke); das Ziel klappt auf Tipp auf. Auf 360 × 640 dp bleibt mindestens die Hälfte der Höhe für scrollbaren Inhalt. Planning-Knöpfe scrollen mit; nur „Sprint starten“ bleibt fest.
- **Warum:** Unten stapeln sich Aktionsleiste, drei Planning-Knöpfe, Navigation und Weiter-Leiste; oben Kopfzeile, Phasenleiste, Stil-Kopf, Reiter und Statusbanner. Auf 393 × 852 dp bleibt dem Planning etwa ein Viertel der Höhe, auf 360 × 640 dp eine Zeile; „Zur Akademie“ ist dort verdeckt. Die isometrische Büro-Szene liegt halb unter der Navigation.
- **Abnahme:** Widget-Test bei 360 × 640 dp: Inhaltsbereich ≥ 50 % der Höhe; `code-review-akademie-knopf` und `planung-abschliessen` ohne Warnung antippbar.
- **Beleg:** `lib/spiel/spiel_shell_fusszeile.dart`, `lib/render/tool_skin.dart:236` (`_aktionLeiste`). Bilder 1, 2, 12.

#### UX-05 Zurück-Pfeile nur mit echtem Ziel (Muss, Aufwand S)
- **Anforderung:** Innerhalb der Bereiche der unteren Navigation gibt es keinen Zurück-Pfeil und keine zweite Titelleiste. Unteransichten wie das Sprint-Planning behalten die Reiterzeile; „Schätzung“ und „Roadmap“ bleiben erreichbar.
- **Warum:** Das Büro zeigt unter der Heute-Karte „← Unsere Firma · Tag 0 vo…“ – doppelt zur Kopfzeile, abgeschnitten, rechts ein leeres Symbol. Firma › Analyse zeigt „← Analyse“. Nach dem Tipp auf „Sprint“ verschwinden die Planungs-Reiter; „Schätzung“ und „Roadmap“ sind nicht mehr antippbar (Rundgang-Bilder `werkzeug_planung_tab_1` bis `_3` identisch).
- **Abnahme:** Widget-Test: keine `AppBar` mit Zurück-Pfeil innerhalb der Spiel-Shell; Schätzung und Roadmap nach „Sprint“ erreichbar.
- **Beleg:** `lib/render/buero_ansicht.dart:152`, `lib/render/analyse_seite.dart:38`. Bilder 1, 4.

#### UX-06 Jeder Reiter zeigt eigenen Inhalt (Muss, Aufwand M)
- **Anforderung:** Reiter ohne eigenen Inhalt entfallen. GuV, Bilanz und Geldfluss zeigen jeweils nur ihren Teil; Kommunikation filtert nach Posteingang, Kunde, Team und Markt; Planung › Backlog zeigt das Product Backlog, nicht das Sprint-Planning.
- **Warum:** GuV, Bilanz und Geldfluss zeigen dieselbe „Firmenakte“ (GuV, Bilanz, Kapitalfluss untereinander); alle vier Kommunikations-Reiter zeigen dieselbe Liste. Ein Reiter, der nichts ändert, lässt den Spieler an der Bedienung zweifeln.
- **Abnahme:** Widget-Test: der Inhalt unterscheidet sich je Reiter.
- **Beleg:** Rundgang `finanzen_untertab_1` bis `_3`, `werkzeug_kommunikation_tab_0` bis `_3`. Bild 3.

#### UX-07 Eine Hauptaktion je Bildschirm (Soll, Aufwand M)
- **Anforderung:** Alle Knöpfe laufen über `SpielKnopf` mit den Rollen primär, sekundär, tertiär und Gefahr; je Bildschirm höchstens ein primärer Knopf. Deaktivierte Knöpfe sind klar als solche erkennbar und sagen, was fehlt. Ein Radius für alle Knöpfe, keine Mischung aus Pille und Rechteck.
- **Warum:** Im Code stehen 51 Material-Knöpfe (Elevated/Filled/Outlined/Text) neben 23 `SpielKnopf`. Das Planning zeigt drei gleich starke Umrissknöpfe, der deaktivierte „Erst Stories ziehen“ sieht fast aktiv aus. Team zeigt drei gefüllte „Aufstocken“. Die Akademie mischt Pillen- und Rechteckknöpfe auf einer Seite.
- **Abnahme:** Architekturtest: keine Material-Knopf-Konstruktoren außerhalb von `lib/ui/komponenten/`. Prüfung je Rundgang-Screen: höchstens ein primärer Knopf.
- **Beleg:** `lib/ui/komponenten/spiel_knopf.dart`. Bilder 2, 5.

#### UX-08 Leere Zustände nach dem Muster von Code-Review (Soll, Aufwand S)
- **Anforderung:** Jeder leere Bereich zeigt Symbol oder kleine Illustration, Titel, einen Satz dazu, wann er sich füllt, und wo möglich einen Knopf zum nächsten Schritt. Eine gemeinsame Komponente `LeerZustand` nach dem Vorbild von Entwicklung › Code-Review.
- **Warum:** Board, Merge Requests, Posteingang, Finanzen › Übersicht und Analyse zeigen eine graue Textzeile in einer großen leeren Fläche. Der Code-Review-Leerzustand zeigt bereits, wie es gut aussieht.
- **Abnahme:** Komponente mit Golden; alle Leertexte in Werkzeuge und Finanzen nutzen sie.
- **Beleg:** Rundgang `werkzeug_entwicklung_tab_0`, `_tab_1`, `werkzeug_kommunikation_tab_0`, `finanzen_untertab_0`.

#### UX-09 Kernangaben ohne Abschneiden (Soll, Aufwand S)
- **Anforderung:** Tag, Kasse, Verzug, Ziel und die Titel und Beschreibungen der Auswahlkarten werden bei 393 dp und bei 130 % Schrift nie mit „…“ gekürzt. Bei Platzmangel wird umgebrochen oder kürzer formuliert („Tag 11/101 · 11 T Verzug“).
- **Warum:** „Tag 11 von 101 · +11 …“, „Ziel: 20000 EUR Kapital bis Tag 1…“, „Boards …“, „Iteratio…“, „Software-Proj…“, „der Kunde k…“ – gekürzt wird genau das, was der Spieler lesen will.
- **Abnahme:** Rundgang-Varianten: kein gekürzter Text in Kopfzeile und Startauswahl.
- **Beleg:** `lib/spiel/spiel_shell_kopf.dart`, `lib/render/start_auswahl.dart`. Bilder 7, 9.

#### UX-10 Statistik in Klartext, Details auf Wunsch (Soll, Aufwand S)
- **Anforderung:** Monte-Carlo-Ergebnisse erscheinen als ein Satz mit Ampelfarbe („In 16 von 100 Probeläufen gewonnen – knapp wird es um Tag 22“). Spannweite p10–p90, Zahl der Läufe und Kosten je Punkt stehen hinter „Details“. In der Entscheidungskarte steht der Kasten eingeklappt unter den Optionen.
- **Warum:** „Endkapital p10–p90: -1.155 EUR – 32.211 EUR“, „1000 Läufe“ und „Chance 95 %“ neben „16 % Sieg“ sind Fachsprache und konkurrieren in der Entscheidungskarte mit den Optionen. An Tag 0 empfängt Team › Besetzung den Spieler mit rotem Alarmtext.
- **Abnahme:** Widget-Test: die Entscheidungskarte zeigt ohne Tipp keinen Text „p10“.
- **Beleg:** Team › Besetzung, Planning „Mit diesem Plan“, `lib/render/ereignis_karte.dart`. Bild 6.

#### UX-11 Einstellungen an einem Ort (Soll, Aufwand S)
- **Anforderung:** Firma › Einstellungen enthält im Spiel nur Spieleinstellungen (Tempo, Animationen, Benachrichtigungen). Die Berater-Verbindung (Base-URL, Modell, Token) wandert ins Hauptmenü › Einstellungen › „Erweitert“. Jedes Eingabefeld hat ein sichtbares Label.
- **Warum:** Mitten im Projekt sieht der Spieler Felder für Base-URL und Authorization-Header; das Token-Feld zeigt nur ein Augen-Symbol und keine Beschriftung. Einstellungen gibt es zusätzlich im Hauptmenü.
- **Abnahme:** Widget-Test: Firma › Einstellungen enthält kein Feld „Base-URL“; das Token-Feld hat ein Label.
- **Beleg:** `lib/spiel/spiel_shell_einstellungen.dart`, `lib/render/settings_skin.dart`, Rundgang `firma_untertab_3`.

#### UX-12 Hauptmenü straffen (Kann, Aufwand S)
- **Anforderung:** „Fortsetzen“ (falls ein Spielstand existiert) bzw. „Neues Spiel“ als große Hauptkachel, darunter Akademie. Freischaltungen, Lernziele und Analyse werden kleiner oder unter „Fortschritt“ zusammengefasst. Akademie und Lernziele bekommen verschiedene Symbole. Der Titel „Commit & Co.“ ist in Menü und Startauswahl gleich gesetzt.
- **Warum:** Sieben gleich große Kacheln ohne Gewichtung; Akademie und Lernziele tragen beide einen Doktorhut; Analyse zeigt ohne Partie nur Nullzustände; der Titel ist im Menü weiß, in der Startauswahl amber.
- **Abnahme:** Golden des Hauptmenüs.
- **Beleg:** `lib/render/hauptmenue.dart`, `lib/render/start_auswahl.dart`. Bild 9.

---

### Welle 3 · Design-System: Farbe, Schrift, Symbole
Ein erkennbarer Stil, der auf jedem Screen gleich funktioniert.

#### GFX-01 Klare Farbrollen, eine Primärfarbe (Muss, Aufwand M)
- **Anforderung:** Primärhandlungen, aktive Reiter, Schalter und Fortschritt nutzen Marken-Blau. Amber steht nur für Warnung, Gold nur für Auszeichnung, Grün für Erfolg und Geld-Plus, Rot für Gefahr und Geld-Minus. Aktive Reiter haben überall dieselbe Indikatorfarbe. Nativer Splash, Flutter-Splash und App-Hintergrund nutzen denselben Ton.
- **Warum:** „Simulation starten“ und Auswahl-Chips sind amber, Schalter gelb, der Planungs-Reiter hat einen gelben Indikator, alle anderen einen blauen; der Gummienten-Link ist gelb, der Hinweis-Knopf orange, der Titel der Startauswahl amber. Der native Splash nutzt #12141A, die App #1B1F2A – beim Start springt die Farbe.
- **Abnahme:** Architekturtest: kein `Colors.amber`, `amberAccent`, `lightBlueAccent` (heute 48, 5 und 5 Stellen) außerhalb der Tokens. Rollen in `farben.dart` beschrieben.
- **Beleg:** `android/app/src/main/res/values/colors.xml` (`launch_hintergrund` #12141A) gegen `lib/render/marke.dart` (`hintergrund` #1B1F2A); Rundgang `firma_untertab_2`, `firma_untertab_3`, `werkzeug_planung`. Bilder 2, 9.

#### ZUG-02 Kontrast nach WCAG AA (Muss, Aufwand M)
- **Anforderung:** Fließtext erreicht mindestens 4,5 : 1, große Schrift und Symbole mindestens 3 : 1. Gedämpfter Text nutzt mindestens `white54` (5,7 : 1 auf Fläche 0). Text auf hellblauen Knöpfen ist dunkel (#1B1F2A, 8,6 : 1).
- **Warum:** `Colors.white38` steht 114-mal im Code, meist als Textfarbe für Hinweise, Leertexte und Labels (3,5 : 1 auf Fläche 0, 3,2 : 1 auf Fläche 2). Der Weiter-Knopf im Rätsel-Sheet ist weiß auf #6FC3FF (1,9 : 1), andere Weiter-Knöpfe sind dunkel beschriftet. Rote Warntexte (#FF5630) auf Karten liegen bei 3,9 : 1.
- **Abnahme:** Unit-Test berechnet die Kontraste aller Textrollen gegen die Flächen 0–4. `Colors.white38` wird nicht mehr als Textfarbe verwendet.
- **Beleg:** `lib/render/code_review_sheet.dart:1526-1539`, `lib/ui/tokens/farben.dart`, `lib/render/tool_skin.dart:248`. Bild 8.

#### ZUG-03 Lesbare Typografie-Leiter und eigene Titelschrift (Soll, Aufwand M)
- **Anforderung:** Fließtext 14–16 pt, Meta 12 pt (11 und 11,5 entfallen), Abschnittstitel 19, Screen-Titel 24, Hero-Zahl 34. Kennzahlen mit tabellarischen Ziffern. Für Titel und Kennzahlen eine freie Markenschrift (OFL, z. B. Inter oder Space Grotesk), als Asset gebündelt wie JetBrains Mono.
- **Warum:** Von rund 620 Schriftgrößen im Code liegen 572 zwischen 11 und 13 pt (`typoMikro` 249×, `typoMetaFein` 117×, `typoLabel` 110×); `typoText` (16) kommt 7-mal vor, `typoUeberschrift` (19) einmal. Alles wirkt gleich klein, Hierarchie entsteht nur über Fett. Die App nutzt Roboto bzw. auf iOS SF – GR-04 aus Review 2 verlangte eine eigene Schrift.
- **Abnahme:** Anteil der Größen ≤ 12 pt unter 30 %; keine 11/11,5 mehr; Rundgang-Bilder zeigen die Titelschrift.
- **Beleg:** `lib/ui/tokens/typo.dart`; Zählung `fontSize:` in `lib/`.

#### GFX-02 Emojis und Unicode-Zeichen durch Icons ersetzen (Muss, Aufwand M)
- **Anforderung:** Die Oberfläche nutzt keine Emojis und keine Unicode-Piktogramme (★ ☆ ✓ ✗ ■ ◆ ○ ● ▲ ▼ ❌) als Bild. Ersatz sind Icons der Familie aus GFX-03 oder gezeichnete Grafiken (Avatare aus GFX-06, Sterne als Icon).
- **Warum:** 69 Emojis im Code tragen Bedeutung: Reviewer-Avatare (👨‍💻 👩‍💻 🧑‍💻 🎓 🏛️ 🔍), Hauptbuch-Symbole (✅ 💰 🚀 🔴 🎲 🛡️ ⚠️ 🧩), 17 Juice-Effekte, Überraschungen (🌱 🍕 🔥 👑) und Dialogköpfe (☕ 🐛 🚀 🦆). Emojis sehen auf iOS, Pixel und Samsung verschieden aus und passen nicht zum flachen Vektorstil. In den Rundgang-Bildern fehlen sie ganz (Kästchen in Büro-Titelleiste, Gummiente, Branches, Releases, Kampagnen-Sternen).
- **Abnahme:** Unit-Test: kein Zeichen aus den Unicode-Blöcken U+2190–U+2BFF und U+1F300–U+1FAFF in String-Literalen unter `lib/` (Allowlist für Rätsel-Code). Rundgang ohne leere Kästchen.
- **Beleg:** `lib/core/code_review.dart:37-67`, `lib/core/dynamik.dart:493-502`, `lib/core/juice.dart:44-221`, `lib/core/ueberraschungen.dart:31-58`, `lib/render/buero_ansicht.dart:160, 230`, `lib/render/code_review_sheet.dart:1167, 1192`, `lib/render/git_flow_ansicht.dart:40-44`, `lib/core/sterne.dart:84`, `lib/render/kampagne_skin.dart:81, 166, 222`. Bilder 1, 8, 9.

#### GFX-03 Eine Icon-Familie, ein Icon je Begriff (Soll, Aufwand S)
- **Anforderung:** Alle Icons stammen aus einer Stilvariante (Vorschlag: Material Symbols Rounded oder ein eigenes SVG-Set). Eine Datei `lib/ui/symbole.dart` ordnet jedem Spielbegriff genau ein Icon zu (Geld, Zeit, Qualität, Moral, Bugs, Ruf, Team, Kunde, Sprint, Release, Akademie, Lernziel, Simulation …); Ansichten nutzen nur diese Zuordnung.
- **Warum:** 155 verschiedene Material-Icons in drei Stilen gemischt (76× `_rounded`, 26× `_outlined`, der Rest gefüllt). Gleiche Begriffe haben verschiedene Symbole, verschiedene Begriffe gleiche: Akademie und Lernziele tragen beide einen Doktorhut, Moral einen Stern, das Ereignis „Großauftrag“ drei Linien, die Besetzungsprognose einen Laborkolben.
- **Abnahme:** Architekturtest: `Icons.` kommt nur in `symbole.dart` vor. Tabelle Begriff → Icon in der Art-Bible (GFX-04).
- **Beleg:** Zählung `Icons.` in `lib/`. Bild 6.

---

### Welle 4 · Professionelle Grafiken
Das Spiel sieht aus wie ein Spiel aus einem Guss.

#### GFX-04 Art-Bible und Asset-Pipeline festlegen (Entscheidung, Muss, Aufwand M)
- **Anforderung:** `docs/design/art-bible.md` legt fest: Perspektive (isometrisch 2:1), Konturen ja/nein, Lichtrichtung, Palette je Material (3–4 Töne aus den Farbrollen), Figurenproportionen, Strichstärken, Exportgrößen (1×/2×/3×), Format, Lizenz und Herkunft jedes Assets, dazu ein Moodboard und eine Beispielszene. Die Produktion wird per ADR entschieden (siehe „Offene Entscheidungen“, Punkt 1 und 2).
- **Warum:** Die Büro-Szene verweist auf eine „Art-Bible-Vorgabe“, die es im Repo nicht gibt. Ohne gemeinsame Vorgabe entstehen Grafiken einzeln und passen nicht zusammen: Strichfiguren im Büro, Silhouetten-Porträt, Emoji-Avatare, Symbol-Kreise auf Karten.
- **Abnahme:** Art-Bible und ADR liegen vor; die Beispielszene ist abgenommen.
- **Beleg:** `lib/render/buero_szene_iso.dart:6` (Kommentar), `docs/` ohne Design-Dokument, `docs/PROFESSIONALISIERUNG.md` („Keine Chart-/UI-Pakete ohne ausdrückliche Entscheidung“).

#### GFX-05 Ein Büro in einem Stil (Muss, Aufwand L)
- **Anforderung:** Der Büro-Bereich zeigt eine Szene (die isometrische), die den verfügbaren Platz füllt und nicht unter der Navigation liegt. Sie enthält nach Art-Bible: Schreibtische mit Monitor und Stuhl, Sprint-Board mit Kärtchen, Server-Rack mit CI-Lampe, Fenster mit Tageszeit, Pflanze und Kaffeemaschine, Figuren mit Kleidung und Haltung. Zustände zeigen sich über Licht, Requisiten und Figuren (rote CI-Lampe, Kartons bei Kündigung, Pizza bei Überstunden), nicht über das Umfärben des Bodens. Die flache Szene entfällt.
- **Warum:** Heute stehen zwei Szenen desselben Büros in zwei Stilen untereinander: oben flach (Rechtecke, Figuren aus Kreis und Strich), unten isometrisch (Rautenfeld, leere Quader, Strichmännchen mit Punktaugen, eine große Raute als Emblem). In der Krise färbt sich der ganze Boden orange. GR-01 aus Review 2 verlangte ein „lebendes Büro“.
- **Abnahme:** Rundgang-Bilder `buero_tag0`, `tag_6`, `tag_11` zeigen eine Szene; Golden je Zustand (normal, Druck, Krise, feiernd); Abnahme gegen die Art-Bible.
- **Beleg:** `lib/render/buero_ansicht.dart:290-335`, `lib/render/buero_szene.dart:132`, `lib/render/buero_szene_iso.dart`. Bild 1.

#### GFX-06 Figuren und Porträts (Muss, Aufwand M)
- **Anforderung:** Ein Satz von 8–12 Figuren im Stil der Art-Bible (Rolle, Haare, Kleidung variiert, je Person deterministisch) – als Ganzkörper im Büro und als Porträt in Team, Rätsel-Reaktion, Kaffeepause, Kunde und Gegenspieler. Die vorhandene Komponente `Portraet` wird dafür ausgebaut und überall genutzt; Initialen-Kreise und Emoji-Avatare entfallen. Die Stimmung zeigt sich im Gesicht (3–4 Ausdrücke).
- **Warum:** Das Team erscheint als Stichpunktliste („1× Senior-Entwickler (68 EUR/h)“), Reaktionen als grüner Kreis mit „RO“, Reviewer als Emoji, Figuren im Büro als Strichmännchen. `Portraet` existiert, wird aber nirgends verwendet. SP-04 aus Review 2 verlangte „ein Team aus Figuren“.
- **Abnahme:** `Portraet` wird in Team, Rätsel-Reaktion, Kaffeepause und Kunde verwendet; kein `CircleAvatar` mit Initialen mehr; Golden der Figurenpalette.
- **Beleg:** `lib/ui/komponenten/portraet.dart` (0 Verwendungen), `lib/render/code_review_sheet.dart:190, 1569`, `lib/render/kaffeepause_dialog.dart:72`, `lib/render/tool_skin_2.dart:256`. Bild 8.

#### GFX-07 Illustrierte Ereigniskarten (Soll, Aufwand M)
- **Anforderung:** Jede Ereignis- und Entscheidungskarte hat ein Kopfbild (etwa 16 : 9) aus einem Satz von 8–10 Motiven je Kategorie (Kunde, Team, Technik, Sicherheit, Markt, Krise, Glück, Behörde) im Stil des Büros. Das Kopfbild ersetzt den Symbol-Kreis.
- **Warum:** Karten zeigen einen dunklen Kreis mit einem allgemeinen Symbol (drei Linien bei „Der Grossauftrag“, Verbinder bei „Team umgebaut“). Entscheidungen sind die Höhepunkte des Spiels und sehen aus wie Formulare. GR-03 aus Review 2 verlangte illustrierte Karten.
- **Abnahme:** Unit-Test: jede Situation im Katalog hat eine Kategorie mit Bild. Rundgang-Bild `entscheidung` zeigt das Kopfbild.
- **Beleg:** `lib/render/ereignis_karte.dart`, `lib/core/situationen.dart`. Bilder 6, 7.

#### GFX-08 Abzeichen und Erfolgsmomente als Grafik (Soll, Aufwand M)
- **Anforderung:** Jedes der 14 Abzeichen hat eine Medaillen-Grafik (gesperrt als graue Silhouette, freigeschaltet in Farbe). Beim Freischalten erscheint die Medaille groß mit kurzer Animation statt eines Text-Toasts. Sterne in Kampagne und Abschluss sind Grafiken, keine Zeichen.
- **Warum:** Die Akademie listet 14 identische graue Chips mit Schloss; freigeschaltete Auszeichnungen erscheinen als Text-Toast mit grünem Punkt. Belohnungen ohne Bild verschenken den stärksten Motivationsmoment.
- **Abnahme:** Golden der Abzeichen-Übersicht (gesperrt und frei); Widget-Test: eine Freischaltung zeigt die Medaille.
- **Beleg:** `lib/render/akademie_ansicht.dart:1107-1126`, `lib/core/sterne.dart:84`. Bilder 5, 7.

#### GFX-09 App-Icon, adaptives Icon und Startbildschirm (Muss, Aufwand S)
- **Anforderung:** Das Motiv sitzt zentriert in der Sicherheitszone (innere 66 %), nichts ist angeschnitten. Android bekommt ein adaptives Icon (`mipmap-anydpi-v26` mit Vorder- und Hintergrundebene) und ein monochromes Icon für Android 13+. Nativer und Flutter-Splash nutzen dieselbe Farbe (GFX-01). iOS bekommt ein Runner-Projekt mit AppIcon-Set und LaunchScreen – oder wird vorerst aus README und Badge gestrichen.
- **Warum:** Im Launcher-Icon ist die Gabelung nach links verschoben, die grünen Balken sind am rechten Rand abgeschnitten. Ohne adaptives Icon setzt Android 8+ das quadratische Bild in eine Maske mit Rand. `ios/` enthält nur vier generierte Dateien, kein Xcode-Projekt und kein Icon, das README wirbt aber mit „Android | iOS“.
- **Abnahme:** `tool/app_icon.py` erzeugt Vorder- und Hintergrundebene; Sichtprüfung in runder, quadratischer und Squircle-Maske; iOS-Entscheidung dokumentiert.
- **Beleg:** `android/app/src/main/res/mipmap-*/ic_launcher.png`, kein `mipmap-anydpi-v26`; `ios/`; `README.md` (Plattform-Badge). Bild 13.

#### GFX-10 Diagramme und Git-Graph lesbar (Soll, Aufwand M)
- **Anforderung:** Jedes Diagramm hat Legende oder direkte Beschriftung, nutzt die volle Breite und trägt Bedeutung nicht nur über Farbe. Der Git-Flow-Graph beschriftet seine Bahnen (main, develop, feature, release, hotfix); Filter-Chips brechen um oder zeigen erkennbar, dass sie scrollen. Der Quartalskalender bekommt eine Legende (Planning, Refinement, Review, Retro) und Zeilenbeschriftungen auf Höhe der Balken.
- **Warum:** Der Git-Graph nimmt die halbe Breite ein, die Bahnen sind farbige Linien ohne Namen, der letzte Filter-Chip ist abgeschnitten („Commi…“). Der Quartalskalender zeigt Farbfelder ohne Legende; die Labels S1–S9 stehen über statt neben den Balken.
- **Abnahme:** Goldens von Git-Graph und Kalender; Prüfliste „Farbe plus Beschriftung“.
- **Beleg:** `lib/render/git_flow_ansicht.dart`, `lib/render/kalender_skin.dart`; Rundgang `werkzeug_integration_tab_1`, `team_untertab_2`.

#### GFX-11 Vorschaubilder für README und Store (Kann, Aufwand S)
- **Anforderung:** Das README zeigt echte Bilder aus dem Rundgang (3–4 Screens) oder ein GIF statt des Platzhalters. Für den Store gibt es eine Feature-Grafik (1024 × 500) und 4–6 Screenshots im Marken-Rahmen.
- **Warum:** Das README verweist auf `docs/assets/gameplay.gif`, das es nicht gibt („Placeholder“).
- **Abnahme:** Das Bild ist im README sichtbar; die Dateien liegen unter `docs/assets/`.
- **Beleg:** `README.md`, Abschnitt „Previews & Gameplay“.

---

### Welle 5 · Zugänglichkeit und Absicherung
Die Oberfläche hält Systemeinstellungen und kleine Geräte aus, und Rückschritte werden sichtbar.

#### ZUG-04 130 % Schrift und 360-dp-Geräte ohne Überlauf (Muss, Aufwand M)
- **Anforderung:** Bei 130 % Systemschrift und bei 360 × 640 dp entsteht kein RenderFlex-Überlauf, keine Leiste verdeckt einen Knopf, und Kernangaben werden nicht gekürzt (UX-09).
- **Warum:** Bei 130 % läuft die Modulkarte der Akademie über (Warnstreifen an „Stufe 1“ und am Pfeil); der Rundgang meldet „A RenderFlex overflowed by 18 pixels on the right“. Auf 360 × 640 dp ist „Zur Akademie“ verdeckt.
- **Abnahme:** PRF-01-Varianten „gross“ und „klein“ grün.
- **Beleg:** `lib/render/akademie_ansicht.dart` (Modulkarte). Bilder 11, 12.

#### ZUG-05 Beschriftung für Screenreader (Soll, Aufwand M)
- **Anforderung:** Jedes Bedienelement ohne sichtbaren Text hat Tooltip und Semantics-Label: Pfeil neben „Weiter“, Sparschwein in Finanzen, Trainermodus in der Akademie, Glocke, Sichtbarkeit des Tokens. Diagramme und die Büro-Szene haben eine Textbeschreibung („CI rot, 2 von 4 Personen belastet“). Tippziele sind mindestens 48 dp groß.
- **Warum:** Im Code stehen 0 `semanticLabel`, 30 `Semantics`-Widgets und 14 Tooltips bei 276 Icon-Verwendungen. Mehrere Icon-Knöpfe sind auch für Sehende unklar (was tut das Sparschwein?).
- **Abnahme:** `labeledTapTargetGuideline` und `androidTapTargetGuideline` in Widget-Tests für Büro, Werkzeuge, Finanzen und Akademie.
- **Beleg:** Zählung in `lib/`; Rundgang `finanzen_untertab_0`, `akademie_ansicht`.

#### ZUG-06 Systemeinstellung „Bewegung reduzieren“ (Kann, Aufwand S)
- **Anforderung:** Ist `MediaQuery.disableAnimations` gesetzt, laufen Partikel, Kamera-Wackeln, Münzflug und Leerlauf-Wippen nicht; der Schalter „Animationen an“ übernimmt diesen Wert als Vorgabe.
- **Warum:** Die App hat einen eigenen Schalter, ignoriert aber die Systemeinstellung; `disableAnimations` kommt im Code nicht vor.
- **Abnahme:** Widget-Test mit `disableAnimations: true`: keine laufenden Leerlauf- oder Effekt-Animationen im Büro.
- **Beleg:** `lib/ui/effekte/`, `lib/render/buero_ansicht.dart` (`_leerlauf`).

#### PRF-02 Goldens mit echter Schrift für Schlüssel-Screens (Prüfung, Soll, Aufwand M)
- **Anforderung:** Hauptmenü, Büro, Planning, Entscheidungskarte, Rätsel-Auflösung, Akademie und Abschluss bekommen Golden-Tests mit geladener Schrift (wie im Rundgang), jeweils dunkel und mit 130 % Schrift. Grafik- und Layout-Änderungen werden so im PR sichtbar.
- **Warum:** Die bestehenden Goldens rendern Text als Blöcke. Kästchen statt Symbole, gekürzte Titel oder eine falsche Versionsnummer bleiben darin unsichtbar.
- **Abnahme:** Goldens laufen im CI; das README beschreibt, wie man sie bewusst neu erzeugt.
- **Beleg:** `tool/rundgang/rundgang_test.dart` (Schriftlader, Kommentar „Golden-Tests rendern Text als Bloecks“), `test/golden/`.
