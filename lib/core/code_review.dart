// CR-04/CR-06/CR-07: Auslöser, Takt, Bonushöhe und Schwierigkeit der
// Code-Rätsel — reine Logik, kein Flutter.
//
// WARUM HIER UND NICHT IN DER ENGINE
//   Der Katalog ist reine Daten, die Auswahl deterministisch. Takt, Bonus und
//   Stufenfolge sind kleine, gut testbare Regeln — als eigene Datei bleiben
//   sie getrennt von der Wirtschafts-Engine (economy.dart) und damit
//   headless pruefbar.

import 'dart:math' as math;

import 'backlog.dart';
import 'code_raetsel.dart';
import 'code_raetsel_katalog.dart';
import 'economy.dart';
import 'git_flow.dart';

/// Ein Teammitglied, das eine Review- oder Lernaufgabe stellt (SP-05).
class TeamMitgliedAutor {
  final String name;
  final String rolle;
  final String avatar;
  final String kuerzel;

  const TeamMitgliedAutor({
    required this.name,
    required this.rolle,
    required this.avatar,
    required this.kuerzel,
  });

  /// Standard-Teammitglieder aus den Kernrollen.
  static const List<TeamMitgliedAutor> standardTeam = [
    TeamMitgliedAutor(
      name: 'Alex',
      rolle: 'Senior-Entwickler',
      avatar: '👨‍💻',
      kuerzel: 'AL',
    ),
    TeamMitgliedAutor(
      name: 'Sam',
      rolle: 'Entwickler',
      avatar: '👩‍💻',
      kuerzel: 'SA',
    ),
    TeamMitgliedAutor(
      name: 'Kim',
      rolle: 'Junior-Entwickler',
      avatar: '🧑‍💻',
      kuerzel: 'KI',
    ),
    TeamMitgliedAutor(
      name: 'Robin',
      rolle: 'Werkstudent',
      avatar: '🎓',
      kuerzel: 'RO',
    ),
    TeamMitgliedAutor(
      name: 'Mika',
      rolle: 'Softwarearchitekt',
      avatar: '🏛️',
      kuerzel: 'MI',
    ),
    TeamMitgliedAutor(
      name: 'Chris',
      rolle: 'Testleitung',
      avatar: '🔍',
      kuerzel: 'CH',
    ),
  ];

  /// Wählt deterministisch (SIM-01) ein Teammitglied für einen Tag und PR-Titel.
  static TeamMitgliedAutor waehleFuerPr({
    required int tag,
    required String prTitel,
    List<TeamMitgliedAutor>? pool,
  }) {
    final list = (pool != null && pool.isNotEmpty) ? pool : standardTeam;
    final hash = prTitel.codeUnits.fold(0, (a, b) => a + b);
    final index = (tag + hash).abs() % list.length;
    return list[index];
  }
}

/// Eine konkrete Review-Anfrage im Spielverlauf (CR-04 / FIX-01 / SP-05).
class ReviewAnfrage {
  final int anfrageTag;
  final String prTitel;
  final CodeRaetsel raetsel;
  final int bonus;
  final String autorName;
  final String autorRolle;
  final String autorAvatar;
  final String autorKuerzel;

  const ReviewAnfrage({
    required this.anfrageTag,
    required this.prTitel,
    required this.raetsel,
    required this.bonus,
    this.autorName = 'Alex',
    this.autorRolle = 'Senior-Entwickler',
    this.autorAvatar = '👨‍💻',
    this.autorKuerzel = 'AL',
  });
}

