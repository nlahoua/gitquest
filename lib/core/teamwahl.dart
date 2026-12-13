// Teamwahl — TW-01: das Team wird GEWAEHLT, nicht verordnet.
//
// WARUM ES DIESE DATEI GIBT
//   Bisher stand das Startteam fest (RollenKatalog.startteam) — der Spieler
//   bekam je Projektart drei bis vier Rollen vorgesetzt. Damit lag die
//   reichste Lektion des Spiels brach: „billig einstellen ist teuer". Man
//   kann sie niemandem zeigen, dem man die Wahl vorher abnimmt.
//
//   Diese Datei macht die Wahl spielbar — und zwar als EHRLICHEN HANDEL:
//
//   * Jede Rolle zeigt ihre WAHRHEIT: Stundensatz, Punkte/Tag, Fehleranteil,
//     Einarbeitungstage, Verweildauer. Nichts ist versteckt.
//   * Zwei Kennzahlen stehen NEBEN dem Stundensatz, weil genau sie kippen:
//     der TAGESSATZ (Rolle.satz * 8h) und der PREIS JE PUNKT
//     (Tagessatz / Punkte). Der Praktikant ist je Stunde billig und je
//     PUNKT teuer — dort liegt die Falle, und dort wird sie sichtbar.
//   * Es gibt KEIN bindendes Budget. Ein Verbot wuerde die Falle zustellen.
//     Stattdessen ein WEICHER RAHMEN: eine Empfehlung, die warnen darf —
//     die Folgen (Insolvenz, Nacharbeit) traegt der Spieler im Verlauf.
//
//   Alles ist reiner Dart und deterministisch (SIM-01): die Kosten einer
//   Besetzung sind eine feste Rechnung, kein Wuerfel. Kein ungeseedetes
//   Random.

import 'ki.dart';
import 'projektart.dart';
import 'team.dart';
import 'vertrag.dart';

/// Eine Rollenwahl mit ihrer Stueckzahl — die Bausteine einer Besetzung.
///
/// Beispiel: `Rollenwahl(nachId('senior'), 1)` ist „ein Senior".
class Rollenwahl {
  final Rolle rolle;
  final int anzahl;

  const Rollenwahl(this.rolle, [this.anzahl = 1]);

  Rollenwahl plus(int n) => Rollenwahl(rolle, (anzahl + n).clamp(0, 99));

  Rollenwahl mit(int n) => Rollenwahl(rolle, n.clamp(0, 99));

  /// Die Rollen dieser Wahl als flache Liste (fuer die Engine).
  List<Rolle> get alsRollen => [for (var i = 0; i < anzahl; i++) rolle];
}

/// Eine fertige Besetzung: die gewaehlten Rollen plus ihre ehrliche Rechnung.
///
/// Sie ist KEINE zweite Wahrheit neben [Team]. Sie liefert die Rollen, aus
/// denen die vorhandene Teamlogik (Einarbeitung, Verweildauer, Leistung je
/// Tag) die tatsaechliche Besetzung baut — genau wie `Teamkatalog.fuer`
/// heute die festen Strategien baut.
class TeamBesetzung {
  final List<Rollenwahl> wahl;

  /// Die geplante Projektzeit — noetig fuer Einarbeitung/Verweildauer.
  final int projektTage;

  /// Die KI-Ausrichtung samt Stufe (KI-01). `null` = KEIN Abo.
  ///
  /// Die Besetzung traegt das Abo, weil der Nutzer die KI als Teil des
  /// TEAMS sieht: gewaehlt wird sie neben den Rollen, gebucht wird sie
  /// neben den Gehaeltern. Default `null` haelt das alte Verhalten.
  final KiAbo? ki;

  const TeamBesetzung({
    required this.wahl,
    required this.projektTage,
    this.ki,
  });

  /// Die flachen Rollen (ohne Doppelzaehlung von Null-Wahlen).
  List<Rolle> get rollen => [
        for (final w in wahl)
          if (w.anzahl > 0) ...w.alsRollen,
      ];

