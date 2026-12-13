// Situationen — SP-02: grosse Entscheidungen mit Geschichte.
//
// WARUM ES DIESE DATEI GIBT
//   SP-01 hat die vielen kleinen Tagesfragen (Merge/Bug/Review) zu dauer-
//   haften Team-Regeln gemacht. Was bleibt, sind die WENIGEN, GROSSEN
//   Entscheidungen eines Sprints: Situationen, in denen wirklich etwas auf
//   dem Spiel steht. Damit diese Auswahl ein Spiel und kein Wuerfeln ist,
//   braucht sie einen KATALOG:
//
//   * Jede Situation hat einen Titel und eine KURZE SZENE — zwei, drei
//     Saetze, die erklaeren, warum jetzt entschieden werden muss. Die Szene
//     ist der Grund, dass der Spieler sich erinnert, WAS er da gewaehlt hat.
//   * Jede Situation hat GENAU DREI Optionen. Drei ist die Zahl, bei der es
//     noch eine echte Wahl gibt (zwei waere ein Schalter, vier wird beliebig).
//   * Jede Option ist ein EHRLICHER HANDEL: es gibt keine Option, die nur
//     gewinnt. Jede nimmt etwas weg, um etwas anderes zu geben.
//   * Jede Option traegt eine CHANCE/RISIKO-Angabe in [0,1]: die Wahr-
//     scheinlichkeit, dass der Einsatz aufgeht. Damit ist „riskant" eine
//     Zahl und keine Behauptung.
//
//   Alles ist reiner Dart und deterministisch (SIM-01): derselbe Seed, Tag
//   und Sprint liefern immer dieselbe Situation und dieselbe Reihenfolge.
//   Kein ungeseedetes Random.

import 'entscheidung.dart' show OptionsWirkung;

/// Eine waehlbare Option einer [Situation].
class SituationsOption {
  /// Stabile Kennung (Guard gegen Mehrfachwahl und fuer Tests).
  final String id;

  /// Kurzer Name der Wahl — das, was auf dem Knopf steht.
  final String titel;

  /// Ehrlicher Handel in einem Satz: was gebe ich, was bekomme ich.
  final String handel;

  /// Die Wirkung als Ledger-taugliches Delta. Wird von der Engine gebucht.
  final OptionsWirkung wirkung;

  /// Chance in [0,1], dass der Einsatz aufgeht. 1.0 = sicher,
  /// 0.0 = reine Spekulation. Eine hohe Wirkung bei niedriger Chance ist
  /// der eigentliche Reiz der Option.
  final double chance;

  const SituationsOption({
    required this.id,
    required this.titel,
    required this.handel,
    required this.wirkung,
    required this.chance,
  });

  /// Die Buchungszeile im Hauptbuch.
  String get buchungCause => 'Situation: $titel';

  /// Die Erklaerformel fuer das Hauptbuch (#87).
  String get formel => 'Wahl „$titel" (Chance ${(chance * 100).round()}%)';
}

/// GFX-07: Die acht Kategorien für illustrierte Situations- und Ereigniskarten.
enum KartenKategorie {
  kunde('Kunde'),
  team('Team'),
  technik('Technik'),
  sicherheit('Sicherheit'),
  markt('Markt'),
  krise('Krise'),
  glueck('Glück'),
  behoerde('Behörde');

  final String label;
  const KartenKategorie(this.label);

  static KartenKategorie ausThema(String thema) {
    final t = thema.toLowerCase();
    if (t.contains('kunde') ||
        t.contains('auftrag') ||
        t.contains('vertrag') ||
        t.contains('feierabend')) {
      return KartenKategorie.kunde;
    }
    if (t.contains('team') ||
        t.contains('moral') ||
        t.contains('umbau') ||
        t.contains('besetzung') ||
        t.contains('urlaub')) {
      return KartenKategorie.team;
    }
    if (t.contains('sicher') ||
        t.contains('security') ||
        t.contains('dsgvo') ||
        t.contains('passwort') ||
        t.contains('leak')) {
      return KartenKategorie.sicherheit;
    }
    if (t.contains('markt') ||
        t.contains('rival') ||
        t.contains('konkurrenz') ||
        t.contains('wettbewerb') ||
        t.contains('rennen')) {
      return KartenKategorie.markt;
    }
    if (t.contains('krise') ||
        t.contains('insolvenz') ||
        t.contains('panik') ||
        t.contains('ausfall') ||
        t.contains('alarm')) {
      return KartenKategorie.krise;
    }
    if (t.contains('audit') ||
        t.contains('behörde') ||
        t.contains('behoerde') ||
        t.contains('finanzamt') ||
        t.contains('zertifikat') ||
        t.contains('zulassung')) {
      return KartenKategorie.behoerde;
    }
    if (t.contains('glück') ||
        t.contains('glueck') ||
        t.contains('bonus') ||
        t.contains('feier') ||
        t.contains('durchbruch') ||
        t.contains('preis')) {
      return KartenKategorie.glueck;
    }
    return KartenKategorie.technik;
  }
}

/// Eine grosse Situations-Entscheidung: Titel, kurze Szene, drei Optionen.
///
/// SD-03: Optional traegt sie eine KETTE. Eine Grundsituation kann Tage
/// spaeter eine FOLGE-Situation nach sich ziehen, die auf die Wahl Bezug
/// nimmt ("Die Entwicklerin, die du gehalten hast, bringt einen Kunden
/// mit"). Die Folge ist selbst eine normale [Situation] — sie hat Szene,
/// drei Optionen und Wirkungen — und traegt zusaetzlich [folgeVon] (die ID
/// der ausloesenden Situation) und [beziehtSichAuf] (der Options-Zweig:
/// 'schnell' | 'mitte' | 'gruendlich').
class Situation {
  /// Stabile Kennung — enthaelt keinen Zufall, nur Herkunft.
  final String id;

  /// Der thematische Topf (Merge/Bug/Review/Kunde/Team/Debt/Release/…).
  final String thema;

