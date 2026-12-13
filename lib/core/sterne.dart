// ZE-02 — Sterne-Bewertung des Projektergebnisses.
//
// Ein Rang (S/A/B/C/D) sagt wenig, wenn niemand die Skala kennt. Sterne
// sind eine FESTE, kleine Skala mit klaren, im Spiel sichtbaren Regeln:
//
//   ★   Release gehalten (Projekt zu Ende gebracht, nicht insolvent)
//   ★★  im Plus (das Projekt hat sich getragen: Ergebnis >= 0)
//   ★★★ ohne Verzug UND Qualitaet >= [sternQualitaet]
//
// Bewusst Flutter-frei und aus EINER Quelle: die Ziel-Anzeige beim Start
// und der laufende Kopf nutzen dieselben Schwellen, damit das Versprechen
// vor dem Spiel und die Bewertung danach nie auseinanderlaufen (SIM-02).
//
// Der dritte Stern ist hart: er verlangt BEIDES (Termin UND Handwerk).
// Wer nur schnell ist, aber Schrott abliefert, bekommt zwei Sterne; wer
// perfekt arbeitet, aber zu spaet kommt, ebenfalls.

/// Die Qualitaetsschwelle fuer den dritten Stern.
const int sternQualitaet = 70;

/// Wie viele Sterne ein Ergebnis verdient (0..3).
class Sterne {
  /// Maximal erreichbare Sterne — fuer die Anzeige „x von 3".
  static const int maximum = 3;

  /// ★ — das Projekt wurde zu Ende gebracht (kein Insolvenz-Abbruch).
  final bool released;

  /// ★★ — das Projekt trug sich (Ergebnis >= 0, oder „nicht im Minus").
  final bool imPlus;

  /// Kein Verzug: tatsaechliche Tage <= geplante Tage.
  final bool ohneVerzug;

  /// Die Endqualitaet.
  final double qualitaet;

  const Sterne({
    required this.released,
    required this.imPlus,
    required this.ohneVerzug,
    required this.qualitaet,
  });

  /// Aus den Kennzahlen eines Abschluss-Reports.
  ///
  /// Der Report kennt „imPlus", den Verzug und die Endqualitaet — genau die
  /// drei Achsen der Sterne. Eine Insolvenz endet mit Report, aber ohne
  /// gehaltenes Release: wer nie release, hat den ersten Stern nicht.
  factory Sterne.ausReport({
    required bool imPlus,
    required bool insolvent,
    required bool ohneVerzug,
    required double qualitaet,
  }) =>
      Sterne(
        released: !insolvent,
        imPlus: imPlus,
        ohneVerzug: ohneVerzug,
        qualitaet: qualitaet,
      );

  /// Die erreichte Sternzahl (0..3).
  int get anzahl {
    if (!released) return 0;
    // Sequenz, keine Punktsumme: jeder Stern baut auf dem vorigen auf.
    // Ohne Plus gibt es keinen dritten Stern — auch bei perfektem Termin
    // UND perfekter Qualitaet. Wer im Minus ist, traegt sein Projekt nicht.
    if (!imPlus) return 1;
    if (ohneVerzug && qualitaet >= sternQualitaet) return 3;
    return 2;
  }

  /// Ist der dritte Stern erreicht? (Termin + Handwerk)
  bool get meisterhaft => anzahl >= 3;

  /// Die Regel in EINEM Satz — fuer Start und Kopf. Bewusst aus denselben
  /// Schwellen abgeleitet wie [anzahl]; wer die Schwelle aendert, aendert
  /// den Text mit.
  static String regel() =>
      '★ Release · ★★ im Plus · ★★★ ohne Verzug und Qualität '
      '>= $sternQualitaet';

  /// Bildet die Sterne als Zeichenkette „★★☆" (erreichte gefuellt).
  String alsZeichen() => '★' * anzahl + '☆' * (maximum - anzahl);
}

