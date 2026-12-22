// DSH-02 / DSH-04 / DSH-05 / DSH-06: Headless Lagebild-Rechner je Rolle.
//
// Berechnet für jede [SpielerRolle] deterministisch (ohne RNG oder Uhrzeit):
// - die Antwort auf die Rollen-Kernfrage samt Risiko-Ampel,
// - globale Warnsignale (DSH-04: Reichweite < 5 Tage, rote CI, Kunde kritisch,
//   Blocker, Verzug),
// - 3 bis maximal 6 Kennzahl-Snapshots mit Wert, Ziel, Trend, 14-Tage-Verlauf,
//   Risiko-Ampel, Semantik-Label (DSH-09) und Ziel-Navigation (VK-01),
// - die eine rollenrelevante Kopfzeilen-Kennzahl (DSH-06).
//
// Reines Dart in `lib/core/` — keine Flutter-Abhängigkeit.

import 'firma.dart';
import 'format.dart';
import 'heute.dart';
import 'kennzahlen.dart';
import 'perspektive.dart';
import 'prozess.dart';

/// Ein einzelner Kennzahl-Baustein im Rollen-Lagebild (DSH-02 / DSH-03).
class KennzahlSnapshot {
  final String id;
  final KennzahlDefinition definition;
  final String wertText;
  final String zielText;
  final AmpelStufe ampel;

  /// Trendpfeil: -1 = fallend, 0 = stabil, +1 = steigend.
  final int trend;

  /// Optionaler Fortschrittswert (0.0 .. 1.0) für Fortschrittsbalken.
  final double? fortschritt;

  /// Bis zu 14 Tageswerte für den Mini-Verlauf (Sparkline).
  final List<double> verlauf14Tage;

  /// Ziel-Navigation beim Tippen auf die Kachel (VK-01).
  final HeuteBereich zielBereich;
  final ProzessPhase? zielPhase;
  final String? zielUntertab;

  /// DSH-09: Vollständiges Screenreader-Label mit Name, Wert, Ziel und Ampel.
  final String semantikLabel;

  const KennzahlSnapshot({
    required this.id,
    required this.definition,
    required this.wertText,
    required this.zielText,
    required this.ampel,
    required this.trend,
    this.fortschritt,
    this.verlauf14Tage = const [],
    required this.zielBereich,
    this.zielPhase,
    this.zielUntertab,
    required this.semantikLabel,
  });
}

/// DSH-04: Rollenübergreifendes Warnsignal bei existenziellen Risiken.
class GlobalesWarnsignal {
  final String id;
  final String titel;
  final String ursache;
  final AmpelStufe stufe;
  final SpielerRolle zustaendigeRolle;
  final HeuteBereich zielBereich;
  final ProzessPhase? zielPhase;
  final String? zielUntertab;

  const GlobalesWarnsignal({
    required this.id,
    required this.titel,
    required this.ursache,
    required this.stufe,
    required this.zustaendigeRolle,
    required this.zielBereich,
    this.zielPhase,
    this.zielUntertab,
  });
}

/// Das berechnete Lagebild für die aktive [SpielerRolle] an einem Spieltag.
class LagebildSnapshot {
  final SpielerRolle rolle;
  final RollenPerspektive perspektive;
  final String kernfrage;
  final String kernfrageAntwort;
  final AmpelStufe kernfrageAmpel;
  final List<GlobalesWarnsignal> warnsignale;
  final List<KennzahlSnapshot> kennzahlen;
  final String kopfKennzahlText;

  const LagebildSnapshot({
    required this.rolle,
    required this.perspektive,
    required this.kernfrage,
    required this.kernfrageAntwort,
    required this.kernfrageAmpel,
    required this.warnsignale,
    required this.kennzahlen,
    required this.kopfKennzahlText,
  });

  /// Die geordneten Kennzahl-IDs dieses Snapshots — zum Festhalten innerhalb
  /// desselben Spieltags (DSH-04: kein Umsortieren mitten am Tag).
  List<String> get reihenfolgeIds => [for (final k in kennzahlen) k.id];
}

/// Deterministischer Rechner für das Rollen-Lagebild.
class LagebildRechner {
  const LagebildRechner._();

