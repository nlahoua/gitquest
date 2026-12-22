// SD-06 — Investitionen als Spielzug.
//
// WARUM ES DIESE DATEI GIBT
//   Bis hierher kannte das Spiel nur KOSTEN: Fixkosten, Huerden, Zinsen. Der
//   Spieler konnte Kapital verlieren, aber nirgends GEZIELT einsetzen. Genau
//   das fehlte als Zug: „Ich stecke heute 3.000 EUR in etwas, das das Projekt
//   spaeter WIRKLICH besser macht." Ohne diesen Zug ist Kapital nur eine
//   Restgroesse, kein Hebel.
//
//   Diese Datei baut den Investitions-Zug ueber die VORHANDENEN Bausteine —
//   KEIN neues Parallelsystem:
//     * Eine Investition ist eine [Entscheidung] aus [entscheidung.dart]:
//       sie hat zwei Optionen («investieren» vs. «sparen»), beide sind ein
//       EHRLICHER HANDEL mit einer [OptionsWirkung].
//     * Gebucht wird sie von der bestehenden Engine
//       ([EconomyEngine.entscheide]) ueber den bestehenden Guard — dieselbe
//       Buchung, dieselbe Mehrfachwahl-Sperre, dieselbe Hauptbuchzeile.
//   Die Investition ist also ein Spielzug wie das Mergen: eine Wahl mit
//   Kosten heute und messbarer Wirkung spaeter.
//
// DIE VIER INVESTITIONSTYPEN
//   Jede Investition wirkt auf einen ANDEREN Hebel — deshalb ist die Wahl
//   eine Wahl und kein „immer kaufen":
//     * Werkzeuge/Automatisierung -> senkt die Fixkosten DAUERHAFT (weniger
//       Handarbeit, weniger Betrieb je Tag).
//     * Weiterbildung           -> hebt Qualitaet und Reputation (das Team
//       wird besser, die Fehler werden weniger, der Ruf steigt).
//     * Testinfrastruktur       -> tilgt Tech-Debt und hebt die Qualitaet
//       (das Netz, das die Huerden abfaengt).
//     * Markenaufbau            -> hebt die Reputation stark (mehr Auftraege,
//       besserer Ruf).
//
// WARUM ALS KATALOG (statische Fabriken)
//   Die Kosten und Wirkungen sind Teil des Balancings. Sie stehen an EINER
//   Stelle, damit ein Test die exakte Wirkung festhalten kann — genau wie
//   bei [EntscheidungsKatalog]. Kein versteckter Multiplikator im UI.
//
// DETERMINISMUS (SIM-01)
//   Reiner Dart, keine UI-Abhaengigkeit, kein Random, kein DateTime.now.
//   Dieselbe Investition kostet immer dasselbe und wirkt immer gleich.

import 'economy.dart';
import 'entscheidung.dart';
import 'projektart.dart';

/// Die Art des Investitions-Hebels. Sie benennt, WAS die Investition bewegt —
/// nicht ihren Preis. Zwei Investitionen derselben Art wirken gleich.
enum InvestitionsArt {
  /// Werkzeuge/Automatisierung: senkt die Fixkosten dauerhaft (EUR/Tag).
  werkzeuge,

  /// Weiterbildung: hebt Qualitaet und Reputation.
  weiterbildung,

  /// Testinfrastruktur: tilgt Tech-Debt und hebt die Qualitaet.
  testinfrastruktur,

  /// Markenaufbau: hebt die Reputation (Sichtbarkeit, Auftraege).
  markenaufbau,

  /// Branchenspezifisches ESG- & Kreislauf-Upgrade (Stufe 3 3D-Campus).
  nachhaltigkeit,
}

/// Das Ergebnis einer Investition — der MASZBARE Unterschied, den sie im
/// Zustand hinterlaesst. Bewusst als eigener, kleiner Typ: so kann ein Test
/// Vorher/Nachher direkt vergleichen, ohne das Hauptbuch zu durchsuchen.
///
/// [fixkostenNachlass] ist der DAUERHAFTE Nachlass in EUR/Tag (nicht einmalig)
/// — er wirkt jeden Tag ueber [EngineState.fixkostenNachlass].
class InvestitionsWirkung {
  /// Dauerhafter Fixkosten-Nachlass in EUR/Tag (>= 0).
  final double fixkostenNachlass;

  /// Einmalige Qualitaets-Aenderung (kann 0 sein).
  final double qualitaet;

  /// Einmalige Reputations-Aenderung (kann 0 sein).
  final double reputation;

  /// Tech-Debt-Tilgung (positiv = Schulden sinken).
  final double debtTilgung;

