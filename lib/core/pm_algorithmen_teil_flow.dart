part of 'pm_algorithmen.dart';

// ---------------------------------------------------------------------------
// 4. TeamFlowDynamik (Brooks's Law, Kingman VUT, Tech-Debt Break-Even, DORA)
// ---------------------------------------------------------------------------

/// Ein Punkt auf der Brooks-Kommunikationskurve fuer [teamGroesse] Personen.
class BrooksPunkt {
  final int teamGroesse;
  final int kanaele;
  final double effizienzFaktor;
  final double nominalLeistung;
  final double effektiveLeistung;

  const BrooksPunkt({
    required this.teamGroesse,
    required this.kanaele,
    required this.effizienzFaktor,
    required this.nominalLeistung,
    required this.effektiveLeistung,
  });
}

/// Ergebnis der Brooks's-Law- und Mentoring-J-Curve-Analyse.
class BrooksAnalyse {
  final int teamGroesseJetzt;
  final int neueEinstellungen;
  final int optimalTeamGroesse;
  final double leistungVorher;
  final double leistungWaehrendEinarbeitung;
  final double leistungNachher;
  final double taeglicherMentoringVerlust;
  final double tAmortisationTage;
  final List<double> jKurveKumulierteDifferenz;
  final List<BrooksPunkt> kurve;

  const BrooksAnalyse({
    required this.teamGroesseJetzt,
    required this.neueEinstellungen,
    required this.optimalTeamGroesse,
    required this.leistungVorher,
    required this.leistungWaehrendEinarbeitung,
    required this.leistungNachher,
    required this.taeglicherMentoringVerlust,
    required this.tAmortisationTage,
    required this.jKurveKumulierteDifferenz,
    required this.kurve,
  });

  bool get lohntSich => tAmortisationTage.isFinite;
}

/// Ein Punkt auf der Kingman-VUT-Warteschlangenkurve bei Auslastung [rho].
class KingmanFlowPunkt {
  final double rho;
  final double durchlaufzeitTage;
  final double wartezeitTage;
  final double flussEffizienz;
  final double ankunftsRateLambda;
  final double wip;

  const KingmanFlowPunkt({
    required this.rho,
    required this.durchlaufzeitTage,
    required this.wartezeitTage,
    required this.flussEffizienz,
    required this.ankunftsRateLambda,
    required this.wip,
  });
}

/// DORA-Leistungsstufe gemaess Branchen-Benchmarks.
enum DoraStufe {
  elite('Elite'),
  high('High'),
  medium('Medium'),
  low('Low');

  const DoraStufe(this.bezeichnung);
  final String bezeichnung;
}

/// DORA-Metriken aus [EngineState] und [GitFlowGraph].
class DoraMetriken {
  final int tag;
  final int deploymentAnzahl;
  final double deploysProWoche;
  final double leadTimeTage;
  final double changeFailureRate;
  final double mttrTage;
  final DoraStufe stufe;

  const DoraMetriken({
    required this.tag,
    required this.deploymentAnzahl,
    required this.deploysProWoche,
    required this.leadTimeTage,
    required this.changeFailureRate,
    required this.mttrTage,
    required this.stufe,
  });

  String get tier => stufe.bezeichnung;

