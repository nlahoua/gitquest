# Issues zu Review 5 (TEC-04)

Quelle: „Commit & Co. Review 5" (13.10.2026, Stand `9ae69dc`).
Diese Liste bündelt die 49 Anforderungen nach Arbeitsreihenfolge und hält den
jeweiligen Status fest (gespiegelt aus dem Review-Dokument).

## Phase 1 · Modell-Fundament (0/15)

- [ ] **LRN-01** Lernziele und Kompetenzmodell — Muss, M
      → umgesetzt (Katalog `lib/core/lernziele.dart` + Test)
- [ ] **OEK-01** Einnahmen nur aus Kundenverträgen — Muss, L
      → umgesetzt (Welle 5): Einnahme = abgenommene Lieferung (`merge`) +
      Meilenstein-Abnahme (`abnahme`, nur bei gelieferter Leistung). Der
      pauschale Kalender-„Launch-Bonus" beim Release ist entfernt (OEK-12).
- [ ] **OEK-02** Personalkosten aus der Besetzung — Muss, M
      → umgesetzt (Welle 5): `closeDay` bucht zwei ehrliche Bloecke —
      `personal` (Rollen x 8h x Stundensatz) und `miete` (besetzungsunabhaengig).
- [ ] **OEK-03** Kasse und Ergebnis trennen — Muss, L
      → umgesetzt (Welle 2/3, vollendet Welle 11 (Kasse/Ergebnis getrennt; Bilanz + GuV auf Buchungswirkung).)