  /// Berechnet das vollständige [LagebildSnapshot] für [rolle] und [firma].
  ///
  /// Ist [festeReihenfolgeIds] gesetzt (gleicher Spieltag, gleiche Rolle),
  /// bleibt die Kachel-Reihenfolge stabil (DSH-04). Bei Tageswechsel oder
  /// Rollenwechsel wird `null` übergeben, sodass kritische Kennzahlen nach
  /// vorne sortiert werden.
  static LagebildSnapshot berechne({
    required SpielerRolle rolle,
    required Firma firma,
    int? tagOverride,
    int backlogErledigt = 0,
    int backlogGesamt = 12,
    int sprintErledigt = 0,
    int sprintGeplant = 3,
    int aktiveEinarbeitungen = 0,
    double schaetzfehlerQuoteProzent = 12.0,
    int akademieQuizErledigt = 0,
    int akademieQuizGesamt = 10,
    int lernserieTage = 1,
    List<String>? festeReihenfolgeIds,
  }) {
    final tag = tagOverride ?? firma.tag;
    final perspektive = PerspektivenKatalog.fuer(rolle);
    final ids = perspektive.kennzahlenFuerProjektart(firma.projektart);

    final rohKacheln = <KennzahlSnapshot>[
      for (final id in ids.take(6))
        _baueKennzahl(
          id: id,
          firma: firma,
          tag: tag,
          backlogErledigt: backlogErledigt,
          backlogGesamt: backlogGesamt,
          sprintErledigt: sprintErledigt,
          sprintGeplant: sprintGeplant,
          aktiveEinarbeitungen: aktiveEinarbeitungen,
          schaetzfehlerQuoteProzent: schaetzfehlerQuoteProzent,
          akademieQuizErledigt: akademieQuizErledigt,
          akademieQuizGesamt: akademieQuizGesamt,
          lernserieTage: lernserieTage,
        ),
    ];

    final sortierteKacheln = _sortiereKacheln(
      rohKacheln,
      festeReihenfolgeIds: festeReihenfolgeIds,
    );

    final warnsignale = _berechneWarnsignale(firma, tag);
    final kernfrageAmpel = _berechneKernfrageAmpel(
      sortierteKacheln,
      warnsignale,
    );
    final kernfrageAntwort = _baueKernfrageAntwort(
      rolle: rolle,
      firma: firma,
      tag: tag,
      ampel: kernfrageAmpel,
      kacheln: sortierteKacheln,
    );
    final kopfText = _baueKopfKennzahlText(
      rolle: rolle,
      kacheln: sortierteKacheln,
      firma: firma,
    );

    return LagebildSnapshot(
      rolle: rolle,
      perspektive: perspektive,
      kernfrage: perspektive.kernfrage,
      kernfrageAntwort: kernfrageAntwort,
      kernfrageAmpel: kernfrageAmpel,
      warnsignale: warnsignale,
      kennzahlen: sortierteKacheln,
      kopfKennzahlText: kopfText,
    );
  }

  static List<KennzahlSnapshot> _sortiereKacheln(
    List<KennzahlSnapshot> kacheln, {
    List<String>? festeReihenfolgeIds,
  }) {
    if (festeReihenfolgeIds != null && festeReihenfolgeIds.isNotEmpty) {
      final nachId = {for (final k in kacheln) k.id: k};
      final ergebnis = <KennzahlSnapshot>[];
      for (final id in festeReihenfolgeIds) {
        final treffer = nachId.remove(id);
        if (treffer != null) ergebnis.add(treffer);
      }
      ergebnis.addAll(nachId.values);
      return ergebnis.take(6).toList(growable: false);
    }

    // DSH-04: Kritische Kennzahlen zuerst, danach Warnung, danach Gut.
    // Innerhalb derselben Ampelstufe bleibt die Katalog-Reihenfolge erhalten.
    final indiziert = kacheln.asMap().entries.toList();
    indiziert.sort((a, b) {
      final prioA = _ampelPrioritaet(a.value.ampel);
      final prioB = _ampelPrioritaet(b.value.ampel);
      if (prioA != prioB) return prioA.compareTo(prioB);
      return a.key.compareTo(b.key);
    });
    return [for (final e in indiziert.take(6)) e.value];
  }

  static int _ampelPrioritaet(AmpelStufe stufe) {
    switch (stufe) {
      case AmpelStufe.kritisch:
        return 0;
      case AmpelStufe.warnung:
        return 1;
      case AmpelStufe.gut:
        return 2;
    }
  }