  /// Leitet die vier DORA-Kernmetriken und die Einstufung deterministisch
  /// aus dem Spielzustand [state] und dem Git-Flow-Graphen [graph] ab.
  static DoraMetriken aus(
    EngineState state,
    GitFlowGraph graph,
    int tag,
  ) {
    final effectiveDays = math.max(1, tag);

    // Produktions-Deployments: alle getaggten Versionen nach dem Initial-Tag v0.1.0.
    final produktionsVersionen = [
      for (final v in graph.versionen)
        if (v.tag > 0 || v.major > 0) v,
    ];
    final deploymentAnzahl = produktionsVersionen.length;
    final deploysProWoche = deploymentAnzahl / (effectiveDays / 7.0);

    // Lead Time for Changes: Zeit von Branch-Erstellung bis Produktions-Tag.
    final releaseTage = [for (final v in produktionsVersionen) v.tag]..sort();
    final featureZweige = [
      for (final z in graph.zweige)
        if (z.art == ZweigArt.feature) z,
    ];
    final hotfixZweige = [
      for (final z in graph.zweige)
        if (z.art == ZweigArt.hotfix) z,
    ];

    double leadTimeTage = 0.0;
    if (featureZweige.isNotEmpty) {
      var sumLt = 0.0;
      for (final f in featureZweige) {
        final mergedAt = f.tagGemergt ?? f.tagErstellt;
        int? releasedAt;
        for (final rTag in releaseTage) {
          if (rTag >= mergedAt) {
            releasedAt = rTag;
            break;
          }
        }
        if (releasedAt != null) {
          final span = releasedAt - f.tagErstellt;
          sumLt += span <= 0 ? 0.5 : span.toDouble();
        } else {
          final openSpan = math.max(1, tag - f.tagErstellt);
          sumLt += openSpan.toDouble();
        }
      }
      leadTimeTage = sumLt / featureZweige.length;
    } else if (hotfixZweige.isNotEmpty) {
      var sumLt = 0.0;
      for (final h in hotfixZweige) {
        final endTag = h.tagGemergt ?? tag;
        final span = endTag - h.tagErstellt;
        sumLt += span <= 0 ? 0.5 : span.toDouble();
      }
      leadTimeTage = sumLt / hotfixZweige.length;
    }

    // Change Failure Rate: Anteil fehlerhafter Produktionsaenderungen.
    final fehlerAnzahl = math.max(state.reverted, hotfixZweige.length);
    final double changeFailureRate;
    if (deploymentAnzahl > 0) {
      changeFailureRate = (fehlerAnzahl / deploymentAnzahl).clamp(0.0, 1.0);
    } else if (state.merged > 0) {
      changeFailureRate = (fehlerAnzahl / state.merged).clamp(0.0, 1.0);
    } else {
      changeFailureRate = 0.0;
    }

    // Mean Time to Restore (MTTR) in Tagen.
    double mttrTage = 0.0;
    if (hotfixZweige.isNotEmpty) {
      var sumMttr = 0.0;
      for (final h in hotfixZweige) {
        if (h.tagGemergt != null) {
          final span = h.tagGemergt! - h.tagErstellt;
          sumMttr += span > 0 ? span.toDouble() : 0.5;
        } else {
          sumMttr += math.max(1, tag - h.tagErstellt).toDouble();
        }
      }
      mttrTage = sumMttr / hotfixZweige.length;
    } else if (state.reverted > 0) {
      mttrTage = math.max(0.5, state.verloreneTage / state.reverted);
    } else if (!state.ciGreen) {
      mttrTage = math.max(1.0, state.verloreneTage.toDouble());
    }

    // DORA-Stufe aus den vier Teilbewertungen (0=Low .. 3=Elite).
    final DoraStufe stufe;
    if (deploymentAnzahl == 0 && state.merged == 0) {
      stufe = DoraStufe.low;
    } else {
      final freqScore = deploysProWoche >= 2.0
          ? 3
          : deploysProWoche >= 0.7
              ? 2
              : deploysProWoche >= 0.25
                  ? 1
                  : 0;
      final ltScore = leadTimeTage <= 1.0
          ? 3
          : leadTimeTage <= 7.0
              ? 2
              : leadTimeTage <= 30.0
                  ? 1
                  : 0;
      final cfrScore = changeFailureRate <= 0.05
          ? 3
          : changeFailureRate <= 0.15
              ? 2
              : changeFailureRate <= 0.30
                  ? 1
                  : 0;
      final mttrScore = mttrTage <= 0.5
          ? 3
          : mttrTage <= 1.0
              ? 2
              : mttrTage <= 7.0
                  ? 1
                  : 0;
      final avg = (freqScore + ltScore + cfrScore + mttrScore) / 4.0;
      if (avg >= 2.5) {
        stufe = DoraStufe.elite;
      } else if (avg >= 1.75) {
        stufe = DoraStufe.high;
      } else if (avg >= 0.75) {
        stufe = DoraStufe.medium;
      } else {
        stufe = DoraStufe.low;
      }
    }

    return DoraMetriken(
      tag: tag,
      deploymentAnzahl: deploymentAnzahl,
      deploysProWoche: deploysProWoche,
      leadTimeTage: leadTimeTage,
      changeFailureRate: changeFailureRate,
      mttrTage: mttrTage,
      stufe: stufe,
    );
  }
}