/// Ermittelt die aktuell offene Review-Anfrage (oder null, wenn keine offen ist).
///
/// Regeln (FIX-01):
/// - Review-Aufgaben entstehen NUR nach einem gemergten PR ([gemergtePrs]).
/// - Takt folgt [reviewAnfrageTage]: max 1 pro Tag, max 3 pro Sprint.
/// - Eine offene Anfrage verfällt nach 3 Spieltagen ([aktuellerTag - anfrageTag <= 3]).
/// - Bereits beantwortete Aufgaben ([beantworteteRaetsel] bzw. [erledigteAnfrageTage])
///   erscheinen nicht mehr als offene Anfrage.
ReviewAnfrage? ermittleOffeneReviewAnfrage({
  required List<SimEvent> gemergtePrs,
  required int aktuellerTag,
  required int sprintTage,
  required String seed,
  required int stufe,
  required double tagesPersonalkosten,
  Set<String> beantworteteRaetsel = const {},
  Set<int> erledigteAnfrageTage = const {},
  Map<String, String>? storyThemenTags,
  GitFlowGraph? gitGraph,
}) {
  final gueltigeMerges =
      gemergtePrs.where((pr) => pr.day <= aktuellerTag).toList();
  if (gueltigeMerges.isEmpty) return null;

  final anfrageTage = reviewAnfrageTage(
    mergedTage: gueltigeMerges.map((p) => p.day).toList(),
    sprintTage: sprintTage > 0 ? sprintTage : 10,
    proTag: 1,
    proSprint: 3,
  );

  for (var i = 0; i < anfrageTage.length; i++) {
    final aTag = anfrageTage[i];
    if (aTag > aktuellerTag) continue;

    // Wurde diese Anfrage bereits beantwortet?
    final istErledigt = erledigteAnfrageTage.contains(aTag) ||
        (erledigteAnfrageTage.isEmpty && beantworteteRaetsel.length > i);
    if (istErledigt) continue;

    // Verfällt nach 3 Spieltagen
    if (aktuellerTag - aTag > 3) continue;

    final pr = gueltigeMerges.lastWhere(
      (p) => p.day == aTag,
      orElse: () => gueltigeMerges.last,
    );

    final istBug = pr.title.toLowerCase().contains('bug') ||
        pr.title.toLowerCase().contains('fehler') ||
        pr.type == EventType.bugFixed;
    final istHotfix = pr.title.toLowerCase().contains('hotfix');

    final storyThema = storyThemenTags?[pr.title] ??
        Backlog.alle
            .cast<Anforderung?>()
            .firstWhere(
              (a) =>
                  a!.titel.toLowerCase() == pr.title.toLowerCase() ||
                  a.id.toLowerCase() == pr.title.toLowerCase(),
              orElse: () => null,
            )
            ?.tag ??
        Anforderung.ermittleThemaTag(pr.title);

    CodeRaetsel? raetsel;
    if (gitGraph != null) {
      final gitAufgabe = GitFlow.aufgabeAusLage(gitGraph);
      if (gitAufgabe != null && !beantworteteRaetsel.contains(gitAufgabe.id)) {
        raetsel = gitAufgabe;
      }
    }

    raetsel ??= CodeRaetselKatalog.waehleFuerStory(
      storyTitel: pr.title,
      themenTag: storyThema,
      istBug: istBug,
      istHotfix: istHotfix,
      stufe: stufe,
      seed: seed,
      tag: aTag,
      beantwortet: beantworteteRaetsel,
    );
    if (raetsel == null) return null;

    final bonus = reviewBonusBetrag(
      stufe: raetsel.stufe,
      tagesPersonalkosten: tagesPersonalkosten,
    ).toInt();

    final autor = TeamMitgliedAutor.waehleFuerPr(
      tag: aTag,
      prTitel: pr.title,
    );

    return ReviewAnfrage(
      anfrageTag: aTag,
      prTitel: pr.title,
      raetsel: raetsel,
      bonus: bonus,
      autorName: autor.name,
      autorRolle: autor.rolle,
      autorAvatar: autor.avatar,
      autorKuerzel: autor.kuerzel,
    );
  }

  return null;
}

/// CR-06: Der Bonus eines Raetsels.
///
/// Bonus = Stufenfaktor (1..3) × Basis. Basis = ein Viertel der TAGES-
/// Personalkosten, gerundet auf 50 EUR. So waechst der Bonus mit der Firma,
/// ohne die Wirtschaft zu kippen.
double reviewBonusBetrag({
  required int stufe,
  required double tagesPersonalkosten,
}) {
  final basis = (tagesPersonalkosten / 4 / 50).round() * 50.0;
  return stufe * basis;
}

/// CR-04: Der Takt der Review-Anfragen.
///
/// Nach einem gemergten PR KANN eine Anfrage entstehen — aber hoechstens
/// eine pro Spieltag und drei pro Sprint. Die Grenzen kommen aus der
/// Balance-Konfiguration ([proTag], [proSprint]).
///
/// [sprintTage] ist die Laenge eines Sprints; [mergedTage] die Spieltage,
/// an denen ein PR gemergt wurde. Rueckgabe: die Tage, an denen eine
/// Anfrage entsteht (deterministisch, ein Tag -> hoechstens eine).
List<int> reviewAnfrageTage({
  required List<int> mergedTage,
  required int sprintTage,
  int proTag = 1,
  int proSprint = 3,
}) {
  final tage = <int>[];
  final imSprint = <int, int>{};
  for (final tag in mergedTage.toSet().toList()..sort()) {
    if (tage.where((t) => t == tag).length >= proTag) continue;
    final sprint = tag ~/ sprintTage;
    if ((imSprint[sprint] ?? 0) >= proSprint) continue;
    tage.add(tag);
    imSprint[sprint] = (imSprint[sprint] ?? 0) + 1;
  }
  return tage;
}