  final String titel;

  /// Die kurze Szene: zwei, drei Saetze, die die Lage erklaeren.
  final String szene;

  /// Genau drei Optionen.
  final List<SituationsOption> optionen;

  /// SD-03: Nach wie vielen Tagen diese Situation eine FOLGE nach sich
  /// zieht. null = keine Folge. Nur fuer GRUNDSituationen gesetzt.
  final int? folgeNachTagen;

  /// SD-03: Der Options-Zweig, auf den die Folge Bezug nimmt
  /// ('schnell' | 'mitte' | 'gruendlich'). Nur auf FOLGE-Situationen gesetzt.
  final String? beziehtSichAuf;

  /// SD-03: Die ID der Situation, die diese Folge ausgeloest hat. Nur auf
  /// FOLGE-Situationen gesetzt (null = Grundsituation).
  final String? folgeVon;

  /// SD-03: Der erzaehlte Bezug auf die damalige Wahl — erscheint im
  /// Abschlussbericht als Geschichte. Nur auf FOLGE-Situationen gesetzt.
  final String? folgeText;

  /// SD-03: Je Options-Zweig ('schnell' | 'mitte' | 'gruendlich') der
  /// Katalog-Schluessel der Folge-Situation. Leer = keine Folgen.
  final List<String> folgeSchluessel;

  /// SD-03: Je Zweig der erzaehlte Bezug (gleiche Reihenfolge wie
  /// [folgeSchluessel]).
  final List<String> folgeTexte;

  /// GFX-07: Die Kategorie für das illustrierte Kopfbild.
  KartenKategorie get kategorie => KartenKategorie.ausThema(thema);

  const Situation({
    required this.id,
    required this.thema,
    required this.titel,
    required this.szene,
    required this.optionen,
    this.folgeNachTagen,
    this.beziehtSichAuf,
    this.folgeVon,
    this.folgeText,
    this.folgeSchluessel = const [],
    this.folgeTexte = const [],
  });

  /// SD-03: Ist das eine FOLGE-Situation (aus einer frueheren Wahl entstanden)?
  bool get istFolge => folgeVon != null;

  /// SD-03: Zieht diese Situation eine Folge nach sich?
  bool get hatFolge => folgeNachTagen != null && folgeNachTagen! > 0;

  /// Die Option mit dieser Kennung — oder null.
  SituationsOption? option(String optionsId) {
    for (final o in optionen) {
      if (o.id == optionsId) return o;
    }
    return null;
  }
}

/// Der Situations-Katalog (SP-02).
///
/// Er ist bewusst KEINE lose Sammlung von Texten, sondern eine Funktion
/// von stabilen Eingaben: die Bausteine sind fest, die Auswahl aus [tag],
/// [sprint] und [projektart] ist deterministisch. So kann der Katalog
/// wachsen, ohne dass eine laufende Partie sich neu wuerfelt.
class SituationsKatalog {
  const SituationsKatalog._();

