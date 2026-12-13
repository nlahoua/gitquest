// NAV-06/NAV-07 & AFG-01..AFG-06: Die Heute-Karte, situative Aufgaben je Rolle,
// Eskalation über die Hierarchie und rollenbezogene Badge-Zahlen.
// Reine Ableitungen aus dem Engine-Zustand, kein Flutter, kein Zufall (SIM-01).

import 'code_review.dart';
import 'dynamik.dart';
import 'firma.dart';
import 'git_flow.dart';
import 'perspektive.dart';
import 'projektart.dart';
import 'prozess.dart';
import 'situationen.dart';

/// Die Art einer offenen Sache (NAV-07 / START-02), in Prioritäts-Reihenfolge.
enum OffeneArt {
  reichweite, // (1) Reichweite unter 5 Tagen
  sprint, // (2) Sprint nicht geplant
  entscheidung, // (3) Entscheidung offen
  release, // (4a) Release abschließen fällig
  hotfix, // (4b) Hotfix nötig
  raetsel, // (5) Rätsel offen
  pipeline, // (6) Pipeline rot (niedrigere Priorität)
}

/// AFG-01: Dringlichkeitsstufe einer situativen Aufgabe.
enum AufgabenDringlichkeit {
  info('Info', 0),
  wichtig('Wichtig', 1),
  kritisch('Kritisch', 2);

  final String label;
  final int gewicht;
  const AufgabenDringlichkeit(this.label, this.gewicht);
}

/// AFG-02: Zusätzliche situative Aufgabenarten aus vorhandenen Spielsignalen.
enum SituativesSignal {
  techDebtUeberSchwelle,
  bugAelterAlsSchwelle,
  kundenlauneFaellt,
  auslastungUeber100,
  einarbeitungLaeuft,
  rivaleFuehrt,
  forderungOffen,
  huerdeEingetreten,
  zulassungsMeilenstein,
  aufgabeDesTagesOffen,
}

/// Ein Zielbereich fuer Badges — bewusst KEIN UI-Enum, damit der Kern
/// headless bleibt. Die Shell bildet das auf die echte Bereichsleiste ab.
enum HeuteBereich { buero, werkzeuge, finanzen, team, firma }

/// AFG-01: Liefert die zuständigen Rollen für eine [OffeneArt].
/// Bei [OffeneArt.entscheidung] bestimmt die Kategorie der Situation die Rolle:
/// Kunde → CMO, Technik/Sicherheit → CTO, Team → People, sonst (Wachstum/Markt) → CEO.
List<SpielerRolle> zustaendigeRollenFuerArt(
  OffeneArt art, {
  String entscheidungsTitel = '',
}) {
  return switch (art) {
    OffeneArt.reichweite => const [SpielerRolle.cfo, SpielerRolle.ceo],
    OffeneArt.sprint => const [
        SpielerRolle.productOwner,
        SpielerRolle.scrumMaster,
        SpielerRolle.coo,
        SpielerRolle.ceo,
      ],
    OffeneArt.entscheidung => _rollenFuerEntscheidung(entscheidungsTitel),
    OffeneArt.release => const [SpielerRolle.devopsLead, SpielerRolle.coo],
    OffeneArt.hotfix => const [
        SpielerRolle.devopsLead,
        SpielerRolle.cto,
        SpielerRolle.entwickler,
      ],
    OffeneArt.raetsel => const [
        SpielerRolle.entwickler,
        SpielerRolle.qaLeitung,
      ],
    OffeneArt.pipeline => const [
        SpielerRolle.devopsLead,
        SpielerRolle.entwickler,
        SpielerRolle.cto,
      ],
  };
}