  const InvestitionsWirkung({
    this.fixkostenNachlass = 0,
    this.qualitaet = 0,
    this.reputation = 0,
    this.debtTilgung = 0,
  });
}

/// Eine konkrete Investition: Kosten heute, Wirkung spaeter.
///
/// Sie ist gleichzeitig eine [Entscheidung] (ueber [alsEntscheidung]) — so
/// laeuft die Buchung ueber den BESTEHENDEN Entscheidungs-Pfad der Engine.
class Investition {
  /// Stabile Kennung. Enthaelt Tag + Art, damit zwei Investitionen
  /// desselben Tages denselben Guard-Schluessel nicht doppelt belegen.
  final String id;

  final int tag;
  final InvestitionsArt art;

  final String titel;

  /// Ehrlicher Handel in einem Satz: was gebe ich, was bekomme ich.
  final String handel;

  /// Die Kosten heute (positiver Betrag in EUR).
  final double kosten;

  /// Die messbare Wirkung.
  final InvestitionsWirkung wirkung;

  const Investition({
    required this.id,
    required this.tag,
    required this.art,
    required this.titel,
    required this.handel,
    required this.kosten,
    required this.wirkung,
  });

  /// Der lesbare Name der Investitionsart (fuer Hauptbuch und Anzeige).
  static String artBezeichnung(InvestitionsArt art) => switch (art) {
        InvestitionsArt.werkzeuge => 'Werkzeuge & Automatisierung',
        InvestitionsArt.weiterbildung => 'Weiterbildung',
        InvestitionsArt.testinfrastruktur => 'Testinfrastruktur',
        InvestitionsArt.markenaufbau => 'Markenaufbau',
        InvestitionsArt.nachhaltigkeit => 'Nachhaltigkeit & Kreislauf',
      };

  /// Die Wirkung als Satz — die Behauptung, die der Test nachrechnet.
  String get wirkungSatz {
    final teile = <String>[];
    if (wirkung.fixkostenNachlass > 0) {
      teile.add('Fixkosten -${wirkung.fixkostenNachlass.toStringAsFixed(0)} '
          'EUR/Tag');
    }
    if (wirkung.qualitaet != 0) {
      teile.add('Qualität ${wirkung.qualitaet > 0 ? '+' : ''}'
          '${wirkung.qualitaet.toStringAsFixed(0)}');
    }
    if (wirkung.reputation != 0) {
      teile.add('Reputation ${wirkung.reputation > 0 ? '+' : ''}'
          '${wirkung.reputation.toStringAsFixed(0)}');
    }
    if (wirkung.debtTilgung > 0) {
      teile.add('Tech-Debt -${wirkung.debtTilgung.toStringAsFixed(0)}');
    }
    return teile.join(', ');
  }

  /// Baut die Investition als [Entscheidung] — damit sie ueber den
  /// BESTEHENDEN Pfad ([EconomyEngine.entscheide]) gebucht wird.
  ///
  /// Die beiden Optionen sind ein echter Handel:
  ///   * «investieren»: bezahlt heute [kosten], wirkt dauerhaft/sofort.
  ///   * «sparen»:    behaelt das Geld, laesst die Wirkung aus.
  ///
  /// OEK-10: Die «investieren»-Option bucht als [LedgerArt.aktivierung] —
  /// das Geld verlaesst die Kasse, aber der Betrag ist KEIN Aufwand. Er steht
  /// als Anlagevermoegen in der Bilanz und wird ueber
  /// [abschreibungNutzungsdauerTage] Tage abgeschrieben: der Aufwand kommt
  /// verteilt, nicht sofort. Genau das ist der Unterschied zwischen einer
  /// Investition und einer Rechnung.
  ///
  /// Der DAUERHAFTE Fixkosten-Nachlass laeuft NICHT ueber die Option (er ist
  /// keine Einmal-Buchung) — er wird vom Aufrufer ueber
  /// [InvestitionsAnwendung.investiere] gesetzt. So bleibt der Entscheidungs-
  /// Pfad unveraendert (keine neue OptionsWirkung-Felder, additive Wirkung).
  Entscheidung alsEntscheidung() => Entscheidung(
        id: id,
        tag: tag,
        art: EntscheidungsArt.merge,
        titel: titel,
        kontext: handel,
        optionen: [
          EntscheidungsOption(
            id: '$id-investieren',
            titel: 'Investieren',
            handel: 'Kostet ${kosten.toStringAsFixed(0)} EUR heute — das wird '
                'über $abschreibungNutzungsdauerTage Tage abgeschrieben. '
                'Wirkung: $wirkungSatz.',
            wirkung: OptionsWirkung(
              kapital: -kosten,
              qualitaet: wirkung.qualitaet,
              reputation: wirkung.reputation,
              techDebt: -wirkung.debtTilgung,
            ),
            // OEK-10: Die Anschaffung wird AKTIVIERT (Geld ohne Aufwand),
            // statt sofort das Ergebnis zu belasten.
            art: LedgerArt.aktivierung,
            buchungCause: 'Investition: ${artBezeichnung(art)}',
            formel: 'Aktivierung ${kosten.toStringAsFixed(0)} EUR über '
                '$abschreibungNutzungsdauerTage Tage · $wirkungSatz',
          ),
          const EntscheidungsOption(
            id: 'sparen',
            titel: 'Nicht investieren',
            handel: 'Das Geld bleibt auf dem Konto — die Wirkung entfällt.',
            wirkung: OptionsWirkung(),
            buchungCause: 'Investition: nicht investiert',
            formel: 'keine Wirkung',
          ),
        ],
      );
}

