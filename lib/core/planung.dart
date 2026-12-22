// Die Planung als Entscheidung mit Folgen — die ENGINE-Seite.
//
// Der Backlog (backlog.dart) beschreibt, WAS es zu tun gibt und was
// wovon abhaengt. Hier steht, was eine Planungs-Entscheidung KOSTET und
// was sie im Review am Sprintende bedeutet.
//
// Zwei Buchungen, beide ueber [EconomyEngine.buche] (SIM-02), damit sie
// im Hauptbuch nachpruefbar sind:
//
//   1. [buchePlanningAufwand] — das Planning selbst kostet Zeit. Die
//      Zeremonie ist schon gebucht (scrum.dart); hier kommt der Aufwand
//      fuer die Stories dazu, die tatsaechlich besprochen wurden.
//
//   2. [bucheReviewErgebnis] — am letzten Sprinttag wird die Planung
//      gegen die Wirklichkeit gehalten. Drei Faelle, in dieser Rangfolge:
//        a) Arbeit ohne Grundlage: die Stories konnten nicht beginnen.
//           Der volle Aufwand ist Leerlauf — die haerteste Buchung.
//        b) Ueberladung: es wurde mehr gezogen als Kapazitaet da ist.
//           Der Ueberschuss wird als Ueberstunden gebucht.
//        c) Ballast: Arbeit ohne Wert. Sie kostet, was sie gekostet hat,
//           bringt aber nichts — die Gelegenheitskosten.
//
// Kein Zufall, keine Schwellen aus dem Bauch: alle Betraege leiten sich
// aus den Story Points ab, die selbst aus dem echten Churn kommen.

import 'anlagen_backlog.dart';
import 'backlog.dart';
import 'economy.dart';
import 'medizin_backlog.dart';
import 'projektart.dart';
import 'schaetzung.dart';
import 'zulassung.dart';

/// Was eine Planungs-Entscheidung kostet. Ein Ort, damit die Zahlen
/// nachpruefbar und aenderbar sind — nicht ueber die Engine verstreut.
class PlanungsKosten {
  /// Euro je Story Point, den der Kunde fuer eine FERTIG gelieferte Story
  /// zahlt (START-01). Planung erzeugt damit Umsatz statt nur Kosten:
  /// was im Review als fertig gilt, wird abgenommen. Kalibriert fuer ein
  /// nachhaltiges Projektergebnis.
  static const double euroProAbgenommenemPunkt = 430.0;

  /// Euro je Story Point, der im Planning besprochen wird.
  /// Kleine Zahl: Planning ist Aufwand, nicht Investition.
  static const double euroProBesprochenemPunkt = 40.0;

  /// Euro je Story Point Ueberladung — Ueberstunden sind teurer als
  /// regelmaessige Arbeit (Zuschlag).
  static const double euroProUeberladungsPunkt = 120.0;

  /// Euro je Story Point ohne Grundlage — der Aufwand, der verpufft.
  /// Der volle Tagessatz, denn das Team hat gearbeitet.
  static const double euroProGrundlosemPunkt = 100.0;

  /// Euro je Story Point Ballast — bezahlt, aber wertlos.
  /// Etwas guenstiger als Leerlauf: es ist Arbeit, nur ohne Nutzen.
  static const double euroProBallastPunkt = 90.0;

  /// Euro je Story Point, um den die Schaetzung daneben lag — der Preis
  /// der UNSICHEREN Schaetzung.
  ///
  /// Das ist die Folie "Schaetzgenauigkeit: Konfidenzintervall" als
  /// Buchung. Der Zusammenhang, den [bucheReviewErgebnis] herstellt:
  /// je breiter das Intervall (je weniger Vergleichswerte und je weiter
  /// die Story von ihnen entfernt), desto mehr Punkte liegen ausserhalb
  /// des Erwarteten — und die kosten.
  ///
  /// Der Satz liegt zwischen Ballast (90) und Leerlauf (100): eine
  /// ungenaue Schaetzung ist kein Totalausfall, aber sie ist teurer als
  /// wertlose Arbeit, weil sie die PLANUNG selbst kaputt macht. Wer
  /// nicht weiss, wie gross etwas ist, kann keinen Termin halten.
  static const double euroProSchaetzfehlerPunkt = 150.0;
}

