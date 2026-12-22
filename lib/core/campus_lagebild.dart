// Deterministischer Lagebild-Rechner für die 2.5D-Campus-Ansicht (Stufe 2 & 3).
//
// Reines Dart ohne Flutter-Abhängigkeit (ARC-02) und ohne Zufall (SIM-01).
// Leitet alle Abteilungs-Zustände und KPI-Karten ausschließlich aus den
// bestehenden Quellen ([Firma], [Team], [PlanungsZyklus], [InvestitionsKatalog])
// ab — keine parallele Simulationswahrheit.

import 'campus_katalog.dart';
import 'firma.dart';
import 'format.dart';
import 'investitionen.dart';
import 'kennzahlen.dart';
import 'projektart.dart';

/// Eine einzelne branchenspezifische KPI-Zeile in der Abteilungs-Karte.
class GewerkKpiZeile {
  final String label;
  final String wert;
  final bool hervorgehoben;

  const GewerkKpiZeile({
    required this.label,
    required this.wert,
    this.hervorgehoben = false,
  });
}

/// Berechneter Live-Zustand genau eines Gebäudes / Gewerks.
class GewerkSnapshot {
  final CampusGewerk gewerk;
  final GewerkBauStatus bauStatus;
  final AmpelStufe ampel;
  final bool diegetikWarnung;
  final bool lieferPulsAktiv;
  final double bauFortschritt;

  // --- Die 4 Basis-KPIs gemäß Konzept ---
  final int auslastungProzent;
  final String zeitplanDeltaText;
  final String stoerungenText;
  final String fluktuationText;

  // --- Branchenspezifische Zusatz-KPIs ---
  final List<GewerkKpiZeile> branchenKpis;

  // --- Stufe 3: Optionales ESG-CapEx-Upgrade ---
  final Investition? esgInvestition;
  final bool esgBereitsAktiv;

  const GewerkSnapshot({
    required this.gewerk,
    required this.bauStatus,
    required this.ampel,
    required this.diegetikWarnung,
    required this.lieferPulsAktiv,
    required this.bauFortschritt,
    required this.auslastungProzent,
    required this.zeitplanDeltaText,
    required this.stoerungenText,
    required this.fluktuationText,
    required this.branchenKpis,
    this.esgInvestition,
    this.esgBereitsAktiv = false,
  });
}

/// Gesamtsicht eines aktiven Branchen-Campus.
class CampusSnapshot {
  final Projektart projektart;
  final String titel;
  final String untertitel;
  final List<GewerkSnapshot> gewerke;
  final List<CampusLieferPfad> lieferPfade;
  final int aktiveAnzahl;
  final int gestoerteAnzahl;
  final bool esgAktiv;

  const CampusSnapshot({
    required this.projektart,
    required this.titel,
    required this.untertitel,
    required this.gewerke,
    required this.lieferPfade,
    required this.aktiveAnzahl,
    required this.gestoerteAnzahl,
    required this.esgAktiv,
  });
}

/// Projektion der Unternehmens-Kennzahlen auf die 2.5D-Campus-Gewerke.
class CampusLagebildRechner {
  const CampusLagebildRechner._();

  static bool _istInvestitionAktiv(
    Investition inv,
    List<String> beantwortete,
  ) {
    final trenner = inv.id.lastIndexOf('-');
    final praefix = trenner > 0 ? inv.id.substring(0, trenner + 1) : inv.id;
    return beantwortete.any((id) => id == inv.id || id.startsWith(praefix));
  }