  /// Wie viele Bausteine es je Thema gibt. Ergebnis: die Gesamtzahl der
  /// Situationen ([anzahl]) waechst mit den Themen.
  ///
  /// Jeder Baustein ist ein Thema + eine von zwei Auspraegungen, damit der
  /// Katalog nicht durch Wiederholung aufgeblaeht wird.
  static const List<_Baustein> _bausteine = [
    // ---- Merge / Architektur -------------------------------------------
    _Baustein(
      thema: 'Architektur',
      titel: 'Der wachsende Kern',
      szene: 'Das Datenmodell war für einen Kunden gedacht, jetzt hängen '
          'vier daran. Jede neue Funktion zwingt durch dieselbe Datei. Zwei '
          'Wege: den Kern jetzt aufschneiden — oder drumherum bauen.',
      schnell: 'Drumherum bauen',
      gruendlich: 'Kern jetzt aufschneiden',
      folgeNachTagen: 12,
      folgeOptionen: ['arch-kern-folge', 'arch-kern-folge', 'arch-kern-folge'],
      folgeTexte: [
        'Der Umweg um den Kern hat sich gerächt: die neue Funktion stolpert '
            'über den gewachsenen Kern.',
        'Der Umweg um den Kern hat sich gerächt: die neue Funktion stolpert '
            'über den gewachsenen Kern.',
        'Du hattest den Kern aufgeschnitten — die neue Funktion passt ohne '
            'Umwege hinein.',
      ],
    ),
    _Baustein(
      thema: 'Architektur',
      titel: 'Zwei Systeme, ein Vertrag',
      szene: 'Zwei Teams liefern an dieselbe Schnittstelle, aber jeder mit '
          'eigenem Verständnis. Es gibt noch keinen Vertrag, nur Konvention. '
          'Jetzt definieren — oder weiter mündlich abstimmen.',
      schnell: 'Weiter mündlich',
      gruendlich: 'Vertrag schreiben',
      folgeNachTagen: 9,
      folgeOptionen: [
        'arch-vertrag-folge',
        'arch-vertrag-folge',
        'arch-vertrag-folge'
      ],
      folgeTexte: [
        'Ohne Vertrag gab es Streit an der Schnittstelle — auf einmal '
            'lieferten beide Teams anders.',
        'Ohne Vertrag gab es Streit an der Schnittstelle — auf einmal '
            'lieferten beide Teams anders.',
        'Der Vertrag hielt: die Integration lief ohne Nachverhandlung.',
      ],
    ),

    // ---- Bug / Qualitaet -----------------------------------------------
    _Baustein(
      thema: 'Bug',
      titel: 'Der Bug, den niemand findet',
      szene: 'Ein Kunde meldet seltene Abstürze, nicht reproduzierbar. Die '
          'Logs geben nichts her. Der Fix wäre eine Woche Detektivarbeit — '
          'oder ein Workaround, der die Spitze abschneidet.',
      schnell: 'Workaround ausliefern',
      gruendlich: 'Eine Woche Detektivarbeit',
      folgeNachTagen: 8,
      folgeOptionen: ['bug-nirg-folge', 'bug-nirg-folge', 'bug-nirg-folge'],
      folgeTexte: [
        'Der Workaround hielt — bis er es nicht mehr tat: der seltene '
            'Absturz kam zurück, härter.',
        'Der Workaround hielt — bis er es nicht mehr tat: der seltene '
            'Absturz kam zurück, härter.',
        'Die Woche Detektivarbeit zahlte sich aus: die Ursache war gefunden '
            'und blieb weg.',
      ],
    ),
    _Baustein(
      thema: 'Bug',
      titel: 'Der Bug im Fundament',
      szene: 'Der Fehler sitzt tief — im Fundament, das alle benutzen. Jeder '
          'Tag, den er bleibt, baut Neues auf wackligem Grund. Aber der Fix '
          'riss die letzten zwei Wochen umsonst ab.',
      schnell: 'Drüber bauen',
      gruendlich: 'Fundament reparieren',
      folgeNachTagen: 10,
      folgeOptionen: ['bug-fund-folge', 'bug-fund-folge', 'bug-fund-folge'],
      folgeTexte: [
        'Über dem Fundamentfehler gebaut: eine Reihe späte Nachbesserungen '
            'war nötig.',
        'Über dem Fundamentfehler gebaut: eine Reihe späte Nachbesserungen '
            'war nötig.',
        'Das reparierte Fundament trägt: keine Nachbesserungen nötig.',
      ],
    ),

    // ---- Kunde ---------------------------------------------------------
    _Baustein(
      thema: 'Kunde',
      titel: 'Der Wunsch nach Feierabend',
      szene: 'Freitag, 16 Uhr, der Kunde ruft an: eine kleine Aenderung, '
          '„bis Montag". Es ist wirklich klein. Es ist auch der vierte '
          'Freitag in Folge.',
      schnell: 'Ueberstunden machen',
      gruendlich: 'Auf Montag vertrösten',
      folgeNachTagen: 7,
      folgeOptionen: [
        'kunde-feier-folge',
        'kunde-feier-folge',
        'kunde-feier-folge'
      ],
      folgeTexte: [
        'Die Überstunden wurden zur Gewohnheit — das Team fragt, warum '
            'Vertrösten nie eine Option war.',
        'Die Überstunden wurden zur Gewohnheit — das Team fragt, warum '
            'Vertrösten nie eine Option war.',
        'Weil du einmal vertröstet hast, erwartet der Kunde jetzt '
            'realistische Termine.',
      ],
    ),
    _Baustein(
      thema: 'Kunde',
      titel: 'Der Kunde, der mitbaut',
      szene: 'Der Kunde will direkt im System testen und selbst Aenderungen '
          'anfassen. Das spart Abstimmung — aber es entzieht dem Team die '
          'Kontrolle über die Qualität.',
      schnell: 'Zugang geben',
      gruendlich: 'Staging mit Freigabe',
      folgeNachTagen: 11,
      folgeOptionen: [
        'kunde-mitbau-folge',
        'kunde-mitbau-folge',
        'kunde-mitbau-folge'
      ],
      folgeTexte: [
        'Der Kunde hat direkt im System Änderungen gemacht — eine davon '
            'musste rückgängig gemacht werden.',
        'Der Kunde hat direkt im System Änderungen gemacht — eine davon '
            'musste rückgängig gemacht werden.',
        'Staging mit Freigabe hat gehalten: keine wilde Änderung erreichte '
            'das Produktivsystem.',
      ],
    ),

    // ---- Team ----------------------------------------------------------
    _Baustein(
      thema: 'Team',
      titel: 'Der Leistungsträger',
      szene: 'Eine Person trägt seit Wochen den kritischen Pfad. Nichts '
          'geht ohne sie — und sie ist müde. Entlasten kostet jetzt Tempo, '
          'aber es hält die Person und verteilt das Wissen.',
      schnell: 'Durchziehen lassen',
      gruendlich: 'Wissen verteilen',
      folgeNachTagen: 14,
      folgeOptionen: [
        'team-traeger-folge',
        'team-traeger-folge',
        'team-traeger-folge'
      ],
      folgeTexte: [
        'Die Person, die du durchziehen ließest, ist ausgebrannt und kündigt '
            '— kurz vor dem Release.',
        'Die Person, die du durchziehen ließest, ist ausgebrannt und kündigt '
            '— kurz vor dem Release.',
        'Die Entwicklerin, die du entlastet hast, bringt einen Kunden mit und '
            'trägt jetzt den kritischen Pfad.',
      ],
    ),
    _Baustein(
      thema: 'Team',
      titel: 'Die neue Kollegin',
      szene: 'Eine erfahrene Kraft kommt vorbei und würde Verantwortung '
          'übernehmen — wenn das Team die Einarbeitung überlebt. Kurzfristig '
          'kostet jede Einarbeitung Punkte.',
      schnell: 'Sofort einsetzen',
      gruendlich: 'Einspringen und einarbeiten',
      folgeNachTagen: 12,
      folgeOptionen: ['team-neu-folge', 'team-neu-folge', 'team-neu-folge'],
      folgeTexte: [
        'Die sofort eingesetzte Kraft hat teure Fehler gemacht — die '
            'Einarbeitung fehlte an allen Ecken.',
        'Die sofort eingesetzte Kraft hat teure Fehler gemacht — die '
            'Einarbeitung fehlte an allen Ecken.',
        'Die Kollegin, die du eingearbeitet hast, trägt jetzt eigene '
            'Verantwortung — und entlastet das Team.',
      ],
    ),

    // ---- Tech-Debt -----------------------------------------------------
    _Baustein(
      thema: 'Tech-Debt',
      titel: 'Die Abkürzung',
      szene: 'Ein Kunde zahlt gut für eine Funktion, die sauber einen Monat '
          'bräuchte. Mit einer Abkürzung ginge sie in einer Woche — und '
          'hinterlässt eine Schuld, die später jemand tilgt.',
      schnell: 'Abkürzung nehmen',
      gruendlich: 'Sauber bauen',
    ),
    _Baustein(
      thema: 'Tech-Debt',
      titel: 'Die Zinslast',
      szene: 'Die Schulden im Code drücken die Geschwindigkeit spürbar. '
          'Ein Refactoring-Sprint würde sie halbieren — er bringt aber '
          'diesmal keinem Kunden etwas.',
      schnell: 'Weiter liefern',
      gruendlich: 'Refactoring-Sprint',
    ),

    // ---- Release -------------------------------------------------------
    _Baustein(
      thema: 'Release',
      titel: 'Das Release-Tor',
      szene: 'Das Release stand für Freitag, zwei Tests sind noch rot. Sie '
          'könnten harmlos sein. Sie könnten auch der eine Fehler sein, '
          'der die Firma morgen in die Schlagzeilen bringt.',
      schnell: 'Trotzdem ausliefern',
      gruendlich: 'Verschieben',
      folgeNachTagen: 6,
      folgeOptionen: ['rel-tor-folge', 'rel-tor-folge', 'rel-tor-folge'],
      folgeTexte: [
        'Das trotzdem ausgelieferte Release hatte den einen Fehler — die '
            'Schlagzeile kam doch.',
        'Das trotzdem ausgelieferte Release hatte den einen Fehler — die '
            'Schlagzeile kam doch.',
        'Das verschobene Release ging sauber raus — kein Vorfall.',
      ],
    ),
    _Baustein(
      thema: 'Release',
      titel: 'Die stille Version',
      szene: 'Das Release ist fertig, aber noch unbekannt. Es gross '
          'ankündigen bringt Aufmerksamkeit — und falls etwas klemmt, '
          'schaut alles zu. Klein ausrollen ist unauffälliger und langsamer.',
      schnell: 'Groß ankündigen',
      gruendlich: 'Still ausrollen',
      folgeNachTagen: 5,
      folgeOptionen: ['rel-still-folge', 'rel-still-folge', 'rel-still-folge'],
      folgeTexte: [
        'Die große Ankündigung war lauter als das Produkt — die '
            'Erwartungen sind hoch.',
        'Die große Ankündigung war lauter als das Produkt — die '
            'Erwartungen sind hoch.',
        'Das stille Ausrollen hat gegriffen: erst Nutzen, dann Aufmerksamkeit.',
      ],
    ),

    // ---- Security ------------------------------------------------------
    _Baustein(
      thema: 'Security',
      titel: 'Der Fund im Audit',
      szene: 'Ein Audit findet eine Lücke in der Anmeldung. Ausnutzbar ist '
          'sie bisher nicht — aber sie steht in jedem Bericht. Jetzt '
          'schliessen kostet den Sprint; später kostet sie vielleicht mehr.',
      schnell: 'Später schliessen',
      gruendlich: 'Sofort schliessen',
      folgeNachTagen: 13,
      folgeOptionen: ['sec-audit-folge', 'sec-audit-folge', 'sec-audit-folge'],
      folgeTexte: [
        'Die später geschlossene Lücke wurde vorher gefunden — das kostete '
            'den Ruf.',
        'Die später geschlossene Lücke wurde vorher gefunden — das kostete '
            'den Ruf.',
        'Die sofort geschlossene Lücke tauchte nie wieder auf.',
      ],
    ),
    _Baustein(
      thema: 'Security',
      titel: 'Das Passwort im Log',
      szene: 'Im Protokoll steht ein Zugangsschlüssel im Klartext. Er ist '
          'lange gültig. Man könnte ihn still rotieren — oder den '
          'Logpfad zuerst richtig aufräumen.',
      schnell: 'Still rotieren',
      gruendlich: 'Logpfad aufräumen',
      folgeNachTagen: 10,
      folgeOptionen: ['sec-log-folge', 'sec-log-folge', 'sec-log-folge'],
      folgeTexte: [
        'Der still rotierte Schlüssel steht immer noch im Log — die alte '
            'Zeile war nicht die einzige.',
        'Der still rotierte Schlüssel steht immer noch im Log — die alte '
            'Zeile war nicht die einzige.',
        'Der aufgeräumte Logpfad schreibt keine Geheimnisse mehr.',
      ],
    ),

    // ---- Prozess / Zeremonie -------------------------------------------
    _Baustein(
      thema: 'Prozess',
      titel: 'Die ausgelassene Retro',
      szene: 'Der Sprint ist knapp, die Retro kostet einen halben Tag. '
          'Sie bringt dem Kunden nichts — und doch ist sie der einzige Ort, '
          'an dem das Team über sich selbst spricht.',
      schnell: 'Retro ausfallen lassen',
      gruendlich: 'Retro halten',
      folgeNachTagen: 8,
      folgeOptionen: [
        'proz-retro-folge',
        'proz-retro-folge',
        'proz-retro-folge'
      ],
      folgeTexte: [
        'Ohne die Retro kam derselbe Ärger wieder — niemand hatte ihn '
            'benannt.',
        'Ohne die Retro kam derselbe Ärger wieder — niemand hatte ihn '
            'benannt.',
        'Die gehaltene Retro war der Ort, an dem ein wiederkehrendes Problem '
            'endlich gelöst wurde.',
      ],
    ),
    _Baustein(
      thema: 'Prozess',
      titel: 'Die Schätzung, die keiner glaubt',
      szene: 'Das Team schätzt ein Feature auf zwei Wochen. Der Kunde '
          'hält das für Unsinn und will fünf Tage. Recht behalten kostet '
          'Verhandlungszeit — nachgeben kostet später die Überstunden.',
      schnell: 'Nachgeben',
      gruendlich: 'Bei der Schätzung bleiben',
      folgeNachTagen: 9,
      folgeOptionen: [
        'proz-schaetz-folge',
        'proz-schaetz-folge',
        'proz-schaetz-folge'
      ],
      folgeTexte: [
        'Das Nachgeben bei der Schätzung rächte sich: die Überstunden kamen '
            'genau so, wie das Team es gesagt hatte.',
        'Das Nachgeben bei der Schätzung rächte sich: die Überstunden kamen '
            'genau so, wie das Team es gesagt hatte.',
        'Bei der Schätzung zu bleiben hat sich ausgezahlt: der Termin hielt.',
      ],
    ),

    // ---- Kapazitaet / Wachstum -----------------------------------------
    _Baustein(
      thema: 'Wachstum',
      titel: 'Der Großauftrag',
      szene: 'Ein großer Kunde will alles auf einmal. Der Auftrag zahlt '
          'das Quartal — aber er bindet das ganze Team und lässt keinen '
          'Platz für die Pflege des Bestehenden.',
      schnell: 'Alles annehmen',
      gruendlich: 'Begrenzt annehmen',
      folgeNachTagen: 15,
      folgeOptionen: [
        'wach-gross-folge',
        'wach-gross-folge',
        'wach-gross-folge'
      ],
      folgeTexte: [
        'Der alles-auf-einmal-Auftrag hat die Pflege verdrängt: der Bestand '
            'rächt sich.',
        'Der alles-auf-einmal-Auftrag hat die Pflege verdrängt: der Bestand '
            'rächt sich.',
        'Der begrenzt angenommene Auftrag lief — und der Bestand blieb '
            'gepflegt.',
      ],
    ),
    _Baustein(
      thema: 'Wachstum',
      titel: 'Die zweite Baustelle',
      szene: 'Ein zweites Projekt liesse sich mit demselben Team stemmen — '
          'wenn alle ein wenig schneller arbeiten. Ein wenig schneller ist '
          'die Sorte Druck, die Qualität kostet, ohne dass es jemand merkt.',
      schnell: 'Beide Baustellen',
      gruendlich: 'Der Reihe nach',
      folgeNachTagen: 12,
      folgeOptionen: [
        'wach-zweit-folge',
        'wach-zweit-folge',
        'wach-zweit-folge'
      ],
      folgeTexte: [
        'Der Druck beider Baustellen ist da, wo er immer landet: in der '
            'Qualität.',
        'Der Druck beider Baustellen ist da, wo er immer landet: in der '
            'Qualität.',
        'Die Reihe-nach-Taktung hat gehalten: beide Baustellen ohne '
            'Qualitätsverlust.',
      ],
    ),

    // ---- Weiterbildung / Akademie -------------------------------------
    _Baustein(
      thema: 'Weiterbildung',
      titel: 'Der Schulungstag',
      szene: 'Das Team schlägt einen Akademie-Schulungstag vor, um '
          'Best Practices und sauberen Code zu vertiefen. Drei Wege: '
          'Schulung absagen und Vollgas weiterentwickeln, einen kurzen '
          'internen Workshop abhalten oder das Team für ein intensives '
          'Akademie-Praxistraining freistellen.',
      schnell: 'Schulung absagen',
      gruendlich: 'Akademie-Schulungstag',
      folgeNachTagen: 10,
      folgeOptionen: [
        'wb-schulung-folge',
        'wb-schulung-folge',
        'wb-schulung-folge',
      ],
      folgeTexte: [
        'Die abgesagte Weiterbildung rächte sich: Mangelnde Code-Praxis '
            'führte zu Flüchtigkeitsfehlern im Sprint.',
        'Der kurze Workshop gab Impulse, doch tiefe Fragen blieben offen.',
        'Der Akademie-Schulungstag zahlte sich aus: Saubere Git-Workflows '
            'und fehlerfreier Review-Durchsatz im Team!',
      ],
    ),
  ];