/// Die Planungs- und Review-Buchungen der Engine.
extension PlanungAnwendung on EconomyEngine {
  /// Bucht den Planning-Aufwand fuer einen Sprint.
  ///
  /// [besprochenePunkte] sind die im Planning angefassten Story Points —
  /// auch die, die liegen blieben. Sie zu LESEN kostet schon Zeit; das
  /// ist der realistische Teil, den ein Spiel sonst gern vergisst.
  void buchePlanningAufwand(int tag, int sprintNummer, int besprochenePunkte) {
    final betrag = besprochenePunkte * PlanungsKosten.euroProBesprochenemPunkt;
    buche(
      tag,
      'Planning: Sprint $sprintNummer',
      '$besprochenePunkte P × '
          '${PlanungsKosten.euroProBesprochenemPunkt.toStringAsFixed(0)} EUR',
      -betrag,
      LedgerArt.planning,
    );
  }

  /// START-01 / BAL-09: Bucht die Kundenabnahme der fertig gelieferten Story
  /// Points eines Sprints und hebt die Produktqualität anteilig an.
  ///
  /// Für [Projektart.software] bleibt der Satz bit-identisch (`430 EUR/P`).
  /// Nicht-Software-Branchen wenden ihren [Projektart.ertragsFaktor] an; beim
  /// [Projektart.anlage] gilt der Einstiegssatz (`0.6`) bis zum Abschluss der
  /// `inbetriebnahme`, danach `1.0` für Betrieb und Ausbau.
  void bucheSprintAbnahme(
    int tag,
    int sprintNummer,
    int abnahmePunkte, {
    Iterable<String> erledigt = const [],
  }) {
    if (abnahmePunkte <= 0) return;
    final art = projektart ?? Projektart.software;
    final double faktor;
    final String zusatz;
    switch (art) {
      case Projektart.software:
        faktor = 1.0;
        zusatz = '';
      case Projektart.maschine:
        faktor = art.ertragsFaktor;
        zusatz = ' × ${faktor.toStringAsFixed(1)} (${art.bezeichnung})';
      case Projektart.anlage:
        if (erledigt.contains('inbetriebnahme')) {
          faktor = 1.0;
          zusatz = ' (${art.bezeichnung}, Betrieb)';
        } else {
          faktor = art.ertragsFaktor;
          zusatz =
              ' × ${faktor.toStringAsFixed(1)} (${art.bezeichnung}, Aufbau)';
        }
      case Projektart.medizinprodukt:
        faktor = art.ertragsFaktor;
        zusatz = ' × ${faktor.toStringAsFixed(1)} (${art.bezeichnung})';
    }
    final betrag =
        abnahmePunkte * PlanungsKosten.euroProAbgenommenemPunkt * faktor;
    abnahme(
      tag,
      'Abnahme Sprint $sprintNummer',
      betrag,
      formel: '$abnahmePunkte P × '
          '${PlanungsKosten.euroProAbgenommenemPunkt.toStringAsFixed(0)} EUR'
          '$zusatz',
    );
    s.setzeFuerEngine(
      quality: (s.quality + abnahmePunkte * 0.19).clamp(0, 100),
      techDebt: (s.techDebt - abnahmePunkte * 22.0).clamp(0, 999999),
    );
  }