/// Break-Even-Analyse eines Tech-Debt-Refactorings.
class RefactoringBreakEven {
  final double techDebtVorher;
  final double techDebtNachher;
  final double velocityVorher;
  final double velocityNachher;
  final double velocityGewinnProTag;
  final double investitionTage;
  final double amortisationNachRefactoringTage;
  final double breakEvenTage;
  final double nettoGewinnPunkte;
  final bool lohntSich;

  const RefactoringBreakEven({
    required this.techDebtVorher,
    required this.techDebtNachher,
    required this.velocityVorher,
    required this.velocityNachher,
    required this.velocityGewinnProTag,
    required this.investitionTage,
    required this.amortisationNachRefactoringTage,
    required this.breakEvenTage,
    required this.nettoGewinnPunkte,
    required this.lohntSich,
  });
}

/// Analytische Team- und Flussdynamik (Brooks, Kingman, Tech-Debt, DORA).
abstract final class TeamFlowDynamik {
  /// Zahl der Kommunikationskanaele K(n) = n * (n - 1) ~/ 2.
  static int kommunikationsKanaele(int n) {
    if (n <= 1) return 0;
    return n * (n - 1) ~/ 2;
  }

  /// Brooks-Koordinationseffizienz phi(n) = max(0.35, 1 - kappa * K(n)).
  static double brooksEffizienz(int n, {double kappa = 0.025}) {
    if (n <= 0) return 0.0;
    final k = kommunikationsKanaele(n);
    return math.max(0.35, 1.0 - math.max(0.0, kappa) * k);
  }

  /// Berechnet Brooks's-Law-Skalierung, optimale Teamgroesse n* und die
  /// Mentoring-J-Curve beim Einstellen von [neueEinstellungen] Personen.
  static BrooksAnalyse brooksAnalyse({
    int teamGroesseJetzt = 3,
    int neueEinstellungen = 1,
    int maxTeamGroesse = 10,
    double basisProduktivitaetJePerson = 2.4,
    double kappa = 0.025,
    int einarbeitungsTage = 12,
    double einarbeitungsLeistungAnteil = 0.40,
    double mentoringAbzugJeNeuling = 0.25,
    int horizontTage = 60,
  }) {
    final n0 = math.max(1, teamGroesseJetzt);
    final h = math.max(0, neueEinstellungen);
    final maxN = math.max(n0 + h, math.max(1, maxTeamGroesse));
    final p = math.max(0.1, basisProduktivitaetJePerson);
    final onbTage = math.max(0, einarbeitungsTage);
    final alpha = einarbeitungsLeistungAnteil.clamp(0.0, 1.0);
    final mentorDrain = math.max(0.0, mentoringAbzugJeNeuling);
    final horizont = math.max(1, horizontTage);

    final kurve = <BrooksPunkt>[];
    var optimalN = 1;
    var bestEff = -1.0;
    var peaked = false;

    for (var n = 1; n <= maxN; n++) {
      final kanaele = kommunikationsKanaele(n);
      final phi = brooksEffizienz(n, kappa: kappa);
      final nom = n * p;
      final eff = nom * phi;
      kurve.add(BrooksPunkt(
        teamGroesse: n,
        kanaele: kanaele,
        effizienzFaktor: phi,
        nominalLeistung: nom,
        effektiveLeistung: eff,
      ));
      if (!peaked) {
        if (eff > bestEff + 1e-9) {
          bestEff = eff;
          optimalN = n;
        } else if (eff < bestEff - 1e-9) {
          // Erstes lokales Maximum vor dem Brooks-Knick.
          peaked = true;
        }
      }
    }

    final nNeu = n0 + h;
    final phiAlt = brooksEffizienz(n0, kappa: kappa);
    final phiNeu = brooksEffizienz(nNeu, kappa: kappa);
    final leistungVorher = n0 * p * phiAlt;
    final leistungNachher = nNeu * p * phiNeu;

    final mentorAequivalente = math.max(0.0, n0 - mentorDrain * h);
    final neulingAequivalente = h * alpha;
    final leistungWaehrendEinarbeitung = h == 0
        ? leistungVorher
        : (mentorAequivalente + neulingAequivalente) * p * phiNeu;
    final taeglicherMentoringVerlust = h == 0
        ? 0.0
        : math.max(0.0, leistungVorher - leistungWaehrendEinarbeitung);

    final jKurve = <double>[];
    var kumuliert = 0.0;
    for (var t = 1; t <= horizont; t++) {
      final tagesLeistung =
          t <= onbTage ? leistungWaehrendEinarbeitung : leistungNachher;
      kumuliert += tagesLeistung - leistungVorher;
      jKurve.add(kumuliert);
    }

    double tAmortisation;
    if (h == 0) {
      tAmortisation = 0.0;
    } else if (leistungNachher <= leistungVorher + 1e-9) {
      tAmortisation = double.infinity;
    } else {
      final defizit = (leistungVorher - leistungWaehrendEinarbeitung) * onbTage;
      if (defizit <= 0.0) {
        tAmortisation = 0.0;
      } else {
        tAmortisation = onbTage + defizit / (leistungNachher - leistungVorher);
      }
    }

    return BrooksAnalyse(
      teamGroesseJetzt: n0,
      neueEinstellungen: h,
      optimalTeamGroesse: optimalN,
      leistungVorher: leistungVorher,
      leistungWaehrendEinarbeitung: leistungWaehrendEinarbeitung,
      leistungNachher: leistungNachher,
      taeglicherMentoringVerlust: taeglicherMentoringVerlust,
      tAmortisationTage: tAmortisation,
      jKurveKumulierteDifferenz: List.unmodifiable(jKurve),
      kurve: List.unmodifiable(kurve),
    );
  }

