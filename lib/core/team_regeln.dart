// Team-Regeln — SP-01: weniger, aber groessere Entscheidungen.
//
// DAS PROBLEM
//   Der bisherige Tagesrhythmus legte dem Spieler im Wechsel Merge-, Bug-
//   und Review-Fragen vor: jede fuer sich klein, keine davon eine echte
//   Weichenstellung. Ein Spieler, der alle fuenf Tage dieselbe Sache
//   entscheidet, entscheidet nichts mehr — er klickt.
//
// DIE LOESUNG
//   Aus den Tagesfragen wird eine TEAM-REGEL: einmal festgelegt, gilt sie
//   fuer jeden Tag, bis der Spieler sie aendert. Die Regel ist das
//   HANDELSVERHAELTNIS in Reinform und ohne Rauschen (z. B. „alles sofort
//   mergen" gegen „immer erst aufraeumen"). Damit bleibt pro Sprint Platz
//   fuer wenige, grosse Situations-Entscheidungen (siehe situationen.dart)
//   statt fuer viele kleine Klicks.
//
//   Aendern ist JEDERZEIT moeglich — eine Regel ist kein Zug, sondern eine
//   Haltung. Sie gilt ab dem naechsten Tag.
//
// Reiner Dart, keine Flutter-Abhaengigkeit.

import 'economy.dart';
import 'entscheidung.dart' show OptionsWirkung;

export 'economy.dart' show Balancing;

/// Die drei wiederkehrenden Tagesfragen, die zu Regeln werden.
enum Regelart {
  /// Merge: sofort mergen gegen erst refactoring.
  merge,

  /// Bug: sofort fixen gegen aussitzen.
  bug,

  /// Review: ueberfliegen gegen gruendlich lesen.
  review,
}

/// Die Haltung des Teams zu einer Frage. Genau zwei Pole — jede Regel ist
/// ein echter Handel, keine „alles gut"-Option.
enum RegelHaltung {
  /// merge: schnell / bug: aussitzen / review: ueberfliegen.
  schnell,

  /// merge: erst refactoring / bug: fixen / review: gruendlich.
  gruendlich,
}

/// Eine festgelegte Team-Regel: welche Haltung gilt fuer welche Frage.
class TeamRegel {
  final Regelart art;
  final RegelHaltung haltung;
  const TeamRegel(this.art, this.haltung);

  /// Der sichtbare Name der Regel (Chip/Badge).
  String get titel => switch ((art, haltung)) {
        (Regelart.merge, RegelHaltung.schnell) => 'Sofort mergen',
        (Regelart.merge, RegelHaltung.gruendlich) => 'Erst Refactoring',
        (Regelart.bug, RegelHaltung.schnell) => 'Bugs aussitzen',
        (Regelart.bug, RegelHaltung.gruendlich) => 'Bugs sofort fixen',
        (Regelart.review, RegelHaltung.schnell) => 'Review überfliegen',
        (Regelart.review, RegelHaltung.gruendlich) => 'Review gründlich',
      };

  /// SD-01: Ein KURZES Etikett fuer den Chip in der Kopfzeile. Der volle
  /// [titel] bleibt die Erklaerung (Tooltip); in der engen Kopfzeile braucht
  /// es eine kompakte Form, sonst laufen die drei Chips ueber.
  String get kurz => switch ((art, haltung)) {
        (Regelart.merge, RegelHaltung.schnell) => 'Merge: schnell',
        (Regelart.merge, RegelHaltung.gruendlich) => 'Merge: sauber',
        (Regelart.bug, RegelHaltung.schnell) => 'Bug: später',
        (Regelart.bug, RegelHaltung.gruendlich) => 'Bug: fixen',
        (Regelart.review, RegelHaltung.schnell) => 'Review: flott',
        (Regelart.review, RegelHaltung.gruendlich) => 'Review: gründlich',
      };

  /// Ein Satz, der den Handel ehrlich benennt.
  String get handel => switch ((art, haltung)) {
        (Regelart.merge, RegelHaltung.schnell) =>
          'Jeden PR sofort mergen: Einnahme jetzt, Qualität runter, '
              'Tech-Debt rauf.',
        (Regelart.merge, RegelHaltung.gruendlich) =>
          'Erst aufräumen, dann mergen: kostet Zeit und Geld, hält die '
              'Qualität hoch.',
        (Regelart.bug, RegelHaltung.schnell) =>
          'Bugs aussitzen: spart heute Geld, der Ruf sinkt.',
        (Regelart.bug, RegelHaltung.gruendlich) =>
          'Bugs sofort fixen: kostet Geld, hält Ruf und Qualität.',
        (Regelart.review, RegelHaltung.schnell) =>
          'Review überfliegen: schnell, aber die Qualität leidet.',
        (Regelart.review, RegelHaltung.gruendlich) =>
          'Review gründlich: kostet einen Tag, hebt die Qualität deutlich.',
      };