List<SpielerRolle> _rollenFuerEntscheidung(String titel) {
  if (titel.trim().isEmpty) {
    return const [
      SpielerRolle.ceo,
      SpielerRolle.cto,
      SpielerRolle.cmo,
      SpielerRolle.people,
    ];
  }
  final kat = KartenKategorie.ausThema(titel);
  return switch (kat) {
    KartenKategorie.kunde => const [
        SpielerRolle.cmo,
        SpielerRolle.productOwner
      ],
    KartenKategorie.technik || KartenKategorie.sicherheit => const [
        SpielerRolle.cto,
        SpielerRolle.feLeitung
      ],
    KartenKategorie.team => const [
        SpielerRolle.people,
        SpielerRolle.scrumMaster
      ],
    _ => const [SpielerRolle.ceo, SpielerRolle.cfo],
  };
}

/// Eine offene Sache mit Ziel (NAV-07/START-02/VK-01) und Rollen-Zuständigkeit (AFG-01).
class OffeneSache {
  final OffeneArt art;

  /// WAS offen ist (Nomen) — die Überschrift der Heute-Karte.
  final String titel;

  /// WAS ZU TUN IST (Verb) — die Beschriftung des Hauptknopfs.
  final String aktion;

  final HeuteBereich bereich;
  final String? untertab;
  final ProzessPhase? phase;

  /// AFG-01: Explizit gesetzte zuständige Rollen (leer => Standard aus [art]).
  final List<SpielerRolle> zustaendigeRollen;

  /// AFG-01: Dringlichkeit der Aufgabe.
  final AufgabenDringlichkeit dringlichkeit;

  /// AFG-01: Auslösende Ursache (Kennzahl oder Ereignis).
  final String ursache;

  /// AFG-01: Frist in Spieltagen bis zur Eskalation (AFG-04).
  final int fristTage;

  /// AFG-01: Konsequenz beim Ignorieren über die Frist hinaus.
  final String folgeBeimIgnorieren;

  /// AFG-02: Optionales Signal, falls die Aufgabe aus einem erweiterten Signal stammt.
  final SituativesSignal? signal;

  /// AFG-04: Wurde diese Aufgabe bereits auf eine höhere Ebene eskaliert?
  final bool eskaliert;

  /// AFG-04: Ursprüngliche Rolle vor der Eskalation.
  final SpielerRolle? ursprungsRolle;

  const OffeneSache(
    this.art,
    this.titel,
    this.aktion,
    this.bereich, {
    this.untertab,
    this.phase,
    this.zustaendigeRollen = const [],
    this.dringlichkeit = AufgabenDringlichkeit.wichtig,
    this.ursache = '',
    this.fristTage = 3,
    this.folgeBeimIgnorieren = 'Verzug oder Qualitätsverlust droht',
    this.signal,
    this.eskaliert = false,
    this.ursprungsRolle,
  });

  /// Die wirksamen zuständigen Rollen (entweder explizit oder aus [art] abgeleitet).
  List<SpielerRolle> get effektiveRollen => zustaendigeRollen.isNotEmpty
      ? zustaendigeRollen
      : zustaendigeRollenFuerArt(art, entscheidungsTitel: titel);

  /// Prüft, ob [rolle] für diese Aufgabe zuständig ist.
  bool istZustaendig(SpielerRolle rolle) => effektiveRollen.contains(rolle);

  /// AFG-04: Erzeugt eine auf die nächsthöhere Hierarchieebene eskalierte Kopie.
  OffeneSache eskaliertAufNaechsteEbene({int ungelostTage = 3}) {
    final basisRollen = effektiveRollen;
    final neueRollen = <SpielerRolle>{...basisRollen};
    for (final r in basisRollen) {
      neueRollen.add(PerspektivenKatalog.eskaliereRolle(r));
    }
    final quelle =
        basisRollen.isNotEmpty ? basisRollen.first : SpielerRolle.entwickler;
    return OffeneSache(
      art,
      '$titel (seit $ungelostTage Tagen offen – $folgeBeimIgnorieren)',
      aktion,
      bereich,
      untertab: untertab,
      phase: phase,
      zustaendigeRollen: neueRollen.toList(growable: false),
      dringlichkeit: AufgabenDringlichkeit.kritisch,
      ursache: ursache.isEmpty ? titel : ursache,
      fristTage: fristTage,
      folgeBeimIgnorieren: folgeBeimIgnorieren,
      signal: signal,
      eskaliert: true,
      ursprungsRolle: ursprungsRolle ?? quelle,
    );
  }
}