/// MEC-03 (Review 5): EINE benannte wirtschaftliche Siegbedingung.
///
/// Sie sagt in Worten, WAS geprueft wird und WARUM das wirtschaftlich zaehlt —
/// damit der Ausgang nicht nur eine Sternzahl ist, sondern nachvollziehbar.
class Siegbedingung {
  /// Kurzer Name, z. B. „Tragfähig".
  final String name;

  /// Die Bedingung in einem Satz.
  final String regel;

  /// Ist sie erfuellt?
  final bool erfuellt;

  /// Warum sie wirtschaftlich zaehlt.
  final String warum;

  const Siegbedingung({
    required this.name,
    required this.regel,
    required this.erfuellt,
    required this.warum,
  });
}

/// MEC-03: Die wirtschaftlichen Siegbedingungen eines Projekts.
///
/// Bewusst BENANNT statt nur gezaehlt: „gewonnen" heisst hier nicht „irgendwie
/// durchgekommen", sondern es heisst: geliefert, tragfaehig, zahlungsfaehig,
/// termingerecht und handwerklich. Fehlt eine, sagt das Spiel welche.
class Siegbedingungen {
  final bool geliefert;
  final bool tragfaehig;
  final bool zahlungsfaehig;
  final bool termingerecht;
  final bool handwerklich;

  const Siegbedingungen({
    required this.geliefert,
    required this.tragfaehig,
    required this.zahlungsfaehig,
    required this.termingerecht,
    required this.handwerklich,
  });

  /// Die Bedingungen aus den Kennzahlen eines Abschlusses.
  static Siegbedingungen ausReport({
    required bool imPlus,
    required bool insolvent,
    required bool ohneVerzug,
    required double qualitaet,
    required double endKapital,
  }) =>
      Siegbedingungen(
        geliefert: !insolvent,
        tragfaehig: imPlus,
        zahlungsfaehig: endKapital > 0,
        termingerecht: ohneVerzug,
        handwerklich: qualitaet >= sternQualitaet,
      );

  /// Alle Bedingungen mit Namen, Regel und Begruendung.
  List<Siegbedingung> get liste => [
        Siegbedingung(
          name: 'Geliefert',
          regel: 'Das Projekt wurde zu Ende gebracht (nicht insolvent).',
          erfuellt: geliefert,
          warum: 'Ohne Lieferung gibt es keinen Kunden und keinen Ruf.',
        ),
        Siegbedingung(
          name: 'Tragfähig',
          regel: 'Das Ergebnis ist nicht negativ.',
          erfuellt: tragfaehig,
          warum: 'Wer dauerhaft draufzahlt, hoert auf zu existieren.',
        ),
        Siegbedingung(
          name: 'Zahlungsfähig',
          regel: 'Am Ende steht noch Geld in der Kasse.',
          erfuellt: zahlungsfaehig,
          warum: 'Gewinn in der Rechnung ist kein Geld in der Kasse (§ 17).',
        ),
        Siegbedingung(
          name: 'Termingerecht',
          regel: 'Kein Verzug gegenueber der geplanten Laufzeit.',
          erfuellt: termingerecht,
          warum: 'Verzug kostet doppelt: laengere Fixkosten, spaetere Zahlung.',
        ),
        Siegbedingung(
          name: 'Handwerklich',
          regel: 'Die Endqualitaet erreicht $sternQualitaet.',
          erfuellt: handwerklich,
          warum: 'Qualitaet senkt Nacharbeit und hebt den Ertrag (OEK-12).',
        ),
      ];

  /// Sind ALLE Bedingungen erfuellt? (Der volle Sieg.)
  bool get alleErfuellt => liste.every((b) => b.erfuellt);

  /// Wie viele Bedingungen erfuellt sind.
  int get anzahlErfuellt => liste.where((b) => b.erfuellt).length;

  /// Die nicht erfuellten Bedingungen — das ehrliche „was fehlte".
  List<Siegbedingung> get offene => liste.where((b) => !b.erfuellt).toList();
}