- [ ] **OEK-04** Insolvenz nach realen Gründen (§17/§19) — Muss, M
      → umgesetzt (Welle 6): `zahlungsunfaehig` (§17, leere Kasse) und
      `ueberschuldet` (§19, Eigenkapital <= 0) getrennt; `insolvenzgrund`
      benennt den Tatbestand. Grenze: ohne offene Forderungen folgt §17 hier
      auch §19 (Doppelbuchung „Aktiva = Passiva" offen).
- [ ] **OEK-05** Technische Schuld ist keine Finanzschuld — Muss, M
      → umgesetzt (Welle 4 (Tech-Debt ist eine Kennzahl: kein Zins, kein Geldabfluss, keine Insolvenz).)
- [ ] **OEK-12** Ökonomisch falsche Balancing-Hebel entfernen — Muss, M
      → umgesetzt (Welle 4 (falsche Hebel entfernt: Release-Bonus, Bugfix-/Refactoring-Erloes).)
- [ ] **OEK-14** Konsistente Größenordnungen — Muss, M
      → umgesetzt (Welle 39, mit der KALIBRIERUNG): Die tägliche Kostenbasis
      ist neu abgestimmt. Welle 7 hatte den Befund (Anlage strukturell
      unrentabel) belegt, aber die Neukalibrierung offen gelassen, weil sie
      b9/b10/b12 berührt. Jetzt ist sie gefahren **und gemessen**
      (`tool/messung_kalibrierung.dart`, dieselben 1008 Läufe wie der Guard):
      `tagesFixkosten` 460 → **820 €/Tag** (Rückfallblock ohne Besetzung).
      Vorher: Insolvenz 2,0 % (spendabel, B9 rot). Nachher: **16,3 %**
      Insolvenz bei **38,5 %** Siegquote (gutes Spiel) — B9 grün, B10 bleibt
      mit 48,9 % in seiner 50-%-Spanne, B12 unberührt. Die drei
      Schwierigkeits-Stufen skalieren den Block wie die Hürdendichte
      (0,7/1,0/1,4 → 575/820/1.150). Modell-Doku Abschnitt 23.
- [ ] **MEC-01** Kernkreislauf trägt das Spiel — Muss, L
      → geprueft (Welle 13): `test/business/mec01_kernkreislauf_test.dart`
      spielt den Kreislauf (Angebot -> Team -> liefern -> abnehmen -> Ergebnis
      -> Bilanz) Tag fuer Tag gegen die echte Engine und belegt das
      Phase-1-Gate woertlich: Aktiva = Passiva nach JEDEM Spieltag (auch mit
      Team, Darlehen, Rueckstellung) und 0 EUR Umsatz ohne gelieferte Story.
- [ ] **TEC-01** Buchhaltungs-Regeln als Tests — Muss, M
      → umgesetzt (Welle 6): `test/unit/buchhaltungs_regeln_test.dart` hält die
      vollstaendige Wirkungstabelle fest; eine neue `LedgerArt` ohne Regel
      faellt auf.
- [ ] **TEC-03** Spielstand-Migration (Schemaversion 2) — Muss, S
      → umgesetzt (Welle 2 (Schemaversion 2 + Migration 1->2, Feld ergebnis).)
- [ ] **LRN-08** Hürden-Lektionen auf die Karte — Muss, S
      → umgesetzt (Welle 20): Die Lektion/Begruendung jeder Huerde ist jetzt
      oeffentlich lesbar (`HuerdenKatalog.lektion/warum`) und an die Lernschicht
      gebunden (`huerdenMechanik` + `fuerHuerde(art)` in `lernziele.dart`). Ein
      Waechter prueft, dass KEINE Huerden-Art ohne Lektion bleibt. Test
      `test/unit/huerden_lektionen_test.dart`.
- [ ] **OEK-11** Rückstellungen und Gewährleistung korrekt — Soll, S
      → umgesetzt (Welle 22): Der Rueckstellungs-Lebenszyklus ist geschlossen.
      Die Rueckstellung (`altBug`, Aufwand ohne Kasse) steht in der Bilanz und
      wird bei der Behebung **exakt verbraucht** (`altBugZahlung`, Kasse ohne
      zweiten Aufwand) — sie bleibt nie stehen und wird nie negativ. Der
      Aufpreis des spaeten Fixes ist **Gewaehrleistung**
      (`LedgerArt.gewaehrleistung`: Aufwand MIT Geld, ohne neue Einnahme).
      Test `test/unit/rueckstellung_test.dart`; Modell-Doku Abschnitt 8.
- [ ] **TEC-02** Modell-Dokumentation — Soll, S
      → umgesetzt (`docs/oekonomie/modell.md`)
- [ ] **TEC-04** Changelog, Version 0.3.0, Issue-Liste — Soll, S
      → umgesetzt (diese Datei; CHANGELOG 0.3.0)

## Phase 2 · Unternehmerische Entscheidungen (0/16)

- [ ] **OEK-07** Angebot kalkulieren — Muss, L
      → umgesetzt (Welle 7): `lib/core/angebot.dart` rechnet Aufwand → Kosten
      (Team + Fixkosten) → Preis (+ Marge) und die Marge zum Kundenwert.
      Test `test/unit/angebot_test.dart`.
- [ ] **DAR-05** Angebotsrechner als Werkbank — Muss, M
      → umgesetzt (Welle 12): `Angebot.kostenJePunkt/preisJePunkt` (die
      projektgroessen-UNABHAENGIGE Kalkulation) stehen in der Beratungs-Karte
      an der Teamwahl/Planning ("Kosten X je Punkt — fair ab Y"). `angebot.dart`
      ist damit aus main.dart erreichbar — die Ausnahmeliste ist leer.
- [ ] **MEC-02** Entscheidungen mit ökonomischem Kern — Muss, M
      → umgesetzt (Welle 18 (Entscheidungen mit oekonomischem Kern — u. a. Nachtrag OEK-08).)
      → ausgebaut (Welle 18): Der Nachtrag ist ein echter Handel — jede Option
      nimmt etwas weg (Geld gegen Zeit, Umfang gegen Ruf). Damit sind die
      Katalog-Entscheidungen (Bug, Review, Investition, Finanzierung, Nachtrag)
      wirtschaftlich fundiert.
- [ ] **MEC-03** Siegbedingungen wirtschaftlich — Muss, S
      → umgesetzt (Welle 17): `Siegbedingung`/`Siegbedingungen` in `sterne.dart`
      benennen die fuenf Bedingungen (Geliefert, Tragfaehig, Zahlungsfaehig,
      Termingerecht, Handwerklich) je mit Regel UND wirtschaftlicher
      Begruendung; der Abschluss zeigt sie als Kapitel „Die Siegbedingungen"
      (mit den offenen Punkten). Test `test/unit/siegbedingungen_test.dart`.
- [ ] **DAR-01** Finanz-Cockpit im HUD — Muss, M
      → umgesetzt (Welle 25): Der Kopf der Spiel-Shell traegt jetzt das
      FINANZ-COCKPIT: **Kasse**, **Reichweite in Tagen**, **Ergebnis des
      laufenden Monats** und **offene Forderungen** in EINER Zeile — Kasse und
      Ergebnis also gleichzeitig sichtbar (sonst bliebe die
      Liquiditaetslektion unsichtbar). Unter 30 Tagen Reichweite faerbt sich
      die Zahl in die Warnfarbe. Ein Tipp oeffnet die **Firmenakte** (GuV,
      Bilanz, Kapitalfluss) aus DEMSELBEN Hauptbuch. Alles rein abgeleitet
      (`FinanzCockpit.aus`), kein `DateTime.now()`, kein Zufall (SIM-01);
      offene Forderungen sind heute ehrlich 0 (jede Einnahme ist sofort
      kassenwirksam, OEK-01). Neu: `lib/core/finanz_cockpit.dart`,
      `lib/render/finanz_cockpit.dart`, `lib/render/firmenakte_sicht.dart`;
      Tests `test/unit/finanz_cockpit_test.dart`,
      `test/widget/finanz_cockpit_ui_test.dart`; Modell-Doku Abschnitt 11.
- [ ] **OEK-06** Finanzierung als Entscheidung — Soll, M
      → umgesetzt (Welle 10): Eigene Buchungsarten `kredit`/`tilgung` (Geld OHNE
      Erfolg) + `darlehen()/tilge()`; `EntscheidungsKatalog.finanzierung(tag)`
      mit eigener Buchungsart je Option (`EntscheidungsOption.art`) und
      Finanzschuld-Wirkung (`OptionsWirkung.debt`). Die Bilanz geht jetzt AUCH
      mit einem Darlehen auf (Test).
- [ ] **OEK-08** Nachträge und Änderungen — Soll, M
      → umgesetzt (Welle 18): `EntscheidungsKatalog.nachtrag(tag, ...)` — der
      Kunde will mehr Umfang. Annehmen bringt Geld (Kundenabnahme, OEK-01) und
      kostet Projektzeit; Ablehnen kostet nichts ausser Ruf. Test
      `test/unit/nachtrag_test.dart`.
- [ ] **OEK-09** Kostenrechnung sichtbar — Soll, M
      → umgesetzt (Welle 9): `lib/core/firmenakte.dart` trennt Fixkosten von
      variablen Kosten, weist den Fixkostenanteil und die Kosten je geliefertem
      Punkt aus. `gruppeVon` ist die EINE Gruppenzuordnung (Report + Akte).
- [ ] **OEK-10** Investitionen aktivieren und abschreiben — Soll, M
      → umgesetzt (Welle 26): Eine Investition ist kein Aufwand, sondern ein
      ANLAGEGUT. Die Anschaffung bucht jetzt `LedgerArt.aktivierung` (Geld aus
      der Kasse, KEIN Aufwand) und steht als **Anlagevermoegen** in der Bilanz;
      `closeDay` bucht taeglich `LedgerArt.abschreibung`
      (Kosten ÷ Nutzungsdauer, linear, 30 Tage) — Aufwand OHNE Geldabfluss.
      Faellige und gebuchte Abschreibung sind REIN aus dem Hauptbuch abgeleitet
      (`abschreibungFaellig`/`abschreibungGebucht`), kein eigener Zustand, kein
      `DateTime.now()`, kein Zufall (SIM-01). Die Bilanz bleibt ausgeglichen:
      Aktivierung tauscht nur die Aktivseite, Abschreibung senkt
      Anlagevermoegen und Eigenkapital im gleichen Schritt. Die Firmenakte
      zeigt das Anlagevermoegen. Test `test/unit/abschreibung_test.dart`;
      Wirkungstabelle in `buchhaltungs_regeln_test.dart`; Modell-Doku
      Abschnitt 12.
- [ ] **OEK-13** Nachvollziehbarer Firmenwert — Soll, S
      → umgesetzt (Welle 19): `Firmenwert` in `lib/core/firmenakte.dart` —
      ZWEI begruendete Werte statt einer Formel: SUBSTANZWERT (Eigenkapital) und
      ERTRAGSWERT (Ergebnis der letzten Periode, auf ein Jahr hochgerechnet);
      der Wert ist die SPANNE aus beidem. Test `test/unit/firmenwert_test.dart`.
- [ ] **OEK-15** Kunde und Wettbewerb mit Geldfolgen — Soll, M
      → umgesetzt (Welle 27): Kundenlaune und Markt-Rennen bewegen jetzt GELD.
      `lib/core/geldfolgen.dart` uebersetzt die Laune in einen Preisfaktor auf
      den Auftragswert (Begeistert +10 %, Zufrieden 0 %, Ungeduldig -10 %,
      Veraergert -25 % — symmetrisch um den vereinbarten Preis) und das
      Release-Rennen in Markt-Bonus bzw. Preis-Druck (-25 % fuer den Zweiten).
      Neue Buchungsarten `kundenbonus`/`einbehalt`/`marktbonus`/`preisdruck`
      (alle Kasse UND Erfolg); gebucht ueber `EconomyEngine.kundenfolge` /
      `.wettbewerbsfolge`, durchgereicht von `Firma.kundengeldfolge` /
      `.wettbewerbsgeldfolge`. Ein Nullsaldo bucht NICHTS (kein stiller
      Balancing-Hebel), kein Zufall, kein `DateTime.now()` (SIM-01). Test
      `test/unit/geldfolgen_test.dart`; Modell-Doku Abschnitt 13.
- [ ] **OEK-18** Perioden und Abschlüsse — Soll, M
      → umgesetzt (Welle 14): `periodenAus(...)` in `lib/core/firmenakte.dart`
      zerlegt das Hauptbuch in gleich lange Perioden (Standard 30 Tage) und
      weist je Periode Ertrag, Aufwand, Ergebnis und den Kassenstand am
      Periodenende aus — mit derselben Wirkungstabelle wie die uebrige
      Buchhaltung. Test `test/unit/perioden_test.dart`.
- [ ] **MEC-05** Team-Ökonomie spielbar — Soll, M
      → umgesetzt (Welle 23): Die Tageskosten folgen dem WIRKLICHEN Team.
      Die Spiel-Shell haengt die gewaehlte Besetzung (Startwahl minus
      Entlassungen plus Aufstockungen, `TeamAenderungen.wendeAn`) an die
      Engine (`teamRollenFuerKi`) — Gehaelter UND KI-Review-Kapazitaet
      kommen jetzt aus dem gespielten Team statt aus dem Pauschalblock.
      Eine Entlassung bucht ihre Abfindung (20 Tagessätze, `personal`) und
      senkt ab dem naechsten Tag die Kosten; eine Aufstockung hebt sie ab
      dem ersten Tag. Ohne eigene Wahl bleibt der Pauschalblock
      (Balancing-Schutz). Test `test/unit/team_oekonomie_test.dart`;
      Modell-Doku Abschnitt 9.
- [ ] **MEC-06** Simulation berät zur Liquidität — Soll, S
      → umgesetzt (Welle 8): `SimLauf.minKapital/minTag` + `SimErgebnis.
      engsteKassePerzentil(q)`/`mittlererEngsterTag`; die Beratung nennt den
      engsten Stand unterwegs und warnt bei fehlendem Puffer. In der
      Beratungs-Karte sichtbar (MEC-06).
- [ ] **DAR-02** Firmenakte mit GuV, Bilanz, Kapitalfluss — Soll, M
      → umgesetzt (Welle 9 (Kern: GuV/Bilanz/Kapitalfluss) + Welle 11 (im Abschluss sichtbar).)
      → Kern (Welle 9): `Firmenakte.aus(...)` liefert GuV (Ertraege/
      Aufwendungen je Gruppe), Kapitalfluss (Ein-/Auszahlungen) und die Bilanz
      (Aktiva = Passiva).
      → SICHTBAR (Welle 11): Der Abschluss-Report traegt die Firmenakte und
      erzaehlt sie als Kapitel „Die Firmenakte" (Kosten/Fix-Anteil/Kosten je
      Punkt, Bilanz, Verbindlichkeiten). Zugleich rechnet die Report-GuV jetzt
      nach der BUCHUNGSWIRKUNG: ein Darlehen ist kein Umsatz mehr.
