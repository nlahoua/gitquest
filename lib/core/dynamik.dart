// Dynamik-Ableitungen — REINES Dart, KEINE Flutter-Abhaengigkeit.
//
// Alles, was aus dem echten Spielverlauf berechnet wird (Burn-Rate,
// Entscheidungs-Timeline, Gesundheitsprofil, Zielfortschritt, Momentum,
// Trade-off-Pfad), lebt hier und ist damit headless testbar (dart run).
//
// Die zeichnenden Widgets liegen in `lib/render/dynamik.dart` und nutzen
// ausschliesslich diese Ableitungen. Getrennt, weil `dart run` kein
// `dart:ui` (Flutter) laden kann — so bleiben die Rechnungen pruefbar.

import 'dart:math';

import '../core/economy.dart';
import '../core/ki.dart';
import '../core/progression.dart';
import '../core/team.dart';

// ---------------------------------------------------------------------------
// Burn-Rate + Insolvenz-Countdown
// ---------------------------------------------------------------------------

class BurnPunkt {
  final int tag;
  final double einnahmen;
  final double ausgaben;
  const BurnPunkt(this.tag, this.einnahmen, this.ausgaben);

  double get netto => einnahmen - ausgaben;
}

class BurnRate {
  /// Einnahmen/Ausgaben je Tag bis [bisTag].
  static List<BurnPunkt> reihe(List<LedgerEntry> ledger, int bisTag) {
    if (bisTag < 1) return const [];
    final ein = <int, double>{};
    final aus = <int, double>{};
    for (final l in ledger) {
      if (l.day > bisTag) continue;
      if (l.amount >= 0) {
        ein[l.day] = (ein[l.day] ?? 0) + l.amount;
      } else {
        aus[l.day] = (aus[l.day] ?? 0) + -l.amount;
      }
    }
    return [
      for (int t = 1; t <= bisTag; t++) BurnPunkt(t, ein[t] ?? 0, aus[t] ?? 0),
    ];
  }

  /// Mittlerer Netto-Burn je Tag ueber die letzten [fenster] Tage.
  /// Positiv = die Firma verbrennt Geld.
  static double nettoBurn(
    List<LedgerEntry> ledger,
    int bisTag, {
    int fenster = 14,
  }) {
    final von = max(1, bisTag - fenster + 1);
    final r = reihe(ledger, bisTag).where((p) => p.tag >= von).toList();
    if (r.isEmpty) return 0;
    final summe = r.fold<double>(0, (a, p) => a + p.netto);
    return summe / r.length;
  }

  /// Resttage bis Kapital 0 beim aktuellen Netto-Burn (null = kein Burn).
  ///
  /// [nettoBurn] ist hier der BURN: positiv = die Firma verbrennt Geld.
  static int? countdownTage(double kapital, double nettoBurn,
      {int maxTage = 999}) {
    if (nettoBurn <= 0) return null;
    if (kapital <= 0) return 0;
    return (kapital / nettoBurn).floor().clamp(0, maxTage);
  }

  /// Burn-Rate in EUR/Tag: Geld, das die Firma je Tag VERBRENNT.
  /// Positiv = Verlust (Ausgaben uebersteigen die Einnahmen).
  ///
  /// START-03: Das ist die EINE Vorzeichen-Quelle. [nettoBurn] liefert die
  /// Analyse-Konvention (Einnahmen minus Ausgaben, negativ = Verlust); hier
  /// wird das Vorzeichen gekippt, damit „Burn" ueberall positiv = Verlust
  /// bedeutet — Cockpit, Burn-Rate-Karte und Kopfzeile rechnen damit.
  static double burnProTag(List<LedgerEntry> ledger, int bisTag,
          {int fenster = 14}) =>
      -nettoBurn(ledger, bisTag, fenster: fenster);

