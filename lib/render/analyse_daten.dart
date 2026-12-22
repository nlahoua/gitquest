// AN-01: Die DATEN des Analyse-Bereichs — reine Ableitungen aus dem echten
// Spielverlauf. KEINE Flutter-Widgets, damit die Berechnung headless pruefbar
// bleibt und die Seite selbst kompakt.
//
// WARUM EINE EIGENE DATEI:
//   Die Analyse-Seite zeigt ALLE zwoelf Graphen aus `dynamik.dart`. Jeder
//   braucht andere Eingaben (EngineState, Ledger-Reihen, Team, Profil). Diese
//   Datei sammelt EINMAL das, was die Seite je Graph braucht — und liefert
//   fuer fehlende Daten einen klaren NULLZUSTAND statt erfundener Werte.
//
// Kein Neuer Zustand, kein Zufall (SIM-01): alles ist aus Firma/Engine
// abgeleitet. Ohne laufende Partie rendert jeder Graph seinen Nullzustand.

import '../core/backlog.dart';
import '../core/dynamik.dart';
import '../core/code_raetsel_katalog.dart';
import '../core/code_review.dart';
import '../core/economy.dart';
import '../core/firma.dart';
import '../core/maschinen_backlog.dart' show BacklogQuelle;
import '../core/pm_algorithmen.dart';
import '../core/progression.dart';
import 'graphen.dart';

/// Der Buendel-Zustand fuer die Analyse-Seite.
///
/// [firma] ist null, wenn keine Partie laeuft (Aufruf aus dem Hauptmenue
/// ohne Stand). Dann liefern alle Getter den Nullzustand.
class AnalyseDaten {
  final Firma? firma;
  final int tag;

  const AnalyseDaten({this.firma, this.tag = 0});

  /// Der Nullzustand — Aufruf ohne laufende Partie.
  static const AnalyseDaten leer = AnalyseDaten();

  bool get hatLaufendePartie => firma != null;
  bool get hatDaten => firma != null && tag > 0;

  // ---- Geld ---------------------------------------------------------------

  List<LedgerEntry> get _ledger => firma?.buchungen.toList() ?? const [];
  double get _startKapital => firma?.startKapital ?? 10000;

  /// Budget: der Kapitalverlauf bis heute.
  List<VerlaufsPunkt> get budget =>
      hatDaten ? Verlauf.kapital(_ledger, tag) : const [];

  /// Burn-Rate-Reihe mit Countdown.
  List<BurnPunkt> get burnReihe =>
      hatDaten ? BurnRate.reihe(_ledger, tag) : const [];

  /// START-03: Der BURN (positiv = verbrennt Geld) — dieselbe Rechnung wie
  /// Cockpit und Kopfzeile.
  double get nettoBurn => hatDaten ? BurnRate.burnProTag(_ledger, tag) : 0;
  int? get countdown =>
      hatDaten ? BurnRate.reichweite(firma!.kapital, _ledger, tag) : null;

  /// Kapitalkurve MIT Ereignis-Markern und Schattenlinie.
  List<VerlaufsPunkt> get ereignisKapital => budget;
  List<({int tag, double wert})> get schatten => hatDaten
      ? SchattenLinie.ohneEntscheidungen(_ledger, _startKapital, tag)
      : const [];
  List<EreignisMarker> get marker =>
      hatDaten ? EreignisMarkerQuelle.ausLedger(_ledger) : const [];

  /// Vorher/Nachher der letzten Entscheidung (Nullzustand: eine leere Wirkung).
  EntscheidungsWirkung get letzteEntscheidung {
    if (!hatDaten) {
      return const EntscheidungsWirkung(
        optionId: '—',
        kapitalDelta: 0,
        qualitaetDelta: 0,
        debtDelta: 0,
      );
    }
    final reihe = VorNach.ausLedger(_ledger);
    if (reihe.isEmpty) {
      return const EntscheidungsWirkung(
        optionId: '—',
        kapitalDelta: 0,
        qualitaetDelta: 0,
        debtDelta: 0,
      );
    }
    return reihe.last;
  }

