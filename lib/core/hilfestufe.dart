// LRN-07 — Hilfen, die mit dem Können abnehmen.
//
// WOZU
//
// Ein Lernspiel muss am Anfang erklären und darf es später nicht mehr tun.
// Wer immer dieselbe Hilfe bekommt, liest sie irgendwann nicht mehr — die
// Hilfe wird zur Tapete. In der Didaktik heisst das Scaffolding: eine
// Lernhilfe, die ABGEBAUT wird, sobald der Lernende zeigt, dass er es kann.
// Genau das verlangt LRN-07.
//
// WORAN DAS KÖNNEN HÄNGT
//
// Nicht an der Spielzeit und nicht an einer Selbsteinschätzung, sondern an
// dem, was der Spieler im Spiel WIRKLICH getippt hat:
//   * [VorhersageBilanz] (LRN-03) — wie oft lag er vor dem Aufdecken richtig?
//   * [WissenscheckErgebnis] (LRN-05) — wie viele Fragen aus dem eigenen
//     Spielverlauf hat er richtig beantwortet?
// Beide Quellen zählen dieselbe Sache (Antworten und Treffer) und lassen
// sich deshalb addieren. Keine zweite Wahrheit, kein Zufall (SIM-01).
//
// WAS ABNIMMT — UND IN WELCHER REIHENFOLGE
//
// Die Rampe baut in der Reihenfolge ab, in der eine gute Lehrkraft Hilfe
// abbaut — zuerst das Geländer, zuletzt die Sache selbst:
//   1. die TIPPS (die ungefragt daherkommen und den Spieler führen sollen),
//   2. die RAHMUNG (die ausführliche Erklärung wird zur Kurzfassung),
//   3. der BELEG (Formel und Herleitung).
// Die NACHschlage-Hilfe bleibt IMMER erreichbar: Glossar und Kennzahl-Tap
// sind kein Scaffolding, sondern ein Nachschlagewerk. LRN-07 nimmt die
// VORGEFÜHRTE Hilfe weg, nicht die Möglichkeit, selbst nachzusehen.
//
// DIE RAMPE IST KEINE EINBAHNSTRASSE
//
// Das Können wird fortlaufend gemessen (Quote aus allen Antworten). Wer
// wieder daneben liegt, bekommt die Hilfe zurück — die Stufe sinkt dann
// wieder. Eine Hilfe, die einmal verschwunden bliebe, würde Fehler
// bestrafen, statt sie zu erklären; das wäre das Gegenteil von Lernen.
//
// SIM-01: reine Werte, kein Random, kein DateTime. Dieselben Antworten
// ergeben dieselbe Stufe.

import 'vorhersage.dart';
import 'wissenscheck.dart';

/// Die drei Stufen der Hilfe. Je höher die Stufe, desto weniger erklärt das
/// Spiel von sich aus.
enum Hilfestufe {
  /// Am Anfang: alles wird erklärt, die Hilfe führt.
  ausfuehrlich,

  /// Wer solide antwortet: Kurzfassung statt Rahmung, kein Tipp mehr — der
  /// Beleg bleibt, weil er die Sache selbst ist.
  knapp,

  /// Wer sicher antwortet: keine vorgeführte Hilfe mehr. Glossar und
  /// Kennzahl-Tap bleiben als Nachschlagewerk.
  aus;

  /// Spieler-Text der Stufe (echte Umlaute).
  String get name => switch (this) {
        Hilfestufe.ausfuehrlich => 'Ausführlich',
        Hilfestufe.knapp => 'Knapp',
        Hilfestufe.aus => 'Ohne Hilfen',
      };

  /// Was diese Stufe noch zeigt.
  HilfeUmfang get umfang => switch (this) {
        Hilfestufe.ausfuehrlich => const HilfeUmfang(
            tipps: true,
            rahmung: true,
            beleg: true,
          ),
        Hilfestufe.knapp => const HilfeUmfang(
            tipps: false,
            rahmung: false,
            beleg: true,
          ),
        Hilfestufe.aus => const HilfeUmfang(
            tipps: false,
            rahmung: false,
            beleg: false,
          ),
      };
}

/// Was eine Hilfestufe noch zeigt.
///
/// Die drei Felder sind die drei Schichten der Hilfe (siehe Dateikopf). Eine
/// spätere Stufe zeigt NIE mehr als eine frühere — diese Monotonie ist die
/// eigentliche Zusage von LRN-07 und wird im Test für alle Stufen geprüft.
class HilfeUmfang {
  /// Vorgeführte Tipps und Leitfragen ("sieh dir zuerst die Kasse an").
  final bool tipps;

  /// Die ausführliche Erklärung (was / wie / warum statt nur was).
  final bool rahmung;

  /// Der Beleg — Formel und Herleitung, warum die Zahl so ist.
  final bool beleg;

  const HilfeUmfang({
    required this.tipps,
    required this.rahmung,
    required this.beleg,
  });

  /// Zeigt diese Stufe überhaupt noch etwas? `false` heisst: der Spieler
  /// rechnet selbst, das Nachschlagewerk bleibt trotzdem offen.
  bool get istLeer => !tipps && !rahmung && !beleg;

  /// Zahl der noch gezeigten Schichten — für Anzeige und Test.
  int get schichten => (tipps ? 1 : 0) + (rahmung ? 1 : 0) + (beleg ? 1 : 0);
}

/// LRN-07: Das gemessene Können — Antworten und Treffer aus den Quellen, die
/// das Spiel ohnehin zählt. Keine Schätzung, keine Spielzeit.
class Koennen {
  /// Zahl der beantworteten Fragen (Vorhersagen und/oder Wissenscheck).
  final int beantwortet;

