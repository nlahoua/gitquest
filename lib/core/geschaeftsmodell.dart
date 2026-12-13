// Geschaeftsmodell je Projektart (OEK-16).
//
// WARUM DIESES MODUL:
//   Die Projektart bestimmt heute Aufwand (Huerden, Zeremonien, Fundamente)
//   und Kosten (Fixkosten). Was sie NICHT sichtbar machte, ist die andere
//   Haelfte jeder Firma: WOHER das Geld kommt. "Software", "Maschine",
//   "Anlage" und "Medizinprodukt" sind keine Schwierigkeitsstufen, sondern
//   vier VERSCHIEDENE Geschaefte:
//
//     * Software  — man verkauft die Arbeit. Das Geld kommt mit der
//                   Abnahme, danach ist es vorbei (Lizenzgeschaeft).
//     * Maschine  — man verkauft das GERAET. Einmalig, aber hoeher je Stueck.
//     * Anlage    — man STELLT AUF und verdient am Betrieb. Der Aufbau ist
//                   fast zum Selbstkostenpreis, der Bestand traegt.
//     * Medizin   — wie die Anlage, aber der Betrieb ist ERST nach der
//                   Zulassung erlaubt. Vorher kein Ertrag, nur Kosten.
//
//   Diese Datei sammelt das an EINEM Ort: Name, die Ertragsquellen und die
//   Hochrechnung bis zu einem Betriebsmonat. Sie ist REIN und
//   deterministisch (SIM-01): sie liest nur die Saetze der Projektart und
//   die Zulassungsregel — kein Spielzustand, kein Zufall, kein
//   `DateTime.now()`.
//
// ADDITIV: Es werden KEINE bestehenden Zahlen geaendert. Die Faktoren
// (ertragsFaktor, bestandsErtragProMonat) bleiben, wo sie sind; dieses
// Modul macht sie zu einem benannten Geschaeft und rechnet sie zusammen.

import 'projektart.dart';
import 'zulassung.dart';

/// Die zwei Arten, wie ein Geschaeft Geld einnimmt.
///
/// Der Unterschied ist die eigentliche Frage jeder Firmenplanung: endet der
/// Umsatz mit der Arbeit (einmalig) oder traegt der Bestand weiter
/// (wiederkehrend)?
enum Ertragsart {
  /// Geld je geliefertem Stueck/Auftrag — endet mit der Arbeit.
  einmalig('Einmalig'),

  /// Geld je Monat und aufgestellter Einheit — der Bestand traegt.
  wiederkehrend('Wiederkehrend');

  const Ertragsart(this.bezeichnung);

  final String bezeichnung;
}

/// EINE Ertragsquelle: WIE das Geld kommt (nicht, wie viel).
class Ertragsquelle {
  /// Kurzer Name fuer die Anzeige, z. B. „Aufbau und Inbetriebnahme".
  final String bezeichnung;

  /// Einmalig oder wiederkehrend.
  final Ertragsart art;

  /// Ein Satz, WARUM diese Quelle so wirkt — das ist die Lektion.
  final String erlaeuterung;

  const Ertragsquelle({
    required this.bezeichnung,
    required this.art,
    required this.erlaeuterung,
  });
}

/// Was ein Geschaeftsmodell bis zu einem Betriebsmonat einbringt.
///
/// [einmalig] und [wiederkehrend] sind getrennt, weil die Trennung die
/// Aussage ist: beim Betreibermodell ist der Einstieg klein und der Bestand
/// gross — bei den anderen ist es umgekehrt.
class Ertragsbild {
  final double einmalig;
  final double wiederkehrend;

  const Ertragsbild({required this.einmalig, required this.wiederkehrend});

  /// Der Gesamtertrag bis zum Monat.
  double get gesamt => einmalig + wiederkehrend;

  /// Traegt der Bestand inzwischen mehr als der Einstieg? Ab diesem Punkt
  /// hat sich das aggressive Einstiegsangebot bezahlt.
  bool get bestandTraegt => wiederkehrend > einmalig;
}

/// Das Geschaeftsmodell EINER Projektart.
class Geschaeftsmodell {
  /// Zu welcher Projektart das Modell gehoert.
  final Projektart art;

  /// Der Name des Geschaefts, z. B. „Betreibermodell".
  final String name;

  /// Ein Satz: was verkauft wird und wann das Geld kommt.
  final String kurz;

  /// Die Ertragsquellen in der Reihenfolge, in der sie greifen.
  final List<Ertragsquelle> quellen;

  const Geschaeftsmodell({
    required this.art,
    required this.name,
    required this.kurz,
    required this.quellen,
  });

  /// Traegt das Geschaeft MEHRERE Kunden je Partie?
  ///
  /// Nur wer am BESTAND verdient, kann mehrere Kunden bedienen: eine
  /// aufgestellte Anlage bringt jeden Monat wieder Geld, ein einmaliger
  /// Verkauf nicht. Die Modellgrenze „ein Kunde je Partie" (modell.md
  /// Abschnitt 5) gilt deshalb genau fuer die einmaligen Modelle.
  bool get mehrkundenFaehig => art.lebtVomBestand;