  // ---- Arbeit -------------------------------------------------------------

  /// Burndown: Ist-Rest und Ideal-Linie. Aus dem Sprintziel (Punkte) und dem
  /// kalendarischen Fortschritt — dieselbe Naeherung wie das Sprintziel im
  /// Spiel, wenn die Engine keinen eigenen Punktezaehler fuehrt.
  List<double> get burndownIst => hatDaten ? _burndownIst() : const [];
  List<double> get burndownIdeal => hatDaten ? _burndownIdeal() : const [];
  double get burndownUmfang => hatDaten ? _burndownUmfang() : 0;

  int get _sprintTage => firma?.sprintLaenge ?? 10;
  int get _tagImSprint => hatDaten ? ((tag - 1) % _sprintTage) : 0;
  double get _umfang {
    // Der Umfang ist die Kapazitaet eines Sprints in Punkten (eine Quelle:
    // dieselbe Zahl wie im Spiel, siehe SprintPlan).
    final s = firma;
    if (s == null) return 0;
    return (s.sprintLaenge * 3.2);
  }

  double _burndownUmfang() => _umfang;
  List<double> _burndownIdeal() =>
      Burndown.ideal(_umfang.round(), _sprintTage, _tagImSprint);
  List<double> _burndownIst() {
    final n = _tagImSprint;
    if (n <= 0) return const [];
    final anteil = n / _sprintTage;
    return [
      for (int d = 0; d <= n; d++)
        Burndown.ist(umfang: _umfang, geschafft: _umfang * anteil * (d / n))
            .clamp(0, _umfang),
    ];
  }

  /// Heatmap: Kapital-Netto je Woche.
  List<HeatmapZeile> get heatmap =>
      hatDaten ? [Heatmap.kapitalNetto(_ledger, tag)] : const [];

  /// Ziel-Fortschritt gegen den Stichtag.
  List<ZielFortschritt> get ziele {
    final s = firma;
    if (s == null) return const [];
    final p = Progression.fuerQuartal(
      s.geplanteTage,
      startKapital: s.startKapital,
    );
    return ZielFortschrittRechner.fuer(s.engine.s, p, tag);
  }

  // ---- Entscheidungen -----------------------------------------------------

  /// Entscheidungs-Timeline.
  List<EntscheidungsMarke> get timeline =>
      hatDaten ? EntscheidungsTimeline.marken(_ledger) : const [];

  /// Trade-off-Pfad (Qualitaet vs. Kapital).
  List<TradeoffPunkt> get tradeoff {
    final s = firma;
    if (s == null || tag < 1) return const [];
    final kapNachTag = <int, double>{};
    for (final l in _ledger) {
      kapNachTag[l.day] = l.capitalAfter;
    }
    // Die Startqualitaet ist der heutige Wert (die Engine fuehrt keinen
    // Qualitaetsverlauf); der Pfad zeigt also Kapital gegen die AKTUELLE
    // Qualitaet — ehrlich als Naeherung, kein erfundenes Vorwissen.
    return Tradeoff.pfad(s.qualitaet, tag, kapNachTag, _startKapital);
  }

  /// Momentum-Zeilen (Kapital gegenueber der Vorwoche).
  List<MomentumZeile> get momentum {
    final s = firma;
    if (s == null || tag < 1) return const [];
    final verlauf = Verlauf.kapital(_ledger, tag);
    if (verlauf.isEmpty) return const [];
    final heute = verlauf.last.wert;
    final vorherIdx = (tag - 7).clamp(0, verlauf.length - 1);
    final vorher = verlauf[vorherIdx].wert;
    return [
      Momentum.kapital(
        heute,
        vorher,
        verlauf.first.wert,
        tag,
        stichtag: s.geplanteTage,
      ),
    ];
  }

  /// KI-Wirkung (Nullzustand ohne Abo).
  KiWirkung get kiWirkung => firma?.kiWirkung ?? KiWirkung.keine;

  /// KI-Durchsatz-Reihe.
  List<KiDurchsatzPunkt> get kiDurchsatz {
    final s = firma;
    if (s == null || tag < 1) return const [];
    return s.kiDurchsatz(bisTag: tag);
  }

