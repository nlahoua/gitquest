// LRN-12 — Lerneffekt messen.
//
// WOZU
//
// Ein Lernspiel BEHAUPTET zu lehren. Ob es das tut, ist keine Geschmacksfrage,
// sondern messbar: man fragt VOR dem Spiel (Vortest) und NACH dem Spiel
// (Nachtest) dieselben Lernziele ab und vergleicht. Der Zuwachs je Lernziel
// IST der Lerneffekt. Genau das verlangt LRN-12 — und genau das ist das Gate
// der Phase 3: „Vor- und Nachtest mit fünf Lernenden zeigt Zuwachs je
// Lernziel."
//
// KEINE ZWEITE WAHRHEIT
//
// Die Messung erfindet keinen Test. Sie nimmt die Antworten, die das Spiel
// ohnehin sammelt ([WissenscheckErgebnis], LRN-05) und rechnet je Lernziel die
// Trefferquote aus. Vorher und Nachher werden VERGLICHEN, nicht bewertet. Damit
// die Ziele ueberhaupt vergleichbar sind, muessen Vor- und Nachtest dieselben
// Lernziele pruefen — die Fragen duerfen andere sein, die Ziele nicht.
//
// EINE ANTWORT ZAEHLT EINMAL
//
// Das [WissenscheckErgebnis] zaehlt jede Frage genau einmal (die erste Antwort
// bleibt stehen). Der Zuwachs kann deshalb nicht durch Nachtippen schoener
// werden — sonst waere die Messung wertlos.
//
// UNBEANTWORTET IST NICHT GEWUSST
//
// Wer eine Frage gar nicht beantwortet, hat die Quote 0 — wie in LRN-05/07.
// „Nichts geantwortet" ist kein Vorwissen. Ein Zuwachs verlangt deshalb einen
// echten Treffer im Nachtest; aus Schweigen entsteht kein Fortschritt.
//
// DIE GRUPPE IST DAS GATE
//
// Der Lerneffekt EINER Person ist eine Anekdote. Das Gate der Phase 3 verlangt
// eine kleine Kohorte ([Lerngruppe], mindestens fuenf Lernende). Erst wenn im
// Mittel der Gruppe jedes Lernziel einen Zuwachs zeigt, ist der Lerneffekt
// belegt — nicht behauptet.
//
// SIM-01: reine Werte, kein Random, kein DateTime. Dieselben Antworten ergeben
// denselben Lerneffekt.

import 'wissenscheck.dart';

/// Die benannten Schwellen der Lerneffekt-Messung.
///
/// Bewusst Konstanten statt Zahlen im Code: das Gate der Phase 3 ist eine
/// Zusage, und eine Zusage gehoert an eine Stelle, die man zitieren kann.
abstract final class LerneffektRegler {
  /// Das Gate der Phase 3 verlangt „fuenf Lernende". Darunter ist die Messung
  /// eine Einzelbeobachtung, kein Befund.
  static const int mindestLernende = 5;

  /// Zuwaechse betragsmaessig unter dieser Grenze gelten als „gleich".
  /// Die Quote ist ein Verhaeltnis kleiner ganzer Zahlen; die Toleranz faengt
  /// nur Gleitkomma-Rauschen ab, sie verschleiert keinen echten Unterschied.
  static const double gleichheitsToleranz = 0.005;
}

/// LRN-12: Der Lerneffekt EINES Lernziels — Vorher gegen Nachher.
///
/// [vorher] und [nachher] gehoeren zum SELBEN Lernziel (ihre Kennungen sind
/// gleich). Fehlt eine Seite, bleibt sie leer: die Quote ist dann 0, nicht
/// unbekannt — wer im Vortest nichts zeigte, hatte kein Vorwissen.
class Lernzuwachs {
  /// Die Bilanz des Vortests (vor dem Spiel).
  final LernzielBilanz vorher;

  /// Die Bilanz des Nachtests (nach dem Spiel).
  final LernzielBilanz nachher;

  const Lernzuwachs({required this.vorher, required this.nachher});

  /// Die Kennung des gemessenen Lernziels.
  String get lernziel => nachher.lernziel;

  /// Trefferquote im Vortest.
  double get vorherQuote => vorher.quote;

  /// Trefferquote im Nachtest.
  double get nachherQuote => nachher.quote;

  /// Der Zuwachs: Nachtest minus Vortest. Positiv heisst „dazugelernt".
  double get zuwachs => nachherQuote - vorherQuote;