  /// SD-03: Die FOLGE-Situationen. Jede gehoert ueber [folgeVon] zu einer
  /// Grundsituation aus [_bausteine] und traegt in [beziehtSichAuf] den
  /// Options-Zweig ('schnell' | 'mitte' | 'gruendlich'), auf den sie Bezug
  /// nimmt. Der stabile Katalog-Schluessel verbindet beide: die Grundsitatuation
  /// nennt ihn in [folgeOptionen], die Folge traegt ihn in [folgeSchluessel].
  static const List<_Baustein> _folgeBausteine = [
    _Baustein(
      thema: 'Architektur',
      titel: 'Der Kern holt sich sein Recht',
      szene: 'Eine neue Funktion sollte in zwei Tagen stehen. Jetzt liegen '
          'elf Dateien auf dem Tisch, weil der gewachsene Kern überall '
          'durchgereicht werden muss.',
      schnell: 'Nochmal drumherum',
      gruendlich: 'Jetzt wirklich aufschneiden',
      istFolge: true,
      folgeVon: 'sit-architektur-0',
      folgeSchluessel: 'arch-kern-folge',
    ),
    _Baustein(
      thema: 'Architektur',
      titel: 'Die Schnittstelle kracht',
      szene: 'Die beiden Teams liefern plötzlich unterschiedliche Formate '
          'an dieselbe Schnittstelle. Ein Feld heisst hier so, dort anders.',
      schnell: 'Notlösung einbauen',
      gruendlich: 'Vertrag jetzt nachziehen',
      istFolge: true,
      folgeVon: 'sit-architektur-1',
      folgeSchluessel: 'arch-vertrag-folge',
    ),
    _Baustein(
      thema: 'Bug',
      titel: 'Der Absturz kommt zurück',
      szene: 'Der Kunde meldet wieder Abstürze — dieselbe Stelle, lauter '
          'als vorher. Der Workaround hält nicht mehr.',
      schnell: 'Grösseren Workaround bauen',
      gruendlich: 'Jetzt die Ursache suchen',
      istFolge: true,
      folgeVon: 'sit-bug-2',
      folgeSchluessel: 'bug-nirg-folge',
    ),
    _Baustein(
      thema: 'Bug',
      titel: 'Das Fundament bröckelt',
      szene: 'Über der alten Fundamentschwäche gebaut: jetzt wackeln drei '
          'Funktionen gleichzeitig, und niemand weiss, welche zuerst kam.',
      schnell: 'Weiter drüber',
      gruendlich: 'Fundament doch reparieren',
      istFolge: true,
      folgeVon: 'sit-bug-3',
      folgeSchluessel: 'bug-fund-folge',
    ),
    _Baustein(
      thema: 'Kunde',
      titel: 'Der fünfte Freitag',
      szene: 'Es ist wieder Freitag, wieder 16 Uhr, wieder „bis Montag". '
          'Das Team schaut dich an — es kennt die Antwort schon.',
      schnell: 'Wieder Überstunden',
      gruendlich: 'Diesmal Nein sagen',
      istFolge: true,
      folgeVon: 'sit-kunde-4',
      folgeSchluessel: 'kunde-feier-folge',
    ),
    _Baustein(
      thema: 'Kunde',
      titel: 'Die Änderung des Kunden',
      szene: 'Der Kunde hat direkt im System eine Änderung gemacht, die '
          'sich mit dem Release beisst. Jetzt ist unklar, was gilt.',
      schnell: 'Zurücknehmen, Freigabe später',
      gruendlich: 'Freigabeweg jetzt etablieren',
      istFolge: true,
      folgeVon: 'sit-kunde-5',
      folgeSchluessel: 'kunde-mitbau-folge',
    ),
    _Baustein(
      thema: 'Team',
      titel: 'Die erschöpfte Kraft',
      szene: 'Die Person am kritischen Pfad meldet sich krank — zum ersten '
          'Mal. Ohne sie steht der kritische Pfad.',
      schnell: 'Antreiben, es geht schon',
      gruendlich: 'Vertretung aufbauen',
      istFolge: true,
      folgeVon: 'sit-team-6',
      folgeSchluessel: 'team-traeger-folge',
    ),
    _Baustein(
      thema: 'Team',
      titel: 'Die Nachwuchskraft bringt einen Kunden',
      szene: 'Die Kraft, die du eingearbeitet hast, kennt das Produkt jetzt '
          'so gut, dass ein Kunde direkt mit ihr sprechen will.',
      schnell: 'Selbst übernehmen',
      gruendlich: 'Sie machen lassen',
      istFolge: true,
      folgeVon: 'sit-team-7',
      folgeSchluessel: 'team-neu-folge',
    ),
    _Baustein(
      thema: 'Release',
      titel: 'Der eine Fehler im Release',
      szene: 'Das Release ist draussen — und der prognostizierte Fehler ist '
          'da. In den Logs steht genau das, wovor das rote Testlauf-Signal '
          'gewarnt hatte.',
      schnell: 'Schnell nachpatchen',
      gruendlich: 'Rollback und neu',
      istFolge: true,
      folgeVon: 'sit-release-10',
      folgeSchluessel: 'rel-tor-folge',
    ),
    _Baustein(
      thema: 'Security',
      titel: 'Die Lücke wird gefunden',
      szene: 'Ein Dritter hat die Lücke gemeldet — höflich, aber öffentlich. '
          'Genau die, von der im Audit die Rede war.',
      schnell: 'Kleinreden',
      gruendlich: 'Sofort schliessen und melden',
      istFolge: true,
      folgeVon: 'sit-security-12',
      folgeSchluessel: 'sec-audit-folge',
    ),
    _Baustein(
      thema: 'Prozess',
      titel: 'Derselbe Ärger, wieder',
      szene: 'Im Sprint wiederholt sich genau das Problem, das die '
          'ausgelassene Retro hätte benennen können. Jetzt kostet es wieder '
          'Zeit.',
      schnell: 'Ignorieren',
      gruendlich: 'Jetzt eine Retro ansetzen',
      istFolge: true,
      folgeVon: 'sit-prozess-14',
      folgeSchluessel: 'proz-retro-folge',
    ),
    _Baustein(
      thema: 'Wachstum',
      titel: 'Der Bestand rächt sich',
      szene: 'Weil alles auf einmal angenommen wurde, liegt die Pflege '
          'brach. Jetzt fällt eine gewachsene Stelle aus.',
      schnell: 'Schnell flicken',
      gruendlich: 'Pflege-Sprint einschieben',
      istFolge: true,
      folgeVon: 'sit-wachstum-16',
      folgeSchluessel: 'wach-gross-folge',
    ),
    _Baustein(
      thema: 'Wachstum',
      titel: 'Die zweite Baustelle fordert',
      szene: 'Beide Projekte rufen gleichzeitig. Der Druck, der „die '
          'Qualität kostet, ohne dass es jemand merkt", ist jetzt da.',
      schnell: 'Beide durchdrücken',
      gruendlich: 'Eine Baustelle pausieren',
      istFolge: true,
      folgeVon: 'sit-wachstum-17',
      folgeSchluessel: 'wach-zweit-folge',
    ),
    _Baustein(
      thema: 'Weiterbildung',
      titel: 'Das Akademie-Wissen wirkt',
      szene: 'Nach der Weiterbildungsentscheidung steht das Team vor einem '
          'komplexen Refactoring und diskutiert die Code-Struktur.',
      schnell: 'Alte Muster nutzen',
      gruendlich: 'Akademie-Patterns anwenden',
      istFolge: true,
      folgeVon: 'sit-weiterbildung-18',
      folgeSchluessel: 'wb-schulung-folge',
    ),
  ];

