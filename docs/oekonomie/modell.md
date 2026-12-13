# Ökonomie-Modell (TEC-02)

Stand: Review 5, Basis `9ae69dc`. Diese Datei beschreibt **alle** Formeln,
Parameter, Quellen und Vereinfachungen des Rechenwerks — so, dass Lehrende
und fachliche Prüfer das Modell nachvollziehen können, ohne Dart zu lesen.

> Hinweis: Dieser Abschnitt beschreibt den **Umbau-Zielzustand** dort, wo er
> vom heutigen Code abweicht (Review-5-Phasen). Der jeweilige Ist-Stand ist
> mit `IST:` markiert, der Zielzustand mit `ZIEL:`. Die Parameter-Tabelle am
> Ende wird aus `Balancing` gepflegt.

## 1 Kreislauf

Ein Softwarehaus verdient Geld in einem Kreislauf:

```
Angebot kalkulieren → Vertrag schließen → Team bezahlen →
Sprint planen → liefern & abnehmen → Rechnung stellen →
Zahlung erhalten → Ergebnis & Bilanz
```

`IST:` Nur Sprint und Abnahme existieren. Geld kommt aus `demoTag`
(Release jeden 7. Tag, `economy.dart:1151`) — nicht aus gelieferter Leistung.
`ZIEL:` (OEK-01/MEC-01) Einnahmen entstehen **nur** aus abgenommener Leistung
(Meilenstein-Zahlung beim Festpreis, Stundenabrechnung beim Aufwandsvertrag).

## 2 Buchungsarten (`LedgerArt`)

Jede Buchung trägt eine stabile Kategorie. Je Kategorie Formel und Begründung:

| `LedgerArt` | Formel (IST) | Formel (ZIEL) | Begründung |
| --- | --- | --- | --- |
| `merge` | `basisWert × f_R × f_Q × size × 0,1` | Einnahme aus der vom Kunden **abgenommenen** Lieferung | `ZIEL`: Geld nur fuer gelieferte, abgenommene Leistung (OEK-01). |
| `abnahme` | Meilenstein-Wert (`1.200 + ruf × 15`) | Einnahme | Kundenabnahme am Meilenstein — **nur**, wenn seither geliefert wurde. Ohne Lieferung entsteht KEINE Buchung (Gate: „ohne gelieferte Story 0 EUR", OEK-01). |
| `huerde` | `−betrag × schwerer-Faktor` | unverändert | Unerwartete Störung (Ray Dawson). |
| `zeremonie` | `−kosten` | unverändert | Gehaltene Scrum-Zeremonie kostet Teamzeit. |
| `fixkosten` | `−(460 × (1 − 0,3·ruf/100))` | nur noch der **Rueckfall** ohne Besetzung | `IST`: Pauschal 460 €/Tag mit Ruf-Rabatt. `ZIEL`: Personalkosten aus der Besetzung (OEK-02) — der Block gilt nur noch, wenn KEIN Team gewaehlt ist. |
| `personal` | — | `−Σ(8 × stundensatz)` der **gewaehlten** Besetzung; dazu je Entlassung einmalig `−20 × 8 × stundensatz` (Abfindung) | Gehälter aus der Besetzung (OEK-02). Der Tagessatz folgt dem **WER**: eine Entlassung senkt ihn, eine Aufstockung hebt ihn (MEC-05). Die Abfindung ist derselbe Handel, einmalig. |
| `miete` | — | `−120 × (1 − ruf-Rabatt) × art-faktor` | Mietblock (Bueros/Werkzeug), besetzungsUNABHAENGIG (OEK-02). |
| `kiBetrieb` | `−tagessatz` | unverändert | Tägliche KI-Abokosten (Teamkosten). |
| `zins` | `−schuld × techDebtZins/365` | `−darlehen × zinssatz/365` | `IST`: Zins auf Tech-Debt. `ZIEL`: Zins nur auf **finanzielle** Schulden (OEK-05/OEK-06). |
| `bugBehoben` | `+size × 50` | `0` (Gewährleistung: Aufwand ohne Einnahme) | `IST`: Bugfix erzeugt Umsatz. `ZIEL`: falscher Hebel entfernt (OEK-12); der Fix selbst ist ein reiner Hinweis. |
| `altBug` | Rückstellung (sofort Geldabfluss) | Rückstellung (Aufwand ohne Geldabfluss) | `ZIEL`: korrekte Rückstellung (OEK-11). Sie wird bei der Behebung **verbraucht** (`altBugZahlung`) — der Aufwand steht bei der Bildung, das Geld erst beim Fix. |
| `altBugZahlung` | — | Verbrauch der Rückstellung: `−size × 180` (Geld ohne zweiten Aufwand) | `ZIEL`: „Die Kasse ändert sich erst bei der Behebung" (OEK-11). |
| `gewaehrleistung` | — | `−(size × 360 − Rückstellung)` — Aufpreis des späten Fixes | `ZIEL`: Fehler nach der Abnahme sind Gewährleistung — ein echter Aufwand MIT Geld, ohne neue Einnahme (OEK-11). |
| `review` | Review-Aufwand | unverändert | Arbeit ohne Grundlage/Überstunden/Ballast. |
| `planning` | Planning-Aufwand | unverändert | Aufwand der Sprint-Planung. |
| `rueckruf` | `−kosten` | unverändert | Revert/Rückruf. |
| `ciRot` | `−400 × …` | unverändert | CI-Ausfall blockiert Fertigung. |
| `release` | `+1.200 + ruf × 15` | **Ereignis** (kein eigener Geldposten) | `ZIEL`: Release bleibt Szene/Ticker; der Meilenstein-Erloes laeuft ueber `abnahme` und ist an gelieferte Leistung gebunden (OEK-01). |
| `techDebt` | Kredit 4.000 € je Größe, 4 % Zins | reine Kennzahl, kein Zins | `ZIEL`: Tech-Debt ist keine Finanzschuld (OEK-05). |
| `refactoring` | `+erlös` | Tilgung der Kennzahl | `ZIEL`: Refactoring zahlt sich über Geschwindigkeit aus, nicht in Geld (OEK-12). |
| `security` | `−kosten` | unverändert | Security-Alarm / Pflicht-Audit. |
| `grossauftrag` | `+betrag` | an Abnahme gekoppelt | Sondereinnahme. |
| `verzug` | kein Geldfluss | unverändert | Release-Verschiebung. |
| `entscheidung` | `±wirkung` | unverändert | Spielerwahl mit Trade-off. |
| `teamRegel` | Tageswirkung | unverändert | Tägliche Wirkung der Team-Regeln. |
| `aktivierung` | — | Investition = Anschaffung eines Anlageguts: Geld aus der Kasse, **kein Aufwand** | `ZIEL` (OEK-10): Eine Investition belastet das Ergebnis nicht sofort; sie steht als Anlagevermögen in der Bilanz. |
| `abschreibung` | — | `−(Anschaffung ÷ Nutzungsdauer)` je Tag — Aufwand **ohne** Geldfluss | `ZIEL` (OEK-10): Der Aufwand der Investition kommt verteilt über die Nutzungsdauer (linear, 30 Tage). |
| `kundenbonus` | — | `+Auftragswert × (Preisfaktor − 1)` — Ertrag **mit** Geld | `ZIEL` (OEK-15): Ein begeisterter Kunde zahlt einen Aufschlag (Anerkennung). |
| `einbehalt` | — | `−Auftragswert × (1 − Preisfaktor)` — Ertragsminderung **mit** Geld | `ZIEL` (OEK-15): Ein verärgerter Kunde behält einen Teil ein. |
| `marktbonus` | — | `+Markt-Bonus` — Ertrag **mit** Geld | `ZIEL` (OEK-15): Wer zuerst liefert, holt den Markt-Bonus. |
| `preisdruck` | — | `−Markt-Bonus × 0,25` — Ertragsminderung **mit** Geld | `ZIEL` (OEK-15): Wer zu spät liefert, muss sich den Markt teilen — der Rivale drückt den Preis. |

## 3 Kennzahlen

| Kennzahl | IST-Formel | ZIEL |
| --- | --- | --- |
| Kapital | `ein Kapitalwert` | entfällt; ersetzt durch **Kasse** und **Ergebnis** (OEK-03). |
| Eigenkapital | `kapital − schulden` | `Aktiva − Verbindlichkeiten` (doppelte Buchführung, OEK-03). |
| Firmenwert | `eigenkapital + ruf·400 + quali·250` | Ertragswert (z. B. 3-Monats-Ø) oder ehrlich „Punktzahl" (OEK-13). |
| Insolvenz | `kapital − techDebt ≤ 0` | Zahlungsunfähigkeit (§17) **und** Überschuldung (§19) getrennt (OEK-04). |

## 4 Größenordnungen (OEK-14)

Basis sind die Rollensätze aus `vertrag.dart` (18–110 €/h). Projektvolumen und
Startkapital werden daran ausgerichtet. Annahmen und Quellen stehen hier.

- Senior + 2 Entwickler + Junior = 1.680 €/Tag (Teamwahl-Anzeige).
- Startkapital (Szenario „Erstes Produkt"): 10.000 €.
- Fixkosten der Engine **ohne** Besetzung (Rückfallblock): 820 €/Tag
  (vorher 460 €/Tag — zu niedrig, siehe Abschnitt 23).
- Eine **gewählte** Besetzung zahlt ihre echten Gehälter: „Realistisch"
  (Senior + 2 Junior) = 1.152 €/Tag Personal + 102 €/Tag Miete = 1.254 €/Tag.

**Abnahme OEK-14:** Kalkulation „Team × Tage + Fixkosten + Marge" trifft den
Preis eines fairen Angebots auf ± 20 %.

**Die ehrliche Grenze:** Es gibt zwei Kostenpfade, und sie sind nicht
identisch. Wer ein Team wählt, zahlt dessen Gehälter (Besetzung, MEC-05); wer
kein Team wählt, läuft im **Rückfallblock**. Der Block ist deshalb bewusst
weder 0 (dann gäbe es kein Insolvenzrisiko) noch die volle Besetzung (dann
wäre der Teamwahl-freie Pfad chancenlos) — er ist die abgestimmte Mitte und in
Abschnitt 23 begründet.

## 5 Vereinfachungen (Modellgrenzen)

- Kalender ist ein Tagesschritt, keine kontinuierliche Zeit.
- Keine Steuern, keine Sozialabgaben, keine Abschreibung auf Forderungen.
- Ein einziger Kunde je Partie (Mehrkundenbetrieb ist Ausbau, OEK-16 —
  wirtschaftlich sinnvoll nur bei bestandsgebundenen Arten, Abschnitt 14).
- Preise folgen festen Katalogen, kein freier Marktmechanismus.

## 6 Parameter-Tabelle

Die Tabelle wird aus `lib/core/economy.dart` (`Balancing`) erzeugt:

- `tagesFixkosten` = 820 €/Tag (Rückfallblock ohne Besetzung)
- `mieteProTag` = 120 €/Tag (mit Besetzung, besetzungsunabhängig)
- `fixkostenReputationsRabatt` = 0,3
- `qualitaetsErtrag` = 2,5
- `refactoringErloes` = 1,0
- `techDebtZins` = 0,04 p. a.

Die drei Schwierigkeits-Stufen skalieren den Fixkostenblock im selben
Verhältnis wie die Hürdendichte (0,7 / 1,0 / 1,4): 575 / 820 / 1.150 €/Tag.

`ZIEL` (OEK-12): `qualitaetsErtrag`/`refactoringErloes` werden durch die
Besetzung bzw. die Kundenabnahme ersetzt; die Tabelle wird nach dem Umbau aus
den dann gültigen Parametern neu erzeugt.

## 7 Angebotsrechnung (OEK-07)

Der Preis ist keine geratene Zahl, sondern nachrechenbar
(`lib/core/angebot.dart`):

```
Aufwand = Punkte / Teamleistung              (Punkte/Tag)
Kosten  = Team (Rollen x 8h x Satz) x Tage
        + Fixkosten(art) x Tage
Preis   = Kosten x (1 + Marge)
Deckung = Preis - Kosten
```

- `Standard-Marge` = 0,35 (35 %).
- Die Marge auf den KUNDENWERT (`margeGegebenAuftragswert`) zeigt beim
  Verhandeln, ob der Auftrag traegt (`< 0` = die Firma zahlt drauf).

### Groessenordnungen je Projektart (OEK-14, Stand Welle 7)

| Art | Startteam-Kosten/Punkt | Kunde zahlt/Punkt | Marge beim Kundenwert |
| --- | --- | --- | --- |
| Software | ~236 EUR | ~320 EUR | **~+36 %** (im Ziel) |
| Maschine | ~279 EUR | ~608 EUR | ~+118 % |
| Anlage | ~283 EUR | ~192 EUR | **~-32 % (Verlust!)** |
| Medizinprodukt | ~322 EUR | ~448 EUR | ~+39 % |

**BEFUND (offen):** Der Anlagenbau ist mit den heutigen Zahlen
**strukturell unrentabel** — der Kunde zahlt je Punkt WENIGER, als das
Startteam kostet (`ertragsFaktor` 0,6 bei `fixkostenFaktor` 1,45). Genau
das meint OEK-14 („IST-Fixkosten der Engine: 460 EUR/Tag — passt NICHT zur
Besetzung"). Eine Neukalibrierung von `ertragsFaktor`/`auftragsWert`/
Fixkosten beruehrt die Monte-Carlo-Gates (b9/b10/b12) und ist deshalb eine
EIGENE Welle, nicht Welle 7. Fuer das Software-Programm (Basis der
Simulation) trifft die Rechnung den Kundenwert auf < 1 %.

## 8 Rückstellung und Gewährleistung (OEK-11)

Ein Bug durchläuft im Modell DREI Buchungen — Aufwand, Auszahlung und
Aufpreis sind getrennt, damit Kasse und Ergebnis nie verwechselt werden:

1. **Meldung** (`altBug`, Bug wird gemeldet): Aufwand OHNE Geldabfluss
   (`−size × 180 × schnellzugRisiko`). Die Rückstellung steht als
   Verbindlichkeit in der Bilanz — die Kasse bewegt sich NICHT.
2. **Behebung** (`altBugZahlung`): die Rückstellung wird **verbraucht**,
   genau in ihrer Höhe. Jetzt fließt Geld, aber es entsteht KEIN zweiter
   Aufwand (der wurde bei der Meldung gebucht). Die Rückstellung fällt auf
   NULL — sie wird nie negativ.
3. **Aufpreis des späten Fixes** (`gewaehrleistung`): wer den Bug einen
   Sprint lang aussitzt, zahlt das Doppelte (`size × 360`). Der Betrag
   über die Rückstellung hinaus ist **Gewährleistung** — ein Fehler nach
   der Abnahme: echter Aufwand MIT Geldabfluss, ohne neue Einnahme.

Bilanzen: Aktiva = Kasse, Passiva = Eigenkapital + Verbindlichkeiten
(Schulden + offene Rückstellungen). Der Test
`test/unit/rueckstellung_test.dart` prüft jeden der drei Schritte — und
dass die Bilanz danach ausgeglichen bleibt.

## 9 Team-Ökonomie (MEC-05)

Die Besetzung ist eine **laufende** Entscheidung, kein Startwert. Drei
Regeln halten sie ehrlich:

1. **Die Tageskosten folgen dem WER.** Gehälter = `Σ(8 h × Stundensatz)`
   der aktuellen Rollen. Die Engine liest die Rollen aus
   `teamRollenFuerKi`; die Spiel-Shell setzt dort die **gewählte**
   Besetzung (Startwahl minus Entlassungen plus Aufstockungen,
   `TeamAenderungen.wendeAn`).
2. **Ohne Wahl bleibt alles wie bisher.** Ist `teamRollenFuerKi` leer
   (kein Team gewählt), bucht `closeDay` weiter den Pauschalblock
   `fixkosten` — der Bestands-/Guard-Pfad verschiebt sich nicht.
3. **Eine Entlassung ist ein Handel.** Sie kostet heute die Abfindung
   (`20 × 8 h × Stundensatz`, als `personal` gebucht) und spart ab morgen
   den Tagessatz. Nach rund 20 Tagen ist die Abfindung eingeholt.

Der Test `test/unit/team_oekonomie_test.dart` hält die drei Regeln fest:
zwei Besetzungen ergeben verschiedene Tageskosten, eine Entlassung senkt
sie, eine Aufstockung hebt sie, und ohne Wahl entsteht keine
`personal`-Zeile.

## 10 Ursachenkette in der Buchung (DAR-04)

Jede Buchung im Hauptbuch trägt ihre **Herkunft als Kette**. Antippen einer
Zeile zeigt sie in dieser Reihenfolge:

    Auslöser → Zwischenschritte → Rechnung → Betrag

Beispiel (Hürde): „Hürde: Anforderung geändert → Qualität 60 dämpft auf
80 % → Nacharbeit — Schwere mittel → −180 EUR".

Die Glieder werden **nicht erfunden** — sie stammen aus den eigenen Angaben
der Buchung:

1. **Auslöser** (`LedgerEntry.cause`): die Entscheidung oder das Ereignis.
2. **Zwischenschritte** (`LedgerEntry.kette`): was das Modell wirklich
   kennt, z. B. der Qualitäts-Dämpfer einer Hürde. Leer, wenn keiner
   bekannt ist.
3. **Rechnung** (`LedgerEntry.formula`): die nachrechenbare Formel (#87).
4. **Betrag**: das Ergebnis — als Schlussglied immer angehängt.

So hat **jede Buchung mit Ursache mindestens zwei Glieder** (Auslöser +
Betrag), die Abnahmebedingung des Reviews. Der Aufbau liegt in
`lib/core/buchung_kette.dart` (`BuchungsKette.aus`), die Anzeige in
`lib/render/buchung_zeile.dart`. Hürdenkosten und ihre Kette kommen aus
**derselben** Rechnung (`huerdenRechnung`), damit die Kette genau den
gebuchten Betrag erklärt — zwei Zahlen wären zwei Wahrheiten.

## 11 Finanz-Cockpit (DAR-01)

Der Kopf der Spiel-Shell zeigt die vier Geldzahlen **gleichzeitig** — Kasse
und Ergebnis nebeneinander, damit die Liquiditätslektion sichtbar wird:

| Wert | Formel | Begründung |
| --- | --- | --- |
| **Kasse** | `capital` der Engine (Σ kassenwirksame Buchungen + Startkapital) | Das Geld, das wirklich da ist (§ 17). |
| **Reichweite** | `Kasse ÷ Netto-Burn`, `null` wenn kein Verbrauch | Wie lange die Kasse noch reicht. |
| **Ergebnis (Monat)** | Σ erfolgswirksame Beträge der Tage des laufenden 30-Tage-Blatts | Der Erfolg JETZT — nicht der des ganzen Projekts. |
| **Offene Forderungen** | Σ erfolgswirksame Erträge ohne Kassenwirkung | Verdient, aber noch nicht bezahlt. |

Regeln:

1. **Die Reichweite warnt unter 30 Tagen.** Die Zahl färbt sich dann in die
   Warnfarbe (derselbe Ton wie die Kapital-Warnstufe). Der Burn ist der
   **Netto-Burn der letzten 14 Tage** (`BurnRate.nettoBurn`), als positive
   Zahl gerechnet: `nettoBurn` ist Einnahmen minus Ausgaben, negativ heißt
   „verbrennt Geld" — ohne das Vorzeichen zeigte das Cockpit ausgerechnet in
   der Krise „kein Verbrauch".
2. **Der Monat ist das 30-Tage-Blatt** wie bei den Perioden (Abschnitt zu
   OEK-18): Tag 31 beginnt Monat 2. Das Monatsergebnis zählt nur bis heute.
3. **Offene Forderungen sind heute 0.** Jede Ertragsart ist im Modell sofort
   kassenwirksam (OEK-01) — die Zeile erfindet nichts. Sie füllt sich von
   selbst, sobald Rechnung und Zahlung auseinanderfallen.
4. **Antippen öffnet die Firmenakte** (GuV, Bilanz, Kapitalfluss) — aus
   DEMSELBEN Hauptbuch. Kein zweites Wissen in der Anzeige.

Alles ist rein: nur Hauptbuch, Kasse und Tag gehen hinein
(`FinanzCockpit.aus` in `lib/core/finanz_cockpit.dart`); kein `DateTime.now()`,
kein Zufall (SIM-01). Geprüft von `test/unit/finanz_cockpit_test.dart` und
`test/widget/finanz_cockpit_ui_test.dart`.

## 12 Aktivierung und Abschreibung (OEK-10)

Eine Investition ist **kein Aufwand** — sie ist ein Anlagegut. Wer sie sofort
als Kosten bucht, verwechselt Ausgabe und Aufwand und lehrt falsch: die
Investition wirkt über ihre Nutzungsdauer, nicht an einem Tag. Deshalb läuft
sie in zwei Schritten (additiv über die vorhandene Buchhaltung):

1. **Aktivierung.** Der Kauf bucht `LedgerArt.aktivierung` — kassenwirksam,
   aber **nicht** erfolgswirksam. Die Kasse sinkt um den Preis, das
   **Anlagevermögen** steigt um denselben Betrag: die Bilanz bleibt
   ausgeglichen, das Ergebnis ändert sich **nicht**.
2. **Abschreibung.** `closeDay` bucht täglich `LedgerArt.abschreibung` —
   erfolgswirksam, aber **nicht** kassenwirksam. `Kosten ÷ Nutzungsdauer`
   Aufwand je Tag, linear; das Anlagevermögen sinkt im gleichen Schritt.

```
Anlagevermögen(tag) = Σ Aktivierungen − Σ bisherige Abschreibungen
Abschreibung(tag)   = Σ je Anlagegut  min(Kosten, Kosten/Nutzungsdauer · Tage)
```

**Nutzungsdauer:** ein fester Wert (`abschreibungNutzungsdauerTage = 30` Tage)
— eine Stelle, ein Wert (SIM-01).

**Warum das ehrlich bleibt (Bilanz):** Aktivierung tauscht nur die Aktivseite
(Kasse → Anlagevermögen); die Abschreibung senkt Anlagevermögen **und**
Eigenkapital (der Aufwand) im gleichen Schritt. In beiden Fällen gilt weiter
`Aktiva = Passiva`.

**Kein eigener Zustand:** Fällige und gebuchte Abschreibung werden **aus dem
Hauptbuch** abgeleitet (`abschreibungFaellig` / `abschreibungGebucht`), nicht
in einer zweiten Liste geführt. So überlebt die Rechnung einen Neustart, und
Anschaffungstag und -wert haben genau eine Quelle.

Geprüft von `test/unit/abschreibung_test.dart`; die Wirkungstabelle hält
`test/unit/buchhaltungs_regeln_test.dart` fest.

## 13 Kunde und Wettbewerb mit Geldfolgen (OEK-15)

Kundenlaune und Markt-Rennen (`lib/core/gegenspieler.dart`, Review 3) waren
reine **Anzeige**: der Kunde redete, der Rivale hatte ein Release-Datum — aber
keine der beiden Zahlen bewegte Geld. Ein Wirtschaftssimulator muss beide in
der Kasse spürbar machen, sonst sind sie Kulisse. `lib/core/geldfolgen.dart`
übersetzt sie in Geld — rein und deterministisch (SIM-01).

**Der Kunde** wird als Preis spürbar. Die Laune-Stufe bestimmt einen
Preisfaktor auf den Auftragswert:

| Laune | Preisfaktor | Folge |
| --- | --- | --- |
| Begeistert | `1,10` | Anerkennung: der Kunde zahlt 10 % mehr (`kundenbonus`). |
| Zufrieden | `1,00` | Genau der vereinbarte Preis — **kein stiller Hebel**. |
| Ungeduldig | `0,90` | Einbehalt 10 % (`einbehalt`). |
| Verärgert | `0,75` | Einbehalt 25 % (`einbehalt`). |

Die Spanne ist **symmetrisch um 1,00**: wer nichts tut, ändert nichts. Ein
Nullsaldo wird **nicht** gebucht (keine Leerbuchung).

**Der Wettbewerb** wird als Rennen ums Release spürbar:

```
zuerst geliefert   -> +Markt-Bonus                        (marktbonus)
zu spaet geliefert -> -Markt-Bonus - 25 %                 (preisdruck)
```

Der Zweite verliert mehr als den Bonus: er muss sich den Markt mit einem
teilen, der schon da ist — sein Preis lässt sich nicht mehr halten. Bei
Gleichstand geht der Bonus an den Rivalen (der Spieler braucht einen echten
Vorsprung).

**Gebucht** wird über zwei Engine-Methoden (`EconomyEngine.kundenfolge` /
`wettbewerbsfolge`): positiv heißt `kundenbonus`/`marktbonus`, negativ
`einbehalt`/`preisdruck`. Alle vier bewegen **Geld UND Ergebnis** — es ist ein
echter Erlös bzw. eine echte Erlösminderung. Kein Zufall, kein `DateTime.now()`
(SIM-01). Geprüft von `test/unit/geldfolgen_test.dart`.

## 14 Geschäftsmodelle je Projektart (OEK-16)

Die Projektart war bisher als **Kosten**- und **Aufwands**-Unterschied
sichtbar (Hürden, Zeremonien, Fundamente, Fixkosten). Die andere Hälfte jeder
Firma fehlte: **woher das Geld kommt**. Vier Arten sind vier Geschäfte, nicht
vier Schwierigkeitsstufen — `lib/core/geschaeftsmodell.dart` benennt sie, rein
und deterministisch (SIM-01), ohne eine einzige bestehende Zahl zu ändern.

| Art | Geschäftsmodell | Ertragsquellen |
| --- | --- | --- |
| Software | **Lizenzgeschäft** | einmalig: Entwicklung und Abnahme |
| Maschine | **Geräteverkauf** | einmalig: Verkauf je Gerät |
| Anlage | **Betreibermodell** | einmalig: Aufbau · wiederkehrend: Betrieb |
| Medizinprodukt | **Zulassungsmodell** | einmalig: Aufbau · wiederkehrend: Betrieb (nur mit Zulassung) |

Die zwei Ertragsarten sind die eigentliche Frage jeder Firmenplanung:
**einmalig** (der Umsatz endet mit der Arbeit) gegen **wiederkehrend** (der
Bestand trägt weiter). Nur bestandsgebundene Modelle — Anlage und
Medizinprodukt — tragen **mehr als einen Kunden** in der Sache
(`mehrkundenFaehig`): eine aufgestellte Anlage bringt jeden Monat wieder Geld,
ein einmaliger Verkauf nicht. Die **Partie** selbst führt weiterhin einen
Kunden (Abschnitt 5, `Modellgrenze` „Kunden"); das Feld
benennt nur, bei welchen Arten der **Ausbau** (Mehrkundenbetrieb) überhaupt
etwas bringt.

Die Hochrechnung `Geschaeftsmodell.hochrechnung(...)` rechnet den Ertrag bis zu
einem Betriebsmonat zusammen — **aus den bestehenden Sätzen**
(`Projektart.ertragsFaktor`, `ProjektartWerte.bestandsErtrag`) und der
Zulassungsregel aus `zulassung.dart`. Es entsteht **keine zweite Wahrheit**,
und es werden **keine Zahlen umgebaut**: dieses Modul macht die vorhandenen
Faktoren zu einem benannten Geschäft. Beim Betreibermodell ist der Einstieg
bewusst klein (`ertragsFaktor` 0,6) und der Betrieb groß — ab einem bestimmten
Monat übersteigt der Betrieb den einmaligen Verkauf (`bestandTraegt`).

Sichtbar wird das an der Startauswahl: jede Projektart-Karte trägt den **Namen
ihres Geschäfts**, und der Schritt „Art" der Startkette nennt ihn als eigene
Zeile. Geprüft von `test/unit/geschaeftsmodell_test.dart`.

## 15 Die Kampagne als Lehrplan (MEC-04)

Die Kampagne war ein **Weg** (Sterne schalten die nächste Stufe frei), die
Lernziele waren ein **Katalog** (14 Ziele, jedes an echte Mechaniken gebunden).
Es fehlte die Verbindung: *warum* steht „Wachstum" hinter „Erstes Produkt", und
*was* lernt man dort? `lib/core/lehrplan.dart` macht den Weg zum Lehrplan —
rein und deterministisch (SIM-01), **ohne eine bestehende Zahl zu ändern**.

Jede Station trägt die Mechaniken, die sie ins Spiel bringt
(`stationMechaniken`, eine Zuordnung Szenario → Mechanik mit Begründung am
Szenario). Die Lernziele folgen daraus über `LernzielKatalog.fuerMechanik` —
es entsteht **kein zweites Modell**: die Stationen sind dieselben
`Szenario`-Objekte aus dem Katalog, der Fortschritt kommt aus demselben
`Rekordbuch` wie die Kampagnen-Karte.

| Stufe | Szenario | Schwerpunkt | Lernziele (neu fett) |
| --- | --- | --- | --- |
| 1 | Erstes Produkt | Festpreis-Vertrag, Sprint, Team | **LZ-02, LZ-04, LZ-07** |
| 2 | Wachstum | Liquidität, Finanzierung, Kapazität | **LZ-01, LZ-03, LZ-06, LZ-10** |
| 3 | Die Maschine | Investition, Kostenrechnung, Tech-Debt | **LZ-05, LZ-08, LZ-09, LZ-14** |
| 4 | Die Anlage | Bestand, Reputation, Aufbau-Kalkulation | **LZ-12** |
| 5 | Zulassung | Hürden, Qualität, Nachbesprechung | **LZ-11, LZ-13** |

Der Lehrplan ist **vollständig**, wenn die Stationen zusammen **alle** Lernziele
abdecken (`unabgedeckt` leer) — nichts wird versprochen, was nirgends erfahrbar
ist. Jede Stufe bringt mindestens ein **neues** Ziel (`neueZiele`), der Weg
**baut auf** (die Projektlänge schrumpft nie). `naechsteLektion(rekorde)` nennt
das erste Ziel der nächsten offenen, noch nicht gemeisterten Station — die
ehrliche Antwort auf „was kommt als Nächstes?".

Sichtbar an der Kampagnen-Karte: der Kopf nennt „Lehrplan: x von y
Lernzielen", jede **offene** Stufe trägt ihre erste Lektion als Zeile
„Lernziel: …" (verschlossene bleiben ruhig). Geprüft von
`test/unit/lehrplan_test.dart` und `test/widget/kampagne_skin_test.dart`.

## 16 Erst vorhersagen, dann sehen (LRN-03)

Das Spiel zeigte bisher nur **Ergebnisse**: die Hürde war leicht oder schwer,
die Lieferung reichte oder nicht. Der Spieler erfuhr es — ohne je **falsch
gelegen** zu haben. Genau das Falschliegen ist aber der Lernmoment
(„predict–observe–explain": wer vorher eine eigene Erwartung formuliert,
merkt sich die Abweichung). `lib/core/vorhersage.dart` baut deshalb die Frage,
die man sich **vor** der Auflösung stellen soll — aus Rechnungen, die das
Spiel ohnehin schon macht. Es gibt **keine zweite Wahrheit**: die richtige
Antwort ist das Ergebnis des bestehenden Modells.

| Frage | richtig ist … | Beleg (woraus es folgt) |
| --- | --- | --- |
| „Wie hart trifft dich diese Hürde?" | die Schwere der Hürde (Leicht/Mittel/Schwer) | `HuerdenGenerator` legt die Schwere am Tag fest, `Huerde.faktor` (1,0/1,8/3,0) skaliert jede Folge |
| „Reicht die Kapazität für alle *n* Story Points?" | Ja, wenn geliefert ≥ geplant | Lieferung = Kapazität × Arbeitstage (kein Zufall) |
| „Liegt der wahre Aufwand in der Schätzung (p ± r)?" | Ja, wenn wahr ∈ [p−r, p+r] | das Intervall kommt aus der Regression (`Schaetzung.range`) |

Jede Frage trägt neben der **Auflösung** („Geliefert wurden 18 von 21 P (−3 P)")
den **Beleg** — die Vorhersage wird also nicht nur quittiert, sondern erklärt.
`VorhersageBilanz` sammelt die Antworten und rechnet die **Trefferquote**:
dieselbe Frage (stabile `id` aus Tag/Art bzw. den Zahlen) zählt nur **einmal**,
und ohne Antworten ist die Quote 0, nicht 1 („nichts vorhergesagt" ist keine
Leistung). Unter 50 % mahnt die Rückmeldung den Beleg an.

An der Lernschicht hängt die Frage über `vorhersageFuerHuerde` in
`lernziele.dart`: sie bindet die Frage an die Lernziele der Hürden-Art
(`fuerHuerde(art)`), denn eine Vorhersage ohne Lernziel wäre ein Quiz ohne
Lehre. Rein und deterministisch (SIM-01); geprüft von
`test/unit/vorhersage_test.dart`.

## 17 Wissenscheck aus dem Spielverlauf (LRN-05)

Am Ende jeder Partie steht der Abschluss-Report. Gelesen wird er — oder
auch nicht. LRN-05 verlangt deshalb einen **Wissenscheck**, der nicht aus
einem generischen Fragenkatalog kommt, sondern aus **dem Spielverlauf der
gerade beendeten Partie**. `lib/core/wissenscheck.dart` baut ihn aus den
Zahlen des Reports (also aus demselben Hauptbuch): es gibt **keine zweite
Wahrheit**, die richtige Antwort *ist* die Rechnung des Spiels.

| Frage | richtig ist … | Beleg (woraus es folgt) | Lernziel |
| --- | --- | --- | --- |
| „Umsatz X, Aufwand Y — was stand unter dem Strich?" | Ergebnis = Umsatz − Aufwand | beide Zahlen aus dem Hauptbuch; der Firmenwert ist *kein* Kontostand | **LZ-14** |
| „Hat dein Umsatz den Aufwand gedeckt?" | Ja genau dann, wenn Umsatz ≥ Aufwand | Deckungsgrad = Umsatz / Aufwand, 100 % ist die Break-even-Marke | **LZ-09** |
| „Wie viele Arbeitstage hat dich die Hürden gekostet?" | `Firma.verloreneTage` | die Zahl der Hürden ist eine *andere* Größe: ein Ereignis ist kein Tag | **LZ-13** |
| „Wie hoch war dein Eigenkapital?" | Eigenkapital = Aktiva − Verbindlichkeiten | Schulden und Rückstellungen sind **Fremdkapital**, die Kasse ist Aktivseite | **LZ-06** |

Die **Ablenkungen sind die echten Zahlen der Partie** (Umsatz, Aufwand,
Schulden, Anzahl der Hürden, Verzug) — wer Umsatz für Ergebnis hält oder
Schulden für Eigenkapital, tippt genau darauf. Die Optionen werden
**aufsteigend** sortiert (deterministisch, die richtige Antwort steht nicht
immer oben) und **gleiche Werte fallen zusammen**.

Der Check **behauptet nichts, was die Zahlen nicht hergeben**: laesst sich
eine Frage nicht eindeutig stellen (weniger als zwei unterscheidbare
Optionen, fehlende Firmenakte), **faellt sie weg** statt zu raten. Jede
Frage nennt ausserdem die **Leitfrage** des Lernziels (`LernzielKatalog`,
LRN-01) — ein Quiz ohne Lehre wäre kein Wissenscheck.

`WissenscheckErgebnis` sammelt die Antworten: jede Frage zählt **einmal**,
ohne Antworten ist die Quote 0 (nichts geantwortet ist keine Leistung).
`offeneLernziele` nennt die Ziele mit mindestens einer falschen Antwort —
das ist die Anknüpfung für **LRN-06** (Fehlvorstellungen gezielt auflösen).
Der Report liefert den Check selbst über `AbschlussReport.wissenscheck`.
Rein und deterministisch (SIM-01); geprüft von `test/unit/wissenscheck_test.dart`.

## 18 Fehlvorstellungen gezielt auflösen (LRN-06)

Der Wissenscheck (LRN-05) nennt am Ende die offenen Lernziele. LRN-06 macht
daraus eine **gezielte Korrektur**: nicht „LZ-14 offen", sondern „du hältst
den Umsatz für das Ergebnis". Möglich ist das, weil die **Ablenkungen** des
Checks die nahen Verwechslungen *sind* — jede falsche Option trägt deshalb in
`WissensFrage.fehlschluss` die Kennung ihrer Fehlvorstellung. Wer den Umsatz
tippt, hat den Umsatz für das Ergebnis gehalten; die getippte Option verrät
den Denkfehler, es wird nichts geraten.

| Fehlvorstellung | verwechselt | richtig ist … | Lernziel |
| --- | --- | --- | --- |
| `umsatz-fuer-ergebnis` | Ergebnis ↔ Umsatz | Ergebnis = Umsatz − Aufwand | LZ-14 |
| `aufwand-fuer-ergebnis` | Ergebnis ↔ Aufwand | Ergebnis = Umsatz − Aufwand | LZ-14 |
| `firmenwert-fuer-ergebnis` | Ergebnis ↔ Firmenwert | der Firmenwert ist eine Bewertung, kein Konto | LZ-14 |
| `deckung-verneint` | Deckung ↔ großer Abstand | gedeckt ab 100 % Deckungsgrad | LZ-09 |
| `deckung-behauptet` | Deckung ↔ Umsatzhöhe | das Verhältnis entscheidet, nicht die Höhe | LZ-09 |
| `huerdenzahl-fuer-tage` | Hürden ↔ verlorene Tage | ein Ereignis ist kein Tag | LZ-13 |
| `verzug-fuer-huerdentage` | Verzug ↔ Hürdenzeit | Verzug = Ist − Plan | LZ-13 |
| `dauer-fuer-huerdentage` | Projektdauer ↔ Hürdenzeit | die Dauer ist das Ganze | LZ-13 |
| `schulden-fuer-eigenkapital` | Eigenkapital ↔ Schulden | Schulden sind Fremdkapital | LZ-06 |
| `rueckstellungen-fuer-eigenkapital` | Eigenkapital ↔ Rückstellungen | Rückstellungen sind Fremdkapital | LZ-06 |
| `kasse-fuer-eigenkapital` | Eigenkapital ↔ Kasse | die Kasse ist ein Aktivum | LZ-06 |

`lib/core/fehlvorstellung.dart` hält den Katalog samt **Annahme** (dem falschen
Glauben), **Korrektur**, **Merkregel** und **Gegenmaßnahme**;
`loeseFehlvorstellungenAuf(...)` verbindet die getippten Antworten mit ihren
Korrekturen. Jede Fehlvorstellung ist an ein Lernziel gebunden, und eine
Ablenkung **ohne** Kennung wird nicht diagnostiziert — die Korrektur bleibt
dann beim Beleg der Frage (lieber der Beleg als eine Erfindung). Der
Wissenscheck merkt sich dafür die getippte Option (`WissenscheckErgebnis.
gewaehlteAntwort`), und der Abschluss-Report reicht die Auflösung über
`AbschlussReport.lernkorrekturen(ergebnis)` durch. Rein und deterministisch
(SIM-01); geprüft von `test/unit/fehlvorstellung_test.dart`.

## 19 Hilfen, die mit dem Können abnehmen (LRN-07)

Ein Lernspiel muss am Anfang erklären und darf es später nicht mehr tun: eine
Hilfe, die immer stehen bleibt, wird zur Tapete und wird nicht mehr gelesen.
**Scaffolding** heisst in der Didaktik genau das — eine Lernhilfe, die
**abgebaut** wird, sobald der Lernende zeigt, dass er es kann.

Das Können wird **gemessen**, nicht erfragt: es kommt aus dem, was der Spieler
im Spiel wirklich getippt hat — der `VorhersageBilanz` (LRN-03) und dem
`WissenscheckErgebnis` (LRN-05). Beide Quellen zählen dieselbe Sache
(Antworten und Treffer) und werden deshalb **addiert**, nicht gemittelt
(`Koennen.ausQuellen`). Ohne Antworten ist die Quote **0, nicht 1** —
„nichts geantwortet" ist kein Beweis für Können und schaltet nichts ab.

| gemessenes Können | Stufe | Tipps | Rahmung | Beleg |
| --- | --- | --- | --- | --- |
| unter 3 Antworten | Ausführlich | ✓ | ✓ | ✓ |
| Quote unter 50 % | Ausführlich | ✓ | ✓ | ✓ |
| Quote ab 50 % | Knapp | – | – | ✓ |
| Quote ab 80 % | Ohne Hilfen | – | – | – |

Der Abbau folgt der Reihenfolge, in der eine gute Lehrkraft Hilfe abbaut —
zuerst das Geländer, zuletzt die Sache selbst:

1. die **Tipps** (die ungefragt daherkommen und den Spieler führen sollen),
2. die **Rahmung** (was/wie/warum wird zur Kurzfassung),
3. der **Beleg** (Formel und Herleitung).

Die **Nachschlage-Hilfe bleibt immer erreichbar**: Glossar und Kennzahl-Tap
sind kein Scaffolding, sondern ein Nachschlagewerk. `Hilfestufe.aus` nimmt die
*vorgeführte* Hilfe weg, nicht die Möglichkeit, selbst nachzusehen. Die Rampe
ist ausserdem **keine Einbahnstraße**: wer wieder daneben liegt, bekommt die
Hilfe zurück — Fehler sollen erklären, nicht bestrafen.

`lib/core/hilfestufe.dart` hält `Hilfestufe`, `HilfeUmfang`, `Koennen` und
`HilfeRegler` (mit den benannten Schwellen `mindestAntworten`, `solideQuote`,
`sichereQuote`). `HilfeRegler.hinweisFuer(...)` nennt dem Spieler **immer die
Messung** — die Hilfe verschwindet nicht kommentarlos. Rein und
deterministisch (SIM-01); geprüft von `test/unit/hilfestufe_test.dart`.

## 20 Lerneffekt messen (LRN-12)

Ein Lernspiel **behauptet** zu lehren. Ob es das tut, ist keine
Geschmacksfrage, sondern messbar: man fragt **vor** dem Spiel (Vortest) und
**nach** dem Spiel (Nachtest) dieselben Lernziele ab und vergleicht. Der
Zuwachs je Lernziel **ist** der Lerneffekt — und genau das ist das Gate der
Phase 3: „Vor- und Nachtest mit fünf Lernenden zeigt Zuwachs je Lernziel."

**Keine zweite Wahrheit:** die Messung erfindet keinen Test. Sie nimmt die
Antworten, die das Spiel ohnehin sammelt (`WissenscheckErgebnis`, LRN-05), und
rechnet je Lernziel die Trefferquote aus (`LernzielBilanz`: gestellte Fragen
und Treffer). Vorher und Nachher werden **verglichen**, nicht bewertet. Damit
die Ziele vergleichbar sind, müssen Vortest und Nachtest dieselben Lernziele
prüfen — die Fragen dürfen andere sein, die Ziele nicht.

**Eine Antwort zählt einmal** (wie in LRN-05): der Zuwachs kann nicht durch
Nachtippen schöner werden — sonst wäre die Messung wertlos.

**Unbeantwortet ist nicht gewusst:** wer eine Frage gar nicht beantwortet, hat
die Quote **0, nicht 1**. Aus Schweigen entsteht kein Fortschritt; ein Zuwachs
verlangt einen echten Treffer im Nachtest. Ein Lernziel, das nur der Nachtest
prüft, hat im Vortest die Quote 0 — es wird **keine** Vorwissens-Zahl
erfunden.

| Grösse | Bedeutung |
| --- | --- |
| `Lernzuwachs.zuwachs` | Nachtest-Quote − Vortest-Quote (positiv = dazugelernt) |
| `istFortschritt` | Zuwachs > Toleranz (`LerneffektRegler.gleichheitsToleranz`) |
| `istRueckschritt` | Zuwachs < −Toleranz (wird benannt, nicht verschwiegen) |
| `Lerneffekt.mittlererZuwachs` | Mittel über die gemessenen Lernziele (0 ohne Messung) |

**Die Gruppe ist das Gate:** der Lerneffekt **einer** Person ist eine
Anekdote. `Lerngruppe` mittelt je Lernziel über die Lernenden, die es
bearbeitet haben; sie ist aussagekräftig ab `LerneffektRegler.mindestLernende`
(5), und `gateErfuellt` verlangt Zuwachs in **jedem** gemessenen Lernziel —
ein einzelnes Ziel ohne Zuwachs lässt das Gate fallen. Ein Ziel, das niemand
bearbeitet hat, taucht nicht auf: es wird nichts behauptet, was nicht gemessen
wurde.

`lib/core/lerneffekt.dart` hält `LerneffektRegler`, `LernzielBilanz`
(erweitert `wissenscheck.dart`), `Lernzuwachs`, `Lerneffekt` und `Lerngruppe`;
der Abschluss-Report reicht die Messung über `AbschlussReport.lerneffekt`
durch. Rein und deterministisch (SIM-01) — dieselben Antworten ergeben
denselben Lerneffekt; geprüft von `test/unit/lerneffekt_test.dart`.

## 21 Geldfluss als Bild (DAR-03)

Der Kapitalfluss (Abschnitt zu DAR-02) steht in der Firmenakte als
Zahlenblock. Daneben — und aus denselben Buchungen — zeichnet das Spiel den
Fluss als **Bild**: links was hereinkommt, rechts was hinausgeht, dazwischen
der Saldo.

| Grösse | Formel | Begründung |
| --- | --- | --- |
| **Zuflüsse** | `akte.einzahlungen` (kassenwirksam, positiv) nach Gruppe | Woher das Geld kommt. |
| **Abflüsse** | `akte.auszahlungen` (kassenwirksam, negativ) nach Gruppe | Wohin das Geld geht. |
| **Saldo** | Σ Zuflüsse − Σ Abflüsse | Was unter dem Strich bleibt oder fehlt. |
| **Kasse** | Endstand `akte.kasse`; Start = Endstand − Saldo | Der Weg der Kasse von … bis. |
| **Anteil** | `betrag ÷ skala`, `skala = max(Σ Zu, Σ Ab, 1)` | Die Balkenlänge im Bild. |

Regeln:

1. **Der Fluss folgt der KASSE, nicht dem Erfolg.** Er ist die
   kassenwirksame Seite des Hauptbuchs. Ein Darlehen (Geld ohne Erfolg,
   OEK-06) steht deshalb **im** Bild, obwohl es kein Ertrag ist; eine
   Abschreibung (Aufwand ohne Geld, OEK-10) steht **nicht** darin, obwohl
   sie im Erfolg steht. Genau dieser Unterschied ist die Lektion.
2. **Kein zweites Wissen.** `Geldfluss.aus` liest die Ein-/Auszahlungen der
   Firmenakte — es gibt keine eigene Buchungsquelle. Der Saldo ist per
   Konstruktion die Veränderung der Kasse, der Endstand kommt aus der Kasse
   selbst.
3. **Deterministisch (SIM-01).** Feste Sortierung (Betrag absteigend, bei
   Gleichstand Gruppenname) — zweimal dieselbe Partie, zweimal dasselbe
   Bild. Kein Zufall, kein `DateTime.now()`.
4. **Ohne Farbe lesbar.** Jeder Balken trägt seine Gruppe und seinen Betrag
   als Text; der Leerzustand („Noch kein Geldfluss") ist ehrlich statt leer
   geraten; die Vorlesehilfe bekommt den ganzen Satz
   (`Geldfluss.beschreibung`).

`lib/core/geldfluss.dart` hält die Rechnung (`Geldfluss`, `GeldflussPosten`);
`lib/render/geldfluss_bild.dart` zeichnet sie (`GeldflussBild`, reines
`CustomPaint` ohne Chart-Paket) und ist in die Firmenakte eingebunden.
Geprüft von `test/unit/geldfluss_test.dart` und
`test/widget/geldfluss_bild_test.dart`.

## 22 Lern-Gate im CI (TEC-05)

Die Lernschicht ist gebaut und einzeln geprüft (Abschnitte 15–21). Das
Review verlangt aber mehr als Tests: die Zusage des **Phase-3-Gates**
(„Vor- und Nachtest mit fünf Lernenden zeigt Zuwachs je Lernziel") muss
**automatisch** gelten. Bis TEC-05 stand sie nur im Dokument.

Das Lern-Gate ist deshalb ein eigener **Prüfstand** und ein eigener
CI-Job — kein Spielcode: eine Partie hat EINEN Spieler, das Urteil ist eine
Aussage über eine **Kohorte**.

| Grösse | Herkunft | Begründung |
| --- | --- | --- |
| **Fragen der Partie** | `AbschlussReport.wissenscheck` (LRN-05) | Gefragt ist nur, was die Partie selbst gerechnet hat. |
| **Vortest** | getippte Option je Frage-Kennung | Das Vorwissen, das die Lektion abbauen soll. |
| **Nachtest** | getippte Option je Frage-Kennung | Was nach dem Spiel steht. |
| **Zuwachs je Ziel** | `Lerneffekt` (LRN-12) | Nachtest − Vortest, je Lernziel. |
| **Urteil** | `Lerngruppe.gateErfuellt` **plus Abdeckung** | Zuwachs in jedem gemessenen Ziel UND jedes geforderte Ziel gemessen. |

Regeln:

1. **Keine zweite Wahrheit.** Das Urteil wird nicht neu gerechnet: es ist
   `Lerngruppe.gateErfuellt` (LRN-12). Das Gate ergänzt nur zwei Lücken, die
   das Mittel allein offen lässt (siehe 2. und 3.). Die Lernenden werden
   durch dieselben `WissenscheckErgebnis`-Regeln gemessen wie im Spiel
   (jede Frage zählt einmal, ohne Antwort ist die Quote 0).
2. **Abdeckung statt Mittel.** `Lerngruppe` zählt nur, was beantwortet
   wurde. Wer die schweren Ziele überspringt, hätte sonst ein schöneres
   Mittel. Deshalb verlangt das Gate: **jedes** von der Partie geforderte
   Lernziel ist auch gemessen (`fehlendeLernziele` leer).
3. **Fremdes zählt nicht.** Eine Antwort zu einer Kennung, die diese Partie
   gar nicht gestellt hat, fällt weg — es wird keine Frage erfunden. Eine
   ungültige Options-Nummer ist keine Antwort.
4. **Es kann fallen.** Ein Gate, das nie fällt, ist keines: ein
   übersprungenes Ziel, eine stehen gebliebene Fehlvorstellung oder weniger
   als fünf Lernende lassen es durchfallen. Der Bericht nennt jeden Grund.
5. **Deterministisch (SIM-01).** Reine Werte, kein Zufall, kein
   `DateTime.now()`: dieselben Antworten, dasselbe Urteil.

Der Prüfstand steht in `tool/lern_gate.dart` (`LernGate.pruefe`,
`LernGateBefund`, `LernGateRegler`), die Messung auf einer **gespielten**
Partie in `tool/lern_gate_check.dart`, das Urteil als Test in
`test/business/lern_gate_test.dart`. Der CI-Job `lern`
(`.github/workflows/test-matrix.yml`, Ebene 7) fährt beides und ist Teil des
Gesamtlaufs.

## 23 Kalibrierung (OEK-14 + Guards)

Der Balancing-Pass vom 2026-10-02 hielt drei Kennzahlen in Zielbändern
(Abschnitt 4, Guard `test/business/b9_balancing_test.dart`). Nach dem
Modell-Umbau (Wellen 2–38) war das Spiel **zu spendabel**: die gemessene
Insolvenzquote fiel auf **2,0 %** (Zielband 15–25 %), jede Ausgangslage war
zu gewinnen.

**Erst messen, dann justieren.** Das Werkzeug
`tool/messung_kalibrierung.dart` fährt dieselben 1008 Läufe wie der Guard
(dieselben Seeds, dieselbe Engine) und weist je Kandidat BEIDE Bänder aus:

| `tagesFixkosten` | Insolvenz gesamt | Sieg gutes Spiel | B10-Spanne | Knapp-Szenario |
| --- | --- | --- | --- | --- |
| 460 (IST) | 2,0 % | 44,8 % | 49,4 % | 5,6 % |
| 700 | 8,5 % | 41,7 % | 49,4 % | 43,3 % |
| 820 (gewählt) | **16,3 %** | **38,5 %** | 48,9 % | 68,3 % |
| 900 | 19,8 % | 36,9 % | 48,3 % | 81,1 % |
| 1.254 (echte Besetzung) | 58,0 % | 17,5 % | 10,0 % | 98,9 % |

Der letzte Wert ist der Grund, warum der Rückfallblock **nicht** die volle
Besetzung abbildet: mit ihr wäre der Guard-Pfad strukturell tot. 820 €/Tag
trifft beide Bänder (Insolvenz 15–25 %, Sieg gutes Spiel 30–40 % im Umkreis),
hält B10 in seiner 50-%-Spanne und lässt b12 (Team/KI-Achsen) unberührt —
dort wird nur die Team-/KI-Seite gemessen, nicht der Rückfallblock.

Bewusst NICHT angefasst: die Insolvenzgrenze (`Eigenkapital ≤ 0`), der
Zinssatz und die Erlösformeln. Justiert wurde allein die tägliche
Kostenbasis — die ehrliche Antwort auf „zu spendabel".

## 24 Kalibrierung START-01 (Review 7, Spielspass)

Der Review-7-Rundgang legte die Schieflage offen: eine passive Firma geht an
Tag 18 pleite, mit Sprint-Planung sogar an Tag 9 — und die Siegbedingung
(Kapital ≥ 32.000 €) war mit dem realen Einnahmestrom **strukturell
unerreichbar**. Die headless 1:1-Simulation der echten Spielschleife
(`tool/simulation_review7.dart`) mass über 90 Tage:

- Der Signalstrom liefert nur ~450 €/Tag (62 Merges + 12 Releases ≈ 14.100 €),
  aber das Team kostet 960–1.264 €/Tag — Einnahme ≈ ein Drittel der Kosten.
- **Planen erzeugte keinen Umsatz.** Das Review buchte nur Kosten und Strafen;
  Merges kamen allein aus dem Signalstrom, unabhängig vom Sprint-Plan.
- Folge: 100 % Insolvenz, 0 % Sieg in allen drei Spielerprofilen.

**Zwei Hebel (Empfehlung 1 + 3):**

1. **Planung an Umsatz koppeln** (`PlanungsKosten.euroProAbgenommenemPunkt =
   220.0`, `lib/core/planung.dart`): Das Sprint-Review bucht jetzt eine
   Abnahme-Buchung je fertigem Story Point. Der Satz liegt knapp über dem
   Festpreis je Punkt (20.727 € / 95 P ≈ 218 €) — der Kunde zahlt für
   **Lieferung**, nicht für Arbeit. Ein planender Spieler ist damit nicht mehr
   schlechter dran als ein passiver.
2. **Sieg-Schwelle kalibrieren** (`lib/core/progression.dart`): `zielKapital`
   32.000 → 20.000 €, `zielQualitaet` 62 → 58, `zielBugs` 2 → 4. Die
   Fortschrittsnormen in `lib/core/dynamik.dart` folgen (20.000 / 58 / 4).
   32.000 € waren für ein 90-Tage-Software-Projekt mit 10.000 € Start
   unrealistisch hoch.

Die Business-Gates wurden nachkalibriert: `b9` (Siegquote-Band 30–40 % →
40–70 %, Grenzen 25/50 → 35/70) und `b10` (Sieg-Ziel 35 % → 65 %). Die
Insolvenzgrenze, der Zinssatz und die übrigen Erlösformeln bleiben unberührt.

**Nebenbefund (SD-08).** Die Rettung „Scope kürzen" bucht den freigesetzten
Projektpuffer (`_scopePuffer`) als Buchung. Seit Welle 2 ist `LedgerArt.verzug`
ein reiner Hinweis — der Puffer erreichte die Kasse damit nie, und die Zusage
„nach der Rettung mindestens 5 Tage zahlungsfähig" war gebrochen. Die Rettung
ist eine Spieler-**Entscheidung** mit Geldfolge und bucht jetzt als
`LedgerArt.entscheidung` (Kasse UND Erfolg): der Puffer ist echtes Geld, und
die Bilanz bleibt ausgeglichen, weil Aktiva und Passiva im gleichen Schritt
wachsen.