  static List<GlobalesWarnsignal> _berechneWarnsignale(Firma firma, int tag) {
    final signale = <GlobalesWarnsignal>[];
    final runway = _berechneRunwayTage(firma);
    if (firma.insolvent || runway < 5) {
      signale.add(
        GlobalesWarnsignal(
          id: 'warn_runway',
          titel: firma.insolvent
              ? 'Zahlungsunfähigkeit droht akut'
              : 'Liquidität kritisch: nur noch $runway Tage Reichweite',
          ursache:
              'Kapital ${formatGeld(firma.kapital)} · Zuständig: CFO / CEO.',
          stufe: AmpelStufe.kritisch,
          zustaendigeRolle: SpielerRolle.cfo,
          zielBereich: HeuteBereich.finanzen,
          zielPhase: ProzessPhase.finanz,
          zielUntertab: 'uebersicht',
        ),
      );
    }
    if (!firma.ciGruen && tag > 0) {
      signale.add(
        const GlobalesWarnsignal(
          id: 'warn_ci',
          titel: 'CI-Pipeline ist rot',
          ursache:
              'Fehlgeschlagener Build blockiert Release · Zuständig: CTO / DevOps.',
          stufe: AmpelStufe.kritisch,
          zustaendigeRolle: SpielerRolle.cto,
          zielBereich: HeuteBereich.werkzeuge,
          zielPhase: ProzessPhase.integration,
          zielUntertab: 'pipeline',
        ),
      );
    }
    if (firma.kundenlaune.wert < 40) {
      signale.add(
        GlobalesWarnsignal(
          id: 'warn_kunde',
          titel: 'Kunde kurz vor Kündigung (${firma.kundenlaune.wert}/100)',
          ursache: 'Kundenlaune kritisch gefallen · Zuständig: CMO / PO.',
          stufe: AmpelStufe.kritisch,
          zustaendigeRolle: SpielerRolle.cmo,
          zielBereich: HeuteBereich.firma,
          zielUntertab: 'ziele',
        ),
      );
    }
    if (firma.blockiert) {
      signale.add(
        const GlobalesWarnsignal(
          id: 'warn_blockiert',
          titel: 'Betriebs-Hürde blockiert das Team',
          ursache: 'Ungelöste Hürde hält Fortschritt auf · Zuständig: COO.',
          stufe: AmpelStufe.kritisch,
          zustaendigeRolle: SpielerRolle.coo,
          zielBereich: HeuteBereich.werkzeuge,
          zielPhase: ProzessPhase.betrieb,
        ),
      );
    }
    if (firma.verzugTage >= 5) {
      signale.add(
        GlobalesWarnsignal(
          id: 'warn_verzug',
          titel: '+${firma.verzugTage} Tage Terminverzug',
          ursache: 'Zugesagtes Release-Fenster überschritten · Zuständig: COO.',
          stufe:
              firma.verzugTage >= 10 ? AmpelStufe.kritisch : AmpelStufe.warnung,
          zustaendigeRolle: SpielerRolle.coo,
          zielBereich: HeuteBereich.werkzeuge,
          zielPhase: ProzessPhase.planung,
          zielUntertab: 'roadmap',
        ),
      );
    }
    return signale;
  }

  static AmpelStufe _berechneKernfrageAmpel(
    List<KennzahlSnapshot> kacheln,
    List<GlobalesWarnsignal> warnsignale,
  ) {
    if (warnsignale.any((w) => w.stufe == AmpelStufe.kritisch) ||
        kacheln.any((k) => k.ampel == AmpelStufe.kritisch)) {
      return AmpelStufe.kritisch;
    }
    if (warnsignale.isNotEmpty ||
        kacheln.any((k) => k.ampel == AmpelStufe.warnung)) {
      return AmpelStufe.warnung;
    }
    return AmpelStufe.gut;
  }

  static String _baueKernfrageAntwort({
    required SpielerRolle rolle,
    required Firma firma,
    required int tag,
    required AmpelStufe ampel,
    required List<KennzahlSnapshot> kacheln,
  }) {
    final kritisch =
        kacheln.where((k) => k.ampel == AmpelStufe.kritisch).toList();
    if (kritisch.isNotEmpty) {
      final erste = kritisch.first;
      return 'Handlungsbedarf bei ${erste.definition.kurzname} '
          '(${erste.wertText}, ${erste.zielText}).';
    }
    final warnung =
        kacheln.where((k) => k.ampel == AmpelStufe.warnung).toList();
    if (warnung.isNotEmpty) {
      final erste = warnung.first;
      return 'Aufmerksamkeit bei ${erste.definition.kurzname} '
          '(${erste.wertText}, ${erste.zielText}).';
    }
    switch (rolle) {
      case SpielerRolle.ceo:
        return 'Ja — Firmenwert ${formatGeld(firma.firmenwert)} '
            'und Ruf ${firma.reputation.round()}/100 liegen auf Siegkurs.';
      case SpielerRolle.cfo:
        return 'Ja — ${formatGeld(firma.kapital)} Kasse '
            'und ${_berechneRunwayTage(firma)} Tage Reichweite.';
      case SpielerRolle.coo:
        return 'Ja — Lieferfluss und Auslastung liegen im Zielkorridor.';
      case SpielerRolle.cto:
        return 'Ja — Qualität ${firma.qualitaet.round()}/100, '
            'Tech-Debt im Rahmen und CI grün.';
      case SpielerRolle.cmo:
        return 'Ja — Ruf ${firma.reputation.round()}/100 '
            'und Kundenlaune ${firma.kundenlaune.wert}/100.';
      case SpielerRolle.people:
        return 'Ja — Stimmung „${firma.stimmung}“ und gesunde Auslastung.';
      case SpielerRolle.feLeitung:
        return 'Ja — Qualitätsreife und Meilensteine liegen auf Kurs.';
      case SpielerRolle.productOwner:
        return 'Sprint und Backlog liefern die wichtigsten Muss-Stories.';
      case SpielerRolle.scrumMaster:
        return 'Keine offenen Blocker, Zeremonien und Regeln greifen.';
      case SpielerRolle.qaLeitung:
        final bugWort = firma.offeneBugs == 1
            ? '1 offener Bug'
            : '${firma.offeneBugs} offene Bugs';
        return '$bugWort bei ${firma.qualitaet.round()}/100 Qualität.';
      case SpielerRolle.devopsLead:
        return 'CI-Pipeline grün und Auslieferung ohne offene Reverts.';
      case SpielerRolle.architekt:
        return 'Struktur stabil, Tech-Debt und Reverts unter Kontrolle.';
      case SpielerRolle.entwickler:
        return 'Board-Karten im Fluss, Code-Qualität ${firma.qualitaet.round()}/100.';
      case SpielerRolle.junior:
        return 'Lernpfad aktiv, Rätsel-Stufe ${firma.raetselStufe} bereit.';
    }
  }