/// START-02 / AFG-01: Die 7 Kern-Aufgaben — deterministisch in FESTER VORRANGFOLGE.
List<OffeneSache> offeneSachen(
  Firma firma, {
  required bool offeneEntscheidung,
  String entscheidungsTitel = '',
  Set<String> beantworteteRaetsel = const {},
  int tag = 0,
  bool sprintNichtGeplant = false,
  int sprintNummer = 1,
}) {
  final sachen = <OffeneSache>[];

  // (1) Reichweite unter 5 Tagen.
  final reichweite = BurnRate.reichweite(firma.kapital, firma.buchungen, tag);
  if (reichweite != null && reichweite < 5) {
    sachen.add(OffeneSache(
      OffeneArt.reichweite,
      'Reichweite unter 5 Tagen',
      'Finanzen prüfen',
      HeuteBereich.finanzen,
      untertab: 'uebersicht',
      phase: ProzessPhase.finanz,
      zustaendigeRollen: zustaendigeRollenFuerArt(OffeneArt.reichweite),
      dringlichkeit: AufgabenDringlichkeit.kritisch,
      ursache: 'Reichweite $reichweite Tage',
      fristTage: 1,
      folgeBeimIgnorieren: 'Insolvenz droht',
    ));
  }

  // (2) Sprint nicht geplant.
  if (sprintNichtGeplant) {
    sachen.add(OffeneSache(
      OffeneArt.sprint,
      'Sprint $sprintNummer nicht geplant',
      'Sprint $sprintNummer planen',
      HeuteBereich.werkzeuge,
      untertab: 'sprint',
      phase: ProzessPhase.planung,
      zustaendigeRollen: zustaendigeRollenFuerArt(OffeneArt.sprint),
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache: 'Sprint $sprintNummer ohne Planung',
      fristTage: 2,
      folgeBeimIgnorieren: 'Unkoordinierter Sprint und Verzug',
    ));
  }

  // (3) Entscheidung offen.
  if (offeneEntscheidung) {
    final t = entscheidungsTitel.isEmpty ? 'Entscheidung' : entscheidungsTitel;
    sachen.add(OffeneSache(
      OffeneArt.entscheidung,
      t,
      entscheidungsTitel.isEmpty
          ? 'Entscheiden'
          : 'Entscheiden: $entscheidungsTitel',
      HeuteBereich.werkzeuge,
      phase: ProzessPhase.planung,
      zustaendigeRollen: zustaendigeRollenFuerArt(OffeneArt.entscheidung,
          entscheidungsTitel: t),
      dringlichkeit: AufgabenDringlichkeit.kritisch,
      ursache: 'Offene Situation: $t',
      fristTage: 1,
      folgeBeimIgnorieren: 'Team wartet auf Richtungsentscheidung',
    ));
  }

  // (4) Release oder Hotfix fällig.
  final graph = GitFlow.aus(firma.repoVerlauf.isEmpty
      ? GitFlow.ersatzVerlauf(
          merges: firma.merges, reverted: firma.engine.s.reverted)
      : firma.repoVerlauf);
  final releaseOffen = graph.zweige
      .any((z) => z.art == ZweigArt.release && z.tagGemergt == null);
  if (releaseOffen) {
    sachen.add(OffeneSache(
      OffeneArt.release,
      'Release abschließen',
      'Release abschließen',
      HeuteBereich.werkzeuge,
      untertab: 'branches',
      phase: ProzessPhase.integration,
      zustaendigeRollen: zustaendigeRollenFuerArt(OffeneArt.release),
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache: 'Offener Release-Zweig',
      fristTage: 2,
      folgeBeimIgnorieren: 'Auslieferung verzögert sich',
    ));
  }
  final hotfixOffen =
      graph.zweige.any((z) => z.art == ZweigArt.hotfix && z.tagGemergt == null);
  if (firma.engine.s.reverted > 0 && !hotfixOffen) {
    sachen.add(OffeneSache(
      OffeneArt.hotfix,
      'Hotfix nötig',
      'Hotfix starten',
      HeuteBereich.werkzeuge,
      untertab: 'branches',
      phase: ProzessPhase.integration,
      zustaendigeRollen: zustaendigeRollenFuerArt(OffeneArt.hotfix),
      dringlichkeit: AufgabenDringlichkeit.kritisch,
      ursache: '${firma.engine.s.reverted} Revert(s) ohne Hotfix',
      fristTage: 1,
      folgeBeimIgnorieren: 'Kundenvertrauen und Stabilität sinken',
    ));
  }

  // (5) Rätsel offen (FIX-01: echter Takt aus reviewAnfrageTage).
  final aktiverTag = tag > 0
      ? tag
      : (firma.dayOf90 > 0
          ? firma.dayOf90
          : (firma.gemergtePrs.isNotEmpty ? firma.gemergtePrs.last.day : 0));
  final offeneAnfrage = ermittleOffeneReviewAnfrage(
    gemergtePrs: firma.gemergtePrs,
    aktuellerTag: aktiverTag,
    sprintTage: firma.sprintLaenge,
    seed: '',
    stufe: firma.raetselStufe,
    tagesPersonalkosten: firma.tagesPersonalkosten,
    beantworteteRaetsel: beantworteteRaetsel,
    erledigteAnfrageTage: firma.erledigteReviewTage.toSet(),
  );
  if (offeneAnfrage != null) {
    sachen.add(OffeneSache(
      OffeneArt.raetsel,
      'Review offen',
      'Review: verhindert einen Bug',
      HeuteBereich.werkzeuge,
      untertab: 'codeReview',
      phase: ProzessPhase.entwicklung,
      zustaendigeRollen: zustaendigeRollenFuerArt(OffeneArt.raetsel),
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache: 'Offene Code-Review-Anfrage',
      fristTage: 2,
      folgeBeimIgnorieren: 'Ungeprüfter Code erhöht Bug-Risiko',
    ));
  }

  // (6) Pipeline rot — niedrigere Priorität, bleibt für die Badges.
  if (!firma.ciGruen) {
    sachen.add(OffeneSache(
      OffeneArt.pipeline,
      'Pipeline rot',
      'Pipeline prüfen',
      HeuteBereich.werkzeuge,
      untertab: 'pipeline',
      phase: ProzessPhase.integration,
      zustaendigeRollen: zustaendigeRollenFuerArt(OffeneArt.pipeline),
      dringlichkeit: AufgabenDringlichkeit.kritisch,
      ursache: 'CI-Status rot (${firma.offeneBugs} Bugs)',
      fristTage: 2,
      folgeBeimIgnorieren: 'Release in Gefahr',
    ));
  }

  return sachen;
}