/// Der KATALOG der Investitionstypen.
///
/// Jede Art hat EINEN Standardpreis und EINE Standardwirkung — an EINER
/// Stelle nachlesbar. Die konkreten Zahlen sind so gewaehlt, dass die
/// Investition messbar wirkt, aber das Projekt spuerbar Geld kostet.
class InvestitionsKatalog {
  const InvestitionsKatalog._();

  /// Werkzeuge/Automatisierung: senkt die Fixkosten DAUERHAFT.
  ///
  /// WARUM DAUERHAFT: Automatisierung zahlt sich nicht am Tag des Kaufs aus,
  /// sondern in JEDEM folgenden Fixkostenblock. Genau das ist „Kosten heute,
  /// Wirkung spaeter" — der Kern der Anforderung.
  static Investition werkzeuge(int tag, {double kosten = 3000}) => Investition(
        id: 'invest-werkzeuge-$tag',
        tag: tag,
        art: InvestitionsArt.werkzeuge,
        titel: 'Werkzeuge & Automatisierung',
        handel: 'Ihr kauft euch Zeit zurück: wiederkehrende Handarbeit '
            '(Builds, Deploys, Reports) läuft danach von selbst. Kostet '
            'heute, senkt ab morgen die Fixkosten — jeden Tag.',
        kosten: kosten,
        wirkung: const InvestitionsWirkung(fixkostenNachlass: 60),
      );

  /// Weiterbildung: hebt Qualitaet und Reputation.
  static Investition weiterbildung(int tag, {double kosten = 1800}) =>
      Investition(
        id: 'invest-weiterbildung-$tag',
        tag: tag,
        art: InvestitionsArt.weiterbildung,
        titel: 'Weiterbildung',
        handel: 'Das Team lernt: weniger Fehler, sicherere Arbeit, bessere '
            'Reviews. Kostet heute Kapital, hebt sofort Qualität und '
            'Reputation.',
        kosten: kosten,
        wirkung: const InvestitionsWirkung(qualitaet: 12, reputation: 6),
      );

  // Hinweis: bewusst kein const-Objekt fuer die Wirkung oben — der Aufruf
  // traegt den Tag in der id, das Objekt selbst bleibt datengetrieben.

  /// Testinfrastruktur: tilgt Tech-Debt und hebt die Qualitaet.
  static Investition testinfrastruktur(int tag, {double kosten = 2500}) =>
      Investition(
        id: 'invest-testinfra-$tag',
        tag: tag,
        art: InvestitionsArt.testinfrastruktur,
        titel: 'Testinfrastruktur',
        handel: 'Ein echtes Testnetz fängt Fehler früh ab und räumt '
            'technische Schuld ab. Kostet heute, senkt Tech-Debt und '
            'hebt die Qualität.',
        kosten: kosten,
        wirkung: const InvestitionsWirkung(qualitaet: 8, debtTilgung: 1500),
      );

  /// Markenaufbau: hebt die Reputation stark.
  static Investition markenaufbau(int tag, {double kosten = 1500}) =>
      Investition(
        id: 'invest-marke-$tag',
        tag: tag,
        art: InvestitionsArt.markenaufbau,
        titel: 'Markenaufbau',
        handel: 'Sichtbarkeit kostet Geld: Website, Talks, Referenzen. '
            'Kostet heute, hebt die Reputation deutlich — und damit '
            'Aufträge und Preise.',
        kosten: kosten,
        wirkung: const InvestitionsWirkung(reputation: 14),
      );

  /// Alle vier Basis-Investitionen fuer einen Tag — unveraendert fuer
  /// bestehende Balancing- und Gate-Tests (SIM-01).
  static List<Investition> fuer(int tag) => [
        werkzeuge(tag),
        weiterbildung(tag),
        testinfrastruktur(tag),
        markenaufbau(tag),
      ];

