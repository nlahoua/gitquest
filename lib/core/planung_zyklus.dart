// Die Planung als ZYKLUS — ein Planning je Sprint, nicht nur fuer Sprint 1.
//
// Der alte Zustand war ein einmaliges Tutorial: ein einziger Entwurf, ein
// einziges `_planungFertig`, ein einziger Review-Tag. In einem echten
// Projekt plant das Team in JEDEM Sprint neu — mit dem, was es aus dem
// letzten Review gelernt hat.
//
// Diese Datei haelt genau den Zustand dieses Zyklus, Flutter-frei und
// damit per `dart run` pruefbar (wie dynamik.dart):
//
//   * je Sprint ein [SprintPlan] (der Entwurf),
//   * je Sprint ein Fertig-Flag (das Planning kann auch uebersprungen sein),
//   * die Erfahrungswerte (belegPunkte) aus den abgeschlossenen Reviews,
//   * das Review-Ergebnis je Sprint (die Protokollzeile),
//   * die Buchungs-Marker, damit der Review genau EINMAL bucht.
//
// Kein Zufall, keine Zeitabhaengigkeit: alles leitet sich aus der
// Zeremonienfolge des ScrumPlan ab (SIM-01).

import 'backlog.dart';
import 'maschinen_backlog.dart' show BacklogQuelle;
import 'planung.dart';
import 'projektart.dart';
import 'schaetzung.dart';
import 'scrum.dart';

/// Der Planungs-Zustand fuer das GANZE Projekt — ein Eintrag je Sprint.
///
/// Vorher lagen diese Felder als Einzelvariablen in der Shell (ein Plan,
/// ein Flag, ein Review-Ergebnis). Jetzt ist der Zyklus ein Objekt, das
/// pro Sprint adressiert wird: `entwurf(sprint.nummer)`.
class PlanungsZyklus {
  /// Laenge eines Sprints in Tagen — fuer die Kapazitaet neuer Entwuerfe.
  final int sprintTage;

  /// Die Projektart — bestimmt den Backlog aller Entwuerfe.
  final Projektart art;

  /// Der aktuelle Kalender. Waechst mit dem Verzug (Huerden) — ueber
  /// [uebernimmKalender], ohne den Planungszustand zu verlieren.
  ScrumPlan plan;

  final Map<int, SprintPlan> _entwuerfe;
  final Set<int> _fertig;

  /// Sprints, deren Planning UEBERSPRUNGEN wurde (statt abgeschlossen).
  /// Der Unterschied ist wichtig: ein abgeschlossenes Planning hat
  /// gezogene Stories, ein uebersprungenes nicht. Das Review muss das
  /// wissen, um ehrlich "kein Plan" zu urteilen statt "Sprint im Rahmen".
  final Set<int> _uebersprungen;
  final Map<int, String> _reviewErgebnis;
  final Map<int, ReviewUrteil> _reviewUrteil;
  final Set<int> _reviewGebucht;
  final Set<int> _belegUebernommen;
  final List<SchaetzPunkt> _beleg;

  /// Die IDs vollstaendig fertig abgenommener Stories. Sie kehren NICHT
  /// wieder ins Product Backlog zurueck.
  final Set<String> _erledigt;

  /// Die IDs zurueckgewanderter (unfertiger) Stories. Sie sind im
  /// naechsten Sprint erneut ziehbar — und bleiben es, bis sie fertig sind.
  final Set<String> _zurueckgewandert;

  /// TW-BRUECKE: die Tageskapazitaet aus der GEWAEHLTEN Besetzung.
  ///
  /// null = keine Wahl getroffen: jeder Entwurf nutzt den gemessenen
  /// Standardwert (3.2 P/Tag), der Bestandspfad bleibt unberuehrt. Ist der
  /// Wert gesetzt, bekommt JEDER Sprint-Entwurf diese Kapazitaet — die
  /// Wahl wirkt damit ueber das ganze Projekt, nicht nur in Sprint 1.
  final double? _kapazitaetProTagOverride;

