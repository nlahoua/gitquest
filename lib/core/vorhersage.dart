// LRN-03 — Erst vorhersagen, dann sehen.
//
// WO DAS HERKOMMT
//
// Die Lernforschung nennt das Muster "predict-observe-explain": Wer VOR dem
// Ergebnis eine EIGENE Erwartung formuliert, merkt sich die Abweichung. Wer
// nur zusieht, merkt sich nichts. Das Spiel zeigte bisher nur Ergebnisse —
// die Huerde war leicht oder schwer, die Lieferung reichte oder nicht — der
// Spieler erfuhr es, ohne je falsch gelegen zu haben. Genau das Falschliegen
// ist aber der Lernmoment.
//
// WAS DIESE DATEI LEISTET
//
// Sie baut aus dem BESTEHENDEN, deterministischen Modell die Vorhersage-
// Frage, die man sich VOR der Aufloesung stellen soll:
//   * [VorhersageKatalog.fuerHuerde]   — wie hart trifft die Huerde?
//     (die Schwere steht am Tag fest, HuerdenGenerator)
//   * [VorhersageKatalog.fuerLieferung] — reicht die Kapazitaet fuer alle
//     geplanten Story Points?
//   * [VorhersageKatalog.fuerSchaetzung] — liegt der wahre Aufwand im
//     Schaetzintervall? (das Intervall kommt aus der Regression)
//
// Jede Frage traegt neben der RICHTIGEN Antwort die AUFLOESUNG (was wirklich
// geschah) und den BELEG (woraus die Antwort folgt). Kein zweites Modell,
// keine erfundene Wahrheit: die richtige Antwort IST die Rechnung des Spiels.
// Die Frage wird MIT der Wahrheit gebaut — der Aufrufer zeigt zuerst nur die
// Frage und deckt die Aufloesung spaeter auf (so macht es die UI).
//
// [VorhersageBilanz] sammelt die Antworten und rechnet die Trefferquote —
// das ist die Rueckmeldung nach dem Sehen ("du hast 3 von 4 richtig
// vorhergesagt"). Ohne sie bliebe die Vorhersage folgenlos.
//
// SIM-01: reine Werte, kein Random, kein DateTime. Dieselbe Lage ergibt
// dieselbe Frage und dieselbe richtige Antwort.

import 'huerden.dart';
import 'schaetzung.dart';

/// Eine Vorhersage-Frage: EINE Frage, mindestens zwei Optionen, genau eine
/// davon richtig. Neben der Antwort stehen Aufloesung (das "Sehen") und
/// Beleg (woraus die Antwort folgt).
class Vorhersage {
  /// Stabile Kennung. Sie entsteht aus der Lage (Tag/Art, Zahlen) — dieselbe
  /// Lage ergibt dieselbe Kennung, damit eine Antwort nur einmal zaehlt.
  final String id;

  /// Die Frage, die VOR der Aufloesung gestellt wird.
  final String frage;

  /// Die waehlbaren Antworten (Spieler-Text, echte Umlaute).
  final List<String> optionen;

  /// Der Index der richtigen Antwort in [optionen].
  final int richtig;

  /// Was WIRKLICH geschah — der "sehen"-Teil.
  final String aufloesung;

  /// WORAUS die richtige Antwort folgt (Modellbezug, kein Bauchgefuehl).
  final String beleg;

  /// LRN-03: die Lernziel-Kennungen, die diese Frage prueft. Leer, solange
  /// die Frage nicht an die Lernschicht gebunden wurde (lernziele.dart).
  final List<String> lernziele;

  const Vorhersage({
    required this.id,
    required this.frage,
    required this.optionen,
    required this.richtig,
    required this.aufloesung,
    required this.beleg,
    this.lernziele = const [],
  });

  /// Ist diese Wahl die richtige?
  bool istRichtig(int gewaehlt) => gewaehlt == richtig;

  /// Die richtige Antwort als Text.
  String get richtigeOption => optionen[richtig];

  /// Ist die Frage ueberhaupt beantwortbar? Genau eine richtige Antwort unter
  /// mindestens zwei Optionen. Eine Frage, die das nicht erfuellt, waere keine
  /// Vorhersage, sondern Raten ohne Aufloesung.
  bool get istGueltig =>
      optionen.length >= 2 && richtig >= 0 && richtig < optionen.length;

  /// Eine Kopie mit gebundenen Lernzielen. Die Bindung passiert in der
  /// Lernschicht (lernziele.dart) — hier bleibt das Modul unabhaengig davon.
  Vorhersage mitLernzielen(List<String> ids) => Vorhersage(
        id: id,
        frage: frage,
        optionen: optionen,
        richtig: richtig,
        aufloesung: aufloesung,
        beleg: beleg,
        lernziele: ids,
      );
}

/// LRN-03: Die Vorhersage-Fragen. Jede stammt aus einer RECHNUNG, die das
/// Spiel ohnehin schon macht — nicht aus einer zweiten, erfundenen Wahrheit.
class VorhersageKatalog {
  /// Der Spieler-Text einer Huerden-Schwere.
  static String schwereName(HuerdenSchwere s) => switch (s) {
        HuerdenSchwere.leicht => 'Leicht',
        HuerdenSchwere.mittel => 'Mittel',
        HuerdenSchwere.schwer => 'Schwer',
      };