- [ ] **DAR-04** Ursachenkette in der Buchung — Soll, S
      → umgesetzt (Welle 24): Antippen einer Hauptbuch-Zeile zeigt ihre
      Herkunft als Kette (Auslöser → Zwischenschritte → Rechnung → Betrag),
      z. B. „Hürde: Anforderung geändert → Qualität 60 dämpft auf 80 % →
      Nacharbeit — Schwere mittel → −180 EUR". `BuchungsKette.aus` baut die
      Kette aus den EIGENEN Angaben der Buchung — nichts wird dazuerfunden;
      die Hürde trägt den Qualitäts-Dämpfer als echtes Zwischenglied aus
      DERSELBEN Rechnung wie der Betrag (`huerdenRechnung`). Jede Buchung mit
      Ursache hat mindestens zwei Glieder. Neu: `lib/core/buchung_kette.dart`,
      `lib/render/buchung_zeile.dart`; Tests `test/unit/buchung_kette_test.dart`,
      `test/widget/buchung_kette_ui_test.dart`; Modell-Doku Abschnitt 10.

## Phase 3 · Lernen sichtbar machen (0/11)

- [ ] **LRN-02** Glossar und Erklärschicht (≥40 Begriffe) — Muss, M
      → umgesetzt (Welle 15): `lib/core/glossar.dart` mit 48 Begriffen
      (Definition + Formel, wo es eine gibt). Haengt ueber `lernziele.dart`
      (erreichbar) an der Lernschicht. Test `test/unit/glossar_test.dart`.