  /// SP-01: Die Wirkung EINES Tages unter dieser Regel — bewusst als
  /// Tagesdelta, nicht als Einmalbetrag. Die Wirkung ist kleiner als die
  /// alte Einzel-Entscheidung, weil sie jeden Tag anfaellt.
  ///
  /// [b] macht das Rufpolster aus dem Balancing lesbar (eine Quelle).
  OptionsWirkung tagesWirkung([Balancing b = const Balancing()]) =>
      switch ((art, haltung)) {
        (Regelart.merge, RegelHaltung.schnell) => OptionsWirkung(
            kapital: 600,
            qualitaet: -2.5,
            reputation: b.schnellMergeReputation / 3,
            techDebt: 500,
          ),
        (Regelart.merge, RegelHaltung.gruendlich) =>
          const OptionsWirkung(kapital: -220, qualitaet: 4, techDebt: -330),
        (Regelart.bug, RegelHaltung.schnell) =>
          const OptionsWirkung(kapital: -50, bugs: 1, reputation: -0.7),
        (Regelart.bug, RegelHaltung.gruendlich) =>
          const OptionsWirkung(kapital: -200, bugs: -1, reputation: 1),
        (Regelart.review, RegelHaltung.schnell) => OptionsWirkung(
            qualitaet: -2,
            reputation: b.schnellReviewReputation / 3,
          ),
        (Regelart.review, RegelHaltung.gruendlich) =>
          const OptionsWirkung(qualitaet: 5),
      };

  /// Die Buchungszeile im Hauptbuch.
  String buchungCause(int tag) => 'Team-Regel ($titel), Tag $tag';

  /// Die Erklaerformel fuer das Hauptbuch (#87).
  String formel(int tag) => 'Regel „$titel" angewandt am Tag $tag';
}

/// Der Regelsatz des Teams: die drei Regeln plus die Antwort auf die Frage,
/// ob an einem Tag ueberhaupt ein Merge anstand (sonst gibt es keine
/// Merge-Wirkung).
///
/// Bewusst Flutter-frei und ohne Seiteneffekt: die Klasse ENTSCHEIDET nur,
/// welche Wirkung eine Regel an einem Tag haette. Das Buchen macht die
/// Engine.
class TeamRegelsatz {
  final Map<Regelart, RegelHaltung> _haltungen;

  TeamRegelsatz._(this._haltungen);

  /// Der Standard: das Team arbeitet gruendlich, bis der Spieler etwas
  /// anderes anordnet. Das ist die ehrliche Ausgangslage — Qualitaet vor
  /// Tempo — und der staerkste Kontrast zu „alles durchwinken".
  factory TeamRegelsatz.standard() => TeamRegelsatz._({
        Regelart.merge: RegelHaltung.gruendlich,
        Regelart.bug: RegelHaltung.gruendlich,
        Regelart.review: RegelHaltung.gruendlich,
      });

  /// Rekonstruktion aus dem Spielstand.
  factory TeamRegelsatz.aus(Map<Regelart, RegelHaltung> haltungen) =>
      TeamRegelsatz._({...haltungen});

  RegelHaltung haltung(Regelart art) =>
      _haltungen[art] ?? RegelHaltung.gruendlich;

  /// SP-01: Setzt eine Regel neu. Liefert die alte Haltung zurueck (fuer
  /// „rueckgaengig") oder null, wenn sie schon so war.
  RegelHaltung? setze(Regelart art, RegelHaltung neu) {
    final alt = haltung(art);
    if (alt == neu) return null;
    _haltungen[art] = neu;
    return alt;
  }

  /// Ist ueberhaupt eine Regel von den SCHNELLEN aktiv? Fuer Anzeige/Badge.
  bool get hatSchnelleRegel =>
      _haltungen.values.any((h) => h == RegelHaltung.schnell);

  /// Alle Regeln als sichtbare Liste (feste Reihenfolge).
  List<TeamRegel> get regeln => [
        for (final a in Regelart.values) TeamRegel(a, haltung(a)),
      ];

