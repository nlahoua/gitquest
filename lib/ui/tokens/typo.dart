// Typografie — sieben Groessenstufen (AAA-VIS-06).
//
// WARUM ES DIESE DATEI GIBT
//   Das Spiel setzt Schriftgroessen heute als nackte Zahlen
//   (fontSize: 11, 12.5, 13 …). Ohne Stufen waechst Wildwuchs: zwei Texte
//   mit derselben Rolle bekommen 12.5 und 13, und niemand sieht, dass sie
//   eigentlich gleich sein sollten. Sieben benannte Stufen geben der
//   Hierarchie eine feste Leiter.
//
// WARUM SIEBEN STUFEN
//   Von der feinsten Beschriftung (12) bis zur grossen Zahl (34) reicht
//   das fuer Meta-Text, Fliesstext, Titel und Hero-Zahl. Jede Stufe hat
//   Groesse UND Zeilenhoehe — so sitzt der Text auf jeder Stufe gleich
//   ruhig.
//
// ABWEICHUNG VOM BESTAND (ehrlich dokumentiert)
//   Das Konzept beginnt bei 12/16. Der BESTAND nutzt aber haeufig feinere
//   Groessen: 11, 11.5, 12, 12.5, 13. Die 11/11.5 sind die Untergrenze
//   aus UI-05 (kein Text unter 11pt) und kommen tausendfach vor. Ein
//   sofortiges Hochziehen auf 12 wuerde dichte Kopfzeilen sprengen. Diese
//   Stufen bleiben daher als BESTANDS-Rollen ([metaFein], [meta])
//   erhalten. KEIN Text wird hier verkleinert — nur benannt.
//
// WARUM AUCH DIE BESTANDS-GROESSEN JETZT CONST-KONSTANTEN HABEN (DAR-06)
//   Welle 3 liess die Bestands-Groessen 11/11.5/12.5 absichtlich als nackte
//   Zahlen im Code stehen: ohne eine const-faehige Konstante war eine
//   Migration in `const TextStyle(...)` gar nicht moeglich. Damit blieben
//   ~176 `fontSize: 11/11.5/12.5`-Literale liegen. DAR-06 schliesst genau
//   diese Luecke: die drei Bestandsstufen stehen jetzt als
//   [typoMetaFein]/[typoMetaHalbfein]/[typoBestandFliess] EINMAL hier und
//   werden wie die Konzeptstufen migriert — bitgleich, keine Ansicht
//   aendert sich dabei um auch nur ein Pixel.

// WARUM CONST-KONSTANTEN UND KEINE NUR-static-final-FELDER
//   Welle 2 ist genau hier gescheitert: In einem `const TextStyle(...)`
//   ist ein Zugriff wie `Typo.titel.groesse` KEIN const-Ausdruck — der
//   Compiler bricht mit `const_eval_property_access`. Ein `int`/`double`
//   `static const`-FELD dagegen IST ein const-Ausdruck und darf in einem
//   const-Konstruktor stehen. Darum liegen die sieben Groessen (und ihre
//   Zeilenhoehen) zusaetzlich als nackte `const double`-Konstanten vor,
//   und die [TypoStufe]-Objekte werden aus genau diesen gebaut.
//   So bleibt die objektorientierte API ([TypoStufe], [Typo.stufen])
//   unveraendert gueltig UND die Migration in `const TextStyle(fontSize:
//   typoTitel)` funktioniert.

/// Schriftgroesse „Display" (34). Const, damit sie in `const TextStyle`
/// eingesetzt werden kann.
const double typoDisplay = 34;

/// Schriftgroesse „Titel" (24).
const double typoTitel = 24;

/// Schriftgroesse „Ueberschrift" (19).
const double typoUeberschrift = 19;

/// Schriftgroesse „Text" (16).
const double typoText = 16;

/// Schriftgroesse „TextKlein" (14).
const double typoTextKlein = 14;

/// Schriftgroesse „Label" (13).
const double typoLabel = 13;

/// Schriftgroesse „Mikro" (12).
const double typoMikro = 12;

// --- Bestands-Schriftgroessen (const, fuer die Migration) ----------------
//
// WARUM SIE HIER STEHEN: dieselben Werte trugen bisher die [TypoStufen]
// [Typo.metaFein]/[Typo.metaHalbfein]/[Typo.bestandFliess] — nur eben
// NICHT als nackte const-Konstante, weshalb sie in einem `const
// TextStyle(...)` nicht einsetzbar waren. Genau darum standen 176 Literale
// im Code (DAR-06). Jetzt haben sie einen Namen UND sind const.

/// Schriftgroesse „MetaFein" (11) — UI-05-Untergrenze, feinste Labels.
const double typoMetaFein = 11;

/// Schriftgroesse „MetaHalbfein" (11.5) — haeufige dichte Beschriftung.
const double typoMetaHalbfein = 11.5;