  /// Wie viele Koepfe das Team hat.
  int get koepfe => rollen.length;

  /// Personalkosten pro TAG in EUR (jede Rolle 8h).
  ///
  /// Das ist die Zahl, die der Spieler taeglich spuert — unabhaengig davon,
  /// ob die Leute etwas liefern. BEWUSST OHNE KI (KI-01): die KI bekommt
  /// die eigene Zeile [kiTagessatz] und [tagessatzMitKi].
  double get tagessatz => rollen.fold(0.0, (s, r) => s + r.stundensatz * 8);

  /// Die KI-Kosten pro Tag (0 ohne Abo).
  double get kiTagessatz {
    final a = ki;
    if (a == null || !a.istAktiv) return 0;
    return a.tageskosten(_kiProjektart);
  }

  /// Personalkosten plus KI-Abo pro Tag — die erweiterte Tagessicht.
  double get tagessatzMitKi => tagessatz + kiTagessatz;

  /// Die KI-Leistung pro Tag in Punkten (0 ohne Abo/Wirkung).
  double get kiLeistung => KiLeistung.leistungProTag(
        ausrichtung: ki?.ausrichtung ?? KiAusrichtung.verstaerker,
        stufe: ki?.stufe ?? 0,
        rollen: rollen,
        art: _kiProjektart,
      );

  /// Die Gesamt-Leistung pro Tag inklusive KI-Beitrag.
  double get leistungProTagMitKi => leistungProTag + kiLeistung;

  /// Die Projektart fuer die KI-Tabelle — dieselbe Ableitung wie in
  /// [Teamwahl._artAus].
  Projektart get _kiProjektart {
    for (final r in rollen) {
      switch (r.fuerProjektart) {
        case 'maschine':
          return Projektart.maschine;
        case 'anlage':
          return Projektart.anlage;
        case 'medizinprodukt':
          return Projektart.medizinprodukt;
      }
    }
    return Projektart.software;
  }

  /// Leistung pro Tag (Punkte/Tag) zum VOLLEN Eingespieltsein.
  double get leistungProTag => RollenKatalog.teamLeistung(rollen);

  /// Fehleranteil, gewichtet nach Leistung (wie im RollenKatalog).
  double get fehleranteil => RollenKatalog.teamNacharbeit(rollen);

  /// Die ehrliche Kennzahl: EUR je geleistetem PUNKT.
  ///
  /// Genau hier kippt die Illusion: der billige Stundensatz wird teuer je
  /// Punkt, weil die Leistung je Stunde geringer ist.
  double get euroProPunkt {
    final leistung = leistungProTag;
    if (leistung <= 0) return double.infinity;
    return tagessatz / leistung;
  }

  /// Die Rollen als [TeamMitglieder] — dieselbe Konstruktion wie im
  /// [Teamkatalog]: Eintritt 0, Verweildauer je Rolle, Einarbeitung je Rolle.
  List<Mitglied> get mitglieder => [
        for (final r in rollen) Teamkatalog.besetzung(r, projektTage),
      ];

  /// Das [Team] dieser Besetzung — fuer die vorhandene Leistungsrechnung.
  ///
  /// Das gewaehlte KI-Abo wird MITGEGEBEN (KI-01), damit die Teamrechnung
  /// die KI als eigene Zeile fuehren kann. Ohne Abo ist das Team exakt wie
  /// bisher.
  Team get team => Team(
        mitglieder: mitglieder,
        projektTage: projektTage,
        ki: ki,
      );

  /// Eine Kopie dieser Besetzung mit einer anderen KI-Wahl (KI-01).
  ///
  /// Die UI setzt damit die dritte Achse, ohne die Rollen anzufassen. Eine
  /// Stufe 0 loescht das Abo (null) — so bleibt „kein Abo" ein einziger,
  /// klar unterscheidbarer Zustand.
  TeamBesetzung mitKi(KiAbo? abo) => TeamBesetzung(
        wahl: wahl,
        projektTage: projektTage,
        ki: (abo == null || !abo.istAktiv) ? null : abo,
      );