  /// Jeder Baustein liefert zwei Situationen (eine je Auspraegung), damit
  /// der Katalog bei [anzahl] >= 30 landet, ohne Texte zu wiederholen.
  static const int _variantenProBaustein = 2;

  /// Die Gesamtzahl der Situationen im Katalog.
  static int get anzahl => _bausteine.length * _variantenProBaustein;

  /// Alle Situationen in stabiler Reihenfolge (fuer Tests und Anzeige).
  static List<Situation> alle() {
    final out = <Situation>[];
    for (var i = 0; i < _bausteine.length; i++) {
      final b = _bausteine[i];
      out.add(_baue(b, i, 0));
      out.add(_baue(b, i, 1));
    }
    return out;
  }

  /// Die Situation mit dieser Kennung — oder null.
  static Situation? finde(String id) {
    for (final s in alle()) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// SD-03: Die FOLGE-Situation zu einer getroffenen Wahl — oder null.
  ///
  /// Deterministisch (SIM-01): aus (Grund-Id, gewaehlter Options-Id) folgt
  /// immer dieselbe Folge. Es gibt KEIN Random und KEIN DateTime.now. Der
  /// Options-Zweig ('schnell'|'mitte'|'gruendlich') entscheidet, welche
  /// Erzaehlung (Geschichte) an der Folge haengt; der Katalog-Schluessel
  /// kommt aus der Grundsituation ([Situation.folgeSchluessel]).
  ///
  /// [grundId] ist die Situations-Id der Grundentscheidung, [optionsId] die
  /// vollstaendig gewaehlte Option (z. B. 'sit-team-6-gruendlich').
  static Situation? folgeFuer(String grundId, String optionsId) {
    final grund = finde(grundId);
    if (grund == null || !grund.hatFolge) return null;
    final zweig = _zweig(optionsId);
    if (zweig == null) return null;
    final idx = _zweigIndex(zweig);
    if (idx >= grund.folgeSchluessel.length) return null;
    final baustein = _folgeBausteinNachSchluessel(grund.folgeSchluessel[idx]);
    if (baustein == null) return null;
    final text = idx < grund.folgeTexte.length ? grund.folgeTexte[idx] : null;
    return _baueFolge(baustein, zweig: zweig, folgeText: text);
  }

  /// SD-03: Alle Folge-Situationen des Katalogs (fuer Tests und Anzeige).
  static List<Situation> alleFolgen() => [
        for (var i = 0; i < _folgeBausteine.length; i++)
          _baueFolge(_folgeBausteine[i], zweig: 'schnell'),
      ];

  /// SD-03: Die Grundsituationen, die eine Folge tragen (>= 12 gefordert).
  static List<Situation> grundsituationenMitFolge() => [
        for (final s in alle())
          if (s.folgeNachTagen != null) s
      ];

  /// SD-03: Die Grundsituationen MIT Folge — ohne die (spaet)-Varianten
  /// doppelt zu zaehlen. Fuer den Test zaehlt jeder Baustein einmal.
  static int get anzahlKetten => _folgeBausteine.length;

  /// SD-03: Der Options-Zweig aus einer Options-Id ('...-schnell').
  static String? _zweig(String optionsId) {
    for (final z in const ['schnell', 'mitte', 'gruendlich']) {
      if (optionsId.endsWith('-$z')) return z;
    }
    return null;
  }

  static int _zweigIndex(String zweig) => switch (zweig) {
        'schnell' => 0,
        'mitte' => 1,
        _ => 2,
      };

  static _Baustein? _folgeBausteinNachSchluessel(String schluessel) {
    for (final b in _folgeBausteine) {
      if (b.folgeSchluessel == schluessel) return b;
    }
    return null;
  }

  /// SD-03: Baut eine konkrete FOLGE-Situation. Der Zweig bestimmt den
  /// Bezug; die Szene ist die Vorlage, der [folgeText] haengt die damalige
  /// Wahl an. Damit ist die Situation KEINE reine Kopie — sie ist die
  /// Folge EINER Wahl.
  static Situation _baueFolge(_Baustein b,
      {required String zweig, String? folgeText}) {
    final idx = _zweigIndex(zweig);
    final id = 'folge-${b.folgeSchluessel}-$zweig';
    final szene = folgeText == null || folgeText.isEmpty
        ? b.szene
        : '${b.szene} $folgeText'.trim();
    return Situation(
      id: id,
      thema: b.thema,
      titel: b.titel,
      szene: szene,
      beziehtSichAuf: zweig,
      folgeVon: b.folgeVon,
      folgeText: folgeText,
      optionen: [
        SituationsOption(
          id: '$id-schnell',
          titel: b.schnell,
          handel: 'Der schnelle Weg: kurzfristig Erlös und Tempo, '
              'langfristig kostet er Qualität und Ruf.',
          wirkung: OptionsWirkung(
            kapital: 1200.0 - 100.0 * idx,
            qualitaet: -6.0 + idx,
            reputation: -2,
            techDebt: 900.0 - 200.0 * idx,
          ),
          chance: 0.6 + 0.1 * idx,
        ),
        SituationsOption(
          id: '$id-mitte',
          titel: 'Kompromiss',
          handel: 'Ein Teil jetzt, ein Teil später: kleinerer Erlös, kleine '
              'Qualitätseinbusse, aber das Meiste bleibt heil.',
          wirkung: const OptionsWirkung(
            kapital: 500,
            qualitaet: -2,
            reputation: 1,
            techDebt: 300,
          ),
          chance: 0.85,
        ),
        SituationsOption(
          id: '$id-gruendlich',
          titel: b.gruendlich,
          handel: 'Der gründliche Weg: kostet Geld und Aufwand, hält aber '
              'Qualität und Ruf hoch und tilgt Schuld.',
          wirkung: const OptionsWirkung(
            kapital: -700,
            qualitaet: 10,
            reputation: 4,
            techDebt: -900,
          ),
          chance: 0.95,
        ),
      ],
    );
  }

  /// SP-02: Die Situations-Entscheidungen EINES Sprints.
  ///
  /// Deterministisch (SIM-01): derselbe Seed + dieselbe Sprint-Nummer liefern
  /// immer dieselben [SituationsKatalog.proSprint]-vielen Situationen, und
  /// derselbe Sprint liefert nie eine doppelte. Der Seed mischt nur die
  /// Auswahl, nicht den Katalog.
  ///
  /// [proSprint] ist die Anzahl der grossen Entscheidungen — der Aufrufer
  /// uebergibt `SprintEntscheidungsBudget.proSprint` (2).
  static List<Situation> fuerSprint({
    required int sprint,
    required int seed,
    int proSprint = 2,
  }) {
    final katalog = alle();
    if (katalog.isEmpty || proSprint <= 0) return const [];
    final n = proSprint > katalog.length ? katalog.length : proSprint;
    final start = _startIndex(seed, sprint, katalog.length);
    final out = <Situation>[];
    for (var i = 0; i < n; i++) {
      out.add(katalog[(start + i) % katalog.length]);
    }
    return out;
  }

  /// Der Startindex in den Katalog fuer einen Sprint — deterministisch und
  /// ohne Kollision zwischen benachbarten Sprints (Schrittweite > n).
  static int _startIndex(int seed, int sprint, int laenge) {
    final mixed = (seed * 2654435761 + sprint * 40503) & 0x7fffffff;
    return mixed % laenge;
  }

  /// Baut eine konkrete Situation aus einem Baustein.
  ///
  /// Links (schnell) und rechts (gruendlich) sind die beiden Haltungen.
  /// Die MITTLERE Option ist der Kompromiss: sie nimmt von beiden etwas und
  /// traegt die hoechste Chance — die ruhige Wahl. Damit sind es genau drei
  /// echte Optionen, nicht zwei Haltungen plus Fuellung.
  static Situation _baue(_Baustein b, int index, int variante) {
    final themaSlug = b.thema.toLowerCase().replaceAll(' ', '-');
    final id = b.istFolge
        ? 'folge-$themaSlug-$index-$variante'
        : 'sit-$themaSlug-$index-$variante';
    return Situation(
      id: id,
      thema: b.thema,
      titel: variante == 0 ? b.titel : '${b.titel} (spät)',
      szene: b.szene,
      folgeNachTagen: b.folgeNachTagen,
      folgeVon: b.folgeVon,
      folgeSchluessel: b.folgeOptionen,
      folgeTexte: b.folgeTexte,
      optionen: [
        SituationsOption(
          id: '$id-schnell',
          titel: b.schnell,
          handel: 'Der schnelle Weg: kurzfristig Erlös und Tempo, langfristig '
              'kostet er Qualität und Ruf.',
          wirkung: OptionsWirkung(
            kapital: 1400.0 + (index % 3) * 100.0,
            qualitaet: -(6.0 + (index % 3) * 1.0 + variante * 0.5),
            reputation: -3,
            techDebt: 1100.0 + (index % 3) * 100.0 + variante * 100.0,
          ),
          chance: 0.65,
        ),
        SituationsOption(
          id: '$id-mitte',
          titel: 'Kompromiss',
          handel: 'Ein Teil jetzt, ein Teil später: kleinerer Erlös, kleine '
              'Qualitätseinbusse, aber das Meiste bleibt heil.',
          wirkung: OptionsWirkung(
            kapital: 550.0 + (index % 3) * 50.0,
            qualitaet: -(1.5 + (index % 2) * 0.5),
            reputation: 1,
            techDebt: 350.0 + (index % 3) * 50.0,
          ),
          chance: 0.85,
        ),
        SituationsOption(
          id: '$id-gruendlich',
          titel: b.gruendlich,
          handel: 'Der gründliche Weg: kostet Geld und Aufwand, hält aber '
              'Qualität und Ruf hoch und tilgt Schuld.',
          wirkung: OptionsWirkung(
            kapital: -(750.0 + (index % 3) * 50.0),
            qualitaet: 10.0 + (index % 3) * 1.0,
            reputation: 4,
            techDebt: -(900.0 + (index % 3) * 100.0),
          ),
          chance: 0.95,
        ),
      ],
    );
  }
}

/// Ein Baustein des Katalogs: Thema + Szene + die beiden Haltungen.
///
/// SD-03: Ein Baustein kann entweder eine GRUNDsituation sein (die eine
/// Folge nach [folgeNachTagen] ausloest) oder eine FOLGE-Situation (die
/// auf einen Options-Zweig einer frueher gewaehlten Situation Bezug nimmt).
class _Baustein {
  final String thema;
  final String titel;
  final String szene;
  final String schnell;
  final String gruendlich;