  /// Reichweite in Tagen: wie lange die Kasse beim aktuellen Burn reicht.
  /// null = die Firma verbrennt nichts (Einnahmen decken die Ausgaben).
  ///
  /// START-03: DIE eine Reichweite-Rechnung fuer Cockpit, Burn-Rate-Karte
  /// und Kopfzeile — keine zweite Formel, die auseinanderlaufen koennte.
  static int? reichweite(double kapital, List<LedgerEntry> ledger, int bisTag,
          {int fenster = 14}) =>
      countdownTage(kapital, burnProTag(ledger, bisTag, fenster: fenster));
}

// ---------------------------------------------------------------------------
// Entscheidungs-Timeline
// ---------------------------------------------------------------------------

class EntscheidungsMarke {
  final int tag;
  final String optionsId;
  final double kapitalEffekt;
  const EntscheidungsMarke(this.tag, this.optionsId, this.kapitalEffekt);
}

class EntscheidungsTimeline {
  static List<EntscheidungsMarke> marken(List<LedgerEntry> ledger) => [
        for (final l in ledger)
          if (l.art == LedgerArt.entscheidung)
            EntscheidungsMarke(l.day, l.cause, l.amount),
      ];
}

// ---------------------------------------------------------------------------
// Firmengesundheit (5-Achsen-Profil)
// ---------------------------------------------------------------------------

class GesundheitsProfil {
  final double kapital;
  final double qualitaet;
  final double reputation;
  final double schuldenfrei;
  final double bugHygiene;

  const GesundheitsProfil({
    required this.kapital,
    required this.qualitaet,
    required this.reputation,
    required this.schuldenfrei,
    required this.bugHygiene,
  });

  static const achsen = ['Kapital', 'Qualitaet', 'Ruf', 'Schulden', 'Bugs'];

  List<double> get werte =>
      [kapital, qualitaet, reputation, schuldenfrei, bugHygiene];

  double get mittel => werte.reduce((a, b) => a + b) / werte.length;

  /// Kapital 50k=1.0, Qualitaet/Ruf 100=1.0, Schulden 0=1.0, Bugs 0=1.0.
  static GesundheitsProfil ausEngine(EngineState s) => GesundheitsProfil(
        kapital: (s.capital / 50000).clamp(0.0, 1.0),
        qualitaet: (s.quality / 100).clamp(0.0, 1.0),
        reputation: (s.reputation / 100).clamp(0.0, 1.0),
        schuldenfrei: (1 - (s.debt / 60000)).clamp(0.0, 1.0),
        bugHygiene: (1 - s.openBugs / 12).clamp(0.0, 1.0),
      );
}

// ---------------------------------------------------------------------------
// KI-Wirkung in der Analyse (KI-02)
// ---------------------------------------------------------------------------

/// Die KI-Wirkung als ANALYSE-Objekt — der Einsatz der KI soll sich in den
/// Kennzahlen spiegeln, nicht nur als Kostenzeile existieren.
///
/// WARUM EIN EIGENES OBJEKT UND KEIN ZUSATZ-FELD IM RADAR:
///   Das [GesundheitsProfil] ist ein 5-Achsen-Netz mit festen Achsennamen
///   und einem `mittel` ueber alle Achsen. Eine sechste Achse haette die
///   BEDEUTUNG des Mittels verschoben (KI ist kein "Gesundheitswert" wie
///   Kapital oder Qualitaet) und alle Tests, die `achsen.length`/`mittel`
///   pruefen, stillschweigend veraendert. Die KI bekommt deshalb ihre EIGENE
///   Darstellung: so bleibt das bestehende Radar bitgleich und die KI-Wirkung
///   ist trotzdem sichtbar (Geschwindigkeit, Qualitaet, Kosten, Reifegrad).
///
/// Alle Werte sind reine Ableitungen — kein neuer Zustand, kein Zufall
/// (SIM-01). Ohne Abo ist alles 0 und die Darstellung zeigt den Nullzustand.
class KiWirkung {
  /// True, wenn ueberhaupt ein aktives Abo laeuft.
  final bool aktiv;

  /// Die Ausrichtung (nur lesbar fuer die Beschriftung; null ohne Abo).
  final String ausrichtung;

  /// Die Stufe (0 ohne Abo).
  final int stufe;