/// AFG-02: Erzeugt die situativen Zusatz-Aufgaben aus vorhandenen Spielsignalen.
/// Reines Dart, 100 % deterministisch (SIM-01).
List<OffeneSache> situativeSignalAufgaben(
  Firma firma, {
  int tag = 0,
  double sprintAuslastung = 0.0,
  bool zulassungOffen = false,
  bool tagesaufgabeOffen = false,
}) {
  final liste = <OffeneSache>[];

  // 1. Tech-Debt über Schwelle (≥ 1.500 €) → CTO, Architekt
  if (firma.techDebt >= 1500) {
    liste.add(OffeneSache(
      OffeneArt.entscheidung,
      'Technische Schuld hoch',
      'Refactoring einplanen',
      HeuteBereich.werkzeuge,
      untertab: 'backlog',
      phase: ProzessPhase.planung,
      zustaendigeRollen: const [SpielerRolle.cto, SpielerRolle.architekt],
      dringlichkeit: firma.techDebt >= 2500
          ? AufgabenDringlichkeit.kritisch
          : AufgabenDringlichkeit.wichtig,
      ursache: 'Tech-Debt ${firma.techDebt.toStringAsFixed(0)} €',
      fristTage: 3,
      folgeBeimIgnorieren: 'Entwicklungstempo sinkt spürbar',
      signal: SituativesSignal.techDebtUeberSchwelle,
    ));
  }

  // 2. Bug älter als N Tage (offeneBugs > 0 und Tag >= 3) → QA
  if (firma.offeneBugs > 0 && tag >= 3) {
    liste.add(OffeneSache(
      OffeneArt.raetsel,
      'Alte Bugs im Bestand (${firma.offeneBugs})',
      'Bug-Jagd starten',
      HeuteBereich.werkzeuge,
      untertab: 'codeReview',
      phase: ProzessPhase.entwicklung,
      zustaendigeRollen: const [
        SpielerRolle.qaLeitung,
        SpielerRolle.entwickler
      ],
      dringlichkeit: firma.offeneBugs >= 3
          ? AufgabenDringlichkeit.kritisch
          : AufgabenDringlichkeit.wichtig,
      ursache: '${firma.offeneBugs} offene Bugs seit mehreren Tagen',
      fristTage: 2,
      folgeBeimIgnorieren: 'CI-Pipeline droht rot zu bleiben',
      signal: SituativesSignal.bugAelterAlsSchwelle,
    ));
  }

  // 3. Kundenlaune fällt (< 55) → CMO, Product Owner
  if (firma.kundenlaune.wert < 55) {
    liste.add(OffeneSache(
      OffeneArt.entscheidung,
      'Kundenlaune kritisch (${firma.kundenlaune.wert}/100)',
      'Abnahme oder Gespräch vorbereiten',
      HeuteBereich.werkzeuge,
      untertab: 'kunde',
      phase: ProzessPhase.kommunikation,
      zustaendigeRollen: const [SpielerRolle.cmo, SpielerRolle.productOwner],
      dringlichkeit: firma.kundenlaune.wert < 35
          ? AufgabenDringlichkeit.kritisch
          : AufgabenDringlichkeit.wichtig,
      ursache: 'Kundenlaune auf ${firma.kundenlaune.wert}/100 gefallen',
      fristTage: 2,
      folgeBeimIgnorieren: 'Kunde droht mit Abzug oder Abbruch',
      signal: SituativesSignal.kundenlauneFaellt,
    ));
  }

  // 4. Auslastung > 100 % → Scrum Master, COO
  if (sprintAuslastung > 1.0) {
    final prozent = (sprintAuslastung * 100).round();
    liste.add(OffeneSache(
      OffeneArt.sprint,
      'Sprint überbucht ($prozent %)',
      'Umfang kürzen oder aufstocken',
      HeuteBereich.werkzeuge,
      untertab: 'sprint',
      phase: ProzessPhase.planung,
      zustaendigeRollen: const [SpielerRolle.scrumMaster, SpielerRolle.coo],
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache: 'Sprint-Auslastung $prozent %',
      fristTage: 2,
      folgeBeimIgnorieren: 'Überlastung und unerledigte Stories am Sprintende',
      signal: SituativesSignal.auslastungUeber100,
    ));
  }

  // 5. Einarbeitung läuft → People, Entwickler (Senior)
  final inEinarbeitung = firma.teamFuerAnalyse.inEinarbeitungAm(tag);
  if (inEinarbeitung > 0) {
    liste.add(OffeneSache(
      OffeneArt.entscheidung,
      'Einarbeitung läuft ($inEinarbeitung)',
      'Mentoring begleiten',
      HeuteBereich.team,
      untertab: 'besetzung',
      zustaendigeRollen: const [SpielerRolle.people, SpielerRolle.entwickler],
      dringlichkeit: AufgabenDringlichkeit.info,
      ursache: '$inEinarbeitung neue Kraft/Kräfte im Onboarding',
      fristTage: 4,
      folgeBeimIgnorieren: 'Verzögerte volle Produktivität',
      signal: SituativesSignal.einarbeitungLaeuft,
    ));
  }

  // 6. Rivale führt im Marktrennen → CEO, CMO
  final rivalenWert = firma.marktRennen.rivaleWertAm(tag);
  if (tag > 0 && rivalenWert > firma.firmenwert) {
    liste.add(const OffeneSache(
      OffeneArt.entscheidung,
      'Rivale führt im Marktrennen',
      'Gegenmaßnahme wählen',
      HeuteBereich.firma,
      untertab: 'ziele',
      zustaendigeRollen: [SpielerRolle.ceo, SpielerRolle.cmo],
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache: 'Firmenwert hinter dem Rivalen',
      fristTage: 4,
      folgeBeimIgnorieren: 'Marktanteil geht an den Wettbewerber',
      signal: SituativesSignal.rivaleFuehrt,
    ));
  }

  // 7. Forderung offen → CFO
  if (firma.offeneForderungen > 0) {
    liste.add(const OffeneSache(
      OffeneArt.reichweite,
      'Forderung offen',
      'Abnahme oder Rechnung nachhalten',
      HeuteBereich.finanzen,
      untertab: 'uebersicht',
      phase: ProzessPhase.finanz,
      zustaendigeRollen: [SpielerRolle.cfo],
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache: 'Offene Forderungen aus Lieferungen',
      fristTage: 3,
      folgeBeimIgnorieren: 'Geld fehlt auf dem Bankkonto',
      signal: SituativesSignal.forderungOffen,
    ));
  }

  // 8. Hürde eingetreten → Scrum Master
  if (firma.huerden > 0 && firma.verloreneTage > 0) {
    liste.add(OffeneSache(
      OffeneArt.entscheidung,
      'Hürde bremst das Team',
      'Impediment lösen',
      HeuteBereich.team,
      untertab: 'kalender',
      zustaendigeRollen: const [SpielerRolle.scrumMaster, SpielerRolle.coo],
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache:
          '${firma.huerden} Hürde(n), ${firma.verloreneTage} verlorene Tage',
      fristTage: 2,
      folgeBeimIgnorieren: 'Verzug wächst weiter an',
      signal: SituativesSignal.huerdeEingetreten,
    ));
  }

  // 9. Zulassungs-Meilenstein (Medizintechnik) → F&E-Leitung
  if (firma.projektart == Projektart.medizinprodukt &&
      (zulassungOffen || firma.qualitaet < 75)) {
    liste.add(const OffeneSache(
      OffeneArt.release,
      'Zulassungs-Meilenstein offen',
      'Nachweis vorbereiten',
      HeuteBereich.werkzeuge,
      untertab: 'roadmap',
      phase: ProzessPhase.planung,
      zustaendigeRollen: [SpielerRolle.feLeitung, SpielerRolle.qaLeitung],
      dringlichkeit: AufgabenDringlichkeit.wichtig,
      ursache: 'Medizintechnik-Nachweis erforderlich',
      fristTage: 3,
      folgeBeimIgnorieren: 'Release darf ohne Nachweis nicht abgenommen werden',
      signal: SituativesSignal.zulassungsMeilenstein,
    ));
  }

  // 10. Aufgabe des Tages offen → Junior
  if (tagesaufgabeOffen) {
    liste.add(const OffeneSache(
      OffeneArt.raetsel,
      'Aufgabe des Tages offen',
      'Lernkarte lösen',
      HeuteBereich.werkzeuge,
      untertab: 'codeReview',
      phase: ProzessPhase.entwicklung,
      zustaendigeRollen: [SpielerRolle.junior, SpielerRolle.entwickler],
      dringlichkeit: AufgabenDringlichkeit.info,
      ursache: 'Tägliche Übung noch offen',
      fristTage: 2,
      folgeBeimIgnorieren: 'Lernserie unterbrochen',
      signal: SituativesSignal.aufgabeDesTagesOffen,
    ));
  }

  return liste;
}

