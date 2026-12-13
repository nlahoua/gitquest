// DAR-03 (Review 5): DER GELDFLUSS ALS BILD — die Rechnung hinter der Grafik.
//
// WARUM EIN EIGENES MODUL:
//   DAR-02 liefert den Kapitalfluss als ZAHLENLISTEN (Einzahlungen und
//   Auszahlungen je Gruppe). Ein BILD braucht mehr als die Betraege: eine
//   gemeinsame Skala fuer beide Seiten, die Zuordnung "kommt rein" / "geht
//   raus" und den Anfangs- und Endstand der Kasse. Genau das rechnet dieses
//   Modul — als REINE Ableitung aus der [Firmenakte], also aus dem EINEN
//   Hauptbuch. Kein zweites Wissen, keine eigene Quelle.
//
// DIE EHRLICHE GRENZE:
//   Der Fluss ist die KASSENWIRKSAME Seite des Hauptbuchs (Ein-/Auszahlungen),
//   nicht das Ergebnis: eine Abschreibung ist Aufwand ohne Geld (OEK-10) und
//   steht deshalb NICHT im Bild. Der Saldo ist per Konstruktion genau die
//   Veraenderung der Kasse — deshalb rechnet [kasseStart] ihn zurueck.
//
// DETERMINISMUS (SIM-01):
//   Reine Rechnung, feste Sortierung (Betrag absteigend, bei Gleichstand
//   Gruppenname aufsteigend) — zweimal dieselbe Akte ergibt zweimal dasselbe
//   Bild. Kein Zufall, kein DateTime.now.

import 'dart:math' as math;

import 'format.dart';
import 'firmenakte.dart';

/// Ein Posten im Bild: eine Gruppe, ein Betrag — und auf welcher Seite
/// (Zufluss oder Abfluss) sie steht.
class GeldflussPosten {
  /// Die Gruppe aus [gruppeVon] (z. B. "Merges", "Hürden").
  final String gruppe;

  /// Der Betrag — IMMER positiv. Die Richtung sagt [ein].
  final double betrag;

  /// true = Zufluss (Geld kommt), false = Abfluss (Geld geht).
  final bool ein;

  /// 0..1: die Balkenlaenge im Bild — der Anteil an der laengeren Seite
  /// ([Geldfluss.skala]). So sind beide Seiten miteinander vergleichbar.
  final double anteil;

  const GeldflussPosten({
    required this.gruppe,
    required this.betrag,
    required this.ein,
    required this.anteil,
  });
}

/// Der Geldfluss einer Partie — die Daten des Bildes.
///
/// Er entsteht NUR ueber [Geldfluss.aus]; die Sicht zeichnet ihn, rechnet
/// aber nichts.
class Geldfluss {
  /// Die Zufluesse (Einzahlungen), groesster zuerst.
  final List<GeldflussPosten> zufluesse;

  /// Die Abfluesse (Auszahlungen), groesster zuerst.
  final List<GeldflussPosten> abfluesse;

  /// Der Kassenstand VOR dem geflossenen Geld.
  final double kasseStart;

  /// Der Kassenstand danach (die heutige Kasse).
  final double kasseEnde;

  const Geldfluss({
    required this.zufluesse,
    required this.abfluesse,
    required this.kasseStart,
    required this.kasseEnde,
  });

  /// Was insgesamt hineinkam.
  double get zuflussGesamt => _summe(zufluesse);

  /// Was insgesamt hinausging.
  double get abflussGesamt => _summe(abfluesse);

  /// Der Saldo: was unter dem Strich bleibt (positiv) oder fehlt (negativ).
  /// Er ist per Konstruktion genau die Veraenderung der Kasse.
  double get saldo => zuflussGesamt - abflussGesamt;

  /// Kam unterm Strich Geld herein?
  bool get ueberschuss => saldo > 0.005;

  /// Ging unterm Strich Geld verloren?
  bool get defizit => saldo < -0.005;

  /// Saldo null: das Bild zeigt keine Bewegung unterm Strich.
  bool get ausgeglichen => !ueberschuss && !defizit;

  /// Ist ueberhaupt Geld geflossen? Sonst zeigt das Bild den Leerzustand.
  bool get leer => zufluesse.isEmpty && abfluesse.isEmpty;

  /// Die laengere der beiden Seiten — die Bezugsgroesse der Balken. Ist
  /// nichts geflossen, ist sie 1 (nie 0), damit [GeldflussPosten.anteil]
  /// nicht durch null teilt.
  double get skala => math.max(math.max(zuflussGesamt, abflussGesamt), 1.0);

  /// Der Geldfluss aus der Firmenakte (EINE Quelle: das Hauptbuch).
  ///
  /// Der Saldo ist [Firmenakte.kasse] minus [kasseStart] — die Kasse selbst
  /// liefert den Endstand, nichts wird doppelt gefuehrt.
  static Geldfluss aus(Firmenakte akte) {
    final zu = _sortiert(akte.einzahlungen);
    final ab = _sortiert(akte.auszahlungen);
    final gesamtZu = _summeFirmen(zu);
    final gesamtAb = _summeFirmen(ab);
    final skala = math.max(math.max(gesamtZu, gesamtAb), 1.0);
    final saldo = gesamtZu - gesamtAb;
    return Geldfluss(
      zufluesse: [for (final p in zu) _posten(p, ein: true, skala: skala)],
      abfluesse: [for (final p in ab) _posten(p, ein: false, skala: skala)],
      kasseStart: akte.kasse - saldo,
      kasseEnde: akte.kasse,
    );
  }

  /// Ein Satz fuer Vorlesehilfe und Bericht — dieselben Zahlen wie das Bild,
  /// keine eigene Wahrheit.
  String get beschreibung {
    if (leer) {
      return 'Kein Geldfluss: Es wurde noch nichts eingenommen oder ausgegeben.';
    }
    final richtung = ueberschuss
        ? 'Unterm Strich bleiben ${_eur(saldo)}'
        : defizit
            ? 'Unterm Strich fehlen ${_eur(-saldo)}'
            : 'Unterm Strich bleibt nichts';
    return 'Geldfluss: ${_eur(zuflussGesamt)} kommen herein, '
        '${_eur(abflussGesamt)} gehen hinaus. $richtung '
        '(Kasse ${_eur(kasseStart)} → ${_eur(kasseEnde)}).';
  }
}

/// Summe der Betraege einer Seite.
double _summe(List<GeldflussPosten> seite) =>
    seite.fold(0.0, (s, p) => s + p.betrag);

/// Summe der rohen Posten (vor der Umrechnung in Bildposten).
double _summeFirmen(List<FirmenPosten> seite) =>
    seite.fold(0.0, (s, p) => s + p.betrag);

/// Feste Reihenfolge: groesster Betrag zuerst, bei Gleichstand der
/// Gruppenname — damit das Bild deterministisch bleibt.
List<FirmenPosten> _sortiert(List<FirmenPosten> posten) {
  final liste = [...posten]..sort((a, b) {
      final nachBetrag = b.betrag.compareTo(a.betrag);
      return nachBetrag != 0 ? nachBetrag : a.gruppe.compareTo(b.gruppe);
    });
  return liste;
}

GeldflussPosten _posten(FirmenPosten p,
        {required bool ein, required double skala}) =>
    GeldflussPosten(
      gruppe: p.gruppe,
      betrag: p.betrag,
      ein: ein,
      anteil: (p.betrag / skala).clamp(0.0, 1.0),
    );

/// Tausenderpunkt, kein Nachkomma (Spielgenauigkeit), einheitliches Geldformat.
String _eur(double v) => formatGeld(v);