  /// Kingman's VUT-Punkt bei Auslastung [rho] in `[0.10, 0.98]`.
  static KingmanFlowPunkt kingmanPunkt({
    required double rho,
    double tau0Tage = 1.5,
    double ca = 0.85,
    double cs = 0.90,
  }) {
    final rhoEff = rho.clamp(0.10, 0.98);
    final tau0 = math.max(0.1, tau0Tage);
    final vut = (ca * ca + cs * cs) / 2.0;
    final wq = (rhoEff / (1.0 - rhoEff)) * vut * tau0;
    final w = tau0 + wq;
    final flussEffizienz = tau0 / w;
    final lambda = rhoEff / tau0;
    final wip = lambda * w;
    return KingmanFlowPunkt(
      rho: rhoEff,
      durchlaufzeitTage: w,
      wartezeitTage: wq,
      flussEffizienz: flussEffizienz,
      ankunftsRateLambda: lambda,
      wip: wip,
    );
  }

  /// Kingman's VUT-Warteschlangenkurve ueber `[0.10, 0.98]`.
  static List<KingmanFlowPunkt> kingmanKurve({
    double tau0Tage = 1.5,
    double ca = 0.85,
    double cs = 0.90,
    List<double>? auslastungen,
  }) {
    final rhos = auslastungen ??
        const [
          0.10,
          0.20,
          0.30,
          0.40,
          0.50,
          0.60,
          0.70,
          0.75,
          0.80,
          0.85,
          0.90,
          0.95,
          0.98,
        ];
    return [
      for (final r in rhos)
        kingmanPunkt(rho: r, tau0Tage: tau0Tage, ca: ca, cs: cs),
    ];
  }

  /// Verzoegerungs-Multiplikator `W(zuRho) / W(vonRho)` (Standard: 98 % vs 85 %).
  static double kingmanVerzoegerungsMultiplikator({
    double vonRho = 0.85,
    double zuRho = 0.98,
    double tau0Tage = 1.5,
    double ca = 0.85,
    double cs = 0.90,
  }) {
    final p1 = kingmanPunkt(rho: vonRho, tau0Tage: tau0Tage, ca: ca, cs: cs);
    final p2 = kingmanPunkt(rho: zuRho, tau0Tage: tau0Tage, ca: ca, cs: cs);
    return p2.durchlaufzeitTage / p1.durchlaufzeitTage;
  }