  /// Kurzurteil wie in [Team.urteil], hier aber schon auf die WAHL bezogen,
  /// damit die UI denselben Text nicht selbst formulieren muss.
  String urteil() => team.urteil();
}

/// Warum eine Besetzung gewarnt wird — als ENUM, damit die UI und die Tests
/// dieselbe Sprache sprechen.
enum Teamwarnung {
  /// Weniger als zwei Koepfe: kein Vier-Augen-Prinzip, kein Puffer.
  zuKlein,

  /// Kein Senior/erfahrene Kraft dabei: Fundamente und Streitfaelle fehlen.
  keinFundament,

  /// Spezialist gewaehlt, der in dieser Projektart nicht traegt.
  spezialistPasstNicht,

  /// Der Tagessatz liegt ueber dem empfohlenen Rahmen (weiche Warnung,
  /// KEIN Verbot).
  ueberRahmen,

  /// Mehrere Rollen mit kurzer Verweildauer: die Einarbeitung wird mehrfach
  /// bezahlt.
  fluktuation,

  /// KI-01: Ersatz-KI gewaehlt, aber KEINE Review-Kraft im Team. Nur ein
  /// HINWEIS, kein Verbot (Haltung dieser Datei: zeigen, nicht verbieten).
  kiOhneReview,

  /// KI-03: VERSTAERKER-KI gewaehlt, aber KEINE Review-Kraft im Team.
  ///
  /// WARUM ES DIESEN HINWEIS GIBT (und nicht mehr):
  ///   Die Verstaerker-KI wirkt aus Prinzip NUR mit einer pruefenden Kraft
  ///   (Senior/Architekt/Physiker) — ohne sie ist ihre Leistung exakt 0.
  ///   Das ist gewollt (siehe [KiWerte.leistungProTag]): wer prueft, holt
  ///   mehr heraus. ABER: der Spieler waehlt Verstaerker, zahlt das Abo und
  ///   sieht NICHTS wirken — das ist raetselhaft. Dieser Hinweis sagt ihm
  ///   die Regel, OHNE die Mechanik aufzuweichen. Er aendert keine Zahl,
  ///   er nimmt nur das Raetsel.
  kiVerstaerkerOhneReview;

  /// Der kurze Warn-Text fuer die UI.
  String get text => switch (this) {
        Teamwarnung.zuKlein =>
          'Weniger als zwei Kräfte: es gibt keinen Puffer, wenn eine '
              'ausfällt.',
        Teamwarnung.keinFundament =>
          'Keine erfahrene Kraft: Fundamente und Streitfälle bleiben liegen.',
        Teamwarnung.spezialistPasstNicht =>
          'Ein Spezialist passt nicht zu dieser Projektart. Er kostet '
              'seinen Satz, ohne die Arbeit zu tragen.',
        Teamwarnung.ueberRahmen =>
          'Das Team liegt über dem empfohlenen Rahmen. Das ist erlaubt — '
              'aber die Tage kosten mehr, als sie einbringen.',
        Teamwarnung.fluktuation =>
          'Mehrere Kräfte mit kurzer Verweildauer: die Einarbeitung zahlt '
              'ihr jedes Mal neu.',
        Teamwarnung.kiOhneReview =>
          'Ersatz-KI ohne prüfende Kraft: die billige KI liefert schnell, '
              'aber niemand kontrolliert sie — die Nacharbeit wächst. Ein '
              'Senior, Architekt oder Physiker fängt das auf.',
        Teamwarnung.kiVerstaerkerOhneReview =>
          'Verstärker-KI wirkt ohne Review-Kraft (Senior, Architekt oder '
              'Physiker) nicht — die KI hat niemanden, der ihre Ergebnisse '
              'prüft. Das Abo läuft, die Wirkung bleibt aus.',
      };
}

