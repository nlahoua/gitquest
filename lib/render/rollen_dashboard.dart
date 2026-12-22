// DSH-02 / DSH-04 / DSH-05 / DSH-06 / DSH-09 / ROL-02 / ROL-04 / AFG-06:
// Das Rollen-Lagebild („Büro") als rollenspezifisches Haupt-Dashboard.
//
// Zeigt für die aktive [SpielerRolle]:
// - kompakten Büro-Szenen-Kopf (BueroSzeneIso) + Perspektiv-Umschalter,
// - die Rollen-Kernfrage mit Risiko-Ampel (Farbe + Icon + Text),
// - globale Warnsignale (DSH-04) mit Hinweis auf die zuständige Rolle,
// - höchstens 3 situative Aufgaben (inkl. Heute-Karte + Eskalations-Badge)
//   sowie „+N weitere"-Zähler (AFG-05),
// - höchstens 6 nach Dringlichkeit geordnete Kennzahl-Kacheln (DSH-04/05),
// - höchstens 12 tippbare Elemente im Lagebild (DSH-06).

import 'package:flutter/material.dart';

import '../core/campus_katalog.dart';
import '../core/campus_lagebild.dart';
import '../core/firma.dart';
import '../core/heute.dart';
import '../core/investitionen.dart';
import '../core/lagebild.dart';
import '../core/perspektive.dart';
import '../core/spiel_spass.dart';
import '../spiel/heute_karte.dart';
import '../ui/komponenten/komponenten.dart';
import '../ui/tokens/tokens.dart';
import 'buero_ansicht.dart';
import 'buero_szene.dart';
import 'buero_szene_iso.dart';
import 'campus_3d_ansicht.dart';
import 'kennzahl_info.dart';
import 'spiel_spass_widgets.dart';

export '../core/campus_katalog.dart';
export '../core/campus_lagebild.dart';

/// Das rollenspezifische Haupt-Dashboard im Bereich „Büro" (DSH-02).
class RollenDashboardAnsicht extends StatelessWidget {
  final Firma firma;
  final int tag;
  final LagebildSnapshot lagebild;
  final RollenAufgabenAuswahl aufgaben;
  final double kasseDelta;
  final List<String> tagesMeldungen;
  final CampusSnapshot? campusSnapshot;
  final CampusSnapshot Function()? campusAktualisieren;
  final ValueChanged<CampusZielArt>? onCampusZiel;
  final ValueChanged<Investition>? onCampusInvestieren;
  final ValueChanged<SpielerRolle> onRolleWechseln;
  final ValueChanged<OffeneSache?> onAufgabeTippen;
  final ValueChanged<KennzahlSnapshot> onKennzahlTippen;

  const RollenDashboardAnsicht({
    super.key = const Key('rollen-dashboard'),
    required this.firma,
    required this.tag,
    required this.lagebild,
    required this.aufgaben,
    required this.kasseDelta,
    this.tagesMeldungen = const [],
    this.campusSnapshot,
    this.campusAktualisieren,
    this.onCampusZiel,
    this.onCampusInvestieren,
    required this.onRolleWechseln,
    required this.onAufgabeTippen,
    required this.onKennzahlTippen,
  });

  CampusSnapshot _effektiverCampus() =>
      campusSnapshot ?? CampusLagebildRechner.berechne(firma: firma, tag: tag);

  Future<void> _oeffneCampusSheet(
    BuildContext context, {
    bool starteImTeamRaum = false,
  }) =>
      zeigeBueroDetails(
        context,
        firma: firma,
        tag: tag,
        campusSnapshot: _effektiverCampus(),
        campusAktualisieren: campusAktualisieren,
        onCampusZiel: onCampusZiel,
        onCampusInvestieren: onCampusInvestieren,
        starteImTeamRaum: starteImTeamRaum,
      );