  /// Deutlich dazugelernt?
  bool get istFortschritt => zuwachs > LerneffektRegler.gleichheitsToleranz;

  /// Wissen verloren?
  bool get istRueckschritt => zuwachs < -LerneffektRegler.gleichheitsToleranz;

  /// Unveraendert (weder Fortschritt noch Rueckschritt)?
  bool get istUnveraendert => !istFortschritt && !istRueckschritt;
}

/// LRN-12: Der Lerneffekt EINER Person — je Lernziel Vorher gegen Nachher.
class Lerneffekt {
  /// Name/Kennung der lernenden Person (leer erlaubt, z. B. „anonym").
  final String lernende;

  /// Der Zuwachs je Lernziel, nach Kennung sortiert (deterministisch).
  final List<Lernzuwachs> jeLernziel;

  const Lerneffekt({required this.lernende, required this.jeLernziel});

  /// Der Vergleich zweier Wissenschecks.
  ///
  /// Gemessen werden die Lernziele, die in MINDESTENS einem der beiden Checks
  /// vorkommen. Ein Ziel, das nur der Nachtest prueft, hat im Vortest die
  /// Quote 0 — die Messung erfindet keine Vorwissens-Zahl, sie nimmt das
  /// Fehlen als „nicht gezeigt".
  factory Lerneffekt.aus({
    required String lernende,
    required WissenscheckErgebnis vorher,
    required WissenscheckErgebnis nachher,
  }) {
    final a = vorher.bilanzJeLernziel;
    final b = nachher.bilanzJeLernziel;
    final ids = (<String>{...a.keys, ...b.keys}.toList())..sort();
    return Lerneffekt(
      lernende: lernende,
      jeLernziel: [
        for (final id in ids)
          Lernzuwachs(
            vorher: a[id] ?? LernzielBilanz(lernziel: id),
            nachher: b[id] ?? LernzielBilanz(lernziel: id),
          ),
      ],
    );
  }

  /// Wurde ueberhaupt etwas gemessen? Ohne beantwortete Fragen ja/nein.
  bool get istGemessen => jeLernziel.isNotEmpty;

  /// Die Lernziele mit deutlichem Zuwachs.
  List<Lernzuwachs> get fortschritte =>
      jeLernziel.where((z) => z.istFortschritt).toList();

  /// Die Lernziele, bei denen Wissen verloren ging.
  List<Lernzuwachs> get rueckschritte =>
      jeLernziel.where((z) => z.istRueckschritt).toList();

  /// Die Lernziele ohne messbaren Zuwachs (gleich oder schlechter).
  List<Lernzuwachs> get ohneFortschritt =>
      jeLernziel.where((z) => !z.istFortschritt).toList();

  /// Der Zuwachs zu einem Lernziel — `null`, wenn es nicht gemessen wurde.
  Lernzuwachs? fuer(String lernziel) {
    for (final z in jeLernziel) {
      if (z.lernziel == lernziel) return z;
    }
    return null;
  }

  /// Der mittlere Zuwachs ueber alle gemessenen Lernziele. 0 ohne Messung —
  /// „nichts gemessen" ist kein Fortschritt.
  double get mittlererZuwachs => jeLernziel.isEmpty
      ? 0
      : jeLernziel.fold(0.0, (s, z) => s + z.zuwachs) / jeLernziel.length;

  /// Der Bericht als Spieler-Text (echte Umlaute). Er verschweigt nichts:
  /// nennt Zuwachs, Rueckschritt und die Zahl der gemessenen Ziele.
  String get bericht {
    if (!istGemessen) {
      return 'Noch keine Messung — es liegen keine Antworten vor.';
    }
    final wer = lernende.isEmpty ? '' : ' für $lernende';
    final kopf = 'Lerneffekt$wer: ${fortschritte.length} von '
        '${jeLernziel.length} Lernzielen mit Zuwachs '
        '(im Mittel ${_prozent(mittlererZuwachs)}).';
    if (rueckschritte.isEmpty) return kopf;
    return '$kopf Rückschritt in: '
        '${rueckschritte.map((z) => z.lernziel).join(', ')}.';
  }

  Map<String, Object?> toJson() => {
        'lernende': lernende,
        'gemessen': istGemessen,
        'mittlererZuwachs': _rund(mittlererZuwachs),
        'jeLernziel': [
          for (final z in jeLernziel)
            {
              'lernziel': z.lernziel,
              'vorherQuote': _rund(z.vorherQuote),
              'nachherQuote': _rund(z.nachherQuote),
              'zuwachs': _rund(z.zuwachs),
            },
        ],
      };
}

