// DAR-01 (Review 5): DAS FINANZ-COCKPIT — die vier Geldzahlen, die man
// gleichzeitig sehen muss.
//
// DAS PROBLEM
//   Der Kopf zeigte bisher EINE Geldzahl (den Firmenwert). Kasse und Ergebnis
//   liefen an verschiedenen Orten — oder gar nicht. Genau daraus entsteht die
//   falsche Lektion "Gewinn ist Geld": wer nie gleichzeitig sieht, dass die
//   Kasse leer ist, waehrend der Monat im Plus steht, lernt den Unterschied
//   (OEK-03) nie am eigenen Spiel.
//
// DIE LOESUNG
//   [FinanzCockpit] buendelt vier Kennzahlen an EINER Stelle, alle aus dem
//   Hauptbuch abgeleitet — kein zweites Wissen, kein erfundenes Feld:
//     * Kasse              — das Geld, das wirklich da ist.
//     * Reichweite in Tagen — wie lange die Kasse beim aktuellen Netto-Burn
//                             noch reicht (null = die Firma verbrennt nichts).
//     * Ergebnis (Monat)   — der Erfolg des LAUFENDEN Monats (nicht des
//                             ganzen Projekts).
//     * Offene Forderungen — verdiente, aber noch nicht bezahlte Einnahmen.
//
// Alles ist REIN: nur das Hauptbuch, die Kasse und der Tag gehen hinein.
// Kein `DateTime.now()`, kein Zufall (SIM-01).

import 'dynamik.dart';
import 'economy.dart';

/// DAR-01: Die vier Cockpit-Zahlen samt Warnlogik.
class FinanzCockpit {
  /// Die Kasse (Geld, das wirklich da ist) — Summe der kassenwirksamen
  /// Buchungen plus Startkapital. Kommt fertig aus der Engine (`capital`),
  /// damit Cockpit und Bilanz dieselbe Zahl zeigen.
  final double kasse;

  /// Wie viele Tage die Kasse beim aktuellen Netto-Burn noch reicht.
  /// `null` heisst: es wird kein Geld verbrannt — die Reichweite ist offen.
  final int? reichweiteTage;

  /// Das Ergebnis des LAUFENDEN Monats (Tage des aktuellen 30-Tage-Blatts).
  final double ergebnisMonat;

  /// Verdiente, aber noch nicht bezahlte Einnahmen (erfolgswirksam, nicht
  /// kassenwirksam). Im heutigen Modell ist das 0: jede Einnahme ist sofort
  /// kassenwirksam (OEK-01). Die Zahl wird sichtbar, sobald Rechnung und
  /// Zahlung auseinanderfallen — dann steht sie hier von selbst.
  final double offeneForderungen;

  /// Das Ergebnis ueber das GANZE Projekt (erfolgswirksam) — das Gegenstueck
  /// zum Monatsergebnis. Die Firmenakte braucht denselben Wert.
  final double ergebnisGesamt;

  /// Die Laenge eines Monats in Spieltagen (Grundlage des Monatsergebnisses).
  final int monatTage;

  /// Ab dieser Reichweite wird gewarnt (Review 5: unter 30 Tagen).
  static const int warnTage = 30;

  const FinanzCockpit({
    required this.kasse,
    required this.reichweiteTage,
    required this.ergebnisMonat,
    required this.offeneForderungen,
    required this.ergebnisGesamt,
    this.monatTage = 30,
  });

  /// Reicht die Kasse nicht mehr [warnTage] Tage? (Warnfarbe im Cockpit.)
  bool get reichweiteWarnung =>
      reichweiteTage != null && reichweiteTage! < warnTage;

  /// Ist ueberhaupt Geld in der Kasse? (Basis der Rotfaerbung.)
  bool get kasseNegativ => kasse < 0;

  /// Leitet das Cockpit aus dem Hauptbuch ab.
  ///
  /// * [kasse] kommt fertig aus der Engine.
  /// * [tag] ist der laufende Spieltag (bestimmt den Monat).
  /// * [fenster] ist das Fenster des Netto-Burns (wie in der Analyse).
  static FinanzCockpit aus({
    required List<LedgerEntry> buchungen,
    required double kasse,
    required int tag,
    int monatTage = 30,
    int fenster = 14,
  }) {
    // Monatsgrenze: das 30-Tage-Blatt, in dem der Tag liegt. Tag 31 beginnt
    // Monat 2 (Tage 31..60) — dieselbe Einteilung wie die Perioden (OEK-18).
    final monatVon = tag <= 0 ? 1 : ((tag - 1) ~/ monatTage) * monatTage + 1;

    var ergebnisMonat = 0.0;
    var ergebnisGesamt = 0.0;
    var forderungen = 0.0;
    for (final b in buchungen) {
      final w = wirkungVon(b.art);
      if (w.erfolg) {
        ergebnisGesamt += b.amount;
        if (b.day >= monatVon && b.day <= tag) ergebnisMonat += b.amount;
      }
      // Offene Forderung: Ertrag gebucht, Geld noch nicht geflossen.
      if (w.erfolg && !w.kasse && b.amount > 0) forderungen += b.amount;
    }

    // START-03: DIE eine Reichweite-Rechnung ([BurnRate.reichweite]) —
    // Cockpit, Burn-Rate-Karte und Kopfzeile teilen sich diese Formel.
    return FinanzCockpit(
      kasse: kasse,
      reichweiteTage:
          BurnRate.reichweite(kasse, buchungen, tag, fenster: fenster),
      ergebnisMonat: ergebnisMonat,
      offeneForderungen: forderungen,
      ergebnisGesamt: ergebnisGesamt,
      monatTage: monatTage,
    );
  }
}