  PlanungsZyklus._({
    required this.sprintTage,
    required this.art,
    required this.plan,
    double? kapazitaetProTagOverride,
    required Map<int, SprintPlan> entwuerfe,
    required Set<int> fertig,
    required Set<int> uebersprungen,
    required Map<int, String> reviewErgebnis,
    required Map<int, ReviewUrteil> reviewUrteil,
    required Set<int> reviewGebucht,
    required Set<int> belegUebernommen,
    required List<SchaetzPunkt> beleg,
    required Set<String> erledigt,
    required Set<String> zurueckgewandert,
  })  : _entwuerfe = entwuerfe,
        _fertig = fertig,
        _uebersprungen = uebersprungen,
        _reviewErgebnis = reviewErgebnis,
        _reviewUrteil = reviewUrteil,
        _reviewGebucht = reviewGebucht,
        _belegUebernommen = belegUebernommen,
        _beleg = beleg,
        _erledigt = erledigt,
        _zurueckgewandert = zurueckgewandert,
        // ignore: prefer_initializing_formals
        _kapazitaetProTagOverride = kapazitaetProTagOverride;

  /// Beginnt den Zyklus fuer einen [plan]. Alle Sprints sind offen; die
  /// Entwuerfe entstehen beim ersten Zugriff aus der Projektart.
  factory PlanungsZyklus.starten(
    ScrumPlan plan, {
    int sprintTage = 10,
    Projektart art = Projektart.software,
    double? kapazitaetProTagOverride,
  }) =>
      PlanungsZyklus._(
        sprintTage: sprintTage,
        art: art,
        plan: plan,
        kapazitaetProTagOverride: kapazitaetProTagOverride,
        entwuerfe: <int, SprintPlan>{},
        fertig: <int>{},
        uebersprungen: <int>{},
        reviewErgebnis: <int, String>{},
        reviewUrteil: <int, ReviewUrteil>{},
        reviewGebucht: <int>{},
        belegUebernommen: <int>{},
        beleg: <SchaetzPunkt>[],
        erledigt: <String>{},
        zurueckgewandert: <String>{},
      );

  /// Uebernimmt einen gewachsenen Kalender (Huerden-Verlaengerung). Der
  /// Planungszustand bleibt erhalten; neue Sprints starten offen.
  void uebernimmKalender(ScrumPlan neu) {
    plan = neu;
  }

  /// Der Entwurf fuer einen Sprint (legt ihn bei Bedarf an).
  ///
  /// Neue Entwuerfe bekommen den AKTUELLEN Product Backlog: fertig
  /// abgenommene Stories fehlen, zurueckgewanderte sind wieder da.
  SprintPlan entwurf(int sprintNummer) => _entwuerfe.putIfAbsent(
        sprintNummer,
        () => SprintPlan(
          nummer: sprintNummer,
          sprintTage: sprintTage,
          art: art,
          backlogOverride: backlogFuer(sprintNummer),
          kapazitaetProTagOverride: _kapazitaetProTagOverride,
          erledigt: _erledigt,
        ),
      );

  /// Bringt den Product Backlog eines Entwurfs auf den Stand nach dem
  /// Review: neue Auswahl, gezogene Stories bleiben erhalten.
  void aktualisiereBacklog(int sprintNummer) {
    final b = _entwuerfe[sprintNummer];
    if (b == null) return;
    _entwuerfe[sprintNummer] = b.mitBacklog(
      backlogFuer(sprintNummer),
      erledigt: _erledigt,
    );
  }

  /// Ersetzt den Entwurf eines Sprints (nach einem Zug).
  void setzeEntwurf(int sprintNummer, SprintPlan neu) {
    _entwuerfe[sprintNummer] = neu;
  }