/// LRN-12: Die Messung ueber eine ganze Lerngruppe.
///
/// Das Gate der Phase 3 ist eine GRUPPEN-Aussage: „Vor- und Nachtest mit fuenf
/// Lernenden zeigt Zuwachs je Lernziel." Deshalb wird hier gemittelt, und zwar
/// je Lernziel ueber die Lernenden, die es bearbeitet haben. Ein Lernziel, das
/// niemand bearbeitet hat, taucht nicht auf — es wird nichts behauptet, was
/// nicht gemessen wurde.
class Lerngruppe {
  /// Die gemessenen Lernenden.
  final List<Lerneffekt> lernende;

  const Lerngruppe(this.lernende);

  /// Ist die Gruppe gross genug fuer das Gate?
  bool get istAussagekraeftig =>
      lernende.length >= LerneffektRegler.mindestLernende;

  /// Die Lernziele, die in der Gruppe gemessen wurden (sortiert).
  List<String> get lernziele {
    final ids = <String>{};
    for (final l in lernende) {
      for (final z in l.jeLernziel) {
        ids.add(z.lernziel);
      }
    }
    return ids.toList()..sort();
  }

  /// Der mittlere Zuwachs eines Lernziels ueber die Lernenden, die es
  /// bearbeitet haben. `null`, wenn das Ziel niemand bearbeitet hat.
  double? zuwachsFuer(String lernziel) {
    final werte = <double>[];
    for (final l in lernende) {
      final z = l.fuer(lernziel);
      if (z == null) continue;
      werte.add(z.zuwachs);
    }
    if (werte.isEmpty) return null;
    return werte.reduce((a, b) => a + b) / werte.length;
  }

  /// Der mittlere Zuwachs je gemessenem Lernziel.
  Map<String, double> get zuwachsJeLernziel => {
        for (final id in lernziele)
          if (zuwachsFuer(id) != null) id: zuwachsFuer(id)!,
      };

  /// Die Lernziele, bei denen die Gruppe im Mittel NICHT dazugelernt hat.
  List<String> get ohneZuwachs => [
        for (final e in zuwachsJeLernziel.entries)
          if (e.value <= LerneffektRegler.gleichheitsToleranz) e.key,
      ];

  /// Das Gate der Phase 3: genug Lernende UND Zuwachs in JEDEM gemessenen
  /// Lernziel. Ein einzelnes Ziel ohne Zuwachs laesst das Gate fallen — genau
  /// das ist die Aussage „Zuwachs je Lernziel".
  bool get gateErfuellt =>
      istAussagekraeftig && zuwachsJeLernziel.isNotEmpty && ohneZuwachs.isEmpty;

  /// Der Bericht als Spieler-Text (echte Umlaute).
  String get bericht {
    if (lernende.isEmpty) {
      return 'Noch keine Lernenden gemessen.';
    }
    if (!istAussagekraeftig) {
      return 'Erst ${lernende.length} von '
          '${LerneffektRegler.mindestLernende} Lernenden gemessen — das Gate '
          'braucht fünf.';
    }
    final mittel = zuwachsJeLernziel.values.isEmpty
        ? 0.0
        : zuwachsJeLernziel.values.reduce((a, b) => a + b) /
            zuwachsJeLernziel.length;
    if (gateErfuellt) {
      return '${lernende.length} Lernende gemessen: Zuwachs in allen '
          '${lernziele.length} Lernzielen (im Mittel ${_prozent(mittel)}).';
    }
    return '${lernende.length} Lernende gemessen, aber noch kein Zuwachs in: '
        '${ohneZuwachs.join(', ')}.';
  }

  Map<String, Object?> toJson() => {
        'lernende': lernende.length,
        'aussagekraeftig': istAussagekraeftig,
        'gateErfuellt': gateErfuellt,
        'zuwachsJeLernziel': {
          for (final e in zuwachsJeLernziel.entries) e.key: _rund(e.value),
        },
        'ohneZuwachs': ohneZuwachs,
      };
}

/// Ganze Prozent mit Vorzeichen — fuer Zuwaechse („+38 %").
String _prozent(double v) {
  final p = (v * 100).round();
  return '${p > 0 ? '+' : ''}$p %';
}

/// Auf zwei Nachkommastellen runden — fuer die strukturierte Ausgabe.
double _rund(double v) => double.parse(v.toStringAsFixed(2));