/// Der Pruefbericht zu einer Besetzung: Kennzahlen plus Warnungen.
class TeamCheck {
  final TeamBesetzung besetzung;
  final double rahmenProTag;
  final List<Teamwarnung> warnungen;

  const TeamCheck({
    required this.besetzung,
    required this.rahmenProTag,
    required this.warnungen,
  });

  bool get istSauber => warnungen.isEmpty;

  /// Liegt der Tagessatz ueber dem weichen Rahmen?
  bool get ueberRahmen => besetzung.tagessatz > rahmenProTag;

  /// Der Abstand zum Rahmen in EUR/Tag (positiv = drueber).
  double get abstand => besetzung.tagessatz - rahmenProTag;
}

/// Die Werkzeugkiste der Teamwahl — reine Funktionen, kein Zustand.
class Teamwahl {
  const Teamwahl._();

  /// Der empfohlene weiche Rahmen je Projektart (EUR pro Tag).
  ///
  /// Er ist NICHT das Startkapital und KEIN Verbot — nur die Grenze, ab der
  /// die App warnt. Bewusst am Startteam dieser Art ausgerichtet, damit der
  /// Rahmen nicht aus der Luft kommt, sondern das uebliche Mass abbildet.
  static double rahmenProTag(Projektart art) {
    final start = rollenAusStartteam(art);
    // Der Rahmen liegt 20% ueber dem ueblichen Startteam: Platz fuer eine
    // bewusste Aufstockung, aber nicht fuer ein beliebiges Wunschteam.
    return RollenKatalog.durchschnittsSatz(start) * 8 * start.length * 1.2;
  }

  /// Die Rollen des heutigen Startteams — als Vorlage/Basis.
  static List<Rolle> rollenAusStartteam(Projektart art) =>
      RollenKatalog.startteam(art);

  /// Die drei Strategien als fertige WAHLEN (One-Tap-Vorlagen).
  ///
  /// Sie sind der Anfangspunkt, nicht das Ergebnis: der Spieler darf jede
  /// Vorlage frei abwandeln. Die Vorlagen kommen aus [Teamkatalog.fuer],
  /// damit es KEINE zweite Besetzungslogik gibt.
  static List<Rollenwahl> vorlage(
          Teamstrategie strategie, Projektart art, int projektTage) =>
      _zuWahl(Teamkatalog.fuer(strategie, art, projektTage: projektTage));

  /// Wendet eine KI-Wahl auf eine vorhandene Rollenwahl an (KI-01).
  ///
  /// Eine kleine Vorlage fuer die UI: sie liefert eine [TeamBesetzung] mit
  /// den uebergebenen Rollen und dem gewaehlten Abo. So gibt es KEINE
  /// zweite Besetzungslogik in der UI.
  static TeamBesetzung kiVorlage({
    required List<Rollenwahl> wahl,
    required int projektTage,
    KiAbo? ki,
  }) =>
      TeamBesetzung(wahl: wahl, projektTage: projektTage, ki: ki);

  /// Baut aus einem fertigen [Team] die Wahl-Bausteine (Rolle -> Anzahl).
  static List<Rollenwahl> _zuWahl(Team t) {
    final zaehler = <String, int>{};
    for (final m in t.mitglieder) {
      zaehler[m.rolle.id] = (zaehler[m.rolle.id] ?? 0) + 1;
    }
    return [
      for (final e in zaehler.entries)
        Rollenwahl(RollenKatalog.nachId(e.key), e.value),
    ];
  }