  /// Die KI-TAGESLEISTUNG in Punkten — der GESCHWINDIGKEITS-Beitrag.
  final double leistungProTag;

  /// Die Team-Tagesleistung OHNE KI (Menschen) — der Vergleichswert.
  final double menschenProTag;

  /// Die KI-Kosten pro Tag in EUR.
  final double kostenProTag;

  /// Der Reifegrad 0..1 (aus den gelieferten Punkten).
  final double reifegrad;

  /// Die gesamte Nacharbeit MIT KI-Einfluss (Punkte).
  final double nacharbeitMitKi;

  /// Die gesamte Nacharbeit OHNE KI (Punkte).
  final double nacharbeitOhneKi;

  const KiWirkung({
    required this.aktiv,
    required this.ausrichtung,
    required this.stufe,
    required this.leistungProTag,
    required this.menschenProTag,
    required this.kostenProTag,
    required this.reifegrad,
    required this.nacharbeitMitKi,
    required this.nacharbeitOhneKi,
  });

  /// Der GESAMT-Durchsatz (Menschen + KI) in Punkten pro Tag — das, was die
  /// Geschwindigkeit wirklich ausmacht.
  double get gesamtProTag => menschenProTag + leistungProTag;

  /// Der Geschwindigkeits-GEWINN durch die KI als Anteil (0 = kein Gewinn).
  ///
  /// Er ist die ehrliche Aussage "wie viel schneller macht die KI das Team"
  /// — und genau der Wert, der im Geschwindigkeits-Graphen zu sehen ist.
  double get tempoGewinnAnteil =>
      menschenProTag <= 0 ? 0 : leistungProTag / menschenProTag;

  /// Der Unterschied der Nacharbeit: negativ = die KI SENKT sie (gut),
  /// positiv = die KI HEBT sie (Ersatz ohne Review — die Falle).
  double get nacharbeitDelta => nacharbeitMitKi - nacharbeitOhneKi;

  /// Ein leerer Nullzustand — kein Abo. Alle Werte 0, nichts erfunden.
  static const keine = KiWirkung(
    aktiv: false,
    ausrichtung: '',
    stufe: 0,
    leistungProTag: 0,
    menschenProTag: 0,
    kostenProTag: 0,
    reifegrad: 0,
    nacharbeitMitKi: 0,
    nacharbeitOhneKi: 0,
  );

  /// Leitet die KI-Wirkung aus der echten Engine und den gewaehlten Rollen ab.
  ///
  /// [team] liefert die Menschen-Leistung, die Nacharbeit und die Kosten; es
  /// traegt bereits das KI-Abo (siehe `Team.ki`). Ohne Abo ist das Ergebnis
  /// [keine] — der Nullpfad bricht nichts.
  static KiWirkung ausTeam(Team team) {
    final abo = team.ki;
    if (abo == null || !abo.istAktiv) return keine;
    return KiWirkung(
      aktiv: true,
      ausrichtung: abo.ausrichtung.bezeichnung,
      stufe: abo.stufeBegrenzt,
      leistungProTag: team.kiLeistungProTag,
      menschenProTag:
          team.projektTage <= 0 ? 0 : team.gesamtPunkte / team.projektTage,
      kostenProTag: abo.tageskosten(team.kiProjektart),
      reifegrad: KiLeistung.reife(team.kiGeliefertePunkte, abo.stufeBegrenzt),
      nacharbeitMitKi: team.nacharbeitPunkteMitKi,
      nacharbeitOhneKi: team.nacharbeitPunkte,
    );
  }
}

/// Ein Tagespunkt des KI-DURCHSATZES fuer den Geschwindigkeits-Graphen.
///
/// Bewusst im reinen Dart-Kern (kein `dart:ui`) — headless pruefbar.
class KiDurchsatzPunkt {
  final int tag;
  final double menschen;
  final double ki;
  const KiDurchsatzPunkt(this.tag, this.menschen, this.ki);

  double get gesamt => menschen + ki;
}