  /// Bucht den anteiligen wiederkehrenden Bestandsertrag eines Sprints für
  /// bestandsgetragene Projektarten ([Projektart.anlage],
  /// [Projektart.medizinprodukt]).
  ///
  /// - [Projektart.anlage]: erst ab erledigter `inbetriebnahme`.
  /// - [Projektart.medizinprodukt]: erst ab freigegebener Zulassung
  ///   ([Zulassung.betriebFreigegeben]). Vorher exakt `0 EUR`.
  void bucheBestandsErtrag(
    int tag,
    int sprintNummer, {
    required int sprintTage,
    required Iterable<String> erledigt,
  }) {
    final art = projektart;
    if (art == null || !art.lebtVomBestand || sprintTage <= 0) return;
    final erledigtSet = erledigt.toSet();
    final int einheiten;
    switch (art) {
      case Projektart.anlage:
        if (!erledigtSet.contains('inbetriebnahme')) return;
        einheiten = 1 +
            AnlagenBacklog.betrieb
                .where((b) => erledigtSet.contains(b.id))
                .length;
      case Projektart.medizinprodukt:
        if (!Zulassung.betriebFreigegeben(art, erledigtSet)) return;
        einheiten = 1 +
            MedizinBacklog.betrieb
                .where((b) => erledigtSet.contains(b.id))
                .length;
      case Projektart.software:
      case Projektart.maschine:
        return;
    }
    final monatsErtrag = Zulassung.bestandsErtrag(
      art,
      einheiten: einheiten,
      monat: 1,
      erledigt: erledigtSet,
    );
    if (monatsErtrag <= 0) return;
    final betrag = monatsErtrag * (sprintTage / 30.0);
    abnahme(
      tag,
      'Bestandsertrag Sprint $sprintNummer',
      betrag,
      formel: '$einheiten Betriebsstufen × '
          '${art.bestandsErtragProMonat.toStringAsFixed(0)} EUR/Mon. '
          '× ($sprintTage/30)',
    );
  }

  /// Bucht das Ergebnis des Reviews am letzten Sprinttag.
  ///
  /// RANGFOLGE (Korrektur nach Messung):
  ///   1. Arbeit ohne Grundlage — immer zuerst. Das ist kein Mengen-,
  ///      sondern ein Kategoriefehler: die Arbeit konnte nicht beginnen.
  ///   2. Danach entscheidet die HOEHE, nicht die Fallart. Ein Sprint
  ///      mit 63 P Ueberstunden und 9 P Ballast ist ein Ueberstunden-
  ///      Sprint, kein Ballast-Sprint. GEMESSEN: vorher wurden im
  ///      Worst Case 9 P Ballast gebucht (1.080 EUR) statt 63 P
  ///      Ueberstunden (7.560 EUR) — Bestrafung nach 1/7 des Schadens.
  ///      Eine Regel "nach Schaden" ist die einzige, die ein Spieler
  ///      nachvollziehen kann.
  ///
  /// Rueckgabe: die deutsche Zeile fuer das Review-Protokoll.
  String bucheReviewErgebnis(int tag, SprintPlan plan) {
    final punkte = plan.gezogenePunkte;
    final kapazitaet = plan.kapazitaet;
    final ohneGrundlage = plan.punkteOhneGrundlage;
    final ballast = plan.ballastPunkte;
    final ueber = plan.ueberladung;

    // EIN LEERER SPRINT IST KEIN "IM RAHMEN". Ohne gezogene Story wurde
    // nichts besprochen, nichts gebaut, nichts abgenommen. Das darf NCHT
    // als gelungener Sprint durchgehen (sonst waere Nichtstun besser als
    // ehrlich Ueberspringen). Es wird NICHTS gebucht — es gibt nichts zu
    // bewerten — und der Text sagt genau das. Diese Pruefung steht VOR
    // allen anderen: nichts zu tun schlaegt jede andere Regel.
    if (plan.gezogen.isEmpty) {
      final geplanteTage = (s.projektTage - s.releaseVerzug).clamp(1, 9999);
      final maxVerzug = (geplanteTage * 0.5).floor();
      final neuerVerzug = (s.releaseVerzug + 2).clamp(0, maxVerzug);
      final verzugDelta = neuerVerzug - s.releaseVerzug;
      s.setzeFuerEngine(
        releaseVerzug: neuerVerzug,
        projektTage: s.projektTage + verzugDelta,
        quality: (s.quality - 3.5).clamp(0, 100),
        techDebt: s.techDebt + 450.0,
      );
      return 'Kein Plan: 0 Stories gezogen — nichts abgenommen, '
          'nichts gebucht (+$verzugDelta Tage Verzug, Qualität −3,5 durch fehlende Sprint-Planung).';
    }

    if (ohneGrundlage > 0) {
      final betrag = ohneGrundlage * PlanungsKosten.euroProGrundlosemPunkt;
      buche(
        tag,
        'Review: Arbeit ohne Grundlage',
        '$ohneGrundlage P × '
            '${PlanungsKosten.euroProGrundlosemPunkt.toStringAsFixed(0)} EUR',
        -betrag,
        LedgerArt.review,
      );
      return 'Arbeit ohne Grundlage: $ohneGrundlage P verpufft '
          '(${betrag.toStringAsFixed(0)} EUR)';
    }

    // Ab hier: die Grundlage stimmt. Es wird der TEURERE Schaden gebucht.
    final ueberBetrag =
        ueber > 0 ? ueber * PlanungsKosten.euroProUeberladungsPunkt : 0.0;
    final ballastBetrag = ballast * PlanungsKosten.euroProBallastPunkt;

    if (ueberBetrag >= ballastBetrag && ueber > 0) {
      buche(
        tag,
        'Review: Überstunden',
        '$ueber P über Kapazität × '
            '${PlanungsKosten.euroProUeberladungsPunkt.toStringAsFixed(0)} EUR',
        -ueberBetrag,
        LedgerArt.review,
      );
      final rest = ballast > 0 ? ' (dazu $ballast P Ballast)' : '';
      return 'Sprint überzogen: $punkte/$kapazitaet P, '
          '$ueber P Überstunden '
          '(${ueberBetrag.toStringAsFixed(0)} EUR)$rest';
    }

    if (ballastBetrag > 0) {
      buche(
        tag,
        'Review: Ballast',
        '$ballast P ohne Wert × '
            '${PlanungsKosten.euroProBallastPunkt.toStringAsFixed(0)} EUR',
        -ballastBetrag,
        LedgerArt.review,
      );
      return 'Ballast gebaut: $ballast P ohne Wert '
          '(${ballastBetrag.toStringAsFixed(0)} EUR)';
    }

    return 'Sprint im Rahmen: $punkte/$kapazitaet P — '
        'keine Zusatzkosten.';
  }