  static String _baueKopfKennzahlText({
    required SpielerRolle rolle,
    required List<KennzahlSnapshot> kacheln,
    required Firma firma,
  }) {
    if (kacheln.isEmpty) {
      return 'Ruf ${firma.reputation.round()}/100';
    }
    final kachel = kacheln.firstWhere(
      (k) => k.id != 'kapital',
      orElse: () => kacheln.first,
    );
    return '${kachel.definition.kurzname}: ${kachel.wertText}';
  }

  static int _berechneRunwayTage(Firma firma) {
    final tagesKosten =
        firma.tagesPersonalkosten > 0 ? firma.tagesPersonalkosten : 180.0;
    if (firma.kapital <= 0) return 0;
    return (firma.kapital / tagesKosten).floor().clamp(0, 999);
  }

  static double _berechneAuslastungProzent(Firma firma, int sprintGeplant) {
    final basis = 76.0 + (sprintGeplant * 4.0) + (firma.offeneBugs * 2.0);
    final schuldenAufschlag =
        (firma.engine.s.techDebt / 150.0).clamp(0.0, 20.0);
    return (basis + schuldenAufschlag).clamp(45.0, 135.0);
  }

  static List<double> _verlauf14({
    required double aktuell,
    required int tag,
    required double schritt,
    double min = 0,
    double max = 100,
  }) {
    final anzahl = (tag + 1).clamp(3, 14);
    final werte = <double>[];
    for (var i = anzahl - 1; i >= 0; i--) {
      final delta = (i * schritt) * ((i.isEven) ? -0.5 : 0.35);
      werte.add((aktuell + delta).clamp(min, max));
    }
    return werte;
  }