/// Baut den Durchsatz-Verlauf (Menschen vs. KI) fuer die Analyse.
///
/// Der KI-Beitrag ist die Tagesleistung, die die KI im jeweiligen Reifegrad
/// liefert; die Menschen-Leistung ist die Team-Leistung an diesem Tag. Beide
/// werden TAGEWEISE gefuehrt, damit der Graph zeigt, WIE die KI den Durchsatz
/// hebt (und wie sie mit wachsender Reife staerker wird).
class KiDurchsatz {
  static List<KiDurchsatzPunkt> reihe(Team team, {int? bisTag}) {
    final abo = team.ki;
    final bis = bisTag ?? team.projektTage;
    if (bis < 1) return const [];
    final punkte = <KiDurchsatzPunkt>[];
    double kiPunkte = 0;
    for (var t = 0; t < bis; t++) {
      final menschen =
          team.mitglieder.fold<double>(0, (s, m) => s + m.leistungAmTag(t));
      var ki = 0.0;
      if (abo != null && abo.istAktiv) {
        ki = KiLeistung.leistungProTag(
          ausrichtung: abo.ausrichtung,
          stufe: abo.stufeBegrenzt,
          rollen: team.alleRollen,
          geliefertePunkte: kiPunkte,
          art: team.kiProjektart,
        );
        kiPunkte += ki;
      }
      punkte.add(KiDurchsatzPunkt(t + 1, menschen, ki));
    }
    return punkte;
  }
}

// ---------------------------------------------------------------------------
// Ziel-Fortschritt
// ---------------------------------------------------------------------------

class ZielFortschritt {
  final String titel;
  final double anteil; // 0..1
  final bool erfuellt;
  final bool inGefahr;
  const ZielFortschritt({
    required this.titel,
    required this.anteil,
    required this.erfuellt,
    required this.inGefahr,
  });
}

class ZielFortschrittRechner {
  static List<ZielFortschritt> fuer(EngineState s, Progression p, int tag) {
    final tagAnteil = (tag / p.stichtag).clamp(0.0, 1.0);
    return [
      for (final z in p.ziele)
        _stand(
          _anteil(s, z.id),
          z.titel,
          erfuellt: z.istErfuellt(s),
          gefahr: _gefahr(_anteil(s, z.id), z.istErfuellt(s), tagAnteil),
        ),
    ];
  }

  static double _anteil(EngineState s, String id) => switch (id) {
        'kapital' => (s.capital / 20000).clamp(0.0, 1.0),
        'qualitaet' => (s.quality / 58).clamp(0.0, 1.0),
        'bugs' => (1 - s.openBugs / 4).clamp(0.0, 1.0),
        'entscheidungen' => (s.entscheidungenAnzahl / 10).clamp(0.0, 1.0),
        _ => 0.0,
      };

  static bool _gefahr(double anteil, bool erfuellt, double tagAnteil) =>
      !erfuellt && anteil < tagAnteil;

  static ZielFortschritt _stand(
    double anteil,
    String titel, {
    required bool erfuellt,
    required bool gefahr,
  }) =>
      ZielFortschritt(
        titel: titel,
        anteil: anteil,
        erfuellt: erfuellt,
        inGefahr: gefahr,
      );
}

// ---------------------------------------------------------------------------
// Momentum
// ---------------------------------------------------------------------------

enum Trend { steigend, fallend, flach }

class MomentumZeile {
  final String name;
  final double heute;
  final double delta;
  final Trend trend;
  final double? prognoseStichtag;
  const MomentumZeile({
    required this.name,
    required this.heute,
    required this.delta,
    required this.trend,
    this.prognoseStichtag,
  });

  String get pfeil => switch (trend) {
        Trend.steigend => '↑',
        Trend.fallend => '↓',
        Trend.flach => '→',
      };
}

class Momentum {
  static MomentumZeile zeile(String name, double heute, double vorher,
      {double? prognose}) {
    final d = heute - vorher;
    final schwelle = max(1.0, heute.abs() * 0.01);
    final t = d.abs() < schwelle
        ? Trend.flach
        : (d > 0 ? Trend.steigend : Trend.fallend);
    return MomentumZeile(
        name: name,
        heute: heute,
        delta: d,
        trend: t,
        prognoseStichtag: prognose);
  }