  // --- Schaetzgenauigkeit: die Folie als Mechanik ----------------------

  /// Die Vergleichswerte fuer die Schaetzgenauigkeit.
  ///
  /// Sie entstehen NICHT aus dem Plan, sondern aus der bisherigen
  /// Erfahrung: (Umfang, Punkte) schon gelieferter Stories. Ohne sie
  /// gibt es kein Intervall — und ohne Intervall keinen Schaetzfehler.
  /// Deshalb ist die Liste ein Parameter, kein Feld.
  double schaetzfehlerPunkte(
    SprintPlan plan, {
    List<double> xs = const [],
    List<double> ys = const [],
  }) {
    if (plan.gezogen.isEmpty) return 0;

    // Der Plan wird Item fuer Item gegen die Regression gehalten.
    // Genau das ist die Herleitung: nicht "irgendwie unsicher", sondern
    // "um so viel Punkte daneben, wie das Intervall breit war".
    var summe = 0.0;
    for (final a in plan.gezogen) {
      final s = Schaetzgenauigkeit.fuer(
        xNeu: a.churn.toDouble(),
        fallbackPunkte: a.punkte.toDouble(),
        xs: xs,
        ys: ys,
      );
      // Ein Item OHNE Grundlage hat gar kein Intervall. Die Folie sagt
      // dann auch: die Zahl ist nicht belastbar. Hier wird sie konkret:
      // der Unsicherheitszuschlag ist volle Breite.
      final zuschlag = s.hatGrundlage ? s.range : a.punkte.toDouble();
      summe += zuschlag;
    }
    return summe;
  }