  /// Prueft eine Besetzung und liefert Kennzahlen plus Warnungen.
  ///
  /// Der Bericht URTEILT NICHT und VERBIETET NICHT — er zeigt. Das ist die
  /// ganze Haltung dieser Datei: die Wahl bleibt beim Spieler.
  static TeamCheck pruefe(TeamBesetzung b) {
    final art = _artAus(b); // nur fuer den Rahmen
    final rahmen = rahmenProTag(art);
    final warnungen = <Teamwarnung>[];

    if (b.koepfe < 2) warnungen.add(Teamwarnung.zuKlein);

    final hatFundament = b.rollen.any(
        (r) => r.id == 'senior' || r.id == 'architekt' || r.id == 'physiker');
    if (!hatFundament) warnungen.add(Teamwarnung.keinFundament);

    if (b.tagessatz > rahmen) warnungen.add(Teamwarnung.ueberRahmen);

    // Fluktuation: zwei oder mehr Rollen mit Verweildauer zaehlen doppelt
    // (die Kraft UND ihr Nachfolger).
    var fluktuierend = 0;
    for (final r in b.rollen) {
      if (Teamkatalog.verweildauerFuer(r) != null) fluktuierend++;
    }
    if (fluktuierend >= 2) warnungen.add(Teamwarnung.fluktuation);

    // KI-01/KI-03: Das KI-Abo gegen die Review-Kapazitaet spiegeln.
    // Wir WARNEN — verboten ist nichts.
    final a = b.ki;
    if (a != null && a.istAktiv && KiLeistung.reviewKapazitaet(b.rollen) <= 0) {
      switch (a.ausrichtung) {
        // Ersatz ohne Pruefer ist die FALLE des billigen Weges: es wird
        // geliefert, aber niemand kontrolliert — die Nacharbeit waechst.
        case KiAusrichtung.ersatz:
          warnungen.add(Teamwarnung.kiOhneReview);
        // Verstaerker ohne Pruefer wirkt GAR NICHT. Das Abo kostet trotzdem.
        // KEIN Aufweichen der Mechanik — nur die Regel sichtbar machen.
        case KiAusrichtung.verstaerker:
          warnungen.add(Teamwarnung.kiVerstaerkerOhneReview);
      }
    }

    return TeamCheck(besetzung: b, rahmenProTag: rahmen, warnungen: warnungen);
  }

  /// Prueft zusaetzlich die Eignung der Rollen gegen eine Projektart.
  ///
  /// Getrennt von [pruefe], weil die Projektart in der Besetzung selbst
  /// nicht steht — wer sie kennt (die UI), reicht sie hier herein.
  static List<Teamwarnung> eignung(TeamBesetzung b, Projektart art) {
    final warnungen = <Teamwarnung>[];
    final unpassend = b.rollen.where((r) => !RollenKatalog.passtZu(r, art));
    for (var i = 0; i < unpassend.length; i++) {
      warnungen.add(Teamwarnung.spezialistPasstNicht);
    }
    return warnungen;
  }

  /// Der Projektart-Anker fuer den Rahmen. Die Besetzung kennt die Art nicht;
  /// wir leiten sie aus den Spezialisten ab und fallen auf Software zurueck.
  /// (Die UI ruft [pruefeMitArt], wenn sie die Art kennt.)
  static Projektart _artAus(TeamBesetzung b) {
    for (final r in b.rollen) {
      switch (r.fuerProjektart) {
        case 'maschine':
          return Projektart.maschine;
        case 'anlage':
          return Projektart.anlage;
        case 'medizinprodukt':
          return Projektart.medizinprodukt;
      }
    }
    return Projektart.software;
  }

  /// Wie [pruefe], aber mit bekannter Projektart (Eignung plus Rahmen).
  static TeamCheck pruefeMitArt(TeamBesetzung b, Projektart art) {
    final basis = pruefe(b);
    final eignungWarnungen = eignung(b, art);
    return TeamCheck(
      besetzung: b,
      rahmenProTag: rahmenProTag(art),
      warnungen: [...basis.warnungen, ...eignungWarnungen],
    );
  }
}

