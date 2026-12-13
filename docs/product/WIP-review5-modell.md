# WIP — Review 5: Vom Scrum-Spiel zum Wirtschaftssimulator

**Quelle:** „Commit & Co. Review 5" (13.10.2026, Code-Stand `9ae69dc`).
**Umfang:** 49 Anforderungen, 0/49 erledigt (19 Muss, 25 Soll, 5 Kann).

## Ist-Befund (am Code verifiziert)

| Befund | Beleg (geprüft) |
| --- | --- |
| Geld aus Wochen-Skript | `lib/spiel/demo_signale.dart:97` (Release jeden 7. Tag), `lib/core/economy.dart:1151` (Launch-Bonus) |
| Personalkosten pauschal 460 €/Tag, bis 30 % Ruf-Rabatt | `economy.dart:271-272` |
| Tech-Debt als Kredit mit Zins | `economy.dart:1162`, `:807` |
| Ein Kapitalwert = Kasse UND Ergebnis | `economy.dart:619` (`insolvent = Kapital − Tech-Debt ≤ 0`) |
| Firmenwert = Eigenkapital + Ruf×400 + Qualität×250 | `economy.dart:626` |
| Vertrag/Kunde/Team/Kapazität/Zulassung nicht angeschlossen | `test/unit/architektur_erreichbarkeit_test.dart` `_ausnahmen` |
| spiel_shell.dart 3.576 Zeilen | `wc -l` bestätigt |
| Changelog endet 0.2.0 | `CHANGELOG.md`, `pubspec.yaml:0.2.0+4` |
| 5 Kennzahl-Erklärungen | `lib/render/kennzahl_info.dart` (5 Einträge) |

## Entscheidungen (Review lässt sie offen → getroffen)

1. **Reihenfolge:** Zuerst risikofreie Grundlagen (LRN-01, TEC-02, TEC-04),
   dann das Modell (OEK-01…OEK-14, MEC-01), dann die Anbindung.
2. **Zieltoleranzen sind Leitplanken:** b9/b10/b12 dürfen nicht brechen.
   Umbau der Einnahmen wird gegen die bestehenden Monte-Carlo-Gates geprüft.
3. **Spielstand:** Schemaversion 2 **mit Migration** (TEC-03) — laufende
   Partien dürfen nicht brechen.
4. **Version:** 0.3.0; Changelog für Wellen 1–12 nachgetragen (TEC-04).
5. **Wellenweise Abarbeitung** mit Gate-Prüfung nach jeder Welle, wie AAA 1–12.

## Welle 1 (Review 5) — Fundament ohne Modellrisiko

- **LRN-01** `docs/lernen/lernziele.md` (~14 Lernziele, je Mechanik+Situation+
  Kennzahl+Prüffrage) + Test, der Verknüpfung erzwingt.
- **TEC-02** `docs/oekonomie/modell.md` (Formeln, Parameter, Quellen;
  Abschnitt je `LedgerArt`).
- **TEC-04** CHANGELOG für Wellen 1–12, Version 0.3.0, `docs/product/issues-review5.md`.

**Gate Welle 1:** analyze sauber; neuer Lernziel-Test grün; Versionstest 0.3.0 grün;
bestehende Tests unverändert grün.