  /// Bucht den Preis der ungenauen Schaetzung im Review.
  ///
  /// RANGFOLGE: NACH der fehlenden Grundlage. Das ist keine Dublette —
  /// die Buchungen sagen zwei verschiedene Dinge:
  ///   * ohne Grundlage — die Arbeit konnte nicht BEGINNEN.
  ///   * Schaetzfehler — die Arbeit lief, aber die Schaetzung hat die
  ///     Planung gefaehrdet. Das ist die Lehre der Folie.
  String bucheSchaetzfehler(
    int tag,
    SprintPlan plan, {
    List<double> xs = const [],
    List<double> ys = const [],
  }) {
    final punkte = schaetzfehlerPunkte(plan, xs: xs, ys: ys);
    if (punkte <= 0) return '';

    // Ob die Schaetzung auf Messung beruht, ist eine Eigenschaft der
    // VERGLEICHSWERTE, nicht des einzelnen Items. Deshalb wird sie hier
    // EINMAL bestimmt — vorher hat jedes Item mit fehlender Grundlage
    // den Text "ohne Grundlage" gesetzt, auch wenn es Messwerte gab.
    final hatMessung = xs.length >= 3;
    final betrag = punkte * PlanungsKosten.euroProSchaetzfehlerPunkt;
    final ohneGrundlage = !hatMessung && plan.punkteOhneGrundlage > 0
        ? ' (davon ${plan.punkteOhneGrundlage} P ohne Vergleichswert)'
        : '';
    buche(
      tag,
      'Review: ungenaue Schätzung',
      '${punkte.toStringAsFixed(1)} P ausserhalb des Intervalls × '
          '${PlanungsKosten.euroProSchaetzfehlerPunkt.toStringAsFixed(0)} EUR',
      -betrag,
      LedgerArt.reviewSchaetzung,
    );
    return 'Schätzung zu ungenau: ${punkte.toStringAsFixed(1)} P daneben'
        '$ohneGrundlage (${betrag.toStringAsFixed(0)} EUR)';
  }
}

/// Das Urteil über EINE Story im Review: fertig oder nicht fertig.
///
/// Das Review ist ein GATE, keine Note. Jede gezogene Story bekommt ein
/// binaeres Urteil, begruendet aus drei Quellen — alle deterministisch:
///
///   1. KAPAZITAET — ist die Story ueberhaupt dran? Bei Ueberladung
///      bleibt die hintere Arbeit liegen (wer alles zieht, schafft
///      nicht alles). Die ersten Stories gelten als bearbeitet, bis
///      die Kapazitaet aufgebraucht ist.
///   2. GRUNDLAGE — eine Story ohne Voraussetzung im Sprint konnte gar
///      nicht begonnen werden. Sie ist nie fertig.
///   3. BUGS — eine Story, an der ein gemeldeter Bug haengt, ist nicht
///      abgenommen. Die Bugs des Sprints kommen von aussen herein (die
///      Engine kennt sie), damit bleibt das Urteil nachpruefbar.
///
/// Ballast allein macht eine Story NICHT unfertig — er ist wertlos, aber
/// er kann fertig gebaut sein. Das ist der Unterschied zwischen Wert und
/// Zustand; das Review bewertet BEIDES getrennt.
class StoryUrteil {
  final Anforderung story;
  final bool fertig;

  /// Der Grund, in einem Satz — warum fertig oder warum nicht.
  final String grund;

  const StoryUrteil(this.story, this.fertig, this.grund);
}

/// Das komplette Review-Ergebnis eines Sprints: die Urteile je Story, die
/// Kennzahlen und das Kundenfeedback.
class ReviewUrteil {
  /// Das Urteil je gezogener Story, in Zieh-Reihenfolge.
  final List<StoryUrteil> storyUrteile;

  /// Die fertigen Stories.
  List<Anforderung> get fertigeStories => [
        for (final u in storyUrteile)
          if (u.fertig) u.story
      ];

  /// Die NICHT fertigen Stories — sie wandern zurueck ins Product Backlog.
  List<Anforderung> get offeneStories => [
        for (final u in storyUrteile)
          if (!u.fertig) u.story
      ];

  /// Punkte, die als fertig abgenommen wurden.
  int get fertigePunkte => fertigeStories.fold(0, (s, a) => s + a.punkte);

  /// Punkte, die offen bleiben.
  int get offenePunkte => offeneStories.fold(0, (s, a) => s + a.punkte);

  /// Deterministisches Kundenfeedback (kein LLM). Es nennt zuerst, was
  /// fehlt — ein Kunde lobt ungern, bevor er sein Geld wert sieht.
  final String kundenfeedback;

  const ReviewUrteil({
    required this.storyUrteile,
    required this.kundenfeedback,
  });

  /// Alle Story-Urteile als Protokollzeilen, z.B.
  /// "[FERTIG] Auth-Flow" / "[NICHT FERTIG] Dashboard — Grund".
  List<String> get protokoll => [
        for (final u in storyUrteile)
          '[${u.fertig ? 'FERTIG' : 'NICHT FERTIG'}] ${u.story.titel}'
              '${u.fertig ? '' : ' — ${u.grund}'}',
      ];
}