- [ ] **LRN-04** Nachbesprechung mit Ursachenkette — Muss, M
      → umgesetzt (Welle 16): `gruppenMechanik` + `fuerKostenGruppe(gruppe)` in
      `lernziele.dart` verbinden den groessten Kostenblock mit der Mechanik und
      den Lernzielen; der Abschluss erzaehlt sie als Kapitel „Die Ursachenkette"
      (Kostenblock -> Ursache/Formel -> Lektion -> wirksamste Gegenmassnahme).
      Test `test/unit/ursachenkette_test.dart`.
- [x] **MEC-04** Kampagne als Lehrplan — Soll, M
      → umgesetzt (Welle 29): Der Weg ist jetzt ein LEHRPLAN. Neu:
      `lib/core/lehrplan.dart` — jede Station traegt die Mechaniken, die sie
      ins Spiel bringt (`stationMechaniken`: Szenario -> Mechanik, am
      Szenario begruendet), und daraus ueber `LernzielKatalog.fuerMechanik`
      die Lernziele, die sie erfahrbar macht (kein zweites Modell: dieselben
      `Szenario`-Objekte, dasselbe `Rekordbuch`). Der Plan ist VOLLSTAENDIG,
      wenn die Stationen zusammen alle 14 Lernziele abdecken (`unabgedeckt`
      leer); jede Stufe bringt mindestens ein NEUES Ziel (`neueZiele`), der
      Weg baut auf (Projektlaenge schrumpft nie), und `naechsteLektion`
      nennt das erste Ziel der naechsten offenen Stufe. Sichtbar an der
      Kampagnen-Karte: Kopfzeile „Lehrplan: x von y Lernzielen", jede offene
      Stufe zeigt ihre erste Lektion als Zeile „Lernziel: ...". Keine Zahl
      umgebaut, kein Zufall, kein `DateTime.now()` (SIM-01). Tests
      `test/unit/lehrplan_test.dart`, `test/widget/kampagne_skin_test.dart`;
      Modell-Doku Abschnitt 15.