  /// Kapital-Momentum gegenueber vor [wochen]*7 Tagen + lineare Prognose.
  ///
  /// [vorherWert] und [startWert] kommen aus dem Kapitalverlauf; so bleibt
  /// diese Funktion unabhaengig von der Flutter-nahen Graph-Schicht.
  static MomentumZeile kapital(
    double heute,
    double vorherWert,
    double startWert,
    int tag, {
    int wochen = 1,
    int? stichtag,
  }) {
    double? prognose;
    if (stichtag != null && tag > 0 && tag < stichtag) {
      final proTag = (heute - startWert) / max(1, tag);
      prognose = heute + proTag * (stichtag - tag);
    }
    return zeile('Kapital', heute, vorherWert, prognose: prognose);
  }
}

// ---------------------------------------------------------------------------
// Trade-off-Pfad (Qualitaet vs. Kapital)
// ---------------------------------------------------------------------------

class TradeoffPunkt {
  final int tag;
  final double qualitaet;
  final double kapital;
  const TradeoffPunkt(this.tag, this.qualitaet, this.kapital);
}

class Tradeoff {
  /// Pfad aus [startQualitaet]-Qualitaet und dem Kapitalverlauf.
  ///
  /// [kapitalNachTag] liefert den Kapitalstand je Tag (aus dem Ledger).
  static List<TradeoffPunkt> pfad(
    double startQualitaet,
    int bisTag,
    Map<int, double> kapitalNachTag,
    double startKapital,
  ) {
    if (bisTag < 1) return const [];
    double kap = startKapital;
    final punkte = <TradeoffPunkt>[];
    for (int t = 1; t <= bisTag; t++) {
      if (kapitalNachTag.containsKey(t)) kap = kapitalNachTag[t]!;
      punkte.add(TradeoffPunkt(t, startQualitaet, kap));
    }
    return punkte;
  }
}

// ---------------------------------------------------------------------------
// Ereignis-Marker auf der Kapitalkurve
// ---------------------------------------------------------------------------

/// Ein sichtbares Ereignis auf dem Kapitalverlauf.
class EreignisMarker {
  final int tag;
  final String emoji;
  final String label;
  final double kapital;
  final bool istGut;
  const EreignisMarker({
    required this.tag,
    required this.emoji,
    required this.label,
    required this.kapital,
    required this.istGut,
  });
}

/// Leitet die wichtigsten Ereignis-Marker aus dem Ledger ab, damit man
/// SIEHT, warum die Kapitalkurve springt.
class EreignisMarkerQuelle {
  static List<EreignisMarker> ausLedger(List<LedgerEntry> ledger) => [
        for (final l in ledger)
          if (_emoji(l.art) != null)
            EreignisMarker(
              tag: l.day,
              emoji: _emoji(l.art)!,
              label: _label(l.art),
              kapital: l.capitalAfter,
              istGut: l.amount >= 0,
            ),
      ];

  static String? _emoji(LedgerArt a) => switch (a) {
        LedgerArt.merge => '✅',
        LedgerArt.abnahme => '💰',
        LedgerArt.release => '🚀',
        LedgerArt.rueckruf => '↩️',
        LedgerArt.ciRot => '🔴',
        LedgerArt.entscheidung => '🎲',
        LedgerArt.grossauftrag => '💰',
        LedgerArt.security => '🛡️',
        LedgerArt.huerde => '⚠️',
        LedgerArt.reviewBonus => '🧩',
        _ => null,
      };

  static String _label(LedgerArt a) => switch (a) {
        LedgerArt.merge => 'Merge',
        LedgerArt.abnahme => 'Abnahme',
        LedgerArt.release => 'Release',
        LedgerArt.rueckruf => 'Rueckruf',
        LedgerArt.ciRot => 'CI rot',
        LedgerArt.entscheidung => 'Entscheidung',
        LedgerArt.grossauftrag => 'Grossauftrag',
        LedgerArt.security => 'Security',
        LedgerArt.huerde => 'Huerde',
        LedgerArt.reviewBonus => 'Code-Raetsel',
        _ => 'Ereignis',
      };
}

