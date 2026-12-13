// GP-PAY-01/02/03/05/09: Die Free/Paid-Grenze — als REGELN in der App.
//
// Bewusst OHNE Store-Anbindung: dieses Modul entscheidet nur, WAS frei ist,
// WAS Team braucht und WO der Paywall-Moment sitzt. Das Buchen eines Abos
// (Google Play / App Store) ist ein eigener, externer Schritt (GP-PAY-04)
// und hier nicht enthalten — die App bleibt ohne Store voll spielbar.
//
// Determinismus (SIM-01): keine Zeit, kein Zufall, kein Netz. Aus dem
// Spielzustand folgt derselbe Plan-Status.

/// Der Tarif des Spielers.
enum Tarif {
  frei('Frei', 'Der Einstieg: eine Firma, alle Phasen, volle Spieltiefe.'),
  team('Team', 'Mehrere Firmen/Slots, Verlauf über Projekte, Retro-Export.'),
  founding('Gründung', 'Früher Zugang für die ersten Teams.');

  const Tarif(this.bezeichnung, this.beschreibung);
  final String bezeichnung;
  final String beschreibung;
}

/// Wann der Paywall gezeigt werden DARF.
///
/// Vier Momente, wie das Review es verlangt — und KEINER in Sprint 1:
/// der Einstieg bleibt unbezahlt, damit Aktivierung nicht an einer
/// Kaufabfrage scheitert.
enum PaywallMoment {
  /// Nach dem ersten abgeschlossenen Projekt (der erste echte Win).
  nachErstemProjekt('Nach dem ersten Projekt',
      'Du hast geliefert — jetzt willst du vielleicht mehr Firmen.'),

  /// Wenn der Spieler einen zweiten Slot anlegt.
  zweiterSlot('Zweiter Firmen-Slot',
      'Mehrere Firmen parallel brauchen den Team-Tarif.'),

  /// Wenn der Spieler den Retro-Export nutzt.
  retroExport('Retro-Export',
      'Den Sprint-Report als Bild oder Text für das Retro teilen.'),

  /// Wenn der Spieler den Verlauf über mehrere Projekte will.
  projektVerlauf(
      'Projekt-Verlauf', 'Die Firma über mehrere Aufträge weiterführen.');

  const PaywallMoment(this.titel, this.beschreibung);
  final String titel;
  final String beschreibung;
}

/// Die Free/Paid-Regeln.
class TarifRegeln {
  /// Wie viele Firmen-Slots der Tarif erlaubt.
  static int slotsFuer(Tarif t) => switch (t) {
        Tarif.frei => 1,
        Tarif.team => 5,
        Tarif.founding => 5,
      };

  /// Darf der Retro-Export genutzt werden?
  static bool retroExportErlaubt(Tarif t) => t != Tarif.frei;

  /// Darf die Firma über mehrere Projekte geführt werden?
  static bool projektVerlaufErlaubt(Tarif t) => t != Tarif.frei;

  /// Ist dieser Paywall-Moment fuer den Tarif ueberhaupt relevant?
  /// Beim Bezahl-Tarif ist nichts mehr zu verkaufen.
  static bool paywallSinnvoll(Tarif t, PaywallMoment m) {
    if (t != Tarif.frei) return false;
    return true;
  }

  /// GP-PAY-02: Ist der Moment JETZT fällig? Sprint 1 ist IMMER tabu —
  /// die Aktivierung darf nicht an einer Kaufabfrage scheitern.
  static bool momentFaellig({
    required Tarif tarif,
    required PaywallMoment moment,
    required int abgeschlosseneProjekte,
    required int slotAnzahl,
  }) {
    if (!paywallSinnvoll(tarif, moment)) return false;
    // Kein Paywall im ersten Projekt: Aktivierung < 5 Minuten.
    if (abgeschlosseneProjekte < 1 &&
        moment == PaywallMoment.nachErstemProjekt) {
      return false;
    }
    switch (moment) {
      case PaywallMoment.nachErstemProjekt:
        return abgeschlosseneProjekte >= 1;
      case PaywallMoment.zweiterSlot:
        return slotAnzahl >= 1; // will einen zweiten Slot anlegen
      case PaywallMoment.retroExport:
      case PaywallMoment.projektVerlauf:
        return abgeschlosseneProjekte >= 1;
    }
  }

