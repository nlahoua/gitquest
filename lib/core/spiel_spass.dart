// Review 15 — Spielspass-, Momentum- und Vorfreude-Logik (Core-Layer).
//
// Reiner Dart (keine Flutter-Abhaengigkeit, geprueft durch ARC-02):
// verdichtet den vorhandenen Zustand aus Firma, Hauptbuch, Scrum-Plan und
// Rivalen-Benchmark zu motivierenden HUD-Signalen (Serie, Multiplikator,
// naechster Meilenstein, nicht-triviale Tages-Highlights), ohne Formeln
// oder Bilanzregeln der EconomyEngine zu veraendern.

import 'economy.dart';
import 'firma.dart';
import 'juice.dart';
import 'projektart.dart';
import 'scrum.dart';
import 'spiel_dynamik.dart';

/// Qualitative Momentum-Stufe aus Serie, Qualitaet und Terminlage.
enum MomentumStufe {
  unterDruck,
  stabil,
  lauf,
  hochphase,
}

/// Verdichtetes Spielspass- und Momentum-Lagebild fuer Dashboard & HUD.
class SpielMomentumSnapshot {
  final MomentumStufe stufe;
  final String stufeLabel;
  final int ciGruenSerie;
  final int multiplikator;
  final int rivalenPlatz;
  final double rivalenAbstand;
  final String rivalenName;
  final String meilensteinTitel;
  final int meilensteinInTagen;
  final String meilensteinHinweis;
  final List<FeedEintrag> tagesHighlights;

  const SpielMomentumSnapshot({
    required this.stufe,
    required this.stufeLabel,
    required this.ciGruenSerie,
    required this.multiplikator,
    required this.rivalenPlatz,
    required this.rivalenAbstand,
    this.rivalenName = 'RivalSoft',
    required this.meilensteinTitel,
    required this.meilensteinInTagen,
    required this.meilensteinHinweis,
    required this.tagesHighlights,
  });

  /// True, wenn die eigene Firma kapitalmaessig vor dem Rivalen liegt.
  bool get fuehrtVorRivale => rivalenPlatz == 1;
}

/// Berechnet [SpielMomentumSnapshot] deterministisch aus dem aktuellen [Firma]-Stand.
class SpielMomentumRechner {
  const SpielMomentumRechner._();

  static const Set<LedgerArt> _routineArten = {
    LedgerArt.personal,
    LedgerArt.miete,
    LedgerArt.fixkosten,
    LedgerArt.kiBetrieb,
  };

  /// Standard-Rivalenkurve im Vergleich (deterministisch pro Tag, domänengerecht).
  static Rivale rivaleFuer(Firma firma) => Rivale(
        name: switch (firma.projektart) {
          Projektart.software => 'RivalSoft',
          Projektart.maschine => 'MechaTech AG',
          Projektart.anlage => 'InduPlant Systems',
          Projektart.medizinprodukt => 'MedNova Solutions',
        },
        startKapital: firma.startKapital,
        wachstumProTag: 95.0,
      );

  static SpielMomentumSnapshot berechne(
    Firma firma, {
    required int tag,
  }) {
    final aktuellerTag = tag.clamp(0, firma.projektTage);
    final buchungen = firma.buchungen;

    final ciGruenSerie = _berechneCiGruenSerie(
      firma: firma,
      buchungen: buchungen,
      aktuellerTag: aktuellerTag,
    );

    final multiplikator = _berechneMultiplikator(
      firma: firma,
      ciGruenSerie: ciGruenSerie,
    );

    final stufe = _berechneStufe(
      firma: firma,
      ciGruenSerie: ciGruenSerie,
      multiplikator: multiplikator,
    );

    final rivale = rivaleFuer(firma);
    final vergleich = Bestenliste.vergleiche(
      spieler: firma.kapital,
      rivale: rivale,
      tag: aktuellerTag,
    );

    final meilenstein = _naechsterMeilenstein(firma, aktuellerTag);
    final highlights = _waehleHighlights(buchungen, aktuellerTag);

    return SpielMomentumSnapshot(
      stufe: stufe,
      stufeLabel: _stufeLabel(stufe),
      ciGruenSerie: ciGruenSerie,
      multiplikator: multiplikator,
      rivalenPlatz: vergleich.platz,
      rivalenAbstand: vergleich.rueckstand,
      rivalenName: rivale.name,
      meilensteinTitel: meilenstein.titel,
      meilensteinInTagen: meilenstein.inTagen,
      meilensteinHinweis: meilenstein.hinweis,
      tagesHighlights: highlights,
    );
  }