- [x] **LRN-03** Erst vorhersagen, dann sehen — Soll, M
      → umgesetzt (Welle 30): Das Spiel stellt die Frage VOR dem Ergebnis.
      Neu: `lib/core/vorhersage.dart` — `Vorhersage` (Frage, Optionen, genau
      eine richtige, dazu AUFLOESUNG und BELEG) + `VorhersageKatalog` mit drei
      Fragen aus BESTEHENDEN Rechnungen (`fuerHuerde`: die am Tag festgelegte
      Schwere; `fuerLieferung`: geliefert >= geplant; `fuerSchaetzung`: wahr im
      Konfidenzintervall). Keine zweite Wahrheit, keine erfundene Antwort.
      `VorhersageBilanz` sammelt die Antworten und rechnet die Trefferquote
      (jede Frage zaehlt EINMAL; ohne Antwort ist die Quote 0, nicht 1). An der
      Lernschicht gebunden ueber `vorhersageFuerHuerde` in `lernziele.dart`
      (jede Frage nennt ihre Lernziele). Kein Zufall, kein `DateTime.now()`
      (SIM-01). Test `test/unit/vorhersage_test.dart`; Modell-Doku Abschnitt 16.
- [x] **LRN-05** Wissenscheck aus dem Spielverlauf — Soll, M
      → umgesetzt (Welle 31): Am Ende der Partie prüft das Spiel das Wissen
      am EIGENEN Verlauf. Neu: `lib/core/wissenscheck.dart` — vier Fragen aus
      den Zahlen des Abschluss-Reports (kein zweiter Fragenkatalog, keine
      zweite Wahrheit): Ergebnis = Umsatz − Aufwand (LZ-14), Deckung des
      Aufwands/Break-even (LZ-09), verlorene Tage durch Hürden (LZ-13),
      Eigen- gegen Fremdkapital (LZ-06). Die Ablenkungen sind die ECHTEN
      Zahlen der Partie (Umsatz, Aufwand, Schulden, Anzahl der Hürden,
      Verzug); gleiche Werte fallen zusammen, die Optionen stehen aufsteigend
      (deterministisch). Nicht eindeutig stellbare Fragen fallen WEG statt zu
      raten (ohne Firmenakte entfällt die Bilanz-Frage). Jede Frage nennt die
      Leitfrage ihres Lernziels; `WissenscheckErgebnis` zählt jede Frage
      einmal und nennt `offeneLernziele` als Anknüpfung für LRN-06. Der
      Report liefert den Check über `AbschlussReport.wissenscheck`. Kein
      Zufall, kein `DateTime.now()` (SIM-01). Test
      `test/unit/wissenscheck_test.dart`; Modell-Doku Abschnitt 17.
- [x] **LRN-06** Fehlvorstellungen gezielt auflösen — Soll, M
      → umgesetzt (Welle 32): Der Wissenscheck nennt nicht mehr nur das offene
      Lernziel, sondern den DENKFEHLER — und zwar den, den der Spieler
      wirklich getippt hat. Neu: `lib/core/fehlvorstellung.dart` mit 11
      benannten Fehlvorstellungen (Umsatz für Ergebnis, Schulden für
      Eigenkapital, Hürdenzahl für verlorene Tage …), je mit Annahme,
      Korrektur, Merkregel und Gegenmaßnahme, an ein Lernziel gebunden.
      `loeseFehlvorstellungenAuf(fragen, ergebnis)` übersetzt die getippten
      Ablenkungen in ihre Korrektur. Möglich wird das, weil jede falsche
      Option des Checks (LRN-05) jetzt ihre Kennung trägt
      (`WissensFrage.fehlschluss`) und `WissenscheckErgebnis` die getippte
      Option merkt. Eine Ablenkung OHNE Kennung wird nicht diagnostiziert —
      die Korrektur bleibt beim Beleg (lieber der Beleg als eine Erfindung).
      Der Abschluss-Report reicht die Korrekturen über
      `AbschlussReport.lernkorrekturen(ergebnis)` durch. Kein Zufall, kein
      `DateTime.now()` (SIM-01). Test `test/unit/fehlvorstellung_test.dart`;
      Modell-Doku Abschnitt 18.
