// OEK-15 — Kunde und Wettbewerb mit GELDFOLGEN (Review 5).
//
// WARUM DIESE DATEI GIBT:
//   Kundenlaune und Markt-Rennen (siehe `gegenspieler.dart`, Review 3) waren
//   bis hierher reine ANZEIGE: der Kunde redete, der Rivale hatte ein
//   Release-Datum — aber KEINE der beiden Zahlen bewegte Geld. Ein
//   Wirtschaftssimulator muss den Kunden und den Wettbewerb in der KASSE
//   spuerbar machen, sonst sind sie Kulisse.
//
//   Diese Datei uebersetzt beide in GELD — deterministisch (SIM-01) und rein
//   (kein Zufall, kein DateTime):
//
//     * [Kundengeldfolge] — die Laune des Kunden als Preis auf den Auftrag.
//       Ein begeisterter Kunde zahlt einen Aufschlag (Anerkennung), ein
//       veraergerter behaelt einen Teil ein. Derselbe Auftragswert ergibt je
//       Laune einen anderen Betrag.
//     * [Wettbewerbsgeldfolge] — das Rennen ums Release als Geld. Wer zuerst
//       liefert, holt den Markt-Bonus; wer zu spaet kommt, verliert einen
//       Teil des Bonus als Preis-Druck (der Rivale hat den Markt schon).
//
// REINES Dart (keine Flutter-Abhaengigkeit) — headless testbar.

import 'gegenspieler.dart';

/// Der Kunde wird als GELD spuerbar: die Kundenlaune als Preisfaktor.
///
/// WARUM EIN EIGENER WERTETYP:
///   Der Kunde soll den Preis bewegen, OHNE dass die Buchhaltung die ganze
///   [Kundenlaune] kennen muss. Diese kleine, reine Rechnung (Laune +
///   Auftragswert -> Betrag) laesst sich damit headless pruefen und an EINER
///   Stelle weiterreichen.
class Kundengeldfolge {
  /// Die Laune-Stufe, aus der der Faktor folgt.
  final LauneStufe stufe;

  /// Der Wert des Auftrags, auf den der Faktor wirkt (EUR, positiv).
  final double auftragswert;

  /// Der Preisfaktor je Stufe (1.0 = der vereinbarte Preis).
  final double preisFaktor;

  const Kundengeldfolge._(this.stufe, this.auftragswert, this.preisFaktor);

  /// Der feste Faktor je Laune-Stufe — EINE Tabelle.
  ///
  /// Die Spanne ist bewusst breit genug, um ein Spiel zu praegen (der
  /// Unterschied zwischen veraergert und begeistert ist ein Drittel des
  /// Auftragswerts), aber SYMMETRISCH um 1.0: ein zufriedener Kunde zahlt
  /// GENAU den vereinbarten Preis. Der neutrale Fall ist damit kein stiller
  /// Balancing-Hebel — wer nichts tut, aendert nichts.
  static double faktorFuer(LauneStufe stufe) => switch (stufe) {
        LauneStufe.begeistert => 1.10,
        LauneStufe.zufrieden => 1.00,
        LauneStufe.ungeduldig => 0.90,
        LauneStufe.veraergert => 0.75,
      };

  /// Die Geldfolge aus der Lage: Laune + Auftragswert -> Betrag.
  factory Kundengeldfolge.aus(Kundenlaune laune, double auftragswert) =>
      Kundengeldfolge._(
        laune.stufe,
        auftragswert,
        faktorFuer(laune.stufe),
      );

  /// Der Geldbetrag: positiv = der Kunde zahlt mehr (Anerkennung), negativ =
  /// er behaelt ein (Einbehalt). Auf ganze Euro gerundet — das Hauptbuch
  /// rechnet in ganzen Betraegen.
  double get saldo => (auftragswert * (preisFaktor - 1)).roundToDouble();

  /// Zahlt der Kunde mehr?
  bool get istBonus => saldo > 0;

  /// Behaelt der Kunde ein?
  bool get istEinbehalt => saldo < 0;