// ---------------------------------------------------------------------------
// Vergleichs-Schattenlinie (Passiv-Baseline)
// ---------------------------------------------------------------------------

/// Rechnet einen Verlauf OHNE Spieler-Entscheidungen nach: dieselben
/// Einnahmen/Ausgaben, aber die Buchungen der Kategorie [LedgerArt
/// .entscheidung] werden herausgerechnet. So sieht man, was die eigenen
/// Wahlen wert waren. Rein deterministisch.
class SchattenLinie {
  /// Kapitalstand je Tag ohne Entscheidungs-Effekte. Der erste Punkt ist
  /// [startKapital].
  static List<({int tag, double wert})> ohneEntscheidungen(
    List<LedgerEntry> ledger,
    double startKapital,
    int bisTag,
  ) {
    if (bisTag < 1) return const [];
    final proTag = <int, double>{};
    for (final l in ledger) {
      if (l.art == LedgerArt.entscheidung) continue;
      proTag[l.day] = (proTag[l.day] ?? 0) + l.amount;
    }
    final punkte = <({int tag, double wert})>[];
    double kap = startKapital;
    for (int t = 1; t <= bisTag; t++) {
      kap += proTag[t] ?? 0;
      punkte.add((tag: t, wert: kap));
    }
    return punkte;
  }
}

// ---------------------------------------------------------------------------
// Sprint-Burndown
// ---------------------------------------------------------------------------

/// Restaufwand im Sprint gegenueber der Ideal-Linie.
class Burndown {
  /// Ideal: linear von [umfang] auf 0 ueber [sprintTage].
  static List<double> ideal(int umfang, int sprintTage, int tagImSprint) => [
        for (int d = 0; d <= tagImSprint; d++)
          (umfang * (1 - d / max(1, sprintTage))).clamp(0, umfang).toDouble(),
      ];

  /// Ist-Stand: der verbleibende Anteil aus geschaffter Arbeit.
  static double ist({required double umfang, required double geschafft}) =>
      (umfang - geschafft).clamp(0, umfang).toDouble();
}

// ---------------------------------------------------------------------------
// Heatmap Woche x Kennzahl
// ---------------------------------------------------------------------------

/// Kennzahlen-Zeile fuer die Heatmap: pro Woche ein Wert in [0, 1]
/// (1 = gut).
class HeatmapZeile {
  final String name;
  final List<double> wochen; // 0..1 je Woche
  const HeatmapZeile(this.name, this.wochen);
}

/// Leitet die Heatmap aus dem Ledger ab: Wochen-Fenster mit dem mittleren
/// Kapital-Netto je Woche, normiert relativ zum besten/schlechtesten
/// Wochenwert der Reihe. Deterministisch, keine Zufallswerte.
class Heatmap {
  static HeatmapZeile kapitalNetto(
    List<LedgerEntry> ledger,
    int bisTag, {
    int wochenGroesse = 7,
  }) {
    if (bisTag < 1) return const HeatmapZeile('Kapital-Netto', []);
    final anzahlWochen = (bisTag / wochenGroesse).ceil();
    final summen = List<double>.filled(anzahlWochen, 0);
    for (final l in ledger) {
      if (l.day < 1 || l.day > bisTag) continue;
      final w = (l.day - 1) ~/ wochenGroesse;
      summen[w] += l.amount;
    }
    final minW = summen.reduce(min);
    final maxW = summen.reduce(max);
    final spanne = max(1.0, maxW - minW);
    return HeatmapZeile(
      'Kapital-Netto',
      [for (final s in summen) ((s - minW) / spanne).clamp(0.0, 1.0)],
    );
  }
}