/// Die Review-Bewertung: Story fuer Story fertig/nicht fertig — plus
/// Kundenfeedback. Flutter-frei, damit per `dart run` pruefbar.
extension ReviewGate on EconomyEngine {
  /// Beurteilt einen Sprint. [sprintBugs] sind die im Sprint aufgetretenen
  /// Bug-Meldungen (Kontext, keine Geheimnisse) — eine Story, an der ein
  /// Bug haengt, wird nicht abgenommen.
  ReviewUrteil beurteileSprint(
    SprintPlan plan, {
    Iterable<String> sprintBugs = const [],
  }) {
    final gezogen = plan.gezogen;
    final kapazitaet = plan.kapazitaet;
    final bugs = sprintBugs.map((b) => b.toLowerCase()).toList();

    // Wie viel Kapazitaet ist uebrig, waehrend die Stories durchlaufen?
    // Die Zieh-Reihenfolge ist die Prioritaet: was zuerst gezogen wurde,
    // wird zuerst bearbeitet. Ist die Kapazitaet aufgebraucht, bleibt der
    // Rest liegen.
    var verbraucht = 0;
    final urteile = <StoryUrteil>[];
    // Die Voraussetzungen MUESSEN fertig sein, damit eine Story beginnen
    // kann. Deshalb erst die Grundlage pruefen, dann die Kapazitaet.
    final fertigeIds = <String>{};

    for (final a in gezogen) {
      final fehlend = Backlog.fehlendeVoraussetzungen(
        a,
        [...gezogen.map((x) => x.id), ...plan.erledigt],
      );
      final grundlageOk = fehlend.isEmpty;
      final kapazitaetOk = verbraucht + a.punkte <= kapazitaet;
      final bug = bugs.any((b) => b.contains(a.titel.toLowerCase()));

      final grund = !grundlageOk
          ? 'Voraussetzung fehlt: '
              '${fehlend.join(', ')}'
          : bug
              ? 'Offener Bug hängt an der Story'
              : !kapazitaetOk
                  ? 'Kapazität aufgebraucht — nicht mehr dran'
                  : '';

      final fertig = grund.isEmpty;
      if (fertig) {
        verbraucht += a.punkte;
        fertigeIds.add(a.id);
      }
      urteile.add(StoryUrteil(a, fertig, grund));
    }

    final ergebnis = ReviewUrteil(
      storyUrteile: urteile,
      kundenfeedback: _kundenfeedback(plan, urteile, fertigeIds, bugs),
    );
    return ergebnis;
  }

  /// Deterministisches Kundenfeedback. Der Kunde redet in Geld und Zahlen
  /// — nie in Team-Jargon. Reihenfolge: erst die Luecke, dann das Lob.
  String _kundenfeedback(
    SprintPlan plan,
    List<StoryUrteil> urteile,
    Set<String> fertigeIds,
    List<String> bugs,
  ) {
    if (urteile.isEmpty) {
      return 'Der Kunde sieht nichts Neues. Das Review war leer.';
    }
    final offen = [
      for (final u in urteile)
        if (!u.fertig) u.story
    ];
    final fertig = [
      for (final u in urteile)
        if (u.fertig) u.story
    ];
    final fertigePunkte = fertig.fold(0, (s, a) => s + a.punkte);

    if (offen.isEmpty) {
      return 'Alles abgenommen: ${fertig.length} Stories, '
          '$fertigePunkte P. Weiter so.';
    }

    final ohneGrundlage =
        offen.where((a) => !Backlog.ziehbar(a, fertigeIds)).length;
    final teile = <String>[];
    teile.add(
        '${offen.length} von ${urteile.length} Stories sind nicht fertig.');
    if (ohneGrundlage > 0) {
      teile.add('$ohneGrundlage davon standen auf keiner Grundlage — '
          'dafür zahlen wir nicht.');
    }
    if (bugs.isNotEmpty) {
      teile.add('Wir kennen ${bugs.length} offene '
          '${bugs.length == 1 ? 'Meldung' : 'Meldungen'} an diesen Stories.');
    }
    teile.add('Abgenommen: ${fertig.length} Stories, $fertigePunkte P.');
    return teile.join(' ');
  }
}
