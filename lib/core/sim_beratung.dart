// Simulations-Beratung (AN-03) — Monte-Carlo als HILFE, nicht als Modus.
//
// WARUM ES DIESE DATEI GIBT
//   Die Monte-Carlo-Simulation war bisher ein EIGENER MODUS: ein Vollbild
//   mit Kopfzeilen-Knopf, in dem man Ausgangspunkt und Spielertyp waehlt und
//   dann rechnet. Fuer Lehre und Neugier ist das richtig. Als WERKZEUG im
//   Spiel war es am falschen Ort: wer gerade plant, ein Team waehlt oder vor
//   einer Situation mit Chance steht, will nicht in einen anderen Modus
//   wechseln — er will eine ZAHL zu der Frage, die direkt vor ihm liegt.
//
//   Diese Datei liefert genau diese Zahl: die BERATUNG. Sie ist KEIN Modus,
//   sondern eine reine Funktion, die zu einem Plan die Siegchance und das
//   Kapitalband (p10/p90) rechnet. Die drei Einbauorte (Planning, Teamwahl,
//   Situation mit Chance) rufen sie nur noch auf und zeigen das Ergebnis.
//
// WARUM KERN UND UI GETRENNT SIND (SIM-02)
//   Die Beratung rechnet gegen die ECHTE Engine ([MonteCarlo]), aber sie
//   kennt KEINE UI: kein Widget, kein Theme, keine Flutter-Abhaengigkeit.
//   Damit ist sie unit-testbar, und dieselbe Zahl steht im Dialog wie im
//   Test. Die UI zeichnet, sie rechnet nicht nach — eine Wahrheit.
//
// DETERMINISMUS (SIM-01)
//   Die Seeds kommen aus [MonteCarlo] und sind FEST. Dieselbe Beratung
//   ergibt dieselbe Zahl. Kein DateTime.now(), kein ungeseedetes Random.
//
// LAUFZEIT (Abnahme: "in unter 2 s")
//   Der Standard sind 1000 Laeufe — klein genug, dass die Beratung auch
//   mitten im Spiel in unter zwei Sekunden steht (der Test misst es). Wer
//   es genauer will, waehlt im Menue 100000 Laeufe; dann ist der eigene
//   Modus gefragt, nicht die Beratung.

import 'angebot.dart';
import 'entscheidung.dart';
import 'format.dart';
import 'ki.dart';
import 'monte_carlo.dart';
import 'projektart.dart';
import 'vertrag.dart';

/// Das Ergebnis einer Beratung — die zwei Aussagen, die der Spieler braucht.
///
/// Es ist BEWUSST ein reines Datenobjekt (wie [SimErgebnis]): die UI
/// zeichnet daraus, sie rechnet nicht nach. Was hier nicht steht, gibt es
/// in der Anzeige nicht.
class SimBeratung {
  /// Die Siegchance als Anteil in [0,1]. 0.62 = "62 % Sieg".
  final double siegAnteil;

  /// Das Endkapital im pessimistischen Fall (10. Perzentil).
  final double kapitalP10;

  /// Das Endkapital im optimistischen Fall (90. Perzentil).
  final double kapitalP90;

  /// Mit wie vielen Laeufen gerechnet wurde — Ehrlichkeit gegenueber dem
  /// Leser: eine Zahl aus 1000 Laeufen ist nicht die aus 100000.
  final int laeufe;

  /// Der Ausgangspunkt, zu dem beraten wurde (fuer die Ueberschrift).
  final SimSzenario szenario;

  /// Der Spielertyp, mit dem gerechnet wurde. Die Beratung sagt damit
  /// AUCH, welche Spielweise sie unterstellt.
  final SimSpieler spieler;

  /// MEC-06 (Review 5): Der ENGSTE Kassenstand im Verlauf (10. Perzentil)
  /// ueber alle Tage. Das ist die Liquiditaets-Aussage der Beratung: nicht
  /// "wie viel bleibt am Ende", sondern "wie knapp wird es unterwegs".
  final double engsteKasse;

  /// Der Tag, an dem es am engsten wird (0 = kein Verlauf vorhanden).
  final int engsterTag;

  /// Der Anteil der Laeufe, die INSOLVENT enden — die ehrliche Gegenprobe
  /// zur Siegchance.
  final double niederlageAnteil;