// ---------------------------------------------------------------------------
// Offene Bugs ueber Zeit (Entwicklung: PR-Durchlaufzeit / Review-Last)
// ---------------------------------------------------------------------------

/// Ein Tagespunkt der Bug-Bilanz.
class BugPunkt {
  final int tag;
  final double offen;
  final double behoben;
  const BugPunkt(this.tag, this.offen, this.behoben);
}

/// Ein Tages-Punkt im reinen Dart-Kern (Tag + Wert).
///
/// Bewusst NICHT `VerlaufsPunkt` aus der Flutter-Schicht
/// (`lib/render/graphen.dart`): dieser Kern muss ohne `dart:ui` laufen und
/// headless per `dart run` pruefbar bleiben. Die UI wandelt die Punkte in
/// ihre eigene Darstellung (`VerlaufsPunkt`).
class TagesPunkt {
  final int tag;
  final double wert;
  const TagesPunkt(this.tag, this.wert);
}

/// Leitet aus den echten Bug-Ereignissen (bugAged = neu, bugFixed = geschlossen)
/// die offene Bug-Last je Tag ab.
///
/// Der Anstieg (bugAged) und der Abbau (bugFixed) als zwei Linien machen die
/// Review-/Qualitaetslast sichtbar: waechst die obere Linie schneller als die
/// untere, geraten Fixes ins Hintertreffen.
class BugVerlauf {
  /// Offene Bugs je Tag bis [bisTag]. Tag ohne Ereignis erbt den Vortag,
  /// damit eine durchgehende Linie statt Luecken entsteht.
  static List<BugPunkt> offene(List<SimEvent> ereignisse, int bisTag) {
    if (bisTag < 1) return const [];
    final zu = <int, int>{};
    final weg = <int, int>{};
    for (final e in ereignisse) {
      if (e.day < 1 || e.day > bisTag) continue;
      if (e.type == EventType.bugAged) zu[e.day] = (zu[e.day] ?? 0) + 1;
      if (e.type == EventType.bugFixed) weg[e.day] = (weg[e.day] ?? 0) + 1;
    }
    final punkte = <BugPunkt>[];
    double offen = 0, behoben = 0;
    for (int t = 1; t <= bisTag; t++) {
      offen += (zu[t] ?? 0) - (weg[t] ?? 0);
      if (offen < 0) offen = 0;
      behoben += weg[t] ?? 0;
      punkte.add(BugPunkt(t, offen, behoben));
    }
    return punkte;
  }

  /// Kumulierte geschlossene und neu geoeffnete Bugs je Tag — zwei
  /// monoton wachsende Linien, die den Durchsatz gegen den Zulauf zeigen.
  static ({List<TagesPunkt> neu, List<TagesPunkt> behoben}) zulauf(
    List<SimEvent> ereignisse,
    int bisTag,
  ) {
    final neu = <TagesPunkt>[];
    final weg = <TagesPunkt>[];
    if (bisTag < 1) return (neu: neu, behoben: weg);
    double sNeu = 0, sWeg = 0;
    for (int t = 1; t <= bisTag; t++) {
      for (final e in ereignisse.where((x) => x.day == t)) {
        if (e.type == EventType.bugAged) sNeu++;
        if (e.type == EventType.bugFixed) sWeg++;
      }
      neu.add(TagesPunkt(t, sNeu));
      weg.add(TagesPunkt(t, sWeg));
    }
    return (neu: neu, behoben: weg);
  }
}

// ---------------------------------------------------------------------------
// Qualitaetsverlauf (Betrieb: Verfuegbarkeit/Qualitaet ueber Zeit)
// ---------------------------------------------------------------------------

/// Qualitaetsverlauf gegen ein SLO-Ziel.
///
/// Der Ledger fuehrt KEINEN tagesgenauen Qualitaetsstand — nur den AKTUELLEN
/// Wert der Engine. Statt einen Verlauf zu erfinden, liefert diese Quelle
/// ehrlich nur den heutigen Punkt; die UI zeigt dann den Einzelpunkt plus
/// die SLO-Ziellinie.
class QualitaetsVerlauf {
  /// Einzelner Ist-Punkt am [tag]; leer, wenn [tag] < 1.
  static List<TagesPunkt> punkte(double qualitaetHeute, int tag) =>
      tag < 1 ? const [] : [TagesPunkt(tag, qualitaetHeute.clamp(0, 100))];
}