  /// Die Ertragsarten, die dieses Modell kennt — ohne Dopplung, in fester
  /// Reihenfolge (einmalig zuerst).
  List<Ertragsart> get ertragsarten => Ertragsart.values
      .where((a) => quellen.any((q) => q.art == a))
      .toList(growable: false);

  /// DAS MODELL einer Art. Vollstaendig in [alle] gepflegt.
  static Geschaeftsmodell fuer(Projektart art) =>
      alle.firstWhere((m) => m.art == art, orElse: () => alle.first);

  /// Die Hochrechnung des Ertrags bis zum Betriebsmonat [monat].
  ///
  /// [grundertrag] ist der Ertrag EINER Einheit ohne Art-Aufschlag; die
  /// Projektart skaliert ihn ueber [Projektart.ertragsFaktor] (das ist der
  /// einmalige Teil). [einheiten] ist die Zahl der gelieferten/aufgestellten
  /// Einheiten. Der wiederkehrende Teil kommt aus
  /// [ProjektartWerte.bestandsErtrag] und respektiert die Zulassung —
  /// dieselbe Rechnung wie im Spiel, nicht eine zweite Wahrheit.
  Ertragsbild hochrechnung({
    required double grundertrag,
    required int einheiten,
    required int monat,
    Iterable<String> erledigt = const [],
  }) {
    if (einheiten <= 0) {
      return const Ertragsbild(einmalig: 0, wiederkehrend: 0);
    }
    final einmalig = ProjektartWerte.ertrag(art, grundertrag) * einheiten;
    final wiederkehrend = Zulassung.bestandsErtrag(
      art,
      einheiten: einheiten,
      monat: monat,
      erledigt: erledigt,
    );
    return Ertragsbild(einmalig: einmalig, wiederkehrend: wiederkehrend);
  }

  /// ALLE Modelle — je Projektart genau eines.
  static const List<Geschaeftsmodell> alle = [
    Geschaeftsmodell(
      art: Projektart.software,
      name: 'Lizenzgeschäft',
      kurz: 'Das Geld kommt mit der Abnahme — danach endet der Ertrag.',
      quellen: [
        Ertragsquelle(
          bezeichnung: 'Entwicklung und Abnahme',
          art: Ertragsart.einmalig,
          erlaeuterung: 'Der Kunde zahlt den vereinbarten Auftragswert, '
              'wenn er die Leistung abnimmt. Mehr Code danach bringt kein '
              'Geld — nur Lizenzen täten das.',
        ),
      ],
    ),
    Geschaeftsmodell(
      art: Projektart.maschine,
      name: 'Geräteverkauf',
      kurz: 'Man verkauft das Gerät einmal — dafür höher je Stück.',
      quellen: [
        Ertragsquelle(
          bezeichnung: 'Verkauf je Gerät',
          art: Ertragsart.einmalig,
          erlaeuterung: 'Ein physisches Produkt stellt mehr Wert dar als '
              'eine App: höherer Preis, aber auch höhere Stückkosten. Mit '
              'dem Verkauf ist das Geschäft abgeschlossen.',
        ),
      ],
    ),
    Geschaeftsmodell(
      art: Projektart.anlage,
      name: 'Betreibermodell',
      kurz: 'Aufstellen fast zum Selbstkostenpreis — verdienen am Betrieb.',
      quellen: [
        Ertragsquelle(
          bezeichnung: 'Aufbau und Inbetriebnahme',
          art: Ertragsart.einmalig,
          erlaeuterung: 'Bewusst niedrig angesetzt: den Einstieg nimmt man '
              'mit, um den Bestand zu gewinnen. Wer damit reich werden will, '
              'rechnet das Geschäft falsch.',
        ),
        Ertragsquelle(
          bezeichnung: 'Verbrauchsmaterial, Zubehör, Wartung',
          art: Ertragsart.wiederkehrend,
          erlaeuterung: 'Der eigentliche Ertrag: jede aufgestellte Anlage '
              'bringt jeden Monat Geld. Nach genug Monaten übersteigt der '
              'Betrieb den einmaligen Verkauf.',
        ),
      ],
    ),
    Geschaeftsmodell(
      art: Projektart.medizinprodukt,
      name: 'Zulassungsmodell',
      kurz: 'Wie die Anlage — aber der Betrieb beginnt erst mit der Zulassung.',
      quellen: [
        Ertragsquelle(
          bezeichnung: 'Aufbau und Inbetriebnahme',
          art: Ertragsart.einmalig,
          erlaeuterung: 'Der Aufbau wird bezahlt, aber ohne Freigabe darf '
              'nichts betrieben werden — der Bestand bleibt bis dahin kalt.',
        ),
        Ertragsquelle(
          bezeichnung: 'Betrieb je Einheit (nach der Zulassung)',
          art: Ertragsart.wiederkehrend,
          erlaeuterung: 'Der höchste Satz aller Arten — verdient wird er '
              'erst, wenn die Behörde freigegeben hat. Fehlt die Zulassung, '
              'entsteht kein Ertrag, sondern Stillstand.',
        ),
      ],
    ),
  ];
}