/// Schriftgroesse „BestandFliess" (12.5) — haeufiger Bestands-Fliesstext.
const double typoBestandFliess = 12.5;

// --- Zeilenhoehen (const) ------------------------------------------------

/// Zeilenhoehe Display (40).
const double typoDisplayZeile = 40;

/// Zeilenhoehe Titel (30).
const double typoTitelZeile = 30;

/// Zeilenhoehe Ueberschrift (24).
const double typoUeberschriftZeile = 24;

/// Zeilenhoehe Text (22).
const double typoTextZeile = 22;

/// Zeilenhoehe TextKlein (20).
const double typoTextKleinZeile = 20;

/// Zeilenhoehe Label (16).
const double typoLabelZeile = 16;

/// Zeilenhoehe Mikro (16).
const double typoMikroZeile = 16;

/// Eine Typo-Stufe: Groesse und zugehoerige Zeilenhoehe.
class TypoStufe {
  /// Schriftgroesse in logical pixels.
  final double groesse;

  /// Zeilenhoehe in logical pixels.
  final double zeilenHoehe;

  const TypoStufe(this.groesse, this.zeilenHoehe);

  /// Die Zeilenhoehe als Faktor der Groesse (fuer TextStyle(height:)).
  double get hoehenFaktor => zeilenHoehe / groesse;
}

/// Die sieben Konzept-Typostufen plus die Bestands-Meta-Stufen.
abstract final class Typo {
  // --- Konzept-Stufen (AAA-VIS-06) --------------------------------------

  /// 12/16 — Mikro/Beschriftung/Meta (identisch zur Konzept-Metastufe).
  /// Referenziert die const-Konstanten, damit [beschriftung] und [konzept]
  /// auseinander hervorgehen.
  static const TypoStufe mikro = TypoStufe(typoMikro, typoMikroZeile);

  /// 13/16 — Label (identisch zur Konzept-Beschriftung).
  static const TypoStufe label = TypoStufe(typoLabel, typoLabelZeile);

  /// 14/20 — TextKlein.
  static const TypoStufe textKlein =
      TypoStufe(typoTextKlein, typoTextKleinZeile);

  /// 16/22 — Text.
  static const TypoStufe text = TypoStufe(typoText, typoTextZeile);

  /// 19/24 — Ueberschrift.
  static const TypoStufe ueberschrift =
      TypoStufe(typoUeberschrift, typoUeberschriftZeile);

  /// 24/30 — Titel.
  static const TypoStufe titel = TypoStufe(typoTitel, typoTitelZeile);

  /// 34/40 — Display (Hero-Zahl).
  static const TypoStufe display = TypoStufe(typoDisplay, typoDisplayZeile);

  /// Die sieben Konzeptstufen in aufsteigender Reihenfolge (testbar).
  static const List<TypoStufe> stufen = [
    mikro,
    label,
    textKlein,
    text,
    ueberschrift,
    titel,
    display,
  ];

  // --- Bestands-Rollen (Uebergang, siehe WARUM oben) ---------------------

  /// 11/14 — feinste Bestandsbeschriftung (UI-05-Untergrenze).
  /// Referenziert [typoMetaFein] — EINE Quelle fuer Groesse UND Migration.
  static const TypoStufe metaFein = TypoStufe(typoMetaFein, 14);

  /// 11.5/15 — haeufige Bestandsbeschriftung ([typoMetaHalbfein]).
  static const TypoStufe metaHalbfein = TypoStufe(typoMetaHalbfein, 15);

  /// 12.5/16 — haeufiger Bestandsfliess-Text ([typoBestandFliess]).
  static const TypoStufe bestandFliess = TypoStufe(typoBestandFliess, 16);

  /// 13/18 — haeufiger Bestands-Kartentitel.
  static const TypoStufe bestandTitel = TypoStufe(13, 18);

  // --- Alias-Namen (Welle 2 -> Welle 3, kompatibel) ----------------------
  // Welle 1/2 nannten die Konzeptstufen beschriftung/fliesstext/
  // fliessTextGross/zwischenTitel/titelGross/hero. Die Welle-3-Namen
  // folgen exakt der Dokumentvorgabe (Mikro/Label/TextKlein/Text/
  // Ueberschrift/Titel/Display). Diese Aliase halten die alten Namen
  // gueltig — nichts bricht.

  /// Alias fuer [mikro] (12/16).
  static const TypoStufe beschriftung = mikro;

  /// Alias fuer [textKlein] (14/20).
  static const TypoStufe fliesstext = textKlein;

  /// Alias fuer [text] (16/22).
  static const TypoStufe fliessTextGross = text;

  /// Alias fuer [ueberschrift] (19/24).
  static const TypoStufe zwischenTitel = ueberschrift;

  /// Alias fuer [display] (34/40).
  static const TypoStufe hero = display;

  /// Alias fuer den alten grossen Titel (28/32, unveraendert erhalten).
  static const TypoStufe titelGross = TypoStufe(28, 32);
}