- [x] **LRN-07** Hilfen, die mit dem Können abnehmen — Soll, S
      → umgesetzt (Welle 33): Die Hilfe des Spiels wird abgebaut, sobald der
      Spieler zeigt, dass er sie nicht mehr braucht — gemessen an dem, was er
      WIRKLICH getippt hat, nicht an der Spielzeit. Neu: `lib/core/hilfestufe.dart`
      mit `Hilfestufe` (Ausführlich / Knapp / Ohne Hilfen), `HilfeUmfang`,
      `Koennen` und `HilfeRegler`. Das Können kommt aus den vorhandenen Quellen
      `VorhersageBilanz` (LRN-03) und `WissenscheckErgebnis` (LRN-05) — beide
      zählen dieselbe Sache und werden addiert, nicht gemittelt (keine zweite
      Wahrheit). Ohne Antworten ist die Quote 0, nicht 1: „nichts geantwortet"
      schaltet nichts ab. Der Abbau folgt der Reihenfolge Tipp → Rahmung →
      Beleg (zuerst das Geländer, zuletzt die Sache selbst); das
      Nachschlagewerk (Glossar, Kennzahl-Tap) bleibt immer erreichbar, und wer
      wieder daneben liegt, bekommt die Hilfe zurück (keine Einbahnstraße).
      `HilfeRegler.hinweisFuer(...)` nennt dem Spieler immer die Messung. Kein
      Zufall, kein `DateTime.now()` (SIM-01). Test `test/unit/hilfestufe_test.dart`;
      Modell-Doku Abschnitt 19.
- [ ] **LRN-09** Realitätsbezug und Modellgrenzen — Soll, S
      → umgesetzt (Welle 21): `Modellgrenze` + `modellgrenzen` in
      `lib/core/glossar.dart` nennen zehn Grenzen des Modells — je mit Modell
      UND Wirklichkeit (Zeit, Steuern, Kunden, Preise, Abschreibung,
      Zahlungsziel, Team, Zufall, Wettbewerb, Qualität). Test
      `test/unit/modellgrenzen_test.dart`.
- [x] **LRN-12** Lerneffekt messen — Soll, M
      → umgesetzt (Welle 34): Die Messung ist der Vergleich, nicht eine Quote:
      `lib/core/lerneffekt.dart` vergleicht Vor- und Nachtest je Lernziel
      (`WissenscheckErgebnis`, LRN-05). `LernzielBilanz` (in `wissenscheck.dart`)
      liefert Antworten und Treffer je Ziel; `Lernzuwachs` den Zuwachs
      (Nachtest − Vortest), `Lerneffekt` den mittleren Zuwachs und benennt
      Rückschritte statt sie zu verschweigen. Ohne Antworten ist die Quote 0,
      nicht 1 — aus Schweigen entsteht kein Fortschritt; ein Ziel, das nur der
      Nachtest prüft, hat im Vortest die Quote 0 (keine erfundene
      Vorwissens-Zahl). `Lerngruppe` bildet das Gate der Phase 3 ab:
      aussagekräftig ab fünf Lernenden (`LerneffektRegler.mindestLernende`),
      und Zuwachs in JEDEM gemessenen Lernziel. Der Abschluss-Report reicht die
      Messung über `AbschlussReport.lerneffekt` durch. Kein Zufall, kein
      `DateTime.now()` (SIM-01). Test `test/unit/lerneffekt_test.dart`;
      Modell-Doku Abschnitt 20.
- [x] **DAR-03** Geldfluss als Bild — Soll, M
      → umgesetzt (Welle 35): Der Kapitalfluss steht jetzt auch als BILD da,
      nicht nur als Zahlenblock. Neu: `lib/core/geldfluss.dart` — `Geldfluss.aus`
      liest die Ein-/Auszahlungen der Firmenakte (EINE Quelle, kein zweites
      Wissen) und rechnet die Zuflüsse, die Abflüsse, den Anteil je Gruppe (an
      der längeren Seite) sowie Saldo und Kassenweg (`kasseStart` → `kasseEnde`,
      per Konstruktion der Saldo). Der Fluss folgt der KASSE, nicht dem Erfolg:
      ein Darlehen (Geld ohne Erfolg) steht im Bild, eine Abschreibung (Aufwand
      ohne Geld, OEK-10) nicht. Feste Sortierung (Betrag, dann Gruppe), kein
      Zufall, kein `DateTime.now()` (SIM-01).
      `lib/render/geldfluss_bild.dart` zeichnet ihn (`GeldflussBild`, reines
      `CustomPaint`: zwei gestapelte Balkensätze um die Kassenachse) mit Legende
      je Gruppe, Saldo-Zeile und ehrlichem Leerzustand — ohne Farbe am Text
      lesbar, mit Satz für die Vorlesehilfe. In die **Firmenakte** eingebunden
      (neben dem Zahlenblock von DAR-02). Tests `test/unit/geldfluss_test.dart`,
      `test/widget/geldfluss_bild_test.dart`; Modell-Doku Abschnitt 21.