  /// DAR-05 (Review 5): Die KOSTEN je Story-Punkt der beratenen Besetzung und
  /// der FAIRE Angebotspreis je Punkt. Beides ist projektgroessen-UNABHAENGIG
  /// — genau die Zahl, die an der Teamwahl fehlte (OEK-07).
  /// 0, wenn keine Besetzung hinterlegt ist.
  final double kostenProPunkt;
  final double preisProPunkt;

  const SimBeratung({
    required this.siegAnteil,
    required this.kapitalP10,
    required this.kapitalP90,
    required this.laeufe,
    required this.szenario,
    required this.spieler,
    this.engsteKasse = 0,
    this.engsterTag = 0,
    this.niederlageAnteil = 0,
    this.kostenProPunkt = 0,
    this.preisProPunkt = 0,
  });

  /// MEC-06: Reicht der Puffer? Bei einem negativen engsten Stand ist der
  /// Plan in 10 % der Faelle zwischendurch zahlungsunfaehig.
  bool get brauchtPuffer => engsteKasse < 0;

  /// MEC-06: Ein Satz zur Liquiditaet fuer den Einbauort.
  String get liquiditaetsSatz => engsteKasse < 0
      ? 'Engster Stand ${formatGeld(engsteKasse)} (Tag $engsterTag) '
          '— der Plan braucht einen Puffer.'
      : 'Engster Stand ${formatGeld(engsteKasse)} (Tag $engsterTag).';

  /// DAR-05: Ein Satz zum Angebot — was der Punkt kostet und was er kosten
  /// MUSS. Leer, wenn keine Besetzung hinterlegt ist.
  String get angebotsSatz => kostenProPunkt <= 0
      ? ''
      : 'Kosten ${formatGeld(kostenProPunkt)} je Punkt — '
          'fair ab ${formatGeld(preisProPunkt)}.';

  /// Die Siegchance in Prozent, gerundet — die eine grosse Zahl.
  int get siegProzent => (siegAnteil * 100).round();

  /// Der Kurzsatz fuer den Einbauort: "Mit diesem Plan: 62 % Sieg".
  ///
  /// Der Text ist bewusst kurz — er steht in einer Kopfzeile oder unter
  /// einem Knopf, nicht in einem Absatz.
  String get kurzSatz => 'Mit diesem Plan: $siegProzent % Sieg';
}

/// Die Beratung selbst — reine Funktionen, kein Zustand (SIM-01).
///
/// Sie ist absichtlich eine statische Klasse: es gibt keinen Beratungs-
/// Zustand, den man halten muesste. Alles ist Eingabe -> Ausgabe.
abstract final class SimBeratungswerk {
  /// Die Standard-Laufzahl der Beratung.
  ///
  /// WARUM 1000: die Beratung soll MITTEN im Spiel stehen (Planning, Team-
  /// wahl, Situation) und in unter zwei Sekunden fertig sein. 1000 Laeufe
  /// sind gross genug fuer stabile p10/p90 und klein genug fuer die Zeit.
  /// Die volle Rechnung (100000) bleibt der eigene Modus.
  static const int standardLaeufe = 1000;

  /// Die grosse Laufzahl — nur auf Wunsch (der eigene Modus).
  static const int grosseLaufzahl = 100000;