  /// GP-ONB-02: Ein TRAGFAEHIGER Entwurf fuer den gefuehrten ersten Sprint.
  ///
  /// Er nimmt den Backlog des Sprints und zieht genau die Stories, die
  /// zusammenpassen: erst das Fundament, dann die davon abhaengigen
  /// Funktionen, bis die Kapazitaet erreicht ist. Keine Story ohne
  /// Grundlage, keine Ueberladung, kein Ballast — folgt der Spieler dieser
  /// Fuehrung, ist das Review positiv.
  SprintPlan gefuehrterPlan(int sprintNummer) {
    final basis = entwurf(sprintNummer);
    final kapazitaet = basis.kapazitaet;
    // Priorisierte, ziehbare Reihenfolge: Fundament zuerst, dann Muss/Soll.
    final sortiert = [...basis.backlog]..sort((a, b) {
        if (a.istFundament != b.istFundament) return a.istFundament ? -1 : 1;
        final r = a.rang.stufe.compareTo(b.rang.stufe);
        if (r != 0) return r;
        return a.titel.compareTo(b.titel);
      });
    var plan = basis;
    var verbraucht = 0;
    for (final a in sortiert) {
      if (a.istBallast) continue;
      if (verbraucht + a.punkte > kapazitaet) continue;
      if (!plan.kannZiehen(a)) continue;
      plan = plan.mitZug(a);
      verbraucht += a.punkte;
    }
    return plan;
  }

  /// Ist das Planning dieses Sprints abgeschlossen oder uebersprungen?
  /// In beiden Faellen laeuft der Sprint; der Unterschied liegt darin,
  /// OB geplant wurde (siehe [abgeschlossen] / [uebersprungen]).
  bool fertig(int sprintNummer) => _fertig.contains(sprintNummer);

  /// Wurde das Planning dieses Sprints ABGESCHLOSSEN (mit Entwurf)?
  /// False, solange das Planning offen ODER uebersprungen ist.
  bool abgeschlossen(int sprintNummer) =>
      _fertig.contains(sprintNummer) && !_uebersprungen.contains(sprintNummer);

  /// Wurde das Planning dieses Sprints UEBERSPRUNGEN (ohne Entwurf)?
  bool uebersprungen(int sprintNummer) => _uebersprungen.contains(sprintNummer);

  /// Schliesst das Planning dieses Sprints ab (mit Entwurf) — der
  /// Spieler hat Stories gezogen und den Aufwand gebucht.
  void markiereFertig(int sprintNummer) => _fertig.add(sprintNummer);

  /// Ueberspringt das Planning dieses Sprints. Der Sprint laeuft danach
  /// unveraendert; es wurde NICHTS geplant. Das Review bucht trotzdem —
  /// im echten Projekt gibt es das Review auch ohne Plan.
  void markiereUebersprungen(int sprintNummer) {
    _fertig.add(sprintNummer);
    _uebersprungen.add(sprintNummer);
  }

  /// Ist das Review dieses Sprints schon gebucht?
  bool reviewGebucht(int sprintNummer) => _reviewGebucht.contains(sprintNummer);

  void markiereReviewGebucht(int sprintNummer) =>
      _reviewGebucht.add(sprintNummer);

  /// Die Protokollzeile des Reviews — null, solange nicht gebucht.
  String? ergebnis(int sprintNummer) => _reviewErgebnis[sprintNummer];

  void setzeErgebnis(int sprintNummer, String zeile) =>
      _reviewErgebnis[sprintNummer] = zeile;

  /// Das Story-fuer-Story-Urteil des Reviews — null, solange nicht gebucht.
  ReviewUrteil? urteil(int sprintNummer) => _reviewUrteil[sprintNummer];

  void setzeUrteil(int sprintNummer, ReviewUrteil u) =>
      _reviewUrteil[sprintNummer] = u;

  /// Alle Urteile (Sprint-Nummer -> Urteil) — fuer die Anzeige.
  Map<int, ReviewUrteil> get urteile => Map.unmodifiable(_reviewUrteil);

  /// Alle Protokollzeilen (Sprint-Nummer -> Zeile) — fuer die Anzeige.
  Map<int, String> get ergebnisse => Map.unmodifiable(_reviewErgebnis);

  /// Die Erfahrungswerte fuer das NAECHSTE Planning.
  List<SchaetzPunkt> get beleg => List.unmodifiable(_beleg);

  /// Die IDs vollstaendig fertiger Stories (bleiben erledigt).
  Set<String> get erledigt => Set.unmodifiable(_erledigt);

  /// Die IDs zurueckgewanderter Stories, die noch offen sind.
  Set<String> get zurueckgewandert => Set.unmodifiable(_zurueckgewandert);