  static int _berechneCiGruenSerie({
    required Firma firma,
    required List<LedgerEntry> buchungen,
    required int aktuellerTag,
  }) {
    if (!firma.ciGruen) return 0;
    var letzterVorfallTag = 0;
    for (final b in buchungen) {
      if (b.art == LedgerArt.ciRot ||
          b.art == LedgerArt.rueckruf ||
          b.art == LedgerArt.security) {
        if (b.day > letzterVorfallTag) {
          letzterVorfallTag = b.day;
        }
      }
    }
    return (aktuellerTag - letzterVorfallTag).clamp(0, 999);
  }

  static int _berechneMultiplikator({
    required Firma firma,
    required int ciGruenSerie,
  }) {
    if (!firma.ciGruen || firma.insolvent) return 1;
    var bonus = 1;
    if (ciGruenSerie >= 3 && firma.qualitaet >= 55) bonus = 2;
    if (ciGruenSerie >= 7 && firma.qualitaet >= 68 && firma.verzugTage == 0) {
      bonus = 3;
    }
    if (ciGruenSerie >= 14 && firma.qualitaet >= 78 && firma.verzugTage == 0) {
      bonus = 4;
    }
    return bonus;
  }

  static MomentumStufe _berechneStufe({
    required Firma firma,
    required int ciGruenSerie,
    required int multiplikator,
  }) {
    if (!firma.ciGruen || firma.qualitaet < 45 || firma.offeneBugs >= 5) {
      return MomentumStufe.unterDruck;
    }
    if (multiplikator >= 3) return MomentumStufe.hochphase;
    if (ciGruenSerie >= 3 && firma.qualitaet >= 60) {
      return MomentumStufe.lauf;
    }
    return MomentumStufe.stabil;
  }

  static String _stufeLabel(MomentumStufe stufe) => switch (stufe) {
        MomentumStufe.unterDruck => 'Unter Druck',
        MomentumStufe.stabil => 'Auf Kurs',
        MomentumStufe.lauf => 'Starker Lauf',
        MomentumStufe.hochphase => 'Hochphase',
      };

  static ({String titel, int inTagen, String hinweis}) _naechsterMeilenstein(
    Firma firma,
    int aktuellerTag,
  ) {
    final restProjekt = (firma.projektTage - aktuellerTag).clamp(0, 999);
    if (restProjekt == 0) {
      return (
        titel: 'Release-Tag',
        inTagen: 0,
        hinweis: 'Heute: Projektabschluss & Bilanz',
      );
    }

    Zeremonie? naechstWichtig;
    for (var t = aktuellerTag + 1; t <= firma.projektTage; t++) {
      for (final z in firma.termine(t)) {
        if (z.art == ZeremonieArt.review ||
            z.art == ZeremonieArt.planning ||
            z.art == ZeremonieArt.retro) {
          naechstWichtig = z;
          break;
        }
      }
      if (naechstWichtig != null) break;
    }

    if (naechstWichtig != null) {
      final delta = (naechstWichtig.tag - aktuellerTag).clamp(0, 999);
      final name = switch (naechstWichtig.art) {
        ZeremonieArt.review => 'Sprint-Review',
        ZeremonieArt.planning => 'Sprint-Planning',
        ZeremonieArt.retro => 'Retrospektive',
        _ => naechstWichtig.titel,
      };
      final tagText = delta == 1 ? 'morgen' : 'in $delta Tagen';
      return (
        titel: name,
        inTagen: delta,
        hinweis: '$name $tagText (Tag ${naechstWichtig.tag})',
      );
    }

    final tagText = restProjekt == 1 ? 'morgen' : 'in $restProjekt Tagen';
    return (
      titel: 'Release',
      inTagen: restProjekt,
      hinweis: 'Release $tagText',
    );
  }

  static List<FeedEintrag> _waehleHighlights(
    List<LedgerEntry> buchungen,
    int aktuellerTag,
  ) {
    final treffer = <FeedEintrag>[];
    for (var i = buchungen.length - 1; i >= 0; i--) {
      final b = buchungen[i];
      if (_routineArten.contains(b.art)) continue;
      if (b.day < (aktuellerTag - 2)) break;
      treffer.add(EreignisFeed.ausBuchung(b));
      if (treffer.length >= 3) break;
    }
    return treffer;
  }
}
