// Entscheidungen — der Spieler greift ein (Spaß-Strategie 1).
//
// Bisher war der Kern eine reine Buchhaltungs-Engine: Ereignisse liefen als
// GitHub-Signale durch `apply(SimEvent)`, der Spieler schaute zu. Dieses
// Modul fuehrt den fehlenden Teil ein: eine Wahl mit echten Trade-offs.
//
// Kernaussage: JEDE Option ist ein Handel. Es gibt keine Option, die nur
// gut ist — sonst waere die Wahl keine Wahl. Die Wirkungen sind bewusst
// als reine Daten beschrieben (Ledger-taugliche Felder), damit die Engine
// sie deterministisch bucht (SIM-01/SIM-02).
//
// Reiner Dart, keine UI-Abhaengigkeit.

import 'economy.dart';

/// Die Art des Handels — bestimmt, was die Wahl im Kern bewegt.
enum EntscheidungsArt {
  merge, // Feature jetzt mergen vs. erst refactoring
  bugfix, // Bug jetzt fixen vs. aussitzen
  review, // Review gründlich vs. überfliegen
  finanzierung, // OEK-06: Fremdkapital aufnehmen vs. ohne Kredit weiterarbeiten
  nachtrag, // OEK-08: Nachtrag annehmen vs. den Umfang halten
}

/// Welche Werte eine Option verändert. Fehlende Werte = keine Wirkung.
///
/// Alle Felder sind Delta-Werte (positiv = mehr). [tage] ist eine
/// ZEIT-Wirkung: die Option kostet oder spart Projektzeit.
class OptionsWirkung {
  final double kapital;
  final double qualitaet;
  final double reputation;
  final int bugs;

  /// OEK-05 (Review 5): Die Wirkung auf die TECHNISCHE SCHULD (Kennzahl) —
  /// nicht auf die Finanzschuld. Eine Entscheidung wie „schnell mergen"
  /// baut technische Schuld auf; sie leiht sich kein Geld.
  final double techDebt;
  final int tage;

  /// OEK-06 (Review 5): Die Wirkung auf die FINANZSCHULD.
  ///
  /// Getrennt von [techDebt], weil technische Schuld KEINE Verbindlichkeit
  /// ist. Eine Kreditaufnahme erhoeht die Finanzschuld, eine Tilgung senkt sie.
  final double debt;

  const OptionsWirkung({
    this.kapital = 0,
    this.qualitaet = 0,
    this.reputation = 0,
    this.bugs = 0,
    this.techDebt = 0,
    this.tage = 0,
    this.debt = 0,
  });
}

/// Eine waehlbare Option einer [Entscheidung].
class EntscheidungsOption {
  /// Stabile Kennung (fuer Guard gegen Mehrfachwahl und Tests).
  final String id;
  final String titel;

  /// Kurze, ehrliche Beschreibung des Handels — was gebe ich, was bekomme ich.
  final String handel;

  /// Die Wirkung als Delta. Wird von der Engine gebucht.
  final OptionsWirkung wirkung;

  /// Anzeigetext der Buchung im Hauptbuch (Anzeige, NICHT Kennzahl).
  final String buchungCause;

  /// Erklaerformel fuer das Hauptbuch (Nachvollziehbarkeit, #87).
  final String formel;

  /// OEK-06 (Review 5): Die Buchungsart, unter der die Wirkung im Hauptbuch
  /// steht. Standard ist die Spielerwahl ([LedgerArt.entscheidung]). Eine
  /// Finanzierung bucht dagegen als [LedgerArt.kredit]/[LedgerArt.tilgung] —
  /// sonst zaehlte ein Darlehen faelschlich als GEWINN (Kasse UND Erfolg).
  final LedgerArt art;

  const EntscheidungsOption({
    required this.id,
    required this.titel,
    required this.handel,
    required this.wirkung,
    required this.buchungCause,
    required this.formel,
    this.art = LedgerArt.entscheidung,
  });
}

/// Eine Entscheidung, die dem Spieler vorgelegt wird.
///
/// [tag] und [id] identifizieren sie eindeutig: die Engine wehrt eine
/// zweite Wahl derselben [id] ab (Guard gegen Mehrfachauswahl).
class Entscheidung {
  final String id;
  final int tag;
  final EntscheidungsArt art;
  final String titel;
  final String kontext;
  final List<EntscheidungsOption> optionen;

  const Entscheidung({
    required this.id,
    required this.tag,
    required this.art,
    required this.titel,
    required this.kontext,
    required this.optionen,
  });

  /// Die Option mit dieser Kennung — oder null.
  EntscheidungsOption? option(String optionsId) {
    for (final o in optionen) {
      if (o.id == optionsId) return o;
    }
    return null;
  }
}