- [ ] **TEC-05** Lern-Gate im CI — Soll, M
      → umgesetzt (Welle 36): Das Phase-3-Gate ist jetzt ausführbar und läuft
      als eigener CI-Job. Neu `tool/lern_gate.dart` — `LernGate.pruefe`
      stellt die Fragen EINER gespielten Partie (`AbschlussReport.wissenscheck`,
      LRN-05) einer Kohorte VOR und NACH dem Spiel und fällt ein Urteil.
      Das Urteil ist KEINE zweite Wahrheit: `Lerngruppe.gateErfuellt`
      (LRN-12) plus die zwei Lücken, die das Mittel allein offen lässt —
      ABDECKUNG (jedes geforderte Lernziel muss gemessen sein, sonst
      bestünde man durch Überspringen) und MINDESTGRÖSSE (fünf Lernende).
      Fremde Kennungen und ungültige Options-Indizes zählen nicht: es wird
      nichts erfunden. Das Gate KANN fallen (stehen gebliebene
      Fehlvorstellung, übersprungenes Ziel, vier Lernende). `LernGateBefund`
      nennt jeden Grund. `tool/lern_gate_check.dart` fährt die Messung auf
      einer gespielten Partie (Rückgabewert 0/1); der neue CI-Job `lern`
      (Eben 7 in `test-matrix.yml`, im Gesamtlauf) fährt Werkzeug UND Test
      `test/business/lern_gate_test.dart`. Kein Spielcode umgebaut, kein
      Zufall, kein `DateTime.now()` (SIM-01). Modell-Doku Abschnitt 22.

## Phase 4 · Ausbau (0/7)

- [ ] **DAR-06** AAA-Fundament abschließen (Rest-Literale + Schrift) — Soll, M
      → umgesetzt (Welle 37): Das AAA-Fundament ist damit fertig — die
      „Rest-Literale“ UND die Schrift sind eingelöst. (1) SCHRIFT: Welle 3
      konnte die Bestands-Schriftgrößen 11/11.5/12.5 nicht migrieren, weil
      es dafür keine `const`-Konstante gab — sie standen als ~176 nackte
      `fontSize:`-Zahlen im Code. Jetzt gibt es `typoMetaFein` (11),
      `typoMetaHalbfein` (11.5) und `typoBestandFliess` (12.5) als `const
      double` in `lib/ui/tokens/typo.dart`; die bereits vorhandenen
      `Typo.metaFein/metaHalbfein/bestandFliess` beziehen ihre Größe aus
      genau diesen Konstanten (EINE Quelle). Alle 176 Literale sind darauf
      umgestellt — bitgleich, kein Pixel ändert sich. Übrig bleiben nur
      Einzelwerte OHNE Konzept-Rolle (13.5/15/17/18/20/22/26/32/42).
      (2) REST-LITERALE: die letzten ROLLEN-Farben sind geholt — `0xFFFF5630`
      → `Farben.gefahr` (12x), `0xFF7EE787` → `Marke.gruen` (2x),
      `0xFFFFC857` → `Marke.hinweis` (1x). Die seltenen Töne ohne Rolle
      (<5x, z. B. `0xFF9AD9FF`, `0xFFE85D75`) bleiben bewusst stehen — ein
      Name-Klima aus Einmal-Tönen wäre schlimmer als das Literal.
      (3) WÄCHTER: `test/unit/tokens_migration_test.dart` zieht seine
      Obergrenzen auf den erreichten Stand nach (Farb-Literale 99 → 62,
      fontSize 204 → 26, Radius 45 → 43) und bekommt einen neuen Test
      „DAR-06“: die drei Bestandsgrößen sind `const`-fähig UND kein einziges
      dieser Literale steht mehr im Baum. Kein Spielcode, kein Zufall, kein
      `DateTime.now()` (SIM-01).