  /// Gesundheitsprofil (Radar, gehoert zur Uebersicht).
  GesundheitsProfil get gesundheit {
    final s = firma;
    if (s == null) {
      return const GesundheitsProfil(
        kapital: 0,
        qualitaet: 0,
        reputation: 0,
        schuldenfrei: 1,
        bugHygiene: 1,
      );
    }
    return GesundheitsProfil.ausEngine(s.engine.s);
  }

  // ---- Code-Raetsel (CR-10) ----------------------------------------------

  /// CR-10: Die Raetsel-Statistik — geloest/versucht, Quote je Thema,
  /// schwaichstes Thema und der Bonus gesamt. Alles aus dem Engine-Zustand
  /// (beantwortete/geloeste IDs) und dem Hauptbuch (`reviewBonus`).
  RaetselStatistik get raetselStatistik {
    final s = firma;
    if (s == null) {
      return const RaetselStatistik(
        versucht: 0,
        geloest: 0,
        quoteJeThema: {},
        schwaichstesThema: null,
        bonusGesamt: 0,
      );
    }
    final themaVonId = <String, String>{};
    for (final r in CodeRaetselKatalog.alle) {
      themaVonId[r.id] = r.thema;
    }
    return RaetselStatistik.aus(
      beantwortet: s.beantworteteRaetsel.toSet(),
      geloest: s.geloesteRaetsel.toSet(),
      bonusGesamt: RaetselStatistik.bonusGesamtAus(_ledger),
      themaVon: (id) => themaVonId[id],
    );
  }

  // ---- PM-Algorithmen (CPM/PERT, WSJF+PCKP, EVM, Brooks/Kingman) --------

  double _teamVelocity(Firma s) {
    if (s.kiRollen.isEmpty) return SprintPlan.kapazitaetProTag;
    final basis = s.teamFuerAnalyse.leistungAmTag(tag);
    return basis > 0.25 ? basis : SprintPlan.kapazitaetProTag;
  }

  EvmBericht? get evmBericht {
    final s = firma;
    if (s == null || tag < 1) return null;
    final backlog = BacklogQuelle.fuer(s.projektart);
    final gesamtPunkte = backlog
        .where((a) => !a.istBallast)
        .fold<double>(0.0, (sum, a) => sum + a.punkte);
    final geliefertPunkte = s.gemergtePrs.fold<double>(
      0.0,
      (sum, e) => sum + Anforderung.punkteFuerSize(e.size),
    );
    return EarnedValueAnalyse.berechne(
      geplanteTage: s.geplanteTage,
      aktuellerTag: tag,
      tagesPlankosten: s.tagesPersonalkosten,
      gesamtScopePunkte: gesamtPunkte,
      geliefertePunkte: geliefertPunkte,
      buchungen: _ledger,
    );
  }

  CpmErgebnis? get cpmErgebnis {
    final s = firma;
    if (s == null) return null;
    return CpmPertNetzplan.berechne(
      backlog: BacklogQuelle.fuer(s.projektart),
      teamVelocityProTag: _teamVelocity(s),
      zielTage: s.geplanteTage,
    );
  }

  KnapsackSprintErgebnis? get knapsackErgebnis {
    final s = firma;
    if (s == null) return null;
    final plan = SprintPlan(
      nummer: s.sprint(tag)?.nummer ?? 1,
      sprintTage: s.sprintLaenge,
      art: s.projektart,
      kapazitaetProTagOverride: _teamVelocity(s),
    );
    return WsjfKnapsackOptimierer.optimiereSprint(plan);
  }

  BrooksAnalyse? get brooksAnalyse {
    final s = firma;
    if (s == null) return null;
    final teamGroesse = s.engine.teamRollenFuerKi.isEmpty
        ? 3
        : s.engine.teamRollenFuerKi.length;
    return TeamFlowDynamik.brooksAnalyse(
      teamGroesseJetzt: teamGroesse,
      horizontTage: (s.geplanteTage - tag).clamp(10, 120),
    );
  }
}
