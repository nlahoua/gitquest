# Commit & Co. – Art Bible & Asset Pipeline (GFX-04)

Stand: Oktober 2026 · Gültig ab Review 9 · Status: Verbindliche Design-Spezifikation

---

## 1. Leitbild und visuelle Identität

Commit & Co. verbindet das agile IT-Projektmanagement mit einer immersiven, professionellen Spielwelt. Die grafische Gestaltung soll den Charme eines modernen Tech-Startups vermitteln: aufgeräumt, fokussiert, visuell ansprechend und ohne kindische Platzhalter.

### Kernprinzipien
1. **Aus einem Guss:** Alle Grafiken – vom Büro über Porträts bis zu Ereigniskarten – teilen dieselbe Farbpalette, denselben Detailgrad und dieselbe Lichtlogik.
2. **Klarheit vor Dekoration:** Grafiken transportieren Spielzustand (z. B. Belastung, Krise, CI-Status, Erfolg). Jedes visuelle Element hat eine funktionale Bedeutung.
3. **Plattformtreue & Unabhängigkeit:** Reines Dart/Flutter (`CustomPainter`), 0 externe Binärpakete in `pubspec.yaml`, vollständige Vektor-Skalierbarkeit (1×, 2×, 3×).

---

## 2. Perspektive & Projektion

### Isometrie (2:1)
- **Winkel:** Echte 2:1-Isometrie (Dimetrische Projektion).
- **Transformation:**
  $$\begin{aligned}
  x_{screen} &= (x_{iso} - y_{iso}) \cdot \cos(30^\circ) \\
  y_{screen} &= (x_{iso} + y_{iso}) \cdot \sin(30^\circ) - z_{iso}
  \end{aligned}$$
- **Kachelung:** Rauten im Seitenverhältnis 2 : 1 (Breite $W$, Höhe $W/2$).
- **Höhenachse:** Objekte ragen exakt orthogonal ($z$-Achse nach oben) empor.

### Linienführung & Konturen
- **Konturstärke:** Subtile 1,0 bis 1,5 dp Randlinien in dunkleren Schattentönen des Materials (`Marke.rahmenKarte` oder abgedunkelte Flächenfarbe).
- **Keine Comic-Outlines:** Keine harten schwarzen 3px-Konturen; Kanten entstehen primär durch Helligkeitsunterschiede der beleuchteten Flächen.
- **Ecken:** Leicht abgerundet (Radien 2–4 dp), um moderne Hardware und ergonomische Möbel darzustellen.

---

## 3. Licht & Farbpalette

### Lichtmodell
- **Lichtquelle:** Fixiert von oben-links-vorne (Azimut ca. −45°, Elevation 60°).
- **Flächenhelligkeiten:**
  - **Dachflächen / Oberseiten ($z$-Normal):** 100 % Helligkeit (Lichtfläche).
  - **Linke Seitenflächen ($x$-Normal):** 80–85 % Helligkeit (Halbschatten).
  - **Rechte Seitenflächen ($y$-Normal):** 60–70 % Helligkeit (Eigenschatten).
- **Schattenwurf:** Weiche elliptische Bodenschatten mit 15–20 % Alpha unter Möbeln und Figuren.

### Materialpalette (abgeleitet aus `lib/ui/tokens/farben.dart`)

| Material | Grundfarbe (Basis) | Licht (Oben) | Schatten (Rechts) | Verwendung |
|---|---|---|---|---|
| **Boden (Office)** | `#242938` (`kartenFlaeche`) | `#2A3042` | `#1B1F2A` | Teppich/Estrich-Kacheln |
| **Schreibtische** | `#2E3547` | `#374056` | `#222735` | Arbeitsplätze, Tische |
| **Server-Racks** | `#181C26` | `#202532` | `#12151D` | CI-Infrastruktur |
| **Hardware (Laptops)**| `#3A4358` | `#4A5570` | `#2A3042` | Monitore, MacBooks |
| **Pflanzen** | `#2E7D32` (Botanisch) | `#4CAF50` | `#1B5E20` | Bürobegrünung |
| **Akzent / Glas** | `#6FC3FF` (`akzent`) | `#9BD4FF` | `#4A9ECC` | Trennwände, Bildschirme |
| **Gefahr / Krise** | `#E53935` (`gefahr`) | `#EF5350` | `#C62828` | Alarm-Lampen, Server-Fehler |
| **Erfolg / Live** | `#43A047` (`erfolg`) | `#66BB6A` | `#2E7D32` | CI grün, Kaffeetassen |