/// TW-03: die AUFSTOCKUNG waehrend des Spiels.
///
/// Aufstocken heisst: eine neue Kraft kommt an einem Tag [eintritt] hinzu.
/// Sie startet mit Einarbeitung bei NULL — genau das ist die Kostenfalle,
/// die der Spieler spueren soll. Es gibt KEINEN Zufall (SIM-01): die
/// Einarbeitung kommt aus [Teamkatalog.einarbeitungFuer].
class Aufstockung {
  final Rolle rolle;

  /// An welchem Projekttag die Kraft kommt.
  final int eintritt;

  /// Wie viel sie pro Tag kostet (8h) — auch waehrend der Einarbeitung.
  double get tagessatz => rolle.stundensatz * 8;

  /// Die verlorenen Punkte der Einarbeitung — die Rechnung, die der
  /// Spieler nicht aufstellt, die das Spiel aber bucht.
  double get verlorenePunkte {
    final e = Teamkatalog.einarbeitungFuer(rolle);
    return e.verlorenePunkte(rolle.punkteProTag);
  }

  /// Die bezahlten, aber verlorenen Stunden der Einarbeitung.
  double get verloreneStunden =>
      Teamkatalog.einarbeitungFuer(rolle).verloreneStunden();

  const Aufstockung(this.rolle, this.eintritt);

  /// Die neue Kraft als [Mitglied] — Einarbeitung ab [eintritt].
  Mitglied get mitglied =>
      Teamkatalog.besetzung(rolle, eintritt + verweildauer, eintritt: eintritt);

  /// Verweildauer bzw. Projektrestzeit. Da hier nur die Aufstockung zaehlt,
  /// rechnen wir mit der Rollen-Verweildauer (bzw. bis Projektende).
  int get verweildauer => Teamkatalog.verweildauerFuer(rolle) ?? 999;
}

/// TW-03: eine Entlassung. Sie ist nicht gratis — Uebergang und Abfindung
/// kosten. Genau deshalb bleibt „staendig tauschen" teuer.
class Entlassung {
  final Rolle rolle;

  /// An welchem Projekttag die Kraft geht.
  final int austritt;

  /// Die Abfindung: ein Monat Gehalt als grobe, feste Groesse.
  /// (Fest, nicht gewuerfelt — SIM-01.)
  double get abfindung => rolle.stundensatz * 8 * 20;

  const Entlassung(this.rolle, this.austritt);

  /// Die Entlassung als [Mitglied], das nur bis [austritt] bleibt.
  Mitglied mitgliedFuer(int projektTage) => Mitglied(
        rolle: rolle,
        eintrittTag: 0,
        austrittTag: austritt.clamp(2, projektTage > 2 ? projektTage : 2),
        einarbeitung: Teamkatalog.einarbeitungFuer(rolle),
      );
}

/// TW-03: Die Team-Aenderungen einer Partie — die Buecher der Aufstockungen
/// und Entlassungen. Reine Daten, keine UI.
class TeamAenderungen {
  final List<Aufstockung> aufstockungen;
  final List<Entlassung> entlassungen;

  /// Wie viele Aenderungen pro Sprint erlaubt sind. Ein Deckel, damit dies
  /// ein Handel bleibt und kein Schieberegler.
  static const int proSprint = 2;

  const TeamAenderungen({
    this.aufstockungen = const [],
    this.entlassungen = const [],
  });

  int get anzahl => aufstockungen.length + entlassungen.length;

  /// Wie oft in diesem Sprint schon geaendert wurde.
  int imSprint(int sprint, int sprintTage) => [
        ...aufstockungen
            .where((a) => sprintVon(a.eintritt, sprintTage) == sprint),
        ...entlassungen
            .where((e) => sprintVon(e.austritt, sprintTage) == sprint),
      ].length;

  /// Der Sprint, in dem ein Tag liegt (0-basiert).
  static int sprintVon(int tag, int sprintTage) =>
      sprintTage <= 0 ? 0 : tag ~/ sprintTage;