  /// Exponentieller Velocity-Verfall durch technische Schuld:
  /// `v0 * exp(-1.8e-5 * techDebt)`.
  static double techDebtVelocity(double basisVelocity, double techDebt) =>
      math.max(0.0, basisVelocity) *
      math.exp(-1.8e-5 * math.max(0.0, techDebt));

  /// Berechnet die Break-Even-Tage fuer ein Refactoring bei gegebenem [techDebt].
  static RefactoringBreakEven refactoringBreakEven({
    required double basisVelocity,
    required double techDebt,
    double tilgung = 2000.0,
    double investitionTage = 1.5,
    int restProjektTage = 30,
  }) {
    final schuldVorher = math.max(0.0, techDebt);
    final schuldNachher = math.max(0.0, schuldVorher - math.max(0.0, tilgung));
    final vVorher = techDebtVelocity(basisVelocity, schuldVorher);
    final vNachher = techDebtVelocity(basisVelocity, schuldNachher);
    final gewinn = vNachher - vVorher;
    final inv = math.max(0.0, investitionTage);

    final double amortNachRef;
    final double breakEven;
    if (gewinn <= 1e-9 || inv <= 0.0) {
      amortNachRef = gewinn <= 1e-9 ? double.infinity : 0.0;
      breakEven = gewinn <= 1e-9 ? double.infinity : 0.0;
    } else {
      amortNachRef = (vVorher * inv) / gewinn;
      breakEven = inv + amortNachRef;
    }

    final rest = math.max(0, restProjektTage);
    final ohneRefPunkte = vVorher * rest;
    final mitRefPunkte = rest > inv ? vNachher * (rest - inv) : 0.0;
    final nettoGewinn = mitRefPunkte - ohneRefPunkte;

    return RefactoringBreakEven(
      techDebtVorher: schuldVorher,
      techDebtNachher: schuldNachher,
      velocityVorher: vVorher,
      velocityNachher: vNachher,
      velocityGewinnProTag: gewinn,
      investitionTage: inv,
      amortisationNachRefactoringTage: amortNachRef,
      breakEvenTage: breakEven,
      nettoGewinnPunkte: nettoGewinn,
      lohntSich: breakEven.isFinite && breakEven <= rest,
    );
  }
}

// ---------------------------------------------------------------------------
// 5. MonteCarloBacklogPrognose
// ---------------------------------------------------------------------------

/// Ein Tagesschritt der Monte-Carlo-Backlogprognose (P10/P50/P90 Restpunkte).
class BacklogPrognoseTag {
  final int tag;
  final double p10RestPunkte;
  final double p50RestPunkte;
  final double p90RestPunkte;
  final double mittelRestPunkte;

  const BacklogPrognoseTag({
    required this.tag,
    required this.p10RestPunkte,
    required this.p50RestPunkte,
    required this.p90RestPunkte,
    required this.mittelRestPunkte,
  });
}

/// Gesamtergebnis der deterministischen Monte-Carlo-Backlog-Simulation.
class BacklogPrognoseErgebnis {
  final int laeufe;
  final int verbleibendeAufgaben;
  final double anfangsPunkteErwartet;
  final double p50AbschlussTag;
  final double p85AbschlussTag;
  final double p95AbschlussTag;
  final double mittelAbschlussTag;
  final double? pTermingerecht;
  final List<BacklogPrognoseTag> verlauf;
  final bool hatZyklus;
  final List<String> fehlendeVoraussetzungen;

  const BacklogPrognoseErgebnis({
    required this.laeufe,
    required this.verbleibendeAufgaben,
    required this.anfangsPunkteErwartet,
    required this.p50AbschlussTag,
    required this.p85AbschlussTag,
    required this.p95AbschlussTag,
    required this.mittelAbschlussTag,
    required this.pTermingerecht,
    required this.verlauf,
    required this.hatZyklus,
    required this.fehlendeVoraussetzungen,
  });
}