  /// Die Begruendung fuer das Hauptbuch — nennt Stufe, Faktor und Richtung.
  String get begruendung => switch (stufe) {
        LauneStufe.begeistert => 'Kunde begeistert: Anerkennung +10 %',
        LauneStufe.zufrieden => 'Kunde zufrieden: vereinbarter Preis',
        LauneStufe.ungeduldig => 'Kunde ungeduldig: Einbehalt 10 %',
        LauneStufe.veraergert => 'Kunde verärgert: Einbehalt 25 %',
      };

  @override
  String toString() =>
      'Kundengeldfolge(${stufe.bezeichnung}, ${saldo.toStringAsFixed(0)} EUR)';
}

/// Der Wettbewerb wird als GELD spuerbar: das Rennen ums Release.
///
/// WARUM DER ZWEITE NICHT NUR LEER AUSGEHT:
///   Ein Markt-Bonus, den nur der Erste bekommt, ist schon eine Geldfolge —
///   aber der Spaete verliert MEHR als den Bonus: er muss sich den Markt mit
///   einem teilen, der schon da ist, und kann seinen Preis nicht mehr halten.
///   Diesen Preis-Druck macht [preisdruck] sichtbar und buchbar.
class Wettbewerbsgeldfolge {
  /// Wer war zuerst? true = der Spieler.
  final bool spielerZuerst;

  /// Der Markt-Bonus in EUR — dem ERSTEN. 0, wenn der Rivale zuerst war.
  final double marktbonus;

  /// Der Preis-Druck in EUR (positiv = Abzug) — nur, wenn der Rivale zuerst
  /// war. 0, wenn der Spieler zuerst war.
  final double preisdruck;

  /// Um wie viele Tage der Rivale frueher/spaeter dran war (positiv = der
  /// Rivale war spaeter, also der Spieler zuerst).
  final int vorsprungTage;

  const Wettbewerbsgeldfolge._({
    required this.spielerZuerst,
    required this.marktbonus,
    required this.preisdruck,
    required this.vorsprungTage,
  });

  /// Der Anteil des Markt-Bonus, den der ZWEITE als Preis-Druck verliert.
  /// Bewusst kleiner als 1: wer zu spaet ist, verliert spuerbar — aber der
  /// halbe Markt ist immer noch ein Markt.
  static const double preisdruckAnteil = 0.25;

  /// Die Geldfolge aus dem Rennen an [spielerReleaseTag].
  ///
  /// Deterministisch: nur der Vergleich der beiden Release-Tage zaehlt, kein
  /// Zufall. Bei Gleichstand geht der Bonus an den Rivalen (der Spieler
  /// braucht einen echten Vorsprung) — genau wie in [MarktRennen.auswerten].
  factory Wettbewerbsgeldfolge.aus(MarktRennen rennen, int spielerReleaseTag) {
    final ergebnis = rennen.auswerten(spielerReleaseTag);
    return Wettbewerbsgeldfolge._(
      spielerZuerst: ergebnis.spielerZuerst,
      marktbonus: ergebnis.bonusFuerSpieler,
      preisdruck: ergebnis.spielerZuerst
          ? 0
          : (rennen.marktBonus * preisdruckAnteil).roundToDouble(),
      vorsprungTage: ergebnis.vorsprungTage,
    );
  }

  /// Der Saldo: Bonus minus Preis-Druck. Positiv = der Spieler holt den
  /// Markt, negativ = der Rivale teilt ihn. NIE beides zugleich.
  double get saldo => marktbonus - preisdruck;

  /// Holt der Spieler den Markt-Bonus?
  bool get istBonus => saldo > 0;

  /// Verliert der Spieler an den Wettbewerb?
  bool get istDruck => saldo < 0;

  /// Die Begruendung fuer das Hauptbuch.
  String get begruendung => spielerZuerst
      ? 'Zuerst am Markt (Vorsprung $vorsprungTage Tage): Markt-Bonus'
      : 'Zu spaet (${-vorsprungTage} Tage): Rivale teilt den Markt — Preis-Druck';

  @override
  String toString() => 'Wettbewerbsgeldfolge(${saldo.toStringAsFixed(0)} EUR, '
      'zuerst=$spielerZuerst)';
}