  /// ROL-02: Öffnet das Auswahl-Sheet zum Wechsel der Rollen-Perspektive.
  static Future<void> zeigeRollenAuswahl(
    BuildContext context, {
    required SpielerRolle aktiveRolle,
    required ValueChanged<SpielerRolle> onRolleGewaehlt,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Farben.flaeche1,
      barrierColor: Farben.flaeche0.withValues(alpha: 0.78),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KitRadien.sheet),
        ),
      ),
      builder: (ctx) => _RollenAuswahlSheet(
        aktiveRolle: aktiveRolle,
        onRolleGewaehlt: (r) {
          Navigator.of(ctx).pop();
          onRolleGewaehlt(r);
        },
      ),
    );
  }

  /// ROL-04: Öffnet die erklärende Rollenkarte für [rolle].
  static Future<void> zeigeRollenKarte(
    BuildContext context,
    SpielerRolle rolle,
  ) {
    final p = PerspektivenKatalog.fuer(rolle);
    return showDialog<void>(
      context: context,
      barrierColor: Farben.flaeche0.withValues(alpha: 0.86),
      builder: (ctx) => _RollenKarteDialog(perspektive: p),
    );
  }

  /// AFG-06: Öffnet die Führungs-Übersicht „Offen im Team".
  static Future<void> zeigeOffenImTeam(
    BuildContext context, {
    required List<OffeneSache> alleAufgaben,
    required ValueChanged<SpielerRolle> onRolleGewaehlt,
  }) {
    final uebersicht = offenImTeamUebersicht(alleAufgaben);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Farben.flaeche1,
      barrierColor: Farben.flaeche0.withValues(alpha: 0.78),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KitRadien.sheet),
        ),
      ),
      builder: (ctx) => _OffenImTeamSheet(
        uebersicht: uebersicht,
        onRolleGewaehlt: (r) {
          Navigator.of(ctx).pop();
          onRolleGewaehlt(r);
        },
      ),
    );
  }

  /// Öffnet den 2.5D-Branchen-Campus (Tab 1) und den Team-Raum (Tab 2).
  static Future<void> zeigeBueroDetails(
    BuildContext context, {
    required Firma firma,
    required int tag,
    CampusSnapshot? campusSnapshot,
    CampusSnapshot Function()? campusAktualisieren,
    ValueChanged<CampusZielArt>? onCampusZiel,
    ValueChanged<Investition>? onCampusInvestieren,
    bool starteImTeamRaum = false,
  }) {
    var imTeamRaum = starteImTeamRaum;
    var aktuellerCampus = campusSnapshot ??
        CampusLagebildRechner.berechne(firma: firma, tag: tag);

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Farben.flaeche0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KitRadien.sheet),
        ),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => FractionallySizedBox(
          heightFactor: 0.92,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Abstaende.m,
                    vertical: Abstaende.s,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Farben.flaeche2,
                            borderRadius: BorderRadius.circular(KitRadien.chip),
                            border: Border.all(color: Farben.rahmenKarte),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  key: const Key('buero-modus-campus'),
                                  borderRadius:
                                      BorderRadius.circular(KitRadien.chip),
                                  onTap: () =>
                                      setSheetState(() => imTeamRaum = false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: Abstaende.xs + 2,
                                      horizontal: Abstaende.s,
                                    ),
                                    decoration: BoxDecoration(
                                      color: !imTeamRaum
                                          ? Farben.akzent
                                              .withValues(alpha: 0.22)
                                          : Farben.transparent,
                                      borderRadius:
                                          BorderRadius.circular(KitRadien.chip),
                                    ),
                                    child: Text(
                                      '3D-Campus',
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: !imTeamRaum
                                            ? Farben.textPrimaer
                                            : Farben.textSekundaer,
                                        fontSize: typoMikro,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  key: const Key('buero-modus-teamraum'),
                                  borderRadius:
                                      BorderRadius.circular(KitRadien.chip),
                                  onTap: () =>
                                      setSheetState(() => imTeamRaum = true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: Abstaende.xs + 2,
                                      horizontal: Abstaende.s,
                                    ),
                                    decoration: BoxDecoration(
                                      color: imTeamRaum
                                          ? Farben.akzent
                                              .withValues(alpha: 0.22)
                                          : Farben.transparent,
                                      borderRadius:
                                          BorderRadius.circular(KitRadien.chip),
                                    ),
                                    child: Text(
                                      'Team-Raum',
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: imTeamRaum
                                            ? Farben.textPrimaer
                                            : Farben.textSekundaer,
                                        fontSize: typoMikro,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: Abstaende.xs),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: Farben.textSekundaer,
                        ),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: imTeamRaum
                      ? BueroAnsicht(
                          firma: firma,
                          animiert: false,
                          tag: tag,
                        )
                      : Campus3dAnsicht(
                          snapshot: aktuellerCampus,
                          verfuegbaresKapital: firma.kapital,
                          onZielGewaehlt: onCampusZiel == null
                              ? null
                              : (ziel) {
                                  Navigator.of(sheetCtx).pop();
                                  onCampusZiel(ziel);
                                },
                          onInvestieren: onCampusInvestieren == null
                              ? null
                              : (inv) {
                                  onCampusInvestieren(inv);
                                  setSheetState(() {
                                    aktuellerCampus =
                                        campusAktualisieren?.call() ??
                                            CampusLagebildRechner.berechne(
                                              firma: firma,
                                              tag: tag,
                                            );
                                  });
                                },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  BueroSzene _kompakteSzene() {
    final sprint = firma.sprint(tag);
    return BueroSzene(
      teamgroesse: (firma.kiRollen.length + 4).clamp(1, 12),
      stimmung: ((firma.qualitaet + firma.reputation) / 2).clamp(0, 100),
      qualitaet: firma.qualitaet,
      offeneBugs: firma.offeneBugs,
      verzugTage: firma.verzugTage,
      kapitalStufe: firma.insolvent
          ? 2
          : (firma.eigenkapital < 3000
              ? 2
              : (firma.eigenkapital < 8000 ? 1 : 0)),
      kiStufe: firma.engine.kiAbo?.stufe ?? 0,
      sprintPhase: sprint?.fortschritt(tag) ?? 0,
      ciGruen: firma.ciGruen,
      blockierteTage: firma.engine.s.verloreneTage,
      neueFiguren: firma.teamFuerAnalyse.inEinarbeitungAm(tag),
      harteTage: firma.verloreneTage + firma.huerden,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sichtbareAufgaben = aufgaben.sichtbar.take(3).toList();
    final weitereAufgaben = sichtbareAufgaben.length > 1
        ? sichtbareAufgaben.sublist(1)
        : const <OffeneSache>[];
    final kacheln = lagebild.kennzahlen.take(6).toList();
    final momentum = SpielMomentumRechner.berechne(firma, tag: tag);

    return SingleChildScrollView(
      key: const Key('rollen-dashboard-scroll'),
      padding: const EdgeInsets.only(bottom: Abstaende.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Kompakter Kopf mit Büro-Szene + Rollen-Leiste (DSH-02)
          _baueKompaktKopf(context),

          // 2. Rollen-Kernfrage mit Risiko-Ampel (DSH-02)
          _baueKernfrageKarte(context),

          // 3. Globale Warnsignale (DSH-04), falls vorhanden
          if (lagebild.warnsignale.isNotEmpty) _baueWarnsignaleBanner(),

          // 4. Heute-Karte (Hauptaktion) + bis zu 2 weitere Rollen-Aufgaben (<= 3 gesamt, AFG-05)
          HeuteKarte(
            sachen: sichtbareAufgaben,
            kasseDelta: kasseDelta,
            meldungen: tagesMeldungen,
            meilensteinHinweis: momentum.meilensteinHinweis,
            highlights: momentum.tagesHighlights,
            onHauptaktion: onAufgabeTippen,
          ),

          // Review 15: Momentum-, Rivalen- & Meilenstein-Streifen (0 Tipps, DSH-06)
          MomentumStreifen(snapshot: momentum),
          if (weitereAufgaben.isNotEmpty || aufgaben.weitereAnzahl > 0)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Abstaende.m,
                vertical: Abstaende.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < weitereAufgaben.length; i++) ...[
                    DashboardAufgabenKarte(
                      key: Key('dashboard-aufgabe-${i + 1}'),
                      aktionsKey: Key('dashboard-aufgabe-aktion-${i + 1}'),
                      aufgabe: weitereAufgaben[i],
                      onTippen: () => onAufgabeTippen(weitereAufgaben[i]),
                    ),
                    const SizedBox(height: Abstaende.xs),
                  ],
                  if (aufgaben.weitereAnzahl > 0)
                    Container(
                      key: const Key('dashboard-weitere-aufgaben-badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: Abstaende.s,
                        vertical: Abstaende.xs,
                      ),
                      decoration: BoxDecoration(
                        color: Farben.flaeche3,
                        borderRadius: BorderRadius.circular(KitRadien.chip),
                      ),
                      child: Text(
                        '+${aufgaben.weitereAnzahl} weitere offene Aufgabe(n)',
                        style: const TextStyle(
                          color: Farben.textSekundaer,
                          fontSize: typoMetaFein,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // 5. Kennzahlen-Gitter der aktiven Rolle (max. 6 Kacheln, DSH-04 / DSH-05 / DSH-06)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Abstaende.m,
              Abstaende.xs,
              Abstaende.m,
              0,
            ),
            child: LayoutBuilder(
              builder: (ctx, constraints) {
                final textFaktor = MediaQuery.textScalerOf(ctx).scale(1.0);
                final spalten =
                    (constraints.maxWidth >= 680 && textFaktor <= 1.15)
                        ? 3
                        : (constraints.maxWidth >= 320 && textFaktor <= 1.15
                            ? 2
                            : 1);
                final breite = spalten == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth - Abstaende.s * (spalten - 1)) /
                        spalten;
                return Wrap(
                  spacing: Abstaende.s,
                  runSpacing: Abstaende.s,
                  children: [
                    for (final k in kacheln)
                      SizedBox(
                        width: breite,
                        child: DashboardKennzahlKachel(
                          snapshot: k,
                          onTippen: () => onKennzahlTippen(k),
                          onInfoTippen: () =>
                              KennzahlInfo.fuer(k.id)?.zeige(context),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _baueKompaktKopf(BuildContext context) {
    final p = lagebild.perspektive;
    final istFuehrungOderLeitung = p.ebene != RollenEbene.umsetzung;
    final statusFarbe = RisikoAmpelBadge.farbeFuer(lagebild.kernfrageAmpel);
    final viewportH = MediaQuery.sizeOf(context).height;
    final buehnenHoehe = viewportH <= 660 ? 92.0 : 168.0;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        Abstaende.m,
        Abstaende.s,
        Abstaende.m,
        Abstaende.xs,
      ),
      decoration: BoxDecoration(
        color: Farben.flaeche1,
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(color: Farben.rahmenKarte.withValues(alpha: 0.8)),
        boxShadow: Tiefe.karte.schattenListe,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Abstaende.m,
              vertical: Abstaende.xs + 1,
            ),
            decoration: BoxDecoration(
              color: Farben.flaeche3,
              border: Border(
                bottom: BorderSide(
                  color: Farben.rahmen.withValues(alpha: 0.7),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: Abstaende.s,
                  height: Abstaende.s,
                  decoration: BoxDecoration(
                    color: statusFarbe,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: statusFarbe.withValues(alpha: 0.5),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Abstaende.s),
                Expanded(
                  child: Text(
                    '${firma.name} · Perspektive: ${p.kuerzel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: Abstaende.s),
                RisikoAmpelBadge(stufe: lagebild.kernfrageAmpel, kompakt: true),
              ],
            ),
          ),
          SizedBox(
            height: buehnenHoehe,
            child: ClipRect(
              child: Semantics(
                button: true,
                label: '3D-Campus öffnen',
                child: InkWell(
                  key: const Key('dashboard-campus-oeffnen'),
                  onTap: () => _oeffneCampusSheet(context),
                  child: CampusVorschauBanner(
                    snapshot: _effektiverCampus(),
                    fallback: BueroSzeneIso(
                      szene: _kompakteSzene(),
                      animiert: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Abstaende.s,
              vertical: Abstaende.s,
            ),
            decoration: BoxDecoration(
              color: Farben.flaeche1,
              border: Border(
                top: BorderSide(
                  color: Farben.rahmen.withValues(alpha: 0.7),
                ),
              ),
            ),
            child: Wrap(
              spacing: Abstaende.xs,
              runSpacing: Abstaende.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Tipp 2: Rollen-Perspektive umschalten (Long-Press: Rollenkarte)
                Semantics(
                  button: true,
                  label: 'Rolle wechseln, aktuell ${p.name}',
                  child: InkWell(
                    key: const Key('dashboard-rollen-umschalter'),
                    borderRadius: BorderRadius.circular(KitRadien.chip),
                    onTap: () => zeigeRollenAuswahl(
                      context,
                      aktiveRolle: lagebild.rolle,
                      onRolleGewaehlt: onRolleWechseln,
                    ),
                    onLongPress: () =>
                        zeigeRollenKarte(context, lagebild.rolle),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 290),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Abstaende.s,
                          vertical: Abstaende.xs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: Farben.akzent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(KitRadien.chip),
                          border: Border.all(
                            color: Farben.akzent.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.badge_outlined,
                              size: typoTextKlein,
                              color: Farben.akzent,
                            ),
                            const SizedBox(width: Abstaende.xs),
                            Flexible(
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Farben.textPrimaer,
                                  fontSize: typoMikro,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: Abstaende.xs),
                            const Icon(
                              Icons.unfold_more,
                              size: typoTextKlein,
                              color: Farben.textSekundaer,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Tipp 3: Für Führung/Leitung „Offen im Team" (AFG-06), sonst „Campus"
                    if (istFuehrungOderLeitung)
                      Semantics(
                        button: true,
                        label: 'Offen im Team anzeigen',
                        child: InkWell(
                          key: const Key('dashboard-offen-im-team'),
                          borderRadius: BorderRadius.circular(KitRadien.chip),
                          onTap: () => zeigeOffenImTeam(
                            context,
                            alleAufgaben: aufgaben.alleAufgaben,
                            onRolleGewaehlt: onRolleWechseln,
                          ),
                          onLongPress: () => _oeffneCampusSheet(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Abstaende.s,
                              vertical: Abstaende.xs + 2,
                            ),
                            decoration: BoxDecoration(
                              color: Farben.flaeche3,
                              borderRadius:
                                  BorderRadius.circular(KitRadien.chip),
                              border: Border.all(color: Farben.rahmenKarte),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.groups_outlined,
                                  size: typoLabel,
                                  color: Farben.textSekundaer,
                                ),
                                SizedBox(width: Abstaende.xs),
                                Text(
                                  'Team-Stand',
                                  style: TextStyle(
                                    color: Farben.textSekundaer,
                                    fontSize: typoMetaFein,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Semantics(
                        button: true,
                        label: '3D-Campus und Team-Raum öffnen',
                        child: InkWell(
                          key: const Key('dashboard-buero-details-knopf'),
                          borderRadius: BorderRadius.circular(KitRadien.chip),
                          onTap: () => _oeffneCampusSheet(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Abstaende.s,
                              vertical: Abstaende.xs + 2,
                            ),
                            decoration: BoxDecoration(
                              color: Farben.flaeche3,
                              borderRadius:
                                  BorderRadius.circular(KitRadien.chip),
                              border: Border.all(color: Farben.rahmenKarte),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.apartment_rounded,
                                  size: typoLabel,
                                  color: Farben.textSekundaer,
                                ),
                                SizedBox(width: Abstaende.xs),
                                Text(
                                  'Campus',
                                  style: TextStyle(
                                    color: Farben.textSekundaer,
                                    fontSize: typoMetaFein,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _baueKernfrageKarte(BuildContext context) {
    final ampelFarbe = RisikoAmpelBadge.farbeFuer(lagebild.kernfrageAmpel);
    return Container(
      key: const Key('dashboard-kernfrage-karte'),
      margin: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.xs,
      ),
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              ampelFarbe.withValues(alpha: 0.08),
              Farben.flaeche2,
            ),
            Farben.flaeche1,
          ],
        ),
        borderRadius: BorderRadius.circular(KitRadien.karte),
        border: Border.all(
          color: ampelFarbe.withValues(alpha: 0.45),
        ),
        boxShadow: Tiefe.karte.schattenListe,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  lagebild.kernfrage,
                  style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: Abstaende.xs),
              RisikoAmpelBadge(stufe: lagebild.kernfrageAmpel),
            ],
          ),
          const SizedBox(height: Abstaende.xs),
          Text(
            lagebild.kernfrageAntwort,
            style: const TextStyle(
              color: Farben.textSekundaer,
              fontSize: typoLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _baueWarnsignaleBanner() {
    return Container(
      key: const Key('dashboard-warnsignale-banner'),
      margin: const EdgeInsets.symmetric(
        horizontal: Abstaende.m,
        vertical: Abstaende.xs,
      ),
      padding: const EdgeInsets.all(Abstaende.s),
      decoration: BoxDecoration(
        color: Farben.gefahr.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(KitRadien.klein),
        border: Border.all(color: Farben.gefahr.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final w in lagebild.warnsignale.take(2))
            Padding(
              padding: const EdgeInsets.only(bottom: Abstaende.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: typoTextKlein,
                    color: Farben.gefahr,
                  ),
                  const SizedBox(width: Abstaende.xs),
                  Expanded(
                    child: Text(
                      '${w.titel} — ${w.ursache}',
                      style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoMetaFein,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RollenAuswahlSheet extends StatelessWidget {
  final SpielerRolle aktiveRolle;
  final ValueChanged<SpielerRolle> onRolleGewaehlt;

  const _RollenAuswahlSheet({
    required this.aktiveRolle,
    required this.onRolleGewaehlt,
  });

  @override
  Widget build(BuildContext context) {
    final v1 = PerspektivenKatalog.v1Rollen;
    final weitere = PerspektivenKatalog.alle.where((p) => !p.istV1).toList();

    return SafeArea(
      child: SingleChildScrollView(
        key: const Key('rollen-auswahl-sheet'),
        padding: const EdgeInsets.all(Abstaende.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Perspektive wählen',
                    style: TextStyle(
                      color: Farben.textPrimaer,
                      fontSize: typoUeberschrift,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('dashboard-rollen-info-knopf'),
                  tooltip: 'Rollenkarte anzeigen',
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    color: Farben.textSekundaer,
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    RollenDashboardAnsicht.zeigeRollenKarte(
                      context,
                      aktiveRolle,
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: Abstaende.xs),
            const Text(
              'Jede Rolle zeigt ihre wichtigsten Kennzahlen und Aufgaben zuerst. '
              'Alle Werkzeuge und Spielregeln bleiben unverändert.',
              style: TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoMikro,
              ),
            ),
            const SizedBox(height: Abstaende.m),
            const Text(
              'Kern-Perspektiven',
              style: TextStyle(
                color: Farben.akzent,
                fontSize: typoMikro,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: Abstaende.s),
            Wrap(
              spacing: Abstaende.s,
              runSpacing: Abstaende.s,
              children: [
                for (final p in v1) _baueRollenChip(p),
              ],
            ),
            const SizedBox(height: Abstaende.m),
            const Text(
              'Weitere Rollen & Spezialisierungen',
              style: TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoMikro,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: Abstaende.s),
            Wrap(
              spacing: Abstaende.s,
              runSpacing: Abstaende.s,
              children: [
                for (final p in weitere) _baueRollenChip(p),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _baueRollenChip(RollenPerspektive p) {
    final aktiv = p.rolle == aktiveRolle;
    return Semantics(
      button: true,
      selected: aktiv,
      label:
          '${p.name}, Ebene ${p.ebene.bezeichnung}, Kernfrage: ${p.kernfrage}',
      child: InkWell(
        key: Key('rolle-wahl-${p.rolle.name}'),
        borderRadius: BorderRadius.circular(KitRadien.klein),
        onTap: () => onRolleGewaehlt(p.rolle),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Abstaende.m,
            vertical: Abstaende.s,
          ),
          decoration: BoxDecoration(
            color:
                aktiv ? Farben.akzent.withValues(alpha: 0.22) : Farben.flaeche2,
            borderRadius: BorderRadius.circular(KitRadien.klein),
            border: Border.all(
              color: aktiv ? Farben.akzent : Farben.rahmenKarte,
              width: aktiv ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    p.kuerzel,
                    style: TextStyle(
                      color: aktiv ? Farben.akzent : Farben.textPrimaer,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: Abstaende.xs),
                  Text(
                    '· ${p.ebene.bezeichnung}',
                    style: const TextStyle(
                      color: Farben.textGedaempft,
                      fontSize: typoMetaFein,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                p.kernfrage,
                style: const TextStyle(
                  color: Farben.textSekundaer,
                  fontSize: typoMetaFein,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RollenKarteDialog extends StatelessWidget {
  final RollenPerspektive perspektive;

  const _RollenKarteDialog({required this.perspektive});

  @override
  Widget build(BuildContext context) {
    final karte = perspektive.rollenKarte;
    return Dialog(
      key: const Key('rollen-karte-dialog'),
      backgroundColor: Farben.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(Abstaende.l),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(Abstaende.l),
          decoration: BoxDecoration(
            color: Farben.flaeche1,
            borderRadius: BorderRadius.circular(KitRadien.karte),
            border: Border.all(color: Farben.rahmenHoch),
            boxShadow: Tiefe.overlay.schattenListe,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.badge_outlined, color: Farben.akzent),
                  const SizedBox(width: Abstaende.s),
                  Expanded(
                    child: Text(
                      'Rollenkarte: ${perspektive.name}',
                      style: const TextStyle(
                        color: Farben.textPrimaer,
                        fontSize: typoText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Abstaende.m),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ebene: ${perspektive.ebene.bezeichnung}',
                        style: const TextStyle(
                          color: Farben.akzent,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Abstaende.s),
                      Text(
                        'Kernfrage: „${karte.kernfrage}“',
                        style: const TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoLabel,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Abstaende.s),
                      Text(
                        karte.verantwortung,
                        style: const TextStyle(
                          color: Farben.textSekundaer,
                          fontSize: typoMikro,
                        ),
                      ),
                      const SizedBox(height: Abstaende.m),
                      const Text(
                        'Worauf diese Rolle achtet:',
                        style: TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Abstaende.xs),
                      for (final punkt in karte.woraufSieAchtet)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '• $punkt',
                            style: const TextStyle(
                              color: Farben.textSekundaer,
                              fontSize: typoMetaFein,
                            ),
                          ),
                        ),
                      const SizedBox(height: Abstaende.m),
                      const Text(
                        'Typische Entscheidungen:',
                        style: TextStyle(
                          color: Farben.textPrimaer,
                          fontSize: typoMikro,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Abstaende.xs),
                      for (final entsch in karte.typischeEntscheidungen)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '• $entsch',
                            style: const TextStyle(
                              color: Farben.textSekundaer,
                              fontSize: typoMetaFein,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Abstaende.m),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('rollen-karte-schliessen'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Verstanden',
                    style: TextStyle(
                      color: Farben.akzent,
                      fontSize: typoLabel,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OffenImTeamSheet extends StatelessWidget {
  final Map<SpielerRolle, ({int offen, int eskaliert})> uebersicht;
  final ValueChanged<SpielerRolle> onRolleGewaehlt;

  const _OffenImTeamSheet({
    required this.uebersicht,
    required this.onRolleGewaehlt,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        key: const Key('offen-im-team-sheet'),
        padding: const EdgeInsets.all(Abstaende.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Offen im Team',
              style: TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoUeberschrift,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: Abstaende.xs),
            const Text(
              'Offene und eskalierte Aufgaben je Rolle. '
              'Tippe auf eine Rolle, um direkt in ihre Perspektive zu wechseln.',
              style: TextStyle(
                color: Farben.textSekundaer,
                fontSize: typoMikro,
              ),
            ),
            const SizedBox(height: Abstaende.m),
            for (final p in PerspektivenKatalog.alle)
              _baueZeile(p, uebersicht[p.rolle] ?? (offen: 0, eskaliert: 0)),
          ],
        ),
      ),
    );
  }

  Widget _baueZeile(
    RollenPerspektive p,
    ({int offen, int eskaliert}) stand,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Abstaende.xs),
      child: InkWell(
        key: Key('offen-im-team-${p.rolle.name}'),
        borderRadius: BorderRadius.circular(KitRadien.klein),
        onTap: () => onRolleGewaehlt(p.rolle),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Abstaende.m,
            vertical: Abstaende.s,
          ),
          decoration: BoxDecoration(
            color: Farben.flaeche2,
            borderRadius: BorderRadius.circular(KitRadien.klein),
            border: Border.all(color: Farben.rahmen),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${p.name} (${p.ebene.bezeichnung})',
                  style: const TextStyle(
                    color: Farben.textPrimaer,
                    fontSize: typoLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (stand.eskaliert > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Abstaende.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Farben.gefahr.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(KitRadien.chip),
                  ),
                  child: Text(
                    '${stand.eskaliert} eskaliert',
                    style: const TextStyle(
                      color: Farben.gefahr,
                      fontSize: typoMetaFein,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: Abstaende.xs),
              ],
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Abstaende.s,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: stand.offen > 0 ? Farben.flaeche4 : Farben.flaeche3,
                  borderRadius: BorderRadius.circular(KitRadien.chip),
                ),
                child: Text(
                  '${stand.offen} offen',
                  style: TextStyle(
                    color: stand.offen > 0
                        ? Farben.textPrimaer
                        : Farben.textGedaempft,
                    fontSize: typoMetaFein,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