  /// „Wie hart trifft dich diese Huerde?"
  ///
  /// Die Schwere ist am Tag DETERMINIERT ([HuerdenGenerator]) und skaliert
  /// jede Folge ([Huerde.faktor]). Die Frage prueft also, ob der Spieler die
  /// Lage vor dem Aufdecken richtig einschaetzt — nicht, ob er wuerfelt.
  static Vorhersage fuerHuerde(Huerde h) => Vorhersage(
        id: 'huerde-${h.day}-${h.art.name}',
        frage: 'Wie hart trifft dich „${h.titel}?"',
        optionen: [for (final s in HuerdenSchwere.values) schwereName(s)],
        richtig: HuerdenSchwere.values.indexOf(h.schwere),
        aufloesung: '„${h.titel}" ist ${schwereName(h.schwere)} — '
            'der Wirkungsfaktor ist ${h.faktor.toStringAsFixed(1)}.',
        beleg: 'Die Schwere steht am Tag fest (HuerdenGenerator) und '
            'skaliert jede Folge der Huerde (Huerde.faktor).',
      );

  /// „Reicht die Kapazitaet fuer alle geplanten Story Points?"
  ///
  /// Beide Zahlen sind gebuchte Tatsachen (geplant = Sprint-Umfang,
  /// geliefert = abgenommene Arbeit). Die Frage prueft die Erwartung, die
  /// das Ergebnis am Ende bestaetigt oder widerlegt.
  static Vorhersage fuerLieferung({
    required int geplant,
    required int geliefert,
  }) {
    final erreicht = geliefert >= geplant;
    final delta = geliefert - geplant;
    return Vorhersage(
      id: 'lieferung-$geplant-$geliefert',
      frage: 'Reicht die Kapazität für alle $geplant Story Points?',
      optionen: const ['Ja', 'Nein'],
      richtig: erreicht ? 0 : 1,
      aufloesung: 'Geliefert wurden $geliefert von $geplant P '
          '(${delta >= 0 ? '+' : ''}$delta P).',
      beleg: 'Die Lieferung folgt aus Kapazitaet und Arbeitstagen — '
          'sie ist keine Ueberraschung, sondern eine Rechnung.',
    );
  }

  /// „Liegt der wahre Aufwand im Schaetzintervall?"
  ///
  /// Das Intervall kommt aus der Regression ([Schaetzung.range]); erst der
  /// wahre Aufwand zeigt, ob es gehalten hat. Wer das oft falsch vorhersagt,
  /// hat die Streuung der Schaetzung unterschaetzt.
  static Vorhersage fuerSchaetzung({
    required Schaetzung schaetzung,
    required double wahr,
  }) {
    final drin = wahr >= schaetzung.unten && wahr <= schaetzung.oben;
    return Vorhersage(
      id: 'schaetzung-${schaetzung.punkte.toStringAsFixed(0)}-'
          '${schaetzung.range.toStringAsFixed(1)}-${wahr.toStringAsFixed(0)}',
      frage: 'Liegt der wahre Aufwand in der Schätzung '
          '(${schaetzung.text})?',
      optionen: const ['Ja', 'Nein'],
      richtig: drin ? 0 : 1,
      aufloesung: 'Der wahre Aufwand waren ${wahr.toStringAsFixed(0)} P — '
          'die Schätzung sagte ${schaetzung.text}.',
      beleg: 'Das Intervall kommt aus der Regression: Restvarianz und '
          'Stichprobengroesse bestimmen die Breite (Schaetzung.range).',
    );
  }
}

/// LRN-03: Die Trefferbilanz — was der Spieler aus seinen Vorhersagen lernt.
///
/// Sie zaehlt jede Frage genau EINMAL: ein erneut aufgedecktes Ergebnis darf
/// die Quote nicht schoenrechnen. Ohne Antworten ist die Quote 0, nicht 1 —
/// "nichts vorhergesagt" ist keine perfekte Leistung.
class VorhersageBilanz {
  final Map<String, bool> _treffer = <String, bool>{};

  /// Verbucht eine Antwort. Dieselbe Frage ([Vorhersage.id]) zaehlt nur
  /// einmal — die erste Antwort bleibt stehen.
  void verbuche(Vorhersage v, int gewaehlt) {
    _treffer.putIfAbsent(v.id, () => v.istRichtig(gewaehlt));
  }

  /// Wurde diese Frage schon beantwortet?
  bool hat(String id) => _treffer.containsKey(id);

  /// Zahl der beantworteten Fragen.
  int get anzahl => _treffer.length;

  /// Zahl der richtigen Vorhersagen.
  int get richtig => _treffer.values.where((t) => t).length;

  /// Zahl der falschen Vorhersagen.
  int get falsch => anzahl - richtig;

  /// Trefferquote 0..1. Ohne Antworten 0.
  double get quote => anzahl == 0 ? 0 : richtig / anzahl;

  /// Die Rueckmeldung nach dem Sehen (Spieler-Text, echte Umlaute).
  String get rueckmeldung {
    if (anzahl == 0) return 'Noch keine Vorhersage abgegeben.';
    final prozent = (quote * 100).round();
    final hinweis = quote < 0.5
        ? ' Sieh dir den Beleg an, bevor du das nächste Mal tippst.'
        : '';
    return 'Du hast $richtig von $anzahl richtig vorhergesagt '
        '($prozent %).$hinweis';
  }
}