/// AFG-04 / AFG-05: Ergebnis der rollenbezogenen Aufgabenauswahl (max. 3 sichtbar).
class RollenAufgabenAuswahl {
  /// Höchstens 3 sichtbare Aufgaben für das Lagebild (AFG-05 / DSH-02 / DSH-06).
  final List<OffeneSache> sichtbar;

  /// Anzahl weiterer offener Aufgaben jenseits der 3 sichtbaren („+N weitere").
  final int weitereAnzahl;

  /// Alle Aufgaben nach Eskalation.
  final List<OffeneSache> alleAufgaben;

  const RollenAufgabenAuswahl({
    required this.sichtbar,
    required this.weitereAnzahl,
    required this.alleAufgaben,
  });
}

/// AFG-01..AFG-05: Berechnet die Aufgaben für [aktiveRolle] (höchstens [maxSichtbar]).
///
/// Reihenfolge:
///   1. Kritische globale Aufgaben (Reichweite < 5, offene Entscheidung, Sprint-Planung am Starttag)
///      sowie Aufgaben, für die [aktiveRolle] direkt oder durch Eskalation zuständig ist.
///   2. Übrige offene Kern-Aufgaben, damit kein dringender Spielschritt verloren geht.
RollenAufgabenAuswahl aufgabenFuerRolle(
  Firma firma, {
  required SpielerRolle aktiveRolle,
  required bool offeneEntscheidung,
  String entscheidungsTitel = '',
  Set<String> beantworteteRaetsel = const {},
  int tag = 0,
  bool sprintNichtGeplant = false,
  int sprintNummer = 1,
  double sprintAuslastung = 0.0,
  bool zulassungOffen = false,
  bool tagesaufgabeOffen = false,
  Map<String, int> ungelostSeitTagen = const {},
  int maxSichtbar = 3,
}) {
  final kern = offeneSachen(
    firma,
    offeneEntscheidung: offeneEntscheidung,
    entscheidungsTitel: entscheidungsTitel,
    beantworteteRaetsel: beantworteteRaetsel,
    tag: tag,
    sprintNichtGeplant: sprintNichtGeplant,
    sprintNummer: sprintNummer,
  );
  final signale = situativeSignalAufgaben(
    firma,
    tag: tag,
    sprintAuslastung: sprintAuslastung,
    zulassungOffen: zulassungOffen,
    tagesaufgabeOffen: tagesaufgabeOffen,
  );

  final kombiniert = <OffeneSache>[...kern, ...signale];

  // AFG-04: Eskalation anwenden, wenn eine Aufgabe ihre Frist überschritten hat.
  final mitEskalation = <OffeneSache>[
    for (final s in kombiniert)
      if ((ungelostSeitTagen[s.signal?.name ?? s.art.name] ?? 0) >= s.fristTage)
        s.eskaliertAufNaechsteEbene(
          ungelostTage: ungelostSeitTagen[s.signal?.name ?? s.art.name]!,
        )
      else
        s,
  ];

  // Primäre Kern-Aufgaben der aktiven Rolle:
  final kernEigene = <OffeneSache>[
    for (final s in mitEskalation)
      if (s.signal == null && s.istZustaendig(aktiveRolle)) s,
  ];
  // Übrige Kern-Aufgaben (damit die Hauptaktion der Heute-Karte keinen
  // dringenden Spielschritt verschluckt):
  final kernUebrige = <OffeneSache>[
    for (final s in mitEskalation)
      if (s.signal == null && !s.istZustaendig(aktiveRolle)) s,
  ];
  // Situative Signal-Aufgaben (AFG-02 / AFG-04) der aktiven Rolle:
  final signalEigene = <OffeneSache>[
    for (final s in mitEskalation)
      if (s.signal != null && s.istZustaendig(aktiveRolle)) s,
  ]..sort((a, b) => b.dringlichkeit.gewicht.compareTo(a.dringlichkeit.gewicht));

  final geordnet = <OffeneSache>[
    ...kernEigene,
    ...kernUebrige,
    ...signalEigene,
  ];

  final sichtbar = geordnet.take(maxSichtbar).toList(growable: false);
  final weitere =
      geordnet.length > sichtbar.length ? geordnet.length - sichtbar.length : 0;

  return RollenAufgabenAuswahl(
    sichtbar: sichtbar,
    weitereAnzahl: weitere,
    alleAufgaben: mitEskalation,
  );
}