// ---------------------------------------------------------------------------
// Ereignis-Aufkommen je Kanal (Kommunikation)
// ---------------------------------------------------------------------------

/// Ordnet jedem Kanal seine Ereigniszahl je Tag zu und summiert die
/// Gesamtzahl je Kanal — die Quelle fuer den Balken-Graph.
class KanalAufkommen {
  static const kanalFuer = <EventType, String>{
    EventType.ciRed: '#standup',
    EventType.reviewDone: '#standup',
    EventType.bugAged: '#bugs',
    EventType.bugFixed: '#bugs',
    EventType.release: '#releases',
    EventType.reverted: '#incidents',
    EventType.securityAlarm: '#incidents',
    EventType.featureMerged: '#entwicklung',
    EventType.refactoring: '#entscheidungen',
    EventType.techDebt: '#entscheidungen',
    EventType.bigOrder: '#vertrieb',
  };

  /// Anzahl der Ereignisse je Kanal, absteigend sortiert.
  static List<({String kanal, double anzahl})> jeKanal(
    List<SimEvent> ereignisse, {
    int? bisTag,
  }) {
    final zaehler = <String, double>{};
    for (final e in ereignisse) {
      if (bisTag != null && (e.day < 1 || e.day > bisTag)) continue;
      final k = kanalFuer[e.type];
      if (k == null) continue;
      zaehler[k] = (zaehler[k] ?? 0) + 1;
    }
    final liste = zaehler.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in liste) (kanal: e.key, anzahl: e.value)];
  }

  /// Ereignisse PRO TAG, gruppiert nach Kanal. Aeusserer Schluessel ist der
  /// Tag, innerer die Kanalzahl. Tage ohne Ereignis kommen nicht vor.
  static Map<int, Map<String, int>> jeTagUndKanal(
    List<SimEvent> ereignisse,
  ) {
    final ergebnis = <int, Map<String, int>>{};
    for (final e in ereignisse) {
      final k = kanalFuer[e.type];
      if (k == null) continue;
      final tag = ergebnis.putIfAbsent(e.day, () => <String, int>{});
      tag[k] = (tag[k] ?? 0) + 1;
    }
    return ergebnis;
  }
}

// ---------------------------------------------------------------------------
// Vorher/Nachher-Balken bei Entscheidungen
// ---------------------------------------------------------------------------

/// Wirkung einer Entscheidungsoption auf die Kennzahlen.
class EntscheidungsWirkung {
  final String optionId;
  final double kapitalDelta;
  final double qualitaetDelta;

  /// OEK-05 (Review 5): Wirkung auf die TECHNISCHE Schuld (Kennzahl).
  final double debtDelta;
  const EntscheidungsWirkung({
    required this.optionId,
    required this.kapitalDelta,
    required this.qualitaetDelta,
    required this.debtDelta,
  });
}

/// Baut die Vor/Nach-Wirkung aus den Entscheidungs-Buchungen ab [tag].
/// Kapital-Delta kommt aus dem Ledger; Qualitaet/Schulden werden, wo der
/// Ledger sie nicht separat fuehrt, aus der Option abgeleitet (sofern
/// uebergeben) — sonst 0.
class VorNach {
  static List<EntscheidungsWirkung> ausLedger(
    List<LedgerEntry> ledger, {
    Map<String, ({double qualitaet, double techDebt})> optionen = const {},
  }) =>
      [
        for (final l in ledger)
          if (l.art == LedgerArt.entscheidung)
            EntscheidungsWirkung(
              optionId: l.cause,
              kapitalDelta: l.amount,
              qualitaetDelta: optionen[l.cause]?.qualitaet ?? 0,
              debtDelta: optionen[l.cause]?.techDebt ?? 0,
            ),
      ];
}
