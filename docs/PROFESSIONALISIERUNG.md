# Professionalisierung — Splash, Menü, Icons

> Branch: `feature/professionalisierung-splash-menue`
> Ziel: Die App soll sich wie ein echtes Spiel anfühlen — eigener Start,
> echtes Menü, eigenes Icon/Branding. Kein Prototyp-Gefühl mehr.

## Ist-Zustand (gemessen, 2026-10-09, main @ 604bfbf)

| Bereich | Heute | Lücke |
|---|---|---|
| Splash | Nur weißer Android-Launch (`launch_background.xml`, Flutter-Standard mit auskommentiertem Platzhalter) | Kein Marken-Splash, kein Logo, kein Übergang |
| App-Icon | Flutter-Default-Icons in allen 5 Dichten | Kein eigenes Icon/Branding |
| Assets | **Kein `assets/`-Ordner** | Keine Logos, keine Icons, keine Bilder |
| Menü | App springt direkt in `StartAuswahl`; Navigation verstreut (`Navigator.pop` an Ort und Stelle) | Kein echtes Hauptmenü, keine Settings-/Info-Ebene |
| Branding | Label „Commit & Co.", Titel im Code | Kein einheitliches Erscheinungsbild (Icon + Splash + Menü + Farbe) |

## Vorschlag — in 4 Paketen (P1 zuerst, P4 optional)

### P1 — Splash Screen mit Marke
- **Native Splash** (Android `launch_background` + `values-night`) mit dunklem
  Marken-Hintergrund und zentriertem Logo: App startet nicht mehr „weiß", sondern
  ab dem ersten Frame mit Marke.
- **Zweiter, animierter Splash in Flutter** (kurz, ~1,2 s): Logo mit dezentem
  Aufbau, dann Übergang ins Hauptmenü. Überbrückt die Engine-Startzeit sinnvoll.
- Optional `flutter_native_splash` (reines Dev-Tool, kein Runtime-Paket) — kein
  Chart-/UI-Paket, nur Asset-Generierung.

### P2 — Echtes Hauptmenü
- Neuer **`Hauptmenue`-Screen** als Einstieg (statt direkt in die Auswahl):
  - **Neues Spiel** → führt in die bestehende `StartAuswahl` (Kette bleibt)
  - **Spiel fortsetzen** → falls ein Spielstand existiert (Meta-Loop existiert
    bereits, siehe `spiel_dynamik.dart` Freischalt-Pfad)
  - **Einstellungen** (Tempo, Ton, Daten zurücksetzen)
  - **Über / Version** (Name, Version, kurzer Zweck)
  - **Freischaltungen** (bestehender Meta-Loop sichtbar machen)
- Einheitliche, große Menü-Kacheln mit Icons statt Textliste — das „Spiel"-Gefühl.

### P3 — Icon-Set und einheitliche Icons
- **App-Icon** in allen Dichten + adaptive Icons (Android) aus einer Vektor-/PNG-Quelle.
- **In-App-Icon-Sprache** vereinheitlichen: eine Icon-Familie für Menü, Kopfzeile
  (Kalender, Ziele, Team, Simulation, Einstellungen) und Karten.
- Markenfarbe als zentrale Konstante (heute Farben verstreut, z. B. `0xFF12141A`,
  `0xFF6FC3FF`, `0xFF7EE787`).

### P4 — Feinschliff (optional, später)
- Übergangs-Animationen zwischen Screens.
- Lade-Zustände mit Marken-Logo statt nackter Spinner.
- Sound/Haptik (siehe unten) — **nur mit separater Entscheidung**, weil Nutzer
  das häufig ablehnen.

## Harte Randbedingungen (Projektregeln)

- **Determinismus bleibt (SIM-01):** Splash/Menü dürfen keine Spielzahlen
  verändern. Kein `DateTime.now()` in der Spiellogik.
- **Keine Chart-/UI-Pakete** ohne ausdrückliche Entscheidung. Icons kommen aus
  Material (bereits im Projekt) oder eigenen Asset-Dateien.
- **Keine Golden-Neuerzeugung ohne bewusste UI-Änderung.** Ein neuer Start-Screen
  ändert den Einstieg — die betroffenen Goldens (Start-Auswahl) werden dann
  bewusst neu erzeugt, **nur diese**.
- **Alle Tests bleiben grün** (Unit 675, Widget 134, Golden 8), `lib/` + `test/`
  analyze-sauber.
- **Architekturtest:** jede Datei unter `lib/` muss von `lib/main.dart` aus
  erreichbar sein (ggf. Ausnahmen begründen).

## Offene Entscheidungen (brauchen deine Antwort)

1. **Name/Branding:** Bleibt es „Commit & Co."? (Label, Splash, Menü, Icon-Text)
2. **Icon-Motiv:** Vorschlag — eine Git-Branch-Gabelung, die zu einem
   aufsteigenden Balken (Wachstum) wird. Alternativ: Terminal-Prompt, Merge-Symbol.
3. **Startverhalten:** Soll „Spiel fortsetzen" automatisch gewählt werden, wenn
   ein Spielstand existiert (wie beim Resume-Feature), oder immer ins Menü?
4. **Umfang:** Reicht P1–P3, oder soll P4 gleich mit?

## Reihenfolge der Umsetzung

1. P1 Splash (kleinster sichtbarer Effekt, klar abgegrenzt)
2. P2 Hauptmenü (der Kern des „echten Spiels")
3. P3 Icons/Branding (baut auf P1/P2 auf, braucht das Markenmotiv)
4. P4 nur nach separater Entscheidung