/// AFG-06: Übersicht „Offen im Team" für Führungsrollen — zählt offene und
/// eskalierte Aufgaben je Rolle.
Map<SpielerRolle, ({int offen, int eskaliert})> offenImTeamUebersicht(
  List<OffeneSache> alleAufgaben,
) {
  final ergebnis = <SpielerRolle, ({int offen, int eskaliert})>{};
  for (final r in SpielerRolle.values) {
    var offen = 0;
    var eskaliert = 0;
    for (final s in alleAufgaben) {
      if (s.istZustaendig(r)) {
        offen++;
        if (s.eskaliert) eskaliert++;
      }
    }
    ergebnis[r] = (offen: offen, eskaliert: eskaliert);
  }
  return ergebnis;
}

/// NAV-07: Die Badge-Zahl je Bereich — Summe der offenen Dinge dort.
Map<HeuteBereich, int> badgeZahlen(
  Firma firma, {
  required bool offeneEntscheidung,
  String entscheidungsTitel = '',
  Set<String> beantworteteRaetsel = const {},
  int tag = 0,
  bool sprintNichtGeplant = false,
  int sprintNummer = 1,
}) {
  final zahlen = <HeuteBereich, int>{};
  for (final s in offeneSachen(
    firma,
    offeneEntscheidung: offeneEntscheidung,
    entscheidungsTitel: entscheidungsTitel,
    beantworteteRaetsel: beantworteteRaetsel,
    tag: tag,
    sprintNichtGeplant: sprintNichtGeplant,
    sprintNummer: sprintNummer,
  )) {
    zahlen[s.bereich] = (zahlen[s.bereich] ?? 0) + 1;
  }
  return zahlen;
}