/// Der Katalog der Entscheidungstypen (Spaß-Strategie 1).
///
/// Bewusst als statische Fabriken: die Texte sind Teil der Spielsprache,
/// die Wirkungen Teil des Balancings. Beide sind hier an EINER Stelle
/// nachlesbar, damit ein Test die exakte Wirkung festhalten kann.
class EntscheidungsKatalog {
  const EntscheidungsKatalog._();

  /// "Feature jetzt mergen" vs. "Refactoring".
  /// Mergen: schnell Geld, aber wenig Rufpolster, Qualitaet runter, Tech-Debt.
  /// Refactoring: kostet Geld und ZEIT, hebt Qualitaet, tilgt Debt.
  /// [b] macht das Rufpolster des Schnellzugs aus dem Balancing lesbar.
  static Entscheidung featureOderRefactoring(int tag, String feature,
          [Balancing b = const Balancing()]) =>
      Entscheidung(
        id: 'merge-$tag-$feature',
        tag: tag,
        art: EntscheidungsArt.merge,
        titel: '$feature steht bereit',
        kontext: 'Der PR ist grün. Mergen, solange er frisch ist — oder '
            'erst aufräumen, bevor er hineinwächst?',
        optionen: [
          EntscheidungsOption(
            id: 'jetzt-mergen',
            titel: 'Jetzt mergen',
            handel: 'Sofort Einnahme, aber wenig Ruf, Qualität sinkt und '
                'es entsteht Tech-Debt — die Nacharbeit wird teurer.',
            wirkung: OptionsWirkung(
              kapital: 1800,
              qualitaet: -8,
              reputation: b.schnellMergeReputation,
              techDebt: 1500,
            ),
            buchungCause: 'Entscheidung: jetzt mergen',
            formel: 'Einnahme 1800, Qualität -8, Tech-Debt +1500, '
                'Reputation ${b.schnellMergeReputation.toStringAsFixed(0)}',
          ),
          const EntscheidungsOption(
            id: 'refactoring',
            titel: 'Erst refactoring',
            handel: 'Kostet Geld und einen Tag, hebt Qualität und tilgt '
                'Tech-Debt.',
            wirkung: OptionsWirkung(
              kapital: -700,
              qualitaet: 12,
              reputation: -1,
              techDebt: -1000,
              tage: 1,
            ),
            buchungCause: 'Entscheidung: erst refactoring',
            formel: 'Kosten 700, Qualität +12, Tech-Debt -1000, +1 Tag',
          ),
        ],
      );

  /// "Bug fixen" vs. "aussitzen".
  /// Fixen: kostet Geld, Bug weg, Ruf rauf.
  /// Aussitzen: spart heute Geld, Bug wird zahlreicher, Ruf runter.
  static Entscheidung bugOderAussitzen(int tag, String bug) => Entscheidung(
        id: 'bug-$tag-$bug',
        tag: tag,
        art: EntscheidungsArt.bugfix,
        titel: 'Bug: $bug',
        kontext: 'Der Bug ist gemeldet. Jetzt bremsen und beheben — oder auf '
            'den nächsten Sprint hoffen?',
        optionen: const [
          EntscheidungsOption(
            id: 'fixen',
            titel: 'Jetzt fixen',
            handel: 'Kostet Geld, der Bug ist weg und der Ruf steigt.',
            wirkung: OptionsWirkung(kapital: -600, bugs: -1, reputation: 3),
            buchungCause: 'Entscheidung: Bug fixen',
            formel: 'Kosten 600, Bugs -1, Reputation +3',
          ),
          EntscheidungsOption(
            id: 'aussitzen',
            titel: 'Aussitzen',
            handel: 'Spart heute Geld, aber der Bug altert und der Ruf sinkt.',
            wirkung: OptionsWirkung(bugs: 1, reputation: -2, kapital: -150),
            buchungCause: 'Entscheidung: Bug aussitzen',
            formel: 'Rückstellung 150, Bugs +1, Reputation -2',
          ),
        ],
      );

  /// "Review überfliegen" vs. "gründlich".
  /// Überfliegen: schnell, Qualität leicht runter.
  /// Gründlich: kostet einen Tag, Qualität deutlich rauf.
  static Entscheidung reviewQualitaet(int tag, String feature,
          [Balancing b = const Balancing()]) =>
      Entscheidung(
        id: 'review-$tag-$feature',
        tag: tag,
        art: EntscheidungsArt.review,
        titel: 'Review: $feature',
        kontext: 'Der Diff liegt vor. Überfliegen und durchwinken — oder '
            'gründlich lesen und Zeit investieren?',
        optionen: [
          EntscheidungsOption(
            id: 'ueberfliegen',
            titel: 'Überfliegen',
            handel: 'Schnell und billig, aber die Qualität und die '
                'Zuverlässigkeit leiden (Ruf sinkt stark).',
            wirkung: OptionsWirkung(
                qualitaet: -6, reputation: b.schnellReviewReputation),
            buchungCause: 'Entscheidung: Review überflogen',
            formel: 'Qualität -6, '
                'Reputation ${b.schnellReviewReputation.toStringAsFixed(0)}',
          ),
          const EntscheidungsOption(
            id: 'gruendlich',
            titel: 'Gründlich lesen',
            handel: 'Kostet einen Tag und Geld, hebt die Qualität deutlich.',
            wirkung: OptionsWirkung(
              kapital: -400,
              qualitaet: 15,
              reputation: 2,
              tage: 1,
            ),
            buchungCause: 'Entscheidung: Review gründlich',
            formel: 'Kosten 400, Qualität +15, +1 Tag',
          ),
        ],
      );