  /// GP-PAY-03: Die Testphase (14 Tage Team ab dem ersten Report).
  /// Liefert das Ende der Testphase als Spieltag oder null, wenn keine läuft.
  static int? trialEnde({
    required Tarif tarif,
    required int ersteReportTag,
    int trialTage = 14,
  }) {
    if (tarif != Tarif.frei) return null; // schon bezahlt
    if (ersteReportTag < 0) return null;
    return ersteReportTag + trialTage;
  }

  /// Laeuft die Testphase an [tag] noch?
  static bool trialLaeuft({
    required Tarif tarif,
    required int ersteReportTag,
    required int tag,
    int trialTage = 14,
  }) {
    final ende = trialEnde(
      tarif: tarif,
      ersteReportTag: ersteReportTag,
      trialTage: trialTage,
    );
    if (ende == null) return false;
    return tag < ende;
  }

  /// GP-PAY-09: Der Nutzen-Text am Paywall — was der Spieler BEKOMMT,
  /// nicht was er zahlt. Nach Nutzen formuliert, nicht nach Funktionen.
  static String nutzenText(PaywallMoment m) => switch (m) {
        PaywallMoment.nachErstemProjekt =>
          'Du hast ein Projekt geliefert. Mit dem Team-Tarif führst du '
              'mehrere Firmen parallel — und siehst, wie sich deine '
              'Entscheidungen über Aufträge hinweg auszahlen.',
        PaywallMoment.zweiterSlot =>
          'Eine zweite Firma heisst: zwei Strategien gleichzeitig testen. '
              'Der Team-Tarif macht Platz für bis zu fünf.',
        PaywallMoment.retroExport =>
          'Nimm deinen Sprint-Report mit ins Retro — als Bild oder Text, '
              'den das Team direkt teilen kann.',
        PaywallMoment.projektVerlauf =>
          'Deine Firma endet nicht mit dem Release. Mit dem Verlauf siehst '
              'du Ruf, Kapital und Team über mehrere Aufträge wachsen.',
      };

  /// TAR-01: Solange kein Tarif zu kaufen ist, gibt es kein Gründungs-Angebot.
  static String gruendungsAngebot() => '';

  /// TAR-01: Solange kein Tarif zu kaufen ist, gibt es kein Gründungs-Badge.
  static String gruendungsBadge(Tarif t) => '';
}

/// GP-PAY-10: Die "keine Überwachung"-Garantie — als prüfbarer Text.
///
/// Wird VOR einer Repo-Verbindung gezeigt. Sie ist keine Marketing-Zeile,
/// sondern eine Zusage, die der Code hält: der Spielstand enthält kein
/// Token, und die App sendet nichts ohne ausdrückliche Konfiguration.
class DatenschutzZusage {
  static const String titel = 'Keine Überwachung';

  static const List<String> punkte = [
    'Es gibt kein Tracking und keine Telemetrie. Wir zählen dich nicht.',
    'Der Spielstand bleibt auf deinem Gerät — kein Konto, kein Server.',
    'Ein KI-Token (optional) verlässt das Gerät nur als Authorization-'
        'Header an die Adresse, die DU einträgst.',
    'Ohne deine ausdrückliche Verbindung wird nichts übertragen.',
  ];

  /// Kurzfassung fuer eine Zeile unter einem Verbinden-Knopf.
  static String kurz() =>
      'Kein Tracking, kein Konto, kein Server. Verbinden ist freiwillig.';
}