/// CR-07 / FIX-03: Die Schwierigkeit passt sich an.
///
/// Start auf Stufe 1. Höchstens eine Stufe pro Sprint. Innerhalb einer Stufe
/// müssen alle Themen gesehen worden sein, bevor es aufwärts geht.
/// Drei richtige in Folge heben die Stufe (wenn erlaubt), zwei falsche senken sie.
/// Die Stufe bleibt in [1, 3].
class RaetselStufe {
  int _stufe;
  int _richtigeInFolge = 0;
  int _falscheInFolge = 0;
  int _letzterAufstiegSprint;

  RaetselStufe([this._stufe = 1, this._letzterAufstiegSprint = -1]);

  int get stufe => _stufe;
  int get letzterAufstiegSprint => _letzterAufstiegSprint;

  /// Meldet eine Antwort und passt die Stufe an.
  void meldeAntwort({
    required bool richtig,
    int sprint = 0,
    bool alleThemenGesehen = true,
  }) {
    if (richtig) {
      _richtigeInFolge++;
      _falscheInFolge = 0;
      final darfSteigen = _letzterAufstiegSprint < sprint && alleThemenGesehen;
      if (_richtigeInFolge >= 3 && darfSteigen) {
        if (_stufe < 3) {
          _stufe++;
          _letzterAufstiegSprint = sprint;
        }
        _richtigeInFolge = 0;
      }
    } else {
      _falscheInFolge++;
      _richtigeInFolge = 0;
      if (_falscheInFolge >= 2) {
        _stufe = math.max(1, _stufe - 1);
        _falscheInFolge = 0;
      }
    }
  }
}

/// CR-10: Die Statistik der Code-Raetsel — geloest/versucht, Quote je Thema,
/// schwaichstes Thema und der Bonus gesamt.
class RaetselStatistik {
  final int versucht;
  final int geloest;

  /// Quote je Thema (Thema -> 0..1). Nur Themen mit mindestens einem Versuch.
  final Map<String, double> quoteJeThema;

  /// Das Thema mit der niedrigsten Quote (null = noch keine Versuche).
  final String? schwaichstesThema;

  /// Der Bonus gesamt aus den `reviewBonus`-Buchungen.
  final double bonusGesamt;

  const RaetselStatistik({
    required this.versucht,
    required this.geloest,
    required this.quoteJeThema,
    required this.schwaichstesThema,
    required this.bonusGesamt,
  });

  /// CR-10: Die Summe aller `reviewBonus`-Buchungen — die eine Quelle fuer
  /// den Bonus gesamt (kein zweiter Rechenweg).
  static double bonusGesamtAus(List<LedgerEntry> ledger) => ledger
      .where((l) => l.art == LedgerArt.reviewBonus)
      .fold<double>(0, (a, l) => a + l.amount);

  /// Rechnet die Statistik aus den beantworteten/geloesten Raetseln und
  /// dem Hauptbuch. [themaVon] ordnet einer Raetsel-ID ihr Thema zu.
  factory RaetselStatistik.aus({
    required Set<String> beantwortet,
    required Set<String> geloest,
    required double bonusGesamt,
    required String? Function(String raetselId) themaVon,
  }) {
    final versucheJeThema = <String, int>{};
    final richtigJeThema = <String, int>{};
    for (final id in beantwortet) {
      final thema = themaVon(id) ?? 'Sonstiges';
      versucheJeThema[thema] = (versucheJeThema[thema] ?? 0) + 1;
      if (geloest.contains(id)) {
        richtigJeThema[thema] = (richtigJeThema[thema] ?? 0) + 1;
      }
    }
    final quote = <String, double>{};
    String? schwaichstes;
    var niedrigste = double.infinity;
    for (final e in versucheJeThema.entries) {
      final q = (richtigJeThema[e.key] ?? 0) / e.value;
      quote[e.key] = q;
      if (q < niedrigste) {
        niedrigste = q;
        schwaichstes = e.key;
      }
    }
    return RaetselStatistik(
      versucht: beantwortet.length,
      geloest: geloest.length,
      quoteJeThema: quote,
      schwaichstesThema: schwaichstes,
      bonusGesamt: bonusGesamt,
    );
  }
}