  /// Branchenspezifische ESG-/Kreislauf-Investition (Stufe 3 3D-Campus).
  /// Laeuft ueber denselben Aktivierungs-/Abschreibungspfad wie alle anderen
  /// Investitionen — kein Parallelsystem, volle Bilanz-/GuV-Konsistenz.
  static Investition nachhaltigkeitFuer(int tag, Projektart art) =>
      switch (art) {
        Projektart.software => Investition(
            id: 'invest-esg-software-$tag',
            tag: tag,
            art: InvestitionsArt.nachhaltigkeit,
            titel: 'Eigenstrom & Grüne Cloud',
            handel: 'PV-Carports, Kleinwindrad und energieeffiziente '
                'Serverlast senken dauerhaft die laufenden Betriebskosten '
                'und stärken den Ruf.',
            kosten: 2200,
            wirkung: const InvestitionsWirkung(
              fixkostenNachlass: 45,
              reputation: 5,
            ),
          ),
        Projektart.maschine => Investition(
            id: 'invest-esg-maschine-$tag',
            tag: tag,
            art: InvestitionsArt.nachhaltigkeit,
            titel: 'Metall-Recycling & Abwärme',
            handel: 'Geschlossene Späne-Rückführung und Wärmerückgewinnung '
                'senken die täglichen Werkskosten dauerhaft und heben den Ruf.',
            kosten: 2800,
            wirkung: const InvestitionsWirkung(
              fixkostenNachlass: 65,
              reputation: 6,
            ),
          ),
        Projektart.anlage => Investition(
            id: 'invest-esg-anlage-$tag',
            tag: tag,
            art: InvestitionsArt.nachhaltigkeit,
            titel: 'Geschlossener Wasserkreislauf',
            handel: 'Aufbereitung und Wiederverwendung von Prozesswasser '
                'senken die Anlagen-Betriebskosten dauerhaft und heben den Ruf.',
            kosten: 3200,
            wirkung: const InvestitionsWirkung(
              fixkostenNachlass: 75,
              reputation: 6,
            ),
          ),
        Projektart.medizinprodukt => Investition(
            id: 'invest-esg-medizin-$tag',
            tag: tag,
            art: InvestitionsArt.nachhaltigkeit,
            titel: 'Refurbishment & Steril-Kreislauf',
            handel: 'Wiederaufbereitung und validierter Steril-Kreislauf '
                'senken die täglichen Fixkosten, erhöhen die Qualität und '
                'stärken den Ruf.',
            kosten: 3600,
            wirkung: const InvestitionsWirkung(
              fixkostenNachlass: 85,
              qualitaet: 4,
              reputation: 6,
            ),
          ),
      };

  /// Basis-Investitionen plus branchenspezifisches ESG-Gewerk (UI & Campus).
  static List<Investition> alleFuer(int tag, Projektart art) => [
        ...fuer(tag),
        nachhaltigkeitFuer(tag, art),
      ];
}

/// Die ANWENDUNG einer Investition auf die Engine.
///
/// WARUM ALS EXTENSION: genau wie [PlanungAnwendung] in planning.dart haengt
/// die Logik an der Engine, ohne dass die Engine die Investitions-DOMAENE
/// kennen muss. Die Investition ist ein Aufrufer-Konzept; gebucht wird ueber
/// den bestehenden Entscheidungs-Pfad.
extension InvestitionsAnwendung on EconomyEngine {
  /// Fuehrt die Investition aus: bucht die Wahl ueber den BESTEHENDEN
  /// Entscheidungs-Pfad und setzt zusaetzlich den DAUERHAFTEN Fixkosten-
  /// Nachlass (der kein Einmal-Betrag ist und deshalb nicht als Option laeuft).
  ///
  /// Rueckgabe: true = investiert, false = bereits beantwortet (Guard) oder
  /// unbekannte Option. Der Guard verhindert die Doppel-Investition.
  bool investiere(Investition inv, {required bool investieren}) {
    final entschieden = entscheide(
      inv.alsEntscheidung(),
      investieren ? '${inv.id}-investieren' : 'sparen',
    );
    if (!entschieden) return false;
    if (investieren && inv.wirkung.fixkostenNachlass > 0) {
      // Der Nachlass ist DAUERHAFT (EUR/Tag) und aufsummierbar: eine zweite
      // Automatisierung senkt die Fixkosten weiter. Er sinkt nie unter 0.
      s.setzeFixkostenNachlass(
        s.fixkostenNachlass + inv.wirkung.fixkostenNachlass,
      );
    }
    return true;
  }
}