  static CampusSnapshot berechne({
    required Firma firma,
    required int tag,
    Set<String> erledigteStoryIds = const {},
    Set<String> gezogeneStoryIds = const {},
    int sprintKapazitaet = 0,
    int sprintGezogenePunkte = 0,
  }) {
    final art = firma.projektart;
    final katalog = CampusKatalog.gewerkeFuer(art);
    final pfade = CampusKatalog.lieferPfadeFuer(art);
    final team = firma.teamFuerAnalyse;
    final beantwortet = firma.engine.beantworteteEntscheidungen;

    final basisAuslastung = sprintKapazitaet > 0
        ? ((sprintGezogenePunkte / sprintKapazitaet) * 100)
            .round()
            .clamp(0, 140)
        : 0;
    final verzug = firma.verzugTage;
    final zeitplanText = verzug <= 0 ? 'Im Plan' : '+$verzug T Verzug';
    final wechsel = team.wechselAnzahl;
    final einarbeitung = team.inEinarbeitungAm(tag);
    final fluktuationBase = wechsel == 0 && einarbeitung == 0
        ? 'Stabil (0 Wechsel)'
        : '$wechsel Wechsel · $einarbeitung Einarb.';
    final esgInv = InvestitionsKatalog.nachhaltigkeitFuer(tag, art);
    final esgAktiv = _istInvestitionAktiv(esgInv, beantwortet);
    final zulassungErteilt = erledigteStoryIds.contains('zulassung');

    final snapshots = <GewerkSnapshot>[];
    for (final g in katalog) {
      final (status, fortschritt) = _bauStatusFuer(
        gewerk: g,
        firma: firma,
        erledigteStoryIds: erledigteStoryIds,
        gezogeneStoryIds: gezogeneStoryIds,
        esgAktiv: esgAktiv,
      );

      final ampel = _ampelFuer(
        gewerk: g,
        status: status,
        firma: firma,
        verzug: verzug,
        esgAktiv: esgAktiv,
        zulassungErteilt: zulassungErteilt,
      );

      final warnung =
          status == GewerkBauStatus.gestoert || ampel == AmpelStufe.kritisch;
      final pulsAktiv = status == GewerkBauStatus.aktiv && !warnung;

      final auslastung = g.istEsgInvestition
          ? (esgAktiv ? 86 : 0)
          : g.kategorie == GewerkKategorie.kern
              ? basisAuslastung
              : (basisAuslastung * 0.85).round().clamp(0, 120);

      final stoerungen = _stoerungenText(g, firma, status);
      final fluktuation =
          _fluktuationFuer(g, fluktuationBase, team.verlustAnteil);
      final branchenKpis = _branchenKpisFuer(
        gewerk: g,
        firma: firma,
        esgInv: esgInv,
        esgAktiv: esgAktiv,
        zulassungErteilt: zulassungErteilt,
        fortschritt: fortschritt,
      );

      snapshots.add(
        GewerkSnapshot(
          gewerk: g,
          bauStatus: status,
          ampel: ampel,
          diegetikWarnung: warnung,
          lieferPulsAktiv: pulsAktiv,
          bauFortschritt: fortschritt,
          auslastungProzent: auslastung,
          zeitplanDeltaText: zeitplanText,
          stoerungenText: stoerungen,
          fluktuationText: fluktuation,
          branchenKpis: branchenKpis,
          esgInvestition: g.istEsgInvestition ? esgInv : null,
          esgBereitsAktiv: g.istEsgInvestition ? esgAktiv : false,
        ),
      );
    }

    final aktivCount = snapshots
        .where((s) =>
            s.bauStatus == GewerkBauStatus.aktiv ||
            s.bauStatus == GewerkBauStatus.imBau)
        .length;
    final gestoertCount =
        snapshots.where((s) => s.bauStatus == GewerkBauStatus.gestoert).length;

    return CampusSnapshot(
      projektart: art,
      titel: CampusKatalog.campusTitelFuer(art),
      untertitel: CampusKatalog.campusUntertitelFuer(art),
      gewerke: snapshots,
      lieferPfade: pfade,
      aktiveAnzahl: aktivCount,
      gestoerteAnzahl: gestoertCount,
      esgAktiv: esgAktiv,
    );
  }

  static (GewerkBauStatus, double) _bauStatusFuer({
    required CampusGewerk gewerk,
    required Firma firma,
    required Set<String> erledigteStoryIds,
    required Set<String> gezogeneStoryIds,
    required bool esgAktiv,
  }) {
    if (gewerk.istEsgInvestition) {
      return esgAktiv
          ? (GewerkBauStatus.aktiv, 1.0)
          : (GewerkBauStatus.geplant, 0.0);
    }

    if (gewerk.fundamentStoryIds.isNotEmpty) {
      final gesamt = gewerk.fundamentStoryIds.length;
      final fertig = gewerk.fundamentStoryIds
          .where((id) => erledigteStoryIds.contains(id))
          .length;
      final gezogen = gewerk.fundamentStoryIds
          .where((id) => gezogeneStoryIds.contains(id))
          .length;
      final fortschritt =
          ((fertig + gezogen * 0.45) / gesamt).clamp(0.0, 1.0).toDouble();

      if (fertig == gesamt) {
        if (!firma.ciGruen && gewerk.id.endsWith('qa')) {
          return (GewerkBauStatus.gestoert, 1.0);
        }
        return (GewerkBauStatus.aktiv, 1.0);
      }
      if (fertig > 0 || gezogen > 0) {
        return (GewerkBauStatus.imBau, fortschritt);
      }
      return (GewerkBauStatus.geplant, 0.0);
    }

    // Rückgrat-Gewerke spiegeln globale Betriebslage.
    if (gewerk.symbolKey == 'cloud' && !firma.ciGruen) {
      return (GewerkBauStatus.gestoert, 1.0);
    }
    if (gewerk.symbolKey == 'support' && firma.offeneBugs >= 5) {
      return (GewerkBauStatus.gestoert, 1.0);
    }
    if (gewerk.symbolKey == 'analytics' &&
        (firma.insolvent || firma.eigenkapital < 3000)) {
      return (GewerkBauStatus.gestoert, 1.0);
    }
    return (GewerkBauStatus.aktiv, 1.0);
  }