  /// Berate einen [SimSzenario] mit der Policy [spieler].
  ///
  /// Rechnet [laeufe] Durchlaeufe gegen die echte Engine und liefert
  /// Siegchance plus p10/p90 des Endkapitals. Reine Rechnung, kein Netz,
  /// keine Zeit, kein Zufall ausser dem festen Seed in [MonteCarlo].
  static SimBeratung berate({
    required SimSzenario szenario,
    SimSpieler spieler = SimSpieler.pragmatiker,
    int laeufe = standardLaeufe,
  }) {
    final n = laeufe < 1 ? 1 : laeufe;
    final ergebnis = MonteCarlo.simuliere(
      szenario: szenario,
      spieler: spieler,
      laeufe: n,
    );
    // MEC-06: Die Liquiditaet kommt aus DEMSELBEN Lauf wie Siegchance und
    // Kapitalband — kein zweiter Rechenweg. Der TIEFSTE Stand je Lauf ist die
    // ehrliche Aussage: ein guter Endstand verdeckt eine Klemme in Woche 3.
    // DAR-05: Die Kalkulation je Punkt — projektgroessen-unabhaengig und
    // damit an der Teamwahl beantwortbar. Die Beratung rechnet immer den
    // Software-Plan (wie die Simulation); ohne Besetzung bleibt sie leer.
    final teamRollen = szenario.teamRollen;
    final kostenPP = teamRollen.isEmpty
        ? 0.0
        : Angebot.kostenJePunkt(teamRollen, Projektart.software);
    final preisPP = teamRollen.isEmpty
        ? 0.0
        : Angebot.preisJePunkt(teamRollen, Projektart.software);
    return SimBeratung(
      siegAnteil: ergebnis.siegAnteil,
      kapitalP10: ergebnis.kapitalPerzentil(0.1),
      kapitalP90: ergebnis.kapitalPerzentil(0.9),
      laeufe: n,
      szenario: szenario,
      spieler: spieler,
      engsteKasse: ergebnis.engsteKassePerzentil(0.1),
      engsterTag: ergebnis.mittlererEngsterTag,
      niederlageAnteil: ergebnis.niederlageAnteil,
      kostenProPunkt: kostenPP,
      preisProPunkt: preisPP,
    );
  }

  /// Die Beratung fuer eine TEAMBESETZUNG — der Einbauort Teamwahl.
  ///
  /// WARUM DIE TEAMWAHL EIGENE REGELN BRAUCHT:
  ///   Die Teamwahl kennt kein [SimSzenario], sondern eine Besetzung
  ///   (Rollen + KI-Abo). Diese werden hier in ein Szenario uebersetzt —
  ///   dieselben Startwerte wie das laufende Projekt, aber mit den Rollen
  ///   der aktuellen Auswahl. Damit misst die Beratung genau das, was der
  ///   Spieler gerade zusammenstellt ("Diese Besetzung ueberlebt in 80 %").
  static SimBeratung berateTeam({
    required SimSzenario basis,
    required List<Rolle> rollen,
    required KiAbo? ki,
    SimSpieler spieler = SimSpieler.pragmatiker,
    int laeufe = standardLaeufe,
  }) {
    return berate(
      szenario: SimSzenario(
        basis.name,
        startKapital: basis.startKapital,
        startQualitaet: basis.startQualitaet,
        startReputation: basis.startReputation,
        startBugs: basis.startBugs,
        startDebt: basis.startDebt,
        startTag: basis.startTag,
        projektTage: basis.projektTage,
        ki: ki,
        teamRollen: rollen,
      ),
      spieler: spieler,
      laeufe: laeufe,
    );
  }

  /// BAL-03: Die Beratung fuer eine ENTSCHEIDUNGS-OPTION.
  /// Simuliert die Wirkung der gewaehlten Option ab dem aktuellen Zustand.
  static SimBeratung berateOption({
    required SimSzenario basis,
    required OptionsWirkung wirkung,
    SimSpieler spieler = SimSpieler.pragmatiker,
    int laeufe = standardLaeufe,
  }) {
    return berate(
      szenario: SimSzenario(
        basis.name,
        startKapital: basis.startKapital + wirkung.kapital,
        startQualitaet:
            (basis.startQualitaet + wirkung.qualitaet).clamp(0.0, 100.0),
        startReputation:
            (basis.startReputation + wirkung.reputation).clamp(0.0, 100.0),
        startBugs: (basis.startBugs + wirkung.bugs).clamp(0, 99999),
        startDebt: (basis.startDebt + wirkung.debt + wirkung.techDebt)
            .clamp(0.0, 999999.0),
        startTag: basis.startTag + wirkung.tage,
        projektTage: basis.projektTage,
        ki: basis.ki,
        teamRollen: basis.teamRollen,
      ),
      spieler: spieler,
      laeufe: laeufe,
    );
  }
}

/// BAL-03: Das Beratungsergebnis einer einzelnen Entscheidungs-Option.
class OptionBeratungEintrag {
  final String id;
  final String titel;
  final SimBeratung beratung;

  const OptionBeratungEintrag({
    required this.id,
    required this.titel,
    required this.beratung,
  });
}