- [x] **TEC-06** `spiel_shell.dart` unter 1.000 Zeilen — Soll, M
      → umgesetzt (Welle 38): `spiel_shell.dart` schrumpft von 3.686 auf 745
      Zeilen. Der Rumpf (Felder, Konstanten, Lebenszyklus) bleibt dort; das
      VERHALTEN zieht in ACHT Teile (`spiel_shell_teil_zustand/planung/rettung/`
      `spiel_shell_teil_spieltag/overlay/bericht/ansicht/fusszeile.dart`). Die
      Teile sind `part` DERSELBEN Bibliothek und reichen ihr Verhalten über
      `extension on _SpielShellState` hinein — so bleiben die privaten Felder
      geteilt und es entsteht KEINE zweite Wahrheit. Rein verschoben, kein
      Verhalten geändert (Anker: `test/widget/verhalten_anker_test.dart`);
      belegt durch einen Mengen-Vergleich aller Glieder vorher/nachher, nur
      `setState` → `_neuZeichnen` (Rumpf-Zugang, weil `State.setState`
      `@protected` ist und aus einer Erweiterung nicht gerufen werden darf)
      und `_dialoge` → `_SpielShellState._dialoge` (static) sind umbenannt.
      Neuer Wächter `test/unit/spiel_shell_groesse_test.dart`: die Datei
      bleibt unter 1.000 Zeilen, die acht Teile sind wirkliche Teile (kein
      eigener Import, in `spiel_shell.dart` als `part` gemeldet). Der
      Erreichbarkeits-Anker (`architektur_erreichbarkeit_test.dart`) zählt
      `part`-Kanten jetzt mit — sonst galten die Teile als „unerreichbar".
- [ ] **OEK-16** Geschäftsmodelle je Projektart — Soll, M
      → umgesetzt (Welle 28): Die vier Projektarten sind jetzt vier BENANNTE
      Geschäfte, nicht nur vier Kostenprofile. Neu: `lib/core/geschaeftsmodell.dart`
      (`Geschaeftsmodell.fuer(art)`: Lizenzgeschäft, Geräteverkauf, Betreibermodell,
      Zulassungsmodell) mit den zwei Ertragsarten `einmalig`/`wiederkehrend`, den
      Ertragsquellen je Art und der Hochrechnung bis zu einem Betriebsmonat.
      `hochrechnung(...)` rechnet aus den BESTEHENDEN Sätzen
      (`Projektart.ertragsFaktor`, `ProjektartWerte.bestandsErtrag`) und der
      Zulassungsregel — keine zweite Wahrheit, keine geänderte Zahl, kein Zufall,
      kein `DateTime.now()` (SIM-01). `mehrkundenFaehig` folgt dem Bestand. Sichtbar
      an der Startauswahl: jede Projektart-Karte trägt den Namen ihres Geschäfts,
      der Schritt „Art" nennt ihn als eigene Zeile. Test
      `test/unit/geschaeftsmodell_test.dart`; Modell-Doku Abschnitt 14.
- [ ] (vier weitere Kann-Anforderungen — siehe Review-Dokument Seite 17)

## Gates (Review 5)

- **Phase 1:** Eine Partie ohne gelieferte Story endet mit 0 € Umsatz;
  Aktiva = Passiva nach jedem Spieltag.
- **Phase 2:** Monte-Carlo zeigt messbar verschiedene Ergebnisse je Strategie,
  ohne Buchungsfehler.
- **Phase 3:** Vor- und Nachtest mit fünf Lernenden zeigt Zuwachs je Lernziel.

## Altlasten (Kalibrierungs-Welle 39)

Die sieben bekannt roten Tests sind **alle grün** — keiner davon durch einen
neuen roten Test „geheilt":

- `test/business/b9_balancing_test.dart` (Insolvenzquote) — echte
  Kalibrierung: `tagesFixkosten` 460 → 820 (Abschnitt 23 der Modell-Doku).
- `test/widget/dynamik_test.dart` — Test nachgezogen: der Ziel-Titel trägt
  seit UI-08 den echten Umlaut („Qualität").
- `test/widget/menue_dialog_audit_test.dart` (3×) und
  `test/widget/splash_menue_test.dart` — das Hauptmenü war eine LAZY
  `ListView`: die letzte Kachel („Über / Version") existierte im Baum gar
  nicht. Jetzt eine scrollbare Spalte (alle acht Einträge sind da) und der
  Tipp scrollt die Kachel erst in den Blick.
- `test/widget/scope_kuerzen_test.dart` — die Rettung „Scope kürzen" bucht
  ihren freigesetzten Puffer mit einer **Kassen**-Art
  (`LedgerArt.entscheidung`); `LedgerArt.verzug` war seit Welle 2 ein reiner
  Hinweis und brach damit die SD-08-Zusage.

## Arbeitsweise

Wellenweise (wie AAA 1–12): jede Welle grün → committen → pushen.
Belege aus dem Review sind vor dem Umbau am Code gegengeprüft (siehe
`docs/product/WIP-review5-modell.md`).