  static AmpelStufe _ampelFuer({
    required CampusGewerk gewerk,
    required GewerkBauStatus status,
    required Firma firma,
    required int verzug,
    required bool esgAktiv,
    required bool zulassungErteilt,
  }) {
    if (gewerk.istEsgInvestition) {
      return esgAktiv ? AmpelStufe.gut : AmpelStufe.warnung;
    }
    if (status == GewerkBauStatus.gestoert) return AmpelStufe.kritisch;
    if (gewerk.id == 'md-zulassung' && !zulassungErteilt) {
      return verzug > 0 ? AmpelStufe.kritisch : AmpelStufe.warnung;
    }
    if (status == GewerkBauStatus.geplant) return AmpelStufe.warnung;
    if (status == GewerkBauStatus.imBau) {
      return verzug > 5 ? AmpelStufe.warnung : AmpelStufe.gut;
    }
    if (firma.qualitaet < 45 || firma.offeneBugs >= 5) {
      return AmpelStufe.warnung;
    }
    return AmpelStufe.gut;
  }

  static String _stoerungenText(
    CampusGewerk g,
    Firma firma,
    GewerkBauStatus status,
  ) {
    if (g.istEsgInvestition) {
      return status == GewerkBauStatus.aktiv ? '0 Störungen' : 'Noch inaktiv';
    }
    if (!firma.ciGruen &&
        (g.symbolKey == 'cloud' || g.symbolKey == 'verified')) {
      return 'Prüfung/CI rot';
    }
    if (firma.offeneBugs == 0) return '0 offen';
    return firma.offeneBugs == 1
        ? '1 offener Punkt'
        : '${firma.offeneBugs} offene Punkte';
  }

  static String _fluktuationFuer(
    CampusGewerk g,
    String basis,
    double verlustAnteil,
  ) {
    if (g.symbolKey == 'school') {
      final prozent = (verlustAnteil * 100).round();
      return '$basis · −$prozent % Einarb.';
    }
    return basis;
  }

  static List<GewerkKpiZeile> _branchenKpisFuer({
    required CampusGewerk gewerk,
    required Firma firma,
    required Investition esgInv,
    required bool esgAktiv,
    required bool zulassungErteilt,
    required double fortschritt,
  }) {
    if (gewerk.istEsgInvestition) {
      return [
        GewerkKpiZeile(
          label: 'Kostenersparnis',
          wert: '−${formatGeld(esgInv.wirkung.fixkostenNachlass)}/Tag',
          hervorgehoben: esgAktiv,
        ),
        GewerkKpiZeile(
          label: 'Ruf-Wirkung',
          wert: esgAktiv
              ? 'Aktiv (+${esgInv.wirkung.reputation.round()} Ruf)'
              : 'Möglich (+${esgInv.wirkung.reputation.round()} Ruf)',
        ),
      ];
    }

    return switch (gewerk.projektart) {
      Projektart.software => [
          GewerkKpiZeile(
            label: 'Tech-Debt',
            wert: '${firma.techDebt.toStringAsFixed(0)} Pkt',
            hervorgehoben: firma.techDebt > 40,
          ),
          GewerkKpiZeile(
            label: 'Pipeline',
            wert: firma.ciGruen ? 'Grün' : 'Rot',
            hervorgehoben: !firma.ciGruen,
          ),
        ],
      Projektart.maschine => [
          GewerkKpiZeile(
            label: 'Stückerlös-Faktor',
            wert:
                '${gewerk.projektart.ertragsFaktor.toStringAsFixed(1).replaceAll('.', ',')}×',
          ),
          GewerkKpiZeile(
            label: 'Hürden-Faktor',
            wert:
                '${gewerk.projektart.huerdenFaktor.toStringAsFixed(1).replaceAll('.', ',')}×',
            hervorgehoben: firma.huerden > 3,
          ),
        ],
      Projektart.anlage => [
          GewerkKpiZeile(
            label: 'Bestandsertrag',
            wert:
                '${formatGeld(gewerk.projektart.bestandsErtragProMonat)}/Mon.',
            hervorgehoben: true,
          ),
          GewerkKpiZeile(
            label: 'Aufbau-Fortschritt',
            wert: '${(fortschritt * 100).round()} %',
          ),
        ],
      Projektart.medizinprodukt => [
          GewerkKpiZeile(
            label: 'Audit-Readiness',
            wert: zulassungErteilt
                ? 'Freigegeben'
                : '${(fortschritt * 100).round()} %',
            hervorgehoben: !zulassungErteilt,
          ),
          GewerkKpiZeile(
            label: 'Bestandsertrag',
            wert: zulassungErteilt
                ? '${formatGeld(gewerk.projektart.bestandsErtragProMonat)}/Mon.'
                : 'Nach Zulassung',
          ),
        ],
    };
  }
}