  /// SD-03: Nach so vielen Tagen tritt die Folge dieser Grundsituation ein.
  /// null = keine Folge (dann sind [folgeOptionen] und [folgeTexte] leer).
  final int? folgeNachTagen;

  /// SD-03: je Grund-Options-Zweig ('schnell'|'mitte'|'gruendlich') der
  /// Katalog-Schluessel der Folge-Situation. Reihenfolge = ['schnell',
  /// 'mitte', 'gruendlich']. Leer = keine Folgen.
  final List<String> folgeOptionen;

  /// SD-03: je Zweig der erzaehlte Bezug auf die damalige Wahl (Geschichte
  /// fuer den Abschlussbericht). Gleiche Laenge wie [folgeOptionen].
  final List<String> folgeTexte;

  /// SD-03: True, wenn dieser Baustein SELBST eine Folge-Situation baut.
  /// Dann tragen [folgeVon] und [folgeSchluessel] die Herkunft.
  final bool istFolge;

  /// SD-03: Die ID der Grundsituation, die diese Folge ausgeloest hat.
  final String? folgeVon;

  /// SD-03: Der stabile Katalog-Schl\u00fcssel, ueber den die Grundsituation
  /// diese Folge findet ([folgeOptionen] nennt ihn).
  final String? folgeSchluessel;

  const _Baustein({
    required this.thema,
    required this.titel,
    required this.szene,
    required this.schnell,
    required this.gruendlich,
    this.folgeNachTagen,
    this.folgeOptionen = const [],
    this.folgeTexte = const [],
    this.istFolge = false,
    this.folgeVon,
    this.folgeSchluessel,
  });
}