/// DSH-07: Bereich-Badges zählen Aufgaben der aktiven Rolle plus globale Warnsignale.
Map<HeuteBereich, int> badgeZahlenFuerRolle(
  Firma firma, {
  required SpielerRolle aktiveRolle,
  required bool offeneEntscheidung,
  String entscheidungsTitel = '',
  Set<String> beantworteteRaetsel = const {},
  int tag = 0,
  bool sprintNichtGeplant = false,
  int sprintNummer = 1,
  double sprintAuslastung = 0.0,
}) {
  final auswahl = aufgabenFuerRolle(
    firma,
    aktiveRolle: aktiveRolle,
    offeneEntscheidung: offeneEntscheidung,
    entscheidungsTitel: entscheidungsTitel,
    beantworteteRaetsel: beantworteteRaetsel,
    tag: tag,
    sprintNichtGeplant: sprintNichtGeplant,
    sprintNummer: sprintNummer,
    sprintAuslastung: sprintAuslastung,
  );
  final zahlen = <HeuteBereich, int>{};
  for (final s in auswahl.alleAufgaben) {
    final istGlobalesWarnsignal =
        s.dringlichkeit == AufgabenDringlichkeit.kritisch;
    if (s.istZustaendig(aktiveRolle) || istGlobalesWarnsignal) {
      zahlen[s.bereich] = (zahlen[s.bereich] ?? 0) + 1;
    }
  }
  return zahlen;
}