---

## 4. Figuren & Charakter-Design (GFX-06)

Figuren treten im Spiel an zwei Stellen auf:
1. **Als Ganzkörper-Figur** in der isometrischen Büro-Szene (`buero_szene_iso.dart`).
2. **Als Porträt** in Teamansichten, Code-Review, Kaffeepause und Dialogen (`portraet.dart`).

### Proportionen (Chibi / Stylized)
- **Gesamthöhe:** Ca. 38–44 dp in der isometrischen Szene (entspricht ca. 2,5 Kopfhöhen).
- **Kopf:** Runde Grundform, stilisierte Haartrachten, ausdrucksstarke Augen (keine einfachen Punkte, sondern definierte Pupillen/Brauen).
- **Kleidung:** Rollenspezifisch (Hoodie, T-Shirt mit Tech-Logo, Hemd, Brille, Kopfhörer).

### Charakter-Archetypen (Determinismus via Seed/Name)
1. **Alex (Lead Developer):** Dunkler Hoodie, Kopfhörer um den Hals, Brille.
2. **Sam (Frontend Expert):** Türkises T-Shirt, lockiges Haar, Smartwatch.
3. **Jordan (DevOps / SRE):** Graues Langarmshirt, Cap, Bart.
4. **Taylor (Product Owner):** Dunkelblaues Sakko / Bluse, Klemmbrett/Tablet.
5. **Morgan (QA Specialist):** Gelber Rollkragenpullover, aufmerksamer Blick.
6. **Casey (Scrum Master):** Kariertes Hemd, offenes Lächeln, Post-It-Block.
7. **Robin (Junior Dev):** Grünes Shirt, Rucksack, neugieriger Ausdruck.
8. **Kim (Security Engineer):** Schwarzer Rollkragen, Headset, wachsamer Blick.

### Emotionen & Stimmungen
Jede Figur unterstützt 4 Gemütszustände:
- **Neutral:** Entspannte Haltung, gerader Mund.
- **Fokussiert / Flow:** Leicht geneigter Kopf, Lächeln, konzentrierte Augen.
- **Gestresst / Überlastet:** Schweißperle, unruhiger Blick, hängende Schultern.
- **Feiernd / Euphorisch:** Erhobene Arme, strahlende Augen, Party-Geste.

---

## 5. Ereignis- und Entscheidungskarten (GFX-07)

Ereignis- und Entscheidungskarten verzichten auf simple Symbol-Kreise und bieten ein illustriertes Kopfbild (Seitenverhältnis 16 : 9):

### Kategorien & Bildmotive
1. **Kunde:** Verhandlungstisch, Vertragsdokument mit Stift, Handschlag-Silhouette.
2. **Team:** Team-Besprechung am Whiteboard mit Post-Its, Kaffeeküchen-Szene.
3. **Technik:** Verzweigte Git-Bäume, IDE-Codeeditor mit hervorgehobener Syntax.
4. **Sicherheit:** Server-Schloss, rote Warnbake, Firewall-Schutzschild.
5. **Markt:** Rennbahn mit Konkurrenten-Flaggen, Marktgrafik mit Kurvensprung.
6. **Krise:** Glühendes Server-Rack mit Rauchwölkchen, Pizzakartons bei Nacht.
7. **Glück / Durchbruch:** Aufsteigende Rakete, Konfetti, geöffnete Geschenkbox.
8. **Behörde / Audit:** Stempel auf Aktenordner, Lupe über Zertifizierungsdokument.

---

## 6. Abzeichen & Medaillen (GFX-08)

Die 14 Spiel-Abzeichen werden als hochwertige physische Medaillen dargestellt:
- **Form:** Hexagonale oder runde Medaillen mit Band und Prägung.
- **Zustand Gesperrt:** Dunkles mattes Anthrazit (`#2A3042`) mit dezentem Schloss-Symbol und 40 % Kontur.
- **Zustand Freigeschaltet:** Glänzende Farbverläufe in Gold (`#FFD700`), Silber (`#E0E0E0`), Bronze (`#CD7F32`) oder Cyber-Blau (`#6FC3FF`), umrandet von feinen Glanzlichtern.
- **Freischalt-Animation:** Kurzes Aufblenden mit Strahleneffekt und sanftem Schweben.

---

## 7. Symbolik-Zuordnung (GFX-03)

Alle Icons stammen ausschließlich aus der Familie `Icons.*_rounded` und sind zentral in `lib/ui/symbole.dart` typisiert:

| Spielbegriff | Icon (`Symbole.*`) | Bedeutung |
|---|---|---|
| Geld | `account_balance_wallet_rounded` | Kassenstand, Buchungen |
| Zeit | `schedule_rounded` | Verzug, Tage, Deadlines |
| Qualität | `verified_rounded` | Code-Qualität, Testabdeckung |
| Moral | `sentiment_satisfied_alt_rounded` | Teamzufriedenheit |
| Bugs | `bug_report_rounded` | Offene Fehler |
| Ruf | `military_tech_rounded` | Unternehmensreputation |
| Büro | `home_rounded` | Zentrale Büroansicht |
| Planung | `assignment_rounded` | Backlog, Sprint-Planung |
| Entwicklung | `code_rounded` | Code-Review, IDE |
| Integration | `hub_rounded` | Git-Flow, Pipelines |
| Finanzen | `payments_rounded` | GuV, Bilanz, Cashflow |
| Akademie | `school_rounded` | Wissensvermittlung, Rätsel |
| Abzeichen | `workspace_premium_rounded` | Achievements, Medaillen |

---

## 8. Asset-Pipeline & ADR (Architektur-Entscheidung)

### ADR-009: Vektor-Rendering via CustomPainter
- **Status:** Angenommen.
- **Kontext:** Review 9 fordert professionelle Grafiken ohne externe Binärpakete oder Abhängigkeiten in `pubspec.yaml`.
- **Entscheidung:** Sämtliche Spielgrafiken (Büroszene, Porträts, Karten-Header, Medaillen) werden als deterministische Flutter-`CustomPainter` in purem Dart implementiert.
- **Vorteile:**
  - 0 KB zusätzliche Asset-Dateien, 0 externe Paketabhängigkeiten.
  - Pixelgenaue Skalierung auf allen Gerätedichten (mdpi bis xxxhdpi).
  - Volle Farbanpassung dynamisch zur Laufzeit (Theming, Statusfarben).
  - Maximale Testbarkeit via Flutter Widget- und Golden-Tests.
- **Lizenzierung:** Alle Maler und mathematischen Vektormodelle sind Eigenentwicklungen unter der Projektlizenz (MIT).

### ADR-009a: Hybride 2.5D-Branchen-Campus-Pipeline (Alpha-WebP + Vektor-Diegetik)
- **Status:** Angenommen (Branch `feat/campus-3d-isometric`).
- **Kontext:** Die vier branchenspezifischen Unternehmenswelten (`software`, `maschine`, `anlage`, `medizinprodukt`) erfordern eine detailreiche architektonische 2:1-Isometrie, die in reinem `CustomPainter` unverhältnismäßig aufwendig wäre, während eine Echtzeit-3D-Engine oder `flame` unnötige Paketabhängigkeiten und Bundle-Größe mitbringt.
- **Entscheidung:**
  - Vorgerenderte, textfreie 2:1-Isometrie-Dioramen als freigestellte **Alpha-WebP** (`1600×900`, `RGBA`, `<= 450 KB` pro Branche) unter `assets/campus/` (`campus_software.webp`, `campus_maschine.webp`, `campus_anlage.webp`, `campus_medizinprodukt.webp`), registriert in `pubspec.yaml` mit **0 neuen Pub-Abhängigkeiten**.
  - Deterministische Vektor-Diegetik (`CampusDiegetikPainter` in `lib/render/campus_diegetik_painter.dart`) für Baufortschritt, Warnringe/Beacons, Auswahlmarkierungen und animierte Liefer-/Service-Pulse entlang normierter Pfade.
  - Interaktive `InteractiveViewer`-Bühne (Zoom/Pan) mit **3-Stufen-HUD** (`Campus3dAnsicht` in `lib/render/campus_3d_ansicht.dart`) und Design-Token-KPI-Karten.
  - Deterministischer `CustomPainter`-Fallback (`CampusFallbackDioramaPainter`) für Headless-Tests oder fehlende Assets.
- **Vorteile:**
  - Sofortiger visueller Wiedererkennungswert pro `Projektart` ohne neue Runtime-Pakete.
  - Scharfe Vektor-KPIs, volle `Semantics`-Unterstützung und Respekt vor `bewegungReduzieren`.
  - Gesamtbudget der 4 Campus-Assets bleibt unter `1,8 MB`.
  - Bestehende `BueroSzeneIso`-Vektorszene und alle 14 Golden-Tests bleiben unverändert erhalten.