  /// OEK-06 (Review 5): „Fremdkapital aufnehmen" vs. „ohne Kredit weiter".
  ///
  /// Der Handel ist ehrlich benannt: ein Darlehen bringt SOFORT Geld in die
  /// Kasse, kostet aber laufend Zinsen und ist eine Verbindlichkeit — kein
  /// Gewinn. Deshalb bucht die Aufnahme als [LedgerArt.kredit] (Geld OHNE
  /// Erfolg) und nicht als Spielerwahl; sonst zaehlte sie faelschlich im
  /// Ergebnis.
  static Entscheidung finanzierung(int tag, {double betrag = 20000}) =>
      Entscheidung(
        id: 'finanz-$tag',
        tag: tag,
        art: EntscheidungsArt.finanzierung,
        titel: 'Finanzierung',
        kontext: 'Die Kasse ist knapp. Fremdkapital aufnehmen — oder ohne '
            'Kredit weiterarbeiten und auf die naechste Abnahme hoffen?',
        optionen: [
          EntscheidungsOption(
            id: 'darlehen',
            titel: 'Darlehen aufnehmen',
            handel: 'Sofort ${betrag.toStringAsFixed(0)} EUR in die Kasse — '
                'dafür laufende Zinsen und eine Verbindlichkeit.',
            wirkung: OptionsWirkung(kapital: betrag, debt: betrag),
            buchungCause: 'Entscheidung: Darlehen',
            formel:
                'Aufnahme ${betrag.toStringAsFixed(0)} EUR (Verbindlichkeit)',
            art: LedgerArt.kredit,
          ),
          const EntscheidungsOption(
            id: 'ohne',
            titel: 'Ohne Kredit weiterarbeiten',
            handel: 'Keine Zinsen, keine Verbindlichkeit — aber die Kasse '
                'bleibt knapp.',
            wirkung: OptionsWirkung(),
            buchungCause: 'Entscheidung: ohne Kredit',
            formel: 'keine Wirkung',
          ),
        ],
      );

  /// OEK-08 (Review 5): Der NACHTRAG — der Kunde will eine Aenderung.
  ///
  /// Der ehrliche Handel: ANNEHMEN bringt Geld UND mehr Umfang (das Projekt
  /// wird laenger); ABLEHNEN kostet keinen Tag, aber der Kunde ist enttaeuscht.
  /// Die Einnahme laeuft ueber die KUNDENABNAHME ([LedgerArt.abnahme]) — ein
  /// Nachtrag ist ein Kundenvertrag, kein Kalender-Erloes (OEK-01).
  static Entscheidung nachtrag(
    int tag, {
    int punkte = 8,
    double preis = 2500,
    int zusatzTage = 6,
  }) =>
      Entscheidung(
        id: 'nachtrag-$tag',
        tag: tag,
        art: EntscheidungsArt.nachtrag,
        titel: 'Nachtrag',
        kontext: 'Der Kunde will $punkte Punkte mehr. Nachtraeglich einbauen — '
            'oder den Umfang halten und den Wuenschen absagen?',
        optionen: [
          EntscheidungsOption(
            id: 'annehmen',
            titel: 'Nachtrag annehmen',
            handel: 'Bringt ${preis.toStringAsFixed(0)} EUR — kostet aber '
                '$zusatzTage Tage Projektzeit.',
            wirkung: OptionsWirkung(kapital: preis, tage: zusatzTage),
            buchungCause: 'Nachtrag: angenommen',
            formel: 'Auftragseingang ${preis.toStringAsFixed(0)} EUR, '
                '+$zusatzTage Tage',
            art: LedgerArt.abnahme,
          ),
          const EntscheidungsOption(
            id: 'ablehnen',
            titel: 'Umfang halten',
            handel: 'Kein Zusatzaufwand — der Kunde ist aber enttaeuscht.',
            wirkung: OptionsWirkung(reputation: -1),
            buchungCause: 'Nachtrag: abgelehnt',
            formel: 'Reputation -1',
          ),
        ],
      );
}