  /// Der Backlog, der im Planning von [sprintNummer] zur Auswahl steht.
  ///
  /// In Sprint 1 steht der urspruengliche Backlog bereit. Ab Sprint 2
  /// stehen alle Folgeanforderungen zur Verfuegung. Fertig abgenommene Stories
  /// fallen heraus; unfertige sind wieder da.
  List<Anforderung> backlogFuer(int sprintNummer) {
    final quelle =
        sprintNummer == 1 ? BacklogQuelle.fuer(art) : BacklogQuelle.alle(art);
    final offene = [
      for (final a in quelle)
        if (!_erledigt.contains(a.id)) a,
    ];
    if (art == Projektart.software) {
      if (offene.length < 5) {
        return [...offene, ...BacklogQuelle.wartungsStories(art, sprintNummer)];
      }
      return offene;
    }
    final ergebnis = [...offene];
    final zielPunkte =
        ((_kapazitaetProTagOverride ?? 3.2) * sprintTage).round() + 12;
    var ziehbarePunkte = ergebnis
        .where((a) => !a.istBallast && Backlog.ziehbar(a, _erledigt))
        .fold<int>(0, (sum, a) => sum + a.punkte);
    var welle = 1;
    while ((ziehbarUnter(ziehbarePunkte, zielPunkte) || ergebnis.length < 5) &&
        welle <= 4) {
      final nachschub = [
        for (final a in BacklogQuelle.wartungsStories(
          art,
          sprintNummer,
          welle: welle,
        ))
          if (!_erledigt.contains(a.id)) a,
      ];
      ergebnis.addAll(nachschub);
      ziehbarePunkte += nachschub.fold<int>(0, (sum, a) => sum + a.punkte);
      welle++;
    }
    return ergebnis;
  }

  static bool ziehbarUnter(int aktuell, int ziel) => aktuell < ziel;

  /// Verbucht das Review-Ergebnis eines Sprints: vollstaendig fertige
  /// Stories werden erledigt, alle anderen wandern zurueck ins Backlog.
  ///
  /// Genau einmal je Sprint (ueber [_belegUebernommen]-analogen Guard
  /// laeuft die Erfahrung; hier zaehlt [_reviewGebucht]).
  void verbucheReviewErgebnis(int sprintNummer, ReviewUrteil u) {
    for (final urteil in u.storyUrteile) {
      if (urteil.fertig) {
        _erledigt.add(urteil.story.id);
        _zurueckgewandert.remove(urteil.story.id);
      } else {
        _zurueckgewandert.add(urteil.story.id);
      }
    }
  }

  /// Uebernimmt die gezogenen Stories eines Sprints als Erfahrungswerte.
  /// Genau einmal je Sprint — danach kennt das Spiel den Umfang einer
  /// Story und was sie gekostet hat.
  void uebernimmErfahrung(int sprintNummer, Iterable<Anforderung> gezogen) {
    if (!_belegUebernommen.add(sprintNummer)) return;
    for (final a in gezogen) {
      _beleg.add(
        SchaetzPunkt(a.churn.toDouble(), a.punkte.toDouble(), label: a.titel),
      );
    }
  }

  /// Der Sprint, der an [tag] startet (oder null). Ein Planning gehoert an
  /// den STARTTAG eines Sprints — nicht an einen festen Tag 1.
  Sprint? sprintMitStarttag(int tag) {
    for (final s in plan.sprints) {
      if (s.startTag == tag) return s;
    }
    return null;
  }

  /// Der Sprint, dessen REVIEW-Zeremonie auf [tag] liegt (oder null).
  ///
  /// Das ist die Verallgemeinerung des alten Fixes
  /// `sprints.first.endTag - 1`: der Bewertungstag ist der Tag der
  /// REVIEW-Zeremonie des gerade abgeschlossenen Sprints. Weil die
  /// Zeremonie aus dem ScrumPlan kommt, bleibt sie auch nach einer
  /// Huerden-Verlaengerung stabil.
  Sprint? sprintMitReviewtag(int tag) {
    for (final z in plan.zeremonien) {
      if (z.art == ZeremonieArt.review && z.tag == tag) {
        final s = plan.sprintFuer(z.tag);
        if (s != null) return s;
      }
    }
    return null;
  }