  /// SP-01: Die Wirkung EINES Tages, wenn an diesem Tag eine Merge-Gelegenheit
  /// anstand ([hatMerge]). Ohne Merge gibt die Merge-Regel nichts — sie
  /// wartet auf den naechsten PR. Bug- und Review-Regeln wirken jeden Tag.
  List<TeamRegel> wirkendeRegelnHeute({required bool hatMerge}) => [
        if (hatMerge) TeamRegel(Regelart.merge, haltung(Regelart.merge)),
        TeamRegel(Regelart.bug, haltung(Regelart.bug)),
        TeamRegel(Regelart.review, haltung(Regelart.review)),
      ];

  /// Der kombimierte Tageseffekt (Summe der wirkenden Regeln).
  OptionsWirkung tagesWirkung(
      {required bool hatMerge, Balancing b = const Balancing()}) {
    OptionsWirkung w = const OptionsWirkung();
    for (final r in wirkendeRegelnHeute(hatMerge: hatMerge)) {
      final t = r.tagesWirkung(b);
      w = OptionsWirkung(
        kapital: w.kapital + t.kapital,
        qualitaet: w.qualitaet + t.qualitaet,
        reputation: w.reputation + t.reputation,
        bugs: w.bugs + t.bugs,
        techDebt: w.techDebt + t.techDebt,
        tage: w.tage + t.tage,
      );
    }
    return w;
  }

  /// Serialisierung — stabile Schluessel, damit der Spielstand die Regeln
  /// ueber einen App-Neustart traegt.
  Map<String, String> toJson() => {
        for (final e in _haltungen.entries) e.key.name: e.value.name,
      };

  static TeamRegelsatz fromJson(Map<String, Object?>? json) {
    if (json == null) return TeamRegelsatz.standard();
    final neu = <Regelart, RegelHaltung>{};
    for (final a in Regelart.values) {
      final v = json[a.name];
      if (v is! String) continue;
      for (final h in RegelHaltung.values) {
        if (h.name == v) neu[a] = h;
      }
    }
    if (neu.isEmpty) return TeamRegelsatz.standard();
    return TeamRegelsatz.aus(neu);
  }
}

/// SP-01: Der Entscheidungs-BUDGET eines Sprints.
///
/// Die Regel: hoechstens ZWEI Situations-Entscheidungen je Sprint. Planning
/// und Review sind Zeremonien und zaehlen nicht mit. Diese kleine Klasse
/// haelt den Zaehler und ist damit die pruefbare Grenze.
class SprintEntscheidungsBudget {
  /// Wie viele Situations-Entscheidungen ein Sprint hoechstens vorlegt.
  static const int proSprint = 2;

  final Map<int, int> _gezaehlt;

  SprintEntscheidungsBudget._(this._gezaehlt);

  /// Fuer die Rekonstruktion aus dem Spielstand (oeffentlich, weil die
  /// Serialisierung ausserhalb dieser Datei liegt).
  factory SprintEntscheidungsBudget.aus(Map<int, int> gezaehlt) =>
      SprintEntscheidungsBudget._({...gezaehlt});

  factory SprintEntscheidungsBudget.leer() => SprintEntscheidungsBudget._({});

  /// Hat der Sprint noch Platz fuer eine weitere Entscheidung?
  bool hatPlatz(int sprintNummer) => (_gezaehlt[sprintNummer] ?? 0) < proSprint;

  /// Verbucht eine vorgelegte Entscheidung. Liefert false, wenn das Budget
  /// schon erschoepft war (dann darf sie NICHT vorgelegt werden).
  bool verbuche(int sprintNummer) {
    final bisher = _gezaehlt[sprintNummer] ?? 0;
    if (bisher >= proSprint) return false;
    _gezaehlt[sprintNummer] = bisher + 1;
    return true;
  }

  int gezaehlt(int sprintNummer) => _gezaehlt[sprintNummer] ?? 0;

  Map<String, int> toJson() => {
        for (final e in _gezaehlt.entries) '${e.key}': e.value,
      };

  static SprintEntscheidungsBudget fromJson(Map<String, Object?>? json) {
    final neu = <int, int>{};
    if (json != null) {
      for (final e in json.entries) {
        final k = int.tryParse(e.key);
        final v = e.value;
        if (k != null && v is int) neu[k] = v;
      }
    }
    return SprintEntscheidungsBudget._(neu);
  }
}
