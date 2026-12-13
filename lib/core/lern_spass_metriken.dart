// QA-02: Lernen und Spaß messen — Telemetrie und Schwellen für Review 8.
// Reine Logik, kein Flutter, pure SIM-01 Determinismus.

/// Eine Momentaufnahme und Auswertung der Lern- und Spaßmetriken.
class LernSpassMessung {
  final int gesamteTage;
  final int tageMitHandlung;
  final int maxInaktivitaetsLuecke;
  final int kaffeepausen;
  final int hackathons;
  final int bugJagden;
  final int geloesteAufgaben;
  final int fehlerstapelWiederholungen;
  final int fehlerstapelErfolgreichBehoben;
  final Set<String> geloesteThemen;
  final int gesamtThemenAnzahl;

  const LernSpassMessung({
    required this.gesamteTage,
    required this.tageMitHandlung,
    required this.maxInaktivitaetsLuecke,
    required this.kaffeepausen,
    required this.hackathons,
    required this.bugJagden,
    required this.geloesteAufgaben,
    required this.fehlerstapelWiederholungen,
    required this.fehlerstapelErfolgreichBehoben,
    required this.geloesteThemen,
    required this.gesamtThemenAnzahl,
  });

  /// Aktivitätsquote: An wie viel Prozent der Tage gab es eine konkrete Handlung?
  double get aktivitaetsQuote =>
      gesamteTage > 0 ? (tageMitHandlung / gesamteTage).clamp(0.0, 1.0) : 0.0;

  /// Themenabdeckung: Welcher Anteil aller Themen wurde aktiv gelöst?
  double get themenAbdeckung => gesamtThemenAnzahl > 0
      ? (geloesteThemen.length / gesamtThemenAnzahl).clamp(0.0, 1.0)
      : 0.0;

  /// Wiederholungsquote: Wie oft wurden fehlerhafte Aufgaben erfolgreich wiederholt und behoben?
  double get wiederholungsQuote => fehlerstapelWiederholungen > 0
      ? (fehlerstapelErfolgreichBehoben / fehlerstapelWiederholungen)
          .clamp(0.0, 1.0)
      : 1.0;

  /// Spaß-Score (0..100): Setzt sich aus Aktivität, Abwechslung und Team-Momenten zusammen.
  double get spassScore {
    final abwechslungsFaktor = [
          kaffeepausen > 0,
          hackathons > 0,
          bugJagden > 0,
          geloesteAufgaben > 0,
        ].where((x) => x).length /
        4.0;

    final aktivitaetsPunkte = aktivitaetsQuote * 50.0;
    final abwechslungsPunkte = abwechslungsFaktor * 30.0;
    final lueckenAbzug = (maxInaktivitaetsLuecke > 2) ? 20.0 : 0.0;

    return (aktivitaetsPunkte + abwechslungsPunkte + 20.0 - lueckenAbzug)
        .clamp(0.0, 100.0);
  }

  /// QA-02 Gate: Prüft, ob alle Mindestschwellen für Lernen & Spaß erfüllt sind.
  bool get erfuelltQASchwellen {
    // 1. Tage ohne Handlung hintereinander dürfen maximal 2 sein
    if (maxInaktivitaetsLuecke > 2) return false;

    // 2. Aktivitätsquote mindestens 70 %
    if (aktivitaetsQuote < 0.70) return false;

    // 3. Spaß-Score mindestens 65 Punkte
    if (spassScore < 65.0) return false;

    // 4. Wiederholungsquote mindestens 50 %
    if (wiederholungsQuote < 0.50) return false;

    // 5. BAL-04: Themenabdeckung mindestens 50 % in einer Partie
    if (themenAbdeckung < 0.50) return false;

    return true;
  }
}