  /// Zahl der richtigen Antworten darunter.
  final int richtig;

  const Koennen({this.beantwortet = 0, this.richtig = 0})
      : assert(beantwortet >= 0, 'negative Antworten gibt es nicht'),
        assert(richtig >= 0, 'negative Treffer gibt es nicht'),
        assert(richtig <= beantwortet, 'mehr Treffer als Antworten');

  /// Das Können aus der Vorhersage-Bilanz (LRN-03).
  factory Koennen.ausVorhersage(VorhersageBilanz bilanz) =>
      Koennen(beantwortet: bilanz.anzahl, richtig: bilanz.richtig);

  /// Das Können aus dem Wissenscheck-Ergebnis (LRN-05).
  factory Koennen.ausWissenscheck(WissenscheckErgebnis ergebnis) =>
      Koennen(beantwortet: ergebnis.gestellt, richtig: ergebnis.richtig);

  /// Das Können aus beiden Quellen — sie zählen dieselbe Sache und werden
  /// deshalb addiert, nicht gemittelt. Zwei Quellen sollen die Messung
  /// stützen, nicht einander aufheben.
  factory Koennen.ausQuellen({
    VorhersageBilanz? vorhersage,
    WissenscheckErgebnis? wissenscheck,
  }) {
    var k = const Koennen();
    if (vorhersage != null) k = k.plus(Koennen.ausVorhersage(vorhersage));
    if (wissenscheck != null) k = k.plus(Koennen.ausWissenscheck(wissenscheck));
    return k;
  }

  /// Zählt eine weitere Quelle hinzu (Antworten und Treffer).
  Koennen plus(Koennen weiter) => Koennen(
        beantwortet: beantwortet + weiter.beantwortet,
        richtig: richtig + weiter.richtig,
      );

  /// Wie viele Antworten daneben gingen.
  int get falsch => beantwortet - richtig;

  /// Trefferquote 0..1. Ohne Antworten 0 — "nichts geantwortet" ist keine
  /// perfekte Leistung und darf die Hilfe NICHT abschalten.
  double get quote => beantwortet == 0 ? 0 : richtig / beantwortet;

  /// Gilt die Quote schon als aussagekräftig? Unter
  /// [HilfeRegler.mindestAntworten] Antworten sagt sie zu wenig aus.
  bool get istAussagekraeftig => beantwortet >= HilfeRegler.mindestAntworten;
}

/// LRN-07: Die Rampe. Sie übersetzt gemessenes Können in eine [Hilfestufe]
/// und die zugehörige Rückmeldung an den Spieler.
///
/// Die Schwellen sind benannte Konstanten, damit sie auffindbar und
/// justierbar sind — nicht als Zahlen im Code vergraben.
abstract final class HilfeRegler {
  /// Ab so vielen beantworteten Fragen gilt die Quote als aussagekräftig.
  /// Darunter bleibt es bei der vollen Hilfe: aus drei Würfen lässt sich
  /// kein Können ableiten, und ein Spiel soll nicht nach zwei Antworten
  /// verstummen.
  static const int mindestAntworten = 3;

  /// Ab dieser Quote gilt das Können als SICHER — die vorgeführte Hilfe ist
  /// aus. Bewusst hoch: 80 % heisst, dass auch die Ausnahmen sitzen.
  static const double sichereQuote = 0.8;

  /// Ab dieser Quote gilt es als SOLIDE — die Hilfe wird knapp.
  static const double solideQuote = 0.5;

  /// Die Hilfestufe zu diesem Können.
  ///
  /// Nicht aussagekräftig  -> ausführlich (die Hilfe bleibt),
  /// >= 80 % Treffer       -> aus,
  /// >= 50 % Treffer       -> knapp,
  /// darunter              -> ausführlich (die Hilfe kommt zurück).
  static Hilfestufe stufeFuer(Koennen koennen) {
    if (!koennen.istAussagekraeftig) return Hilfestufe.ausfuehrlich;
    if (koennen.quote >= sichereQuote) return Hilfestufe.aus;
    if (koennen.quote >= solideQuote) return Hilfestufe.knapp;
    return Hilfestufe.ausfuehrlich;
  }

  /// Was bei diesem Können noch gezeigt wird.
  static HilfeUmfang umfangFuer(Koennen koennen) => stufeFuer(koennen).umfang;

  /// Der eine Satz, den der Spieler zum Abbau der Hilfe liest (echte
  /// Umlaute). Er nennt IMMER die Messung — die Hilfe verschwindet nicht
  /// kommentarlos, sie wird begründet.
  static String hinweisFuer(Koennen koennen) {
    if (koennen.beantwortet == 0) {
      return 'Noch keine Antwort abgegeben — die Hilfen bleiben ausführlich.';
    }
    final prozent = (koennen.quote * 100).round();
    final bilanz =
        'Du hast ${koennen.richtig} von ${koennen.beantwortet} richtig '
        '($prozent %).';
    return switch (stufeFuer(koennen)) {
      Hilfestufe.ausfuehrlich => '$bilanz Die Hilfen bleiben ausführlich.',
      Hilfestufe.knapp => '$bilanz Die Hilfen werden knapper — den Beleg '
          'bekommst du weiter.',
      Hilfestufe.aus => '$bilanz Die Hilfen sind aus. Glossar und Kennzahlen '
          'bleiben zum Nachschlagen.',
    };
  }
}