/// FNV-1a-geseedete Monte-Carlo-Simulation ueber den verbleibenden Backlog-DAG.
abstract final class MonteCarloBacklogPrognose {
  static BacklogPrognoseErgebnis simuliere({
    required List<Anforderung> backlog,
    Set<String> erledigt = const {},
    double teamVelocityProTag = 3.2,
    double velocityStreuung = 0.20,
    Map<String, int> pokerPunkte = const {},
    int laeufe = 250,
    int maxTage = 365,
    int? zielTage,
    String seedBasis = 'gitquest-backlog-prognose',
  }) {
    final vEff =
        teamVelocityProTag.isNaN ? 0.25 : math.max(0.25, teamVelocityProTag);
    final streuung = velocityStreuung.clamp(0.0, 0.8);
    final anzahlLaeufe = math.max(1, laeufe);
    final tageLimit = math.max(1, maxTage);

    final cpm = CpmPertNetzplan.berechne(
      backlog: backlog,
      erledigt: erledigt,
      teamVelocityProTag: vEff,
      pokerPunkte: pokerPunkte,
    );

    if (cpm.hatZyklus || cpm.topologischeReihenfolge.isEmpty) {
      return BacklogPrognoseErgebnis(
        laeufe: anzahlLaeufe,
        verbleibendeAufgaben: 0,
        anfangsPunkteErwartet: 0.0,
        p50AbschlussTag: 0.0,
        p85AbschlussTag: 0.0,
        p95AbschlussTag: 0.0,
        mittelAbschlussTag: 0.0,
        pTermingerecht: zielTage == null ? null : (cpm.hatZyklus ? 0.0 : 1.0),
        verlauf: const [
          BacklogPrognoseTag(
            tag: 0,
            p10RestPunkte: 0.0,
            p50RestPunkte: 0.0,
            p90RestPunkte: 0.0,
            mittelRestPunkte: 0.0,
          ),
        ],
        hatZyklus: cpm.hatZyklus,
        fehlendeVoraussetzungen: cpm.fehlendeVoraussetzungen,
      );
    }

    // Ausfuehrungsreihenfolge fuer bereite Aufgaben: dringendster Rang zuerst.
    final knotenList = [
      for (final id in cpm.topologischeReihenfolge) cpm.knoten[id]!,
    ];
    final m = knotenList.length;
    final idxById = <String, int>{
      for (var i = 0; i < m; i++) knotenList[i].id: i,
    };
    final prereqIndizes = List<List<int>>.generate(
      m,
      (i) => [
        for (final pre in knotenList[i].vorgaenger)
          if (idxById.containsKey(pre)) idxById[pre]!,
      ],
    );

    final prioOrder = List<int>.generate(m, (i) => i)
      ..sort((i, j) {
        final a = knotenList[i].anforderung;
        final b = knotenList[j].anforderung;
        final c1 = a.rang.stufe.compareTo(b.rang.stufe);
        if (c1 != 0) return c1;
        if (a.istFundament != b.istFundament) {
          return a.istFundament ? -1 : 1;
        }
        final c2 = knotenList[j].nachfolger.length.compareTo(
              knotenList[i].nachfolger.length,
            );
        if (c2 != 0) return c2;
        return a.id.compareTo(b.id);
      });

    final anfangsErwartet = knotenList.fold<double>(
      0.0,
      (s, k) => s + k.erwartetPunkte,
    );

    final seedSignatur =
        '$seedBasis|$anzahlLaeufe|${erledigt.length}|${cpm.topologischeReihenfolge.join(",")}';
    final basisHash = _fnv1a32(seedSignatur);

    final abschlussTage = List<double>.filled(anzahlLaeufe, 0.0);
    final laufVerlaeufe = List<List<double>>.generate(anzahlLaeufe, (_) => []);
    var maxErreichterTag = 0;

    for (var k = 0; k < anzahlLaeufe; k++) {
      final seed = _fnv1a32('$basisHash#$k') ^ 0x9E3779B9;
      final rng = math.Random(seed);

      final rem = List<double>.filled(m, 0.0);
      final erledigtLauf = List<bool>.filled(m, false);
      var gesamtRem = 0.0;
      for (var i = 0; i < m; i++) {
        final kn = knotenList[i];
        final z = _standardNormal(rng);
        final sample = (kn.erwartetPunkte + kn.sigmaPunkte * z).clamp(
          kn.optimistischPunkte,
          kn.pessimistischPunkte,
        );
        rem[i] = sample;
        gesamtRem += sample;
      }

      final kurve = <double>[gesamtRem];
      double? fertigTag;

      for (var d = 1; d <= tageLimit; d++) {
        if (gesamtRem <= 1e-9) {
          fertigTag ??= (d - 1).toDouble();
          break;
        }
        final zVel = _standardNormal(rng);
        final vDay = math.max(0.25, vEff * (1.0 + streuung * zVel));
        var budget = vDay;
        var fortgeschritten = true;
        while (budget > 1e-9 && gesamtRem > 1e-9 && fortgeschritten) {
          fortgeschritten = false;
          for (final idx in prioOrder) {
            if (erledigtLauf[idx]) continue;
            var bereit = true;
            for (final preIdx in prereqIndizes[idx]) {
              if (!erledigtLauf[preIdx]) {
                bereit = false;
                break;
              }
            }
            if (!bereit) continue;

            final rest = rem[idx];
            if (rest <= budget + 1e-9) {
              budget -= rest;
              gesamtRem = math.max(0.0, gesamtRem - rest);
              rem[idx] = 0.0;
              erledigtLauf[idx] = true;
              fortgeschritten = true;
              break;
            } else {
              rem[idx] = rest - budget;
              gesamtRem = math.max(0.0, gesamtRem - budget);
              budget = 0.0;
              fortgeschritten = true;
              break;
            }
          }
        }
        kurve.add(gesamtRem);
        if (gesamtRem <= 1e-9) {
          final verbraucht = vDay - budget;
          fertigTag = (d - 1) + (verbraucht / vDay).clamp(0.0, 1.0);
          break;
        }
      }

      abschlussTage[k] = fertigTag ?? tageLimit.toDouble();
      laufVerlaeufe[k] = kurve;
      if (kurve.length - 1 > maxErreichterTag) {
        maxErreichterTag = kurve.length - 1;
      }
    }

    final sortierteTage = List<double>.of(abschlussTage)..sort();
    final p50Tag = _quantil(sortierteTage, 0.50);
    final p85Tag = _quantil(sortierteTage, 0.85);
    final p95Tag = _quantil(sortierteTage, 0.95);
    final mittelTag =
        sortierteTage.fold<double>(0.0, (s, x) => s + x) / anzahlLaeufe;

    double? pTerm;
    if (zielTage != null) {
      final treffer =
          abschlussTage.where((t) => t <= zielTage.toDouble()).length;
      pTerm = treffer / anzahlLaeufe;
    }

    final verlauf = <BacklogPrognoseTag>[];
    final tagesWerte = List<double>.filled(anzahlLaeufe, 0.0);
    for (var t = 0; t <= maxErreichterTag; t++) {
      var sum = 0.0;
      for (var k = 0; k < anzahlLaeufe; k++) {
        final kurve = laufVerlaeufe[k];
        final v = t < kurve.length ? kurve[t] : 0.0;
        tagesWerte[k] = v;
        sum += v;
      }
      tagesWerte.sort();
      verlauf.add(BacklogPrognoseTag(
        tag: t,
        p10RestPunkte: _quantil(tagesWerte, 0.10),
        p50RestPunkte: _quantil(tagesWerte, 0.50),
        p90RestPunkte: _quantil(tagesWerte, 0.90),
        mittelRestPunkte: sum / anzahlLaeufe,
      ));
    }

    return BacklogPrognoseErgebnis(
      laeufe: anzahlLaeufe,
      verbleibendeAufgaben: m,
      anfangsPunkteErwartet: anfangsErwartet,
      p50AbschlussTag: p50Tag,
      p85AbschlussTag: p85Tag,
      p95AbschlussTag: p95Tag,
      mittelAbschlussTag: mittelTag,
      pTermingerecht: pTerm,
      verlauf: List.unmodifiable(verlauf),
      hatZyklus: false,
      fehlendeVoraussetzungen: cpm.fehlendeVoraussetzungen,
    );
  }
}