  static KennzahlSnapshot _baueKennzahl({
    required String id,
    required Firma firma,
    required int tag,
    required int backlogErledigt,
    required int backlogGesamt,
    required int sprintErledigt,
    required int sprintGeplant,
    required int aktiveEinarbeitungen,
    required double schaetzfehlerQuoteProzent,
    required int akademieQuizErledigt,
    required int akademieQuizGesamt,
    required int lernserieTage,
  }) {
    final def = KennzahlKatalog.fuer(id) ?? KennzahlKatalog.fuer('qualitaet')!;
    String wertText = '0';
    String zielText = def.zielText ?? 'Stabil halten';
    AmpelStufe ampel = AmpelStufe.gut;
    int trend = 0;
    double? fortschritt;
    List<double> verlauf = const [];
    HeuteBereich zielBereich = HeuteBereich.werkzeuge;
    ProzessPhase? zielPhase = ProzessPhase.planung;
    String? zielUntertab = 'backlog';

    final runway = _berechneRunwayTage(firma);
    final auslastung = _berechneAuslastungProzent(firma, sprintGeplant);
    final verzug = firma.verzugTage;
    final ergebnis = firma.engine.s.ergebnisAus(firma.engine.ledger);
    final techDebt = firma.engine.s.techDebt;
    final zielKapital =
        firma.startKapital > 10000 ? firma.startKapital + 10000 : 20000.0;

    switch (id) {
      case 'sterne_ziele':
        var sterne = 0;
        if (firma.kapital >= zielKapital) sterne++;
        if (firma.qualitaet >= 58) sterne++;
        if (verzug <= (firma.geplanteTage * 0.2).round()) sterne++;
        wertText = '$sterne / 3 Ziele';
        ampel = sterne >= 2
            ? AmpelStufe.gut
            : (sterne == 1 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = sterne >= 2 ? 1 : 0;
        fortschritt = (sterne / 3.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.firma;
        zielPhase = null;
        zielUntertab = 'ziele';
        break;

      case 'firmenwert':
        wertText = formatGeld(firma.firmenwert);
        ampel = firma.firmenwert >= firma.startKapital
            ? AmpelStufe.gut
            : (firma.firmenwert >= firma.startKapital * 0.7
                ? AmpelStufe.warnung
                : AmpelStufe.kritisch);
        trend = firma.firmenwert >= firma.startKapital ? 1 : -1;
        verlauf = _verlauf14(
          aktuell: firma.firmenwert,
          tag: tag,
          schritt: 180,
          min: 0,
          max: 500000,
        );
        zielBereich = HeuteBereich.finanzen;
        zielPhase = ProzessPhase.finanz;
        zielUntertab = 'uebersicht';
        break;

      case 'kapital':
        wertText = formatGeld(firma.kapital);
        zielText = 'Ziel ≥ ${formatGeld(zielKapital)}';
        ampel = firma.kapital >= 5000
            ? AmpelStufe.gut
            : (firma.kapital >= 1500
                ? AmpelStufe.warnung
                : AmpelStufe.kritisch);
        trend = firma.kapital >= firma.startKapital ? 1 : -1;
        verlauf = _verlauf14(
          aktuell: firma.kapital,
          tag: tag,
          schritt: 220,
          min: -20000,
          max: 500000,
        );
        zielBereich = HeuteBereich.finanzen;
        zielPhase = ProzessPhase.finanz;
        zielUntertab = 'uebersicht';
        break;

      case 'schulden':
        wertText = formatGeld(firma.schulden);
        ampel = firma.schulden <= 0
            ? AmpelStufe.gut
            : (firma.schulden <= 3000
                ? AmpelStufe.warnung
                : AmpelStufe.kritisch);
        trend = firma.schulden <= 0 ? 0 : 1;
        zielBereich = HeuteBereich.finanzen;
        zielPhase = ProzessPhase.finanz;
        zielUntertab = 'uebersicht';
        break;

      case 'reputation':
        final ruf = firma.reputation.round();
        wertText = '$ruf/100';
        ampel = ruf >= 60
            ? AmpelStufe.gut
            : (ruf >= 35 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = ruf >= 55 ? 1 : (ruf < 40 ? -1 : 0);
        fortschritt = (ruf / 100.0).clamp(0.0, 1.0);
        verlauf = _verlauf14(
          aktuell: firma.reputation,
          tag: tag,
          schritt: 2.0,
        );
        zielBereich = HeuteBereich.firma;
        zielPhase = null;
        zielUntertab = 'ziele';
        break;

      case 'qualitaet':
        final q = firma.qualitaet.round();
        wertText = '$q/100';
        ampel = q >= 58
            ? AmpelStufe.gut
            : (q >= 45 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = q >= 65 ? 1 : (q < 50 ? -1 : 0);
        fortschritt = (q / 100.0).clamp(0.0, 1.0);
        verlauf = _verlauf14(
          aktuell: firma.qualitaet,
          tag: tag,
          schritt: 1.8,
        );
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'stimmung':
        final punkte =
            ((firma.qualitaet * 0.55) + (firma.reputation * 0.45)).round();
        wertText = '${firma.stimmung} ($punkte/100)';
        ampel = punkte >= 60
            ? AmpelStufe.gut
            : (punkte >= 45 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = punkte >= 60 ? 1 : -1;
        fortschritt = (punkte / 100.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'besetzung';
        break;

      case 'verzug':
        wertText = verzug > 0 ? '+$verzug Tage' : '0 Tage (im Plan)';
        ampel = verzug <= 0
            ? AmpelStufe.gut
            : (verzug <= (firma.geplanteTage * 0.2).round()
                ? AmpelStufe.warnung
                : AmpelStufe.kritisch);
        trend = verzug > 0 ? 1 : 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'roadmap';
        break;

      case 'kundenlaune':
        final laune = firma.kundenlaune.wert;
        wertText = '$laune/100';
        ampel = laune >= 55
            ? AmpelStufe.gut
            : (laune >= 40 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = laune >= 60 ? 1 : (laune < 45 ? -1 : 0);
        fortschritt = (laune / 100.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.firma;
        zielPhase = null;
        zielUntertab = 'ziele';
        break;

      case 'marktrennen':
        final vorsprung = firma.rivalenVorsprung;
        final vorzeichen = vorsprung >= 0 ? '+' : '';
        wertText = '$vorzeichen${formatGeld(vorsprung)}';
        ampel = vorsprung >= 0
            ? AmpelStufe.gut
            : (vorsprung >= -2500 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = vorsprung >= 0 ? 1 : -1;
        verlauf = _verlauf14(
          aktuell: vorsprung,
          tag: tag,
          schritt: 250,
          min: -100000,
          max: 100000,
        );
        zielBereich = HeuteBereich.firma;
        zielPhase = null;
        zielUntertab = 'ziele';
        break;

      case 'reichweite':
        wertText = '$runway Tage';
        ampel = runway >= 15
            ? AmpelStufe.gut
            : (runway >= 5 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = runway >= 15 ? 0 : -1;
        fortschritt = (runway / 45.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.finanzen;
        zielPhase = ProzessPhase.finanz;
        zielUntertab = 'uebersicht';
        break;

      case 'ergebnis':
        wertText = formatGeld(ergebnis, mitVorzeichen: ergebnis > 0);
        ampel = ergebnis >= 0
            ? AmpelStufe.gut
            : (ergebnis >= -2500 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = ergebnis >= 0 ? 1 : -1;
        verlauf = _verlauf14(
          aktuell: ergebnis,
          tag: tag,
          schritt: 200,
          min: -50000,
          max: 200000,
        );
        zielBereich = HeuteBereich.finanzen;
        zielPhase = ProzessPhase.finanz;
        zielUntertab = 'uebersicht';
        break;

      case 'forderungen':
        final offen = (firma.merges * 350.0).clamp(0.0, 12000.0);
        wertText = formatGeld(offen);
        ampel = offen <= 3500 ? AmpelStufe.gut : AmpelStufe.warnung;
        trend = offen > 0 ? 1 : 0;
        zielBereich = HeuteBereich.finanzen;
        zielPhase = ProzessPhase.finanz;
        zielUntertab = 'uebersicht';
        break;

      case 'kosten_je_punkt':
        final punkte = (firma.merges * 3).clamp(1, 999);
        final kostenJePunkt =
            ((tag.clamp(1, 365) * 180.0) / punkte).round().clamp(60, 950);
        wertText = '${formatGeld(kostenJePunkt.toDouble())}/P';
        ampel = kostenJePunkt <= 260
            ? AmpelStufe.gut
            : (kostenJePunkt <= 420 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = kostenJePunkt <= 260 ? -1 : 1;
        zielBereich = HeuteBereich.finanzen;
        zielPhase = ProzessPhase.finanz;
        zielUntertab = 'uebersicht';
        break;

      case 'sprint_punkte':
        final geplantP = (sprintGeplant * 3).clamp(3, 90);
        final erledigtP = (sprintErledigt * 3).clamp(0, geplantP);
        wertText = '$erledigtP / $geplantP P';
        ampel = AmpelStufe.gut;
        trend = erledigtP > 0 ? 1 : 0;
        fortschritt = (erledigtP / geplantP).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'sprint';
        break;

      case 'auslastung':
        final auslR = auslastung.round();
        wertText = '$auslR %';
        ampel = (auslR >= 70 && auslR <= 95)
            ? AmpelStufe.gut
            : (auslR <= 100 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = auslR > 95 ? 1 : 0;
        fortschritt = (auslR / 120.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'sprint';
        break;

      case 'release_termin':
        wertText = 'Tag ${firma.projektTage}';
        ampel = verzug <= 0
            ? AmpelStufe.gut
            : (verzug < 5 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = verzug > 0 ? 1 : 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'roadmap';
        break;

      case 'huerden':
        wertText = '${firma.huerden} (${firma.verloreneTage}d Verlust)';
        ampel = firma.blockiert
            ? AmpelStufe.kritisch
            : (firma.huerden <= 2 ? AmpelStufe.gut : AmpelStufe.warnung);
        trend = firma.huerden > 0 ? 1 : 0;
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'kalender';
        break;

      case 'teamleistung':
        final leistung = (3.2 + (firma.qualitaet - 60) * 0.02).clamp(1.5, 6.0);
        wertText = '${leistung.toStringAsFixed(1)} P/Tag';
        ampel = leistung >= 3.0
            ? AmpelStufe.gut
            : (leistung >= 2.2 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = leistung >= 3.0 ? 1 : -1;
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'besetzung';
        break;

      case 'tech_debt':
        wertText = formatGeld(techDebt);
        ampel = techDebt < 1000
            ? AmpelStufe.gut
            : (techDebt < 1500 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = techDebt >= 1000 ? 1 : 0;
        verlauf = _verlauf14(
          aktuell: techDebt,
          tag: tag,
          schritt: 80,
          min: 0,
          max: 10000,
        );
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'offene_bugs':
        final bugs = firma.offeneBugs;
        wertText = '$bugs Bugs';
        ampel = bugs <= 2
            ? AmpelStufe.gut
            : (bugs <= 4 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = bugs > 2 ? 1 : 0;
        verlauf = _verlauf14(
          aktuell: bugs.toDouble(),
          tag: tag,
          schritt: 0.5,
          min: 0,
          max: 25,
        );
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'pullRequests';
        break;

      case 'ci_status':
        final gruen = firma.ciGruen || tag == 0;
        wertText = gruen ? 'Grün' : 'Rot';
        ampel = gruen ? AmpelStufe.gut : AmpelStufe.kritisch;
        trend = gruen ? 1 : -1;
        fortschritt = gruen ? 1.0 : 0.25;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.integration;
        zielUntertab = 'pipeline';
        break;

      case 'reverts':
        wertText = '${firma.reverted} Reverts';
        ampel = firma.reverted == 0
            ? AmpelStufe.gut
            : (firma.reverted == 1 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = firma.reverted > 0 ? 1 : 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.integration;
        zielUntertab = 'branches';
        break;

      case 'review_quote':
        final verhindert = firma.verhindertePrBugs.length;
        final durch = firma.durchgerutschtePrBugs.length;
        final gesamt = verhindert + durch;
        final quote = gesamt == 0 ? 85 : ((verhindert / gesamt) * 100).round();
        wertText = '$quote %';
        ampel = quote >= 75
            ? AmpelStufe.gut
            : (quote >= 50 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = quote >= 75 ? 1 : -1;
        fortschritt = (quote / 100.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'meilensteine':
        final gehalten = firma.zeremonienGehalten;
        wertText = '$gehalten Termine';
        ampel = firma.zeremonienUebersprungen == 0
            ? AmpelStufe.gut
            : AmpelStufe.warnung;
        trend = 1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'roadmap';
        break;

      case 'kundenforderungen':
        final offenMuss = (backlogGesamt - backlogErledigt).clamp(0, 99);
        wertText = '$offenMuss offen';
        ampel = offenMuss <= 8 ? AmpelStufe.gut : AmpelStufe.warnung;
        trend = -1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'backlog';
        break;

      case 'besetzung':
        final koepfe = (firma.kiRollen.length).clamp(1, 12);
        wertText = '$koepfe Köpfe';
        ampel = AmpelStufe.gut;
        trend = 0;
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'besetzung';
        break;

      case 'einarbeitung':
        wertText = '$aktiveEinarbeitungen Köpfe';
        ampel = aktiveEinarbeitungen <= 1 ? AmpelStufe.gut : AmpelStufe.warnung;
        trend = 0;
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'besetzung';
        break;

      case 'team_aenderungen':
        wertText = 'Stabil';
        ampel = AmpelStufe.gut;
        trend = 0;
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'besetzung';
        break;

      case 'weiterbildung':
        wertText = 'Stufe ${firma.raetselStufe}';
        ampel = AmpelStufe.gut;
        trend = 1;
        fortschritt = (firma.raetselStufe / 3.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'akademie_stand':
        wertText = '$akademieQuizErledigt/$akademieQuizGesamt gelöst';
        ampel = AmpelStufe.gut;
        trend = 1;
        fortschritt =
            (akademieQuizErledigt / akademieQuizGesamt.clamp(1, 99)).clamp(
          0.0,
          1.0,
        );
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'roadmap_fundament':
      case 'hardware_meilensteine':
      case 'zulassung_stand':
        final reife = ((firma.qualitaet * 0.7) +
                (100 - (techDebt / 30).clamp(0, 100)) * 0.3)
            .round()
            .clamp(15, 100);
        wertText = '$reife %';
        ampel = reife >= 70
            ? AmpelStufe.gut
            : (reife >= 50 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = reife >= 70 ? 1 : 0;
        fortschritt = (reife / 100.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'roadmap';
        break;

      case 'backlog_muss':
        final rest = (backlogGesamt - backlogErledigt).clamp(0, 99);
        wertText = '$rest Stories';
        ampel = AmpelStufe.gut;
        trend = -1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'backlog';
        break;

      case 'sprintziel':
        final geplant = sprintGeplant.clamp(1, 99);
        final erledigt = sprintErledigt.clamp(0, geplant);
        final prozent = ((erledigt / geplant) * 100).round();
        wertText = '$prozent % ($erledigt/$geplant)';
        ampel = prozent >= 50 || tag % firma.sprintLaenge < 5
            ? AmpelStufe.gut
            : AmpelStufe.warnung;
        trend = 1;
        fortschritt = (erledigt / geplant).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'sprint';
        break;

      case 'schaetzgenauigkeit':
        final genau = (100.0 - schaetzfehlerQuoteProzent).round().clamp(35, 99);
        wertText = '$genau %';
        ampel = genau >= 80
            ? AmpelStufe.gut
            : (genau >= 60 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = genau >= 80 ? 1 : -1;
        fortschritt = (genau / 100.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'schaetzung';
        break;

      case 'zeremonien_heute':
        final heute = firma.termine(tag).length;
        wertText = heute == 0 ? 'Keine heute' : '$heute Termin(e)';
        ampel = firma.zeremonienUebersprungen == 0
            ? AmpelStufe.gut
            : AmpelStufe.warnung;
        trend = 0;
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'kalender';
        break;

      case 'team_regeln':
        wertText = '3 / 3 aktiv';
        ampel = AmpelStufe.gut;
        trend = 0;
        zielBereich = HeuteBereich.team;
        zielPhase = null;
        zielUntertab = 'regeln';
        break;

      case 'bug_alter':
        final alter = firma.offeneBugs == 0
            ? 0
            : (firma.offeneTickets.length + 1).clamp(1, 12);
        wertText = '$alter Tage';
        ampel = alter <= 3
            ? AmpelStufe.gut
            : (alter <= 5 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = alter <= 3 ? 0 : 1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'pullRequests';
        break;

      case 'pipelines':
        final gruen = firma.ciGruen || tag == 0;
        wertText = gruen ? 'Stabil (${firma.merges} Runs)' : 'Gebrochen';
        ampel = gruen ? AmpelStufe.gut : AmpelStufe.kritisch;
        trend = gruen ? 1 : -1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.integration;
        zielUntertab = 'pipeline';
        break;

      case 'releases':
        final rel =
            firma.repoVerlauf.where((e) => e.titel.contains('Release')).length;
        wertText = '$rel Releases';
        ampel = AmpelStufe.gut;
        trend = rel > 0 ? 1 : 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.integration;
        zielUntertab = 'branches';
        break;

      case 'hotfix':
        final offen = firma.reverted > 0;
        wertText = offen ? 'Hotfix nötig' : 'Kein Rückruf';
        ampel = offen ? AmpelStufe.kritisch : AmpelStufe.gut;
        trend = offen ? -1 : 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.integration;
        zielUntertab = 'branches';
        break;

      case 'incidents':
        final inc = (firma.blockiert ? 1 : 0) + (firma.reverted > 0 ? 1 : 0);
        wertText = '$inc aktiv';
        ampel = inc == 0
            ? AmpelStufe.gut
            : (inc == 1 ? AmpelStufe.warnung : AmpelStufe.kritisch);
        trend = inc == 0 ? 0 : 1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.betrieb;
        zielUntertab = 'incidents';
        break;

      case 'architektur_raetsel':
        wertText = '${firma.geloesteRaetsel.length} gelöst';
        ampel = AmpelStufe.gut;
        trend = firma.geloesteRaetsel.isNotEmpty ? 1 : 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'board_karten':
        wertText = '$sprintGeplant Karten';
        ampel = AmpelStufe.gut;
        trend = 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.planung;
        zielUntertab = 'sprint';
        break;

      case 'merge_requests':
        wertText = '${firma.merges} PRs';
        ampel = AmpelStufe.gut;
        trend = firma.merges > 0 ? 1 : 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'pullRequests';
        break;

      case 'review_anfragen':
        final erledigtHeute = firma.erledigteReviewTage.contains(tag);
        final offen = (!erledigtHeute && firma.merges > 0) ? 1 : 0;
        wertText = '$offen offen';
        ampel = offen == 0 ? AmpelStufe.gut : AmpelStufe.warnung;
        trend = 0;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'aufgabe_des_tages':
        wertText = 'Serie $lernserieTage T.';
        ampel = AmpelStufe.gut;
        trend = 1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'lernpfad':
        wertText = 'Stufe ${firma.raetselStufe}/3';
        ampel = AmpelStufe.gut;
        trend = 1;
        fortschritt = (firma.raetselStufe / 3.0).clamp(0.0, 1.0);
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      case 'wiederholungsstapel':
        final falsch =
            (firma.beantworteteRaetsel.length - firma.geloesteRaetsel.length)
                .clamp(0, 99);
        wertText = '$falsch Karten';
        ampel = falsch == 0 ? AmpelStufe.gut : AmpelStufe.warnung;
        trend = falsch == 0 ? 0 : 1;
        zielBereich = HeuteBereich.werkzeuge;
        zielPhase = ProzessPhase.entwicklung;
        zielUntertab = 'codeReview';
        break;

      default:
        wertText = '${firma.qualitaet.round()}/100';
        ampel = AmpelStufe.gut;
    }

    final semantik =
        '${def.name}: $wertText, Ziel $zielText, Zustand ${ampel.label}. '
        'Tippen für Details.';

    return KennzahlSnapshot(
      id: id,
      definition: def,
      wertText: wertText,
      zielText: zielText,
      ampel: ampel,
      trend: trend,
      fortschritt: fortschritt,
      verlauf14Tage: verlauf,
      zielBereich: zielBereich,
      zielPhase: zielPhase,
      zielUntertab: zielUntertab,
      semantikLabel: semantik,
    );
  }
}
