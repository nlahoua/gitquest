# Commit & Co. — Review 15: Spielspaß-, Game-Feel- & Pacing-Ausbau

## 1. Analyse der sechs Spielspaß-Hebel

Nach der visuellen Neugestaltung auf das Obsidian-Telemetry-Cockpit zeigte eine gezielte Spielspaß-Prüfung sechs Stellen, an denen vorhandene Mechaniken noch spürbar an Zugkraft gewinnen konnten:

1. **Entkoppelte Effekt-Primitive**: `PartikelRegen` (`lib/ui/effekte/partikel.dart`) und `KameraEffekt` (`lib/ui/effekte/kamera.dart`) waren bisher fast nur in der Abschlusszeremonie aktiv; `spiel_shell.dart` hielt sie lediglich über `unused_import` im Reachability-Graph.
2. **Unsichtbares Momentum & Rivalen-Rennen**: `Rivale` und `Bestenliste` aus `lib/core/spiel_dynamik.dart` sowie grüne CI-Serien wirkten bisher nicht als direktes Live-Signal im Büro-Cockpit.
3. **Leere Zwischentage ohne Vorfreude**: Ruhige Tage zwischen Ereignissen zeigten im Büro nur den Fallback ohne Meilenstein-Countdown oder gefilterte Chronik-Highlights.
4. **Zwei-Klick-Reibung beim Vorspulen**: Das Springen zum nächsten Ereignis erforderte stets zwei Klicks (`Zeit & Tempo` → `Bis Ereignis`); Desktop- und Web-Nutzern fehlten Tastenkürzel.
5. **Gedämpftes Rätsel-Feedback**: Gelöste Code-Review-Rätsel zahlten zwar ihren Bonus ins Hauptbuch ein, zeigten die Prämie in `_aufloesung()` aber nicht als eigenes Belohnungs-Badge.
6. **Web-Transparenz im Rollenkarten-Modal**: `_RollenKarteDialog` (`AlertDialog` mit M3-Surface-Handling) ließ auf Flutter Web Text aus dem Hintergrund durchscheinen.

## 2. Umgesetzte Verbesserungen

### Core-Schicht (reines Dart, ohne Flutter)
- **`lib/core/spiel_spass.dart`**: `SpielMomentumRechner.berechne(firma, tag: ...)` leitet deterministisch `MomentumStufe` (`unterDruck`, `stabil`, `lauf`, `hochphase`), CI-Grün-Serie, Qualitäts-/Termin-Multiplikator (`×1`–`×4`), Rivalen-Platzierung über `Bestenliste.vergleiche(...)`, nächsten Sprint-/Review-/Release-Meilenstein sowie bis zu 3 nicht-triviale Chronik-Highlights (`LedgerArt` ohne Fixkosten/Miete/Personal-Rauschen) ab.
- **Unveränderte Engine-Invarianten**: `EconomyEngine`, Preise, Hürdenwahrscheinlichkeiten und Bilanzregeln bleiben unberührt.

### Cockpit, Feedback & Game-Feel (`lib/render/` & `lib/spiel/`)
- **`MomentumStreifen`** (`lib/render/spiel_spass_widgets.dart`): Kompaktes Telemetry-Band im Rollen-Dashboard mit Stufe/Multiplikator, CI-Serie, Rivalen-Abstand und Meilenstein-Vorschau (ohne eigene Tipp-Elemente zur Wahrung von `DSH-06 <= 12`).
- **`HeuteKarte` mit Vorfreude & Chronik** (`lib/spiel/heute_karte.dart`): Zeigt an ruhigen Tagen bis zu 2 echte Ereignis-Highlights sowie den `Nächster Takt`-Countdown-Chip.
- **Einmalige Effekt-Impulse** (`SpielEffektSchicht` & `KrisenWackelRahmen`):
  - Münzregen (`PartikelArt.muenzen`) bei richtig gelösten Code-Review-Rätseln.
  - Konfetti (`PartikelArt.konfetti`) bei abgeschlossener Sprint-Planung, Release-Abschluss über Git-Flow und neuen Auszeichnungen.
  - Kurzer Kamera-Wackel-Impuls bei schweren Hürden (`HuerdenSchwere.schwer`), vollständig respektierend gegenüber `_animationenAn` und `bewegungReduzieren`.
- **1-Klick-Sprung & Tastatursteuerung**: Neue `Sprung`-Taste (`Key('weiter-bis-ereignis-direkt')`) direkt in `SpielShellFusszeile` sowie Desktop-/Web-Shortcuts (`Leertaste` = Weiter/Pause, `F` = Bis Ereignis, `1`–`5` = Bereichswechsel, sauber gesperrt während Overlays, Modals und Texteingaben).
- **Rätsel-Bonus-Badge**: Sichtbares `+Betrag Bonus`-Badge (`Key('raetsel-bonus-badge')`) direkt im Kopf der richtigen Rätsel-Auflösung.
- **Opakes Rollenkarten-Modal**: `_RollenKarteDialog` nutzt nun einen explizit opak gezeichneten `Container(color: Farben.flaeche1)` in `Dialog`.

## 3. Qualitätssicherung

- Headless-Unit-Tests in `test/unit/spiel_spass_test.dart` (6 Tests) sowie bestehende Architektur-, Token-, Dashboard-, Business-Balance-, Web-Build- und Live-Browser-Gates verifiziert.