  /// Darf in diesem Sprint noch geaendert werden?
  bool darfAendern(int sprint, int sprintTage) =>
      imSprint(sprint, sprintTage) < proSprint;

  /// MEC-05: Die LAUFENDE Besetzung nach diesen Aenderungen — Startliste
  /// minus Entlassungen plus Aufstockungen.
  ///
  /// WARUM ALS METHODE UND NICHT IM AUFRUFER:
  ///   Die laufende Besetzung brauchen drei Stellen — Team-Screen,
  ///   Kapazitaet und die Buchhaltung der Engine. Baut jede Stelle die
  ///   Liste neu, laufen die Kopien derselben Regel auseinander. Diese
  ///   EINE Stelle haelt sie zusammen (Reihenfolge: Start, dann raus, dann
  ///   dazu — wer geht, zaehlt nicht mehr, wer kommt, zaehlt schon).
  List<Rolle> wendeAn(List<Rolle> start) {
    final rollen = <Rolle>[...start];
    for (final e in entlassungen) {
      rollen.remove(e.rolle);
    }
    for (final a in aufstockungen) {
      rollen.add(a.rolle);
    }
    return rollen;
  }

  /// Die Gesamtkosten der Aufstockungen (Tagessatz summiert).
  double get zusatzProTag => aufstockungen.fold(0.0, (s, a) => s + a.tagessatz);

  /// Die Abfindungen als Einmalkosten.
  double get abfindungen => entlassungen.fold(0.0, (s, e) => s + e.abfindung);

  TeamAenderungen plusAufstockung(Aufstockung a) => TeamAenderungen(
        aufstockungen: [...aufstockungen, a],
        entlassungen: entlassungen,
      );

  TeamAenderungen plusEntlassung(Entlassung e) => TeamAenderungen(
        aufstockungen: aufstockungen,
        entlassungen: [...entlassungen, e],
      );

  TeamAenderungen ohneLetzteAufstockung() => TeamAenderungen(
        aufstockungen: aufstockungen.isEmpty
            ? const []
            : aufstockungen.sublist(0, aufstockungen.length - 1),
        entlassungen: entlassungen,
      );

  TeamAenderungen ohneLetzteEntlassung() => TeamAenderungen(
        aufstockungen: aufstockungen,
        entlassungen: entlassungen.isEmpty
            ? const []
            : entlassungen.sublist(0, entlassungen.length - 1),
      );

  Map<String, dynamic> toJson() => {
        'aufstockungen': [
          for (final a in aufstockungen)
            {'rolleId': a.rolle.id, 'eintritt': a.eintritt},
        ],
        'entlassungen': [
          for (final e in entlassungen)
            {'rolleId': e.rolle.id, 'austritt': e.austritt},
        ],
      };

  factory TeamAenderungen.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TeamAenderungen();
    final auf = <Aufstockung>[];
    if (json['aufstockungen'] is List) {
      for (final item in json['aufstockungen'] as List) {
        if (item is Map) {
          final rId = (item['rolleId'] ?? item['rolle']) as String?;
          final r = RollenKatalog.alle.firstWhere(
            (val) => val.id == rId,
            orElse: () => RollenKatalog.alle.first,
          );
          final eintritt = (item['eintritt'] as num?)?.toInt() ?? 0;
          auf.add(Aufstockung(r, eintritt));
        }
      }
    }
    final ent = <Entlassung>[];
    if (json['entlassungen'] is List) {
      for (final item in json['entlassungen'] as List) {
        if (item is Map) {
          final rId = (item['rolleId'] ?? item['rolle']) as String?;
          final r = RollenKatalog.alle.firstWhere(
            (val) => val.id == rId,
            orElse: () => RollenKatalog.alle.first,
          );
          final austritt = (item['austritt'] as num?)?.toInt() ?? 0;
          ent.add(Entlassung(r, austritt));
        }
      }
    }
    return TeamAenderungen(aufstockungen: auf, entlassungen: ent);
  }
}