  /// Das Urteil dieses Sprints — true, wenn das Planning abgeschlossen ist.
  bool istBewertbar(int sprintNummer) => fertig(sprintNummer);

  /// GP-RET-02: Der naechste Sprint nach [sprintNummer], oder null am Ende.
  Sprint? naechsterSprint(int sprintNummer) {
    for (final s in plan.sprints) {
      if (s.nummer == sprintNummer + 1) return s;
    }
    return null;
  }

  /// GP-RET-02: Ein TEASER auf den naechsten Sprint — "eins mehr", damit
  /// der Spieler nach dem Review sofort sieht, was kommt. Flutter-frei und
  /// damit testbar. Leer, wenn es keinen naechsten Sprint gibt.
  String teaser(int sprintNummer) {
    final naechster = naechsterSprint(sprintNummer);
    if (naechster == null) {
      return 'Das war der letzte Sprint — jetzt folgt das Release.';
    }
    final naechsterEntwurf = entwurf(naechster.nummer);
    final offen = naechsterEntwurf.backlog.length;
    final ziehbar =
        naechsterEntwurf.backlog.where(naechsterEntwurf.kannZiehen).length;
    return 'Nächster Sprint ${naechster.nummer}: ab Tag ${naechster.startTag} '
        '— $ziehbar von $offen Stories ziehbar. ${naechster.ziel}';
  }

  // --- ZUGRIFF FUER DEN SPIELSTAND (Serialisierung) ----------------------
  //
  // Der Spielstand muss den Zyklus vollstaendig auslesen und wieder
  // aufbauen koennen. Die folgenden Zugriffe sind bewusst SCHMAL: sie
  // legen keine neue Spielregel offen, sondern machen nur sichtbar, was
  // ohnehin im Objekt steht. Lesend, damit die UI nichts verstellen kann.

  /// Alle Sprints, zu denen ein Entwurf existiert (in aufsteigender
  /// Reihenfolge). Nur diese tragen Zustand, der gespeichert werden muss.
  List<int> get bekannteSprints => _entwuerfe.keys.toList()..sort();

  /// Alle Sprints mit abgeschlossenem Planning (in Reihenfolge).
  List<int> get fertigeSprints => _fertig.toList()..sort();

  /// Alle Sprints mit uebersprungenem Planning (in Reihenfolge).
  List<int> get uebersprungeneSprints => _uebersprungen.toList()..sort();

  /// Alle Sprints mit gebuchtem Review (in Reihenfolge).
  List<int> get reviewGebuchteSprints => _reviewGebucht.toList()..sort();

  /// Alle Sprints, deren Erfahrung uebernommen wurde (in Reihenfolge).
  List<int> get belegUebernommeneSprints => _belegUebernommen.toList()..sort();

  /// Hat der Entwurf dieses Sprints einen Backlog-Override (statt des
  /// vollen Backlogs der Projektart)?
  bool entwurfHatOverride(int sprintNummer) =>
      _entwuerfe[sprintNummer]?.backlogOverride != null;

  /// Haengt einen Erfahrungswert an — fuer die Rekonstruktion aus dem
  /// Spielstand. Einzeln, weil der Stand die Reihenfolge traegt.
  void fuegeBelegHinzu(SchaetzPunkt p) => _beleg.add(p);

  /// Markiert, dass die Erfahrung eines Sprints uebernommen wurde — fuer
  /// die Rekonstruktion (verhindert eine doppelte Uebernahme).
  void markiereBelegUebernommen(int sprintNummer) =>
      _belegUebernommen.add(sprintNummer);

  /// Setzt eine Story als fertig abgenommen — fuer die Rekonstruktion.
  void setzeErledigt(String storyId) => _erledigt.add(storyId);

  /// Setzt eine Story als zurueckgewandert — fuer die Rekonstruktion.
  void setzeZurueckgewandert(String storyId) => _zurueckgewandert.add(storyId);
}
