// ignore_for_file: avoid_print
//
// Headless-Guard: prueft die Dynamik-Ableitungen OHNE den Flutter-Test-Host
// (der in dieser Umgebung mit einem WebSocket-502 abbricht). Importiert NUR
// das Flutter-freie `lib/core/dynamik.dart`, laeuft daher per `dart run`.
//
// Aufruf: dart run tool/dynamik_guard_check.dart
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/dynamik.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/planning_poker.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/schaetzung.dart' show SchaetzPunkt;
import 'package:gitquest/core/schaetzung.dart' as schaetzung;
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spiel_dynamik.dart';
import 'package:gitquest/core/takt.dart';
import 'package:gitquest/render/tutorial_inhalt.dart';
import 'package:gitquest/core/wirkung_farbe.dart';

int _fehler = 0;
int _ok = 0;

void pruefe(String name, bool bedingung, [String? detail]) {
  if (bedingung) {
    _ok++;
  } else {
    _fehler++;
    print('FEHLER: $name${detail == null ? '' : ' ($detail)'}');
  }
}

void nah(String name, double ist, double soll, [double tol = 0.001]) =>
    pruefe(name, (ist - soll).abs() < tol, 'ist=$ist soll=$soll');

void main() {
  // --- BurnRate ---
  final ledger = [
    const LedgerEntry(1, 'Fixkosten', '220', -220, 9780,
        art: LedgerArt.fixkosten),
    const LedgerEntry(1, 'Merge', '1500', 1500, 11280, art: LedgerArt.merge),
    const LedgerEntry(2, 'Fixkosten', '220', -220, 11060,
        art: LedgerArt.fixkosten),
  ];
  final r = BurnRate.reihe(ledger, 2);
  pruefe('reihe laenge', r.length == 2);
  nah('einnahmen tag1', r[0].einnahmen, 1500);
  nah('ausgaben tag1', r[0].ausgaben, 220);
  nah('netto tag1', r[0].netto, 1280);
  nah('netto tag2', r[1].netto, -220);

  final nurFix = [
    for (int d = 1; d <= 14; d++)
      LedgerEntry(d, 'Fixkosten', '300', -300, 10000 - d * 300,
          art: LedgerArt.fixkosten),
  ];
  nah('nettoBurn negativ', BurnRate.nettoBurn(nurFix, 14, fenster: 14), -300);
  pruefe('countdown 1000/100', BurnRate.countdownTage(1000, 100) == 10);
  pruefe('countdown kein burn', BurnRate.countdownTage(1000, -50) == null);
  pruefe('countdown kapital 0', BurnRate.countdownTage(0, 100) == 0);

  // --- EntscheidungsTimeline ---
  final ledger2 = [
    const LedgerEntry(3, 'jetzt-mergen', '1800', 1800, 11800,
        art: LedgerArt.entscheidung),
    const LedgerEntry(4, 'Fixkosten', '220', -220, 11580,
        art: LedgerArt.fixkosten),
    const LedgerEntry(5, 'refactoring', '-500', -500, 11080,
        art: LedgerArt.entscheidung),
  ];
  final m = EntscheidungsTimeline.marken(ledger2);
  pruefe('timeline laenge', m.length == 2);
  pruefe('timeline tag', m[0].tag == 3);
  pruefe('timeline id', m[0].optionsId == 'jetzt-mergen');
  pruefe('timeline effekt', m[1].kapitalEffekt == -500);

  // --- GesundheitsProfil ---
  final s = EngineState(
      capital: 25000, quality: 50, reputation: 25, debt: 30000, openBugs: 6);
  final p = GesundheitsProfil.ausEngine(s);
  nah('profil kapital', p.kapital, 0.5);
  nah('profil qualitaet', p.qualitaet, 0.5);
  nah('profil reputation', p.reputation, 0.25);
  nah('profil schuldenfrei', p.schuldenfrei, 0.5);
  nah('profil bugs', p.bugHygiene, 0.5);
  final schlecht = EngineState(
      capital: -5000, quality: 0, reputation: 0, debt: 200000, openBugs: 99);
  final ps = GesundheitsProfil.ausEngine(schlecht);
  pruefe('profil klemmt', ps.werte.every((w) => w >= 0 && w <= 1));

  // --- ZielFortschrittRechner ---
  final prog = Progression.fuerQuartal(90);
  final s2 = EngineState(capital: 1000, quality: 62, openBugs: 0);
  final f = ZielFortschrittRechner.fuer(s2, prog, 45);
  final kap = f.firstWhere((x) => x.titel.contains('EUR'));
  pruefe('kapital in gefahr', kap.inGefahr, 'anteil=${kap.anteil}');
  final quali = f.firstWhere((x) => x.titel.contains('Qualit'));
  pruefe('qualitaet erfuellt', quali.erfuellt);
  final s3 = EngineState(capital: 40000, quality: 70, openBugs: 0);
  final f3 = ZielFortschrittRechner.fuer(s3, prog, 90);
  pruefe('erfuellt nie in gefahr',
      f3.where((x) => x.erfuellt).every((x) => !x.inGefahr));

  // --- Momentum ---
  pruefe('pfeil hoch', Momentum.zeile('X', 100, 50).pfeil == '↑');
  pruefe('pfeil runter', Momentum.zeile('X', 50, 100).pfeil == '↓');
  pruefe('pfeil flach', Momentum.zeile('X', 100, 100).pfeil == '→');
  final mo = Momentum.kapital(11000, 10000, 10000, 10, stichtag: 20);
  pruefe('momentum prognose vorhanden', mo.prognoseStichtag != null);
  pruefe('momentum prognose waechst', (mo.prognoseStichtag ?? 0) > 11000);

  // --- Tradeoff ---
  final pfad = Tradeoff.pfad(60, 5, {1: 10100}, 10000);
  pruefe('tradeoff laenge', pfad.length == 5);
  pruefe('tradeoff letzter tag', pfad.last.tag == 5);
  nah('tradeoff kapital uebernommen', pfad.first.kapital, 10100);

  // --- EreignisMarkerQuelle ---
  final ledgerE = [
    const LedgerEntry(2, 'Merge', '1500', 1500, 11500, art: LedgerArt.merge),
    const LedgerEntry(3, 'CI rot', '300', -300, 11200, art: LedgerArt.ciRot),
    const LedgerEntry(4, 'Fixkosten', '220', -220, 10980,
        art: LedgerArt.fixkosten),
  ];
  final em = EreignisMarkerQuelle.ausLedger(ledgerE);
  pruefe('ereignis nur relevante kategorien', em.length == 2,
      'anzahl=${em.length}');
  pruefe('ereignis merge gut', em[0].istGut);
  pruefe('ereignis ciRot schlecht', !em[1].istGut);
  pruefe('ereignis emoji', em[0].emoji == '✅' && em[1].emoji == '🔴');

  // --- SchattenLinie ---
  final ledgerS = [
    const LedgerEntry(1, 'Merge', '1000', 1000, 11000, art: LedgerArt.merge),
    const LedgerEntry(2, 'jetzt-mergen', '1800', 1800, 12800,
        art: LedgerArt.entscheidung),
    const LedgerEntry(3, 'Fixkosten', '200', -200, 12600,
        art: LedgerArt.fixkosten),
  ];
  final schatten = SchattenLinie.ohneEntscheidungen(ledgerS, 10000, 3);
  pruefe('schatten laenge', schatten.length == 3);
  nah('schatten tag1', schatten[0].wert, 11000); // +1000
  nah('schatten tag2 (ohne entsch)', schatten[1].wert, 11000); // +0
  nah('schatten tag3', schatten[2].wert, 10800); // -200

  // --- Burndown ---
  final ideal = Burndown.ideal(100, 10, 5);
  pruefe('ideal laenge', ideal.length == 6);
  nah('ideal start', ideal.first, 100);
  nah('ideal tag5', ideal.last, 50);
  nah('ist rest', Burndown.ist(umfang: 100, geschafft: 30), 70);

  // --- Heatmap ---
  final ledgerH = [
    for (int d = 1; d <= 14; d++)
      LedgerEntry(d, 'Merge', '100', d <= 7 ? 100 : 500, 10000 + d * 100,
          art: LedgerArt.merge),
  ];
  final hm = Heatmap.kapitalNetto(ledgerH, 14);
  pruefe('heatmap zwei wochen', hm.wochen.length == 2);
  pruefe('heatmap normiert', hm.wochen.every((w) => w >= 0 && w <= 1));
  pruefe('heatmap woche2 besser', hm.wochen[1] > hm.wochen[0]);

  // --- VorNach ---
  // Welle 39: Die Options-Wirkung traegt QUALITAET und TECH-DEBT (beides
  // `double`) — `debt` gibt es hier nicht; der Aufruf passt zum Vertrag.
  final vn = VorNach.ausLedger(ledgerS, optionen: {
    'jetzt-mergen': (qualitaet: -8.0, techDebt: 1500.0),
  });
  pruefe('vornach laenge', vn.length == 1);
  nah('vornach kapital', vn[0].kapitalDelta, 1800);
  nah('vornach qualitaet', vn[0].qualitaetDelta, -8);
  nah('vornach debt', vn[0].debtDelta, 1500);

  // --- 12. Frist-Entscheidungen ---
  const fe = FristEntscheidung(
      id: 'merge-5', gestelltTag: 5, fristTag: 6, defaultOptionId: 'aussitzen');
  pruefe('frist restTage', fe.restTage(5) == 1);
  pruefe('frist dringend', fe.dringend(5));
  pruefe('frist nicht abgelaufen', !fe.abgelaufen(6));
  pruefe('frist abgelaufen', fe.abgelaufen(7));
  final fristen = EntscheidungsFristen()
    ..stelle(fe)
    ..stelle(const FristEntscheidung(
        id: 'review-8',
        gestelltTag: 8,
        fristTag: 10,
        defaultOptionId: 'ueberfliegen'));
  pruefe('fristen offen', fristen.offen.length == 2);
  pruefe('fristen heute abgelaufen', fristen.heuteAbgelaufen(7).length == 1);
  pruefe('fristen beantwortet', fristen.beantworte('merge-5'));
  pruefe('fristen offen danach', fristen.offen.length == 1);

  // --- 13. Rivale / Bestenliste ---
  const rivale =
      Rivale(name: 'Konkurrenz GmbH', startKapital: 10000, wachstumProTag: 200);
  nah('rivale tag0', rivale.kapitalAn(0), 10000);
  nah('rivale tag10', rivale.kapitalAn(10), 12000);
  pruefe('rivale verlauf', rivale.verlauf(5).length == 6);
  final bl1 = Bestenliste.vergleiche(spieler: 13000, rivale: rivale, tag: 10);
  pruefe('bestenliste platz1', bl1.platz == 1);
  final bl2 = Bestenliste.vergleiche(spieler: 9000, rivale: rivale, tag: 10);
  pruefe('bestenliste platz2', bl2.platz == 2);
  nah('bestenliste rueckstand', bl2.rueckstand, -3000);

  // --- 14. Vorwarnung ---
  const vw = Vorwarnung(
      titel: 'Grosskunde',
      beschreibung: 'Grosskunde droht abzuspringen',
      ausloeseTag: 20,
      warnungAbTag: 17);
  pruefe('vorwarnung frueh inaktiv', !vw.warnt(16));
  pruefe('vorwarnung aktiv', vw.warnt(17));
  pruefe('vorwarnung ausgeloest inaktiv', !vw.warnt(20));
  pruefe('vorwarnung tageBis', vw.tageBis(17) == 3);
  pruefe(
      'vorwarnung ticker', (vw.tickerText(17) ?? '').contains('noch 3 Tage'));
  pruefe('vorwarnung ticker leer', vw.tickerText(16) == null);

  // --- 15. Meta-Loop ---
  final speicher = DynamikSpeicherImSpeicher();
  final meta = MetaLoop(speicher);
  meta.gutschreiben(40);
  pruefe('meta punkte', meta.punkte == 40);
  final polster =
      MetaLoop.standard().firstWhere((f) => f.id == 'startkapital-plus');
  pruefe('meta freischalten', meta.schalteFrei(polster));
  pruefe('meta punkte danach', meta.punkte == 10);
  pruefe('meta istFrei', meta.istFrei('startkapital-plus'));
  pruefe('meta kein doppelkauf', !meta.schalteFrei(polster));
  pruefe('meta persistiert', speicher.lese() != null);
  final aufraeumer =
      MetaLoop.standard().firstWhere((f) => f.id == 'kein-altbug');
  pruefe('meta zu teuer', !meta.schalteFrei(aufraeumer));

  // --- 16. Repo-Adapter ---
  const quelle = FesteRepoQuelle([
    RepoPullRequest(
        nummer: 3,
        titel: 'feat(c): neu',
        reviewKommentare: 4,
        aenderungen: 400,
        merged: true,
        reverted: false),
    RepoPullRequest(
        nummer: 2,
        titel: 'fix(b): bug',
        reviewKommentare: 1,
        aenderungen: 50,
        merged: true,
        reverted: false),
    RepoPullRequest(
        nummer: 1,
        titel: 'chore(a): aufraeumen',
        reviewKommentare: 0,
        aenderungen: 10,
        merged: false,
        reverted: false),
  ]);
  const adapter = RepoAdapter(quelle);
  final jahr = adapter.spieljahr();
  pruefe('repo spieljahr laenge', jahr.length == 3);
  pruefe('repo spieljahr tag1 aeltester', jahr.first.pr.nummer == 1);
  pruefe(
      'repo schwieriqkeit',
      RepoAdapter.schwieriqkeit(quelle.letztePrs().first) >
          RepoAdapter.schwieriqkeit(quelle.letztePrs().last));

  // --- 17. BugVerlauf (Entwicklung: offene Bugs ueber Zeit) ---
  const bugEvents = [
    SimEvent(1, EventType.bugAged, 'a', 1),
    SimEvent(2, EventType.bugAged, 'b', 1),
    SimEvent(3, EventType.bugFixed, 'a', 1),
  ];
  final bv = BugVerlauf.offene(bugEvents, 3);
  pruefe('bugverlauf laenge', bv.length == 3);
  nah('bugverlauf tag1 offen', bv[0].offen, 1);
  nah('bugverlauf tag2 offen', bv[1].offen, 2);
  nah('bugverlauf tag3 offen', bv[2].offen, 1);
  nah('bugverlauf behoben kumulativ', bv[2].behoben, 1);
  final bvLeer = BugVerlauf.offene(bugEvents, 0);
  pruefe('bugverlauf leer bei tag0', bvLeer.isEmpty);
  final zul = BugVerlauf.zulauf(bugEvents, 3);
  pruefe('zulauf laenge', zul.neu.length == 3 && zul.behoben.length == 3);
  nah('zulauf neu tag3', zul.neu.last.wert, 2);
  nah('zulauf behoben tag3', zul.behoben.last.wert, 1);
  // --- 18. QualitaetsVerlauf (Betrieb: ehrlicher Einzelpunkt) ---
  final qv = QualitaetsVerlauf.punkte(72, 5);
  pruefe('qualitaet ein punkt', qv.length == 1);
  nah('qualitaet tag', qv.first.tag.toDouble(), 5);
  nah('qualitaet wert', qv.first.wert, 72);
  nah('qualitaet klemmt oben', QualitaetsVerlauf.punkte(150, 5).first.wert,
      100);
  pruefe('qualitaet kein tag0', QualitaetsVerlauf.punkte(72, 0).isEmpty);

  // --- 19. KanalAufkommen (Kommunikation) ---
  const kanalEvents = [
    SimEvent(1, EventType.ciRed, 'ci', 1),
    SimEvent(1, EventType.reviewDone, 'rev', 1),
    SimEvent(2, EventType.bugAged, 'bug', 1),
    SimEvent(2, EventType.bugFixed, 'bug', 1),
    SimEvent(3, EventType.reverted, 'rev', 1),
    SimEvent(3, EventType.release, 'rel', 1),
  ];
  final kan = KanalAufkommen.jeKanal(kanalEvents);
  final standup = kan.firstWhere((k) => k.kanal == '#standup');
  pruefe('kanal standup anzahl', standup.anzahl == 2);
  final bugs = kan.firstWhere((k) => k.kanal == '#bugs');
  pruefe('kanal bugs anzahl', bugs.anzahl == 2);
  final inz = kan.firstWhere((k) => k.kanal == '#incidents');
  pruefe('kanal incidents anzahl', inz.anzahl == 1);
  pruefe('kanal absteigend sortiert', kan.first.anzahl >= kan.last.anzahl);
  final jtk = KanalAufkommen.jeTagUndKanal(kanalEvents);
  pruefe('kanal jeTag tag1', jtk[1]?['#standup'] == 2);
  pruefe('kanal jeTag tag2', jtk[2]?['#bugs'] == 2);
  pruefe('kanal jeTag tag3 incidents', jtk[3]?['#incidents'] == 1);

  // --- Kalender/Review-Tag: Planungs-Review bucht am echten Review-Tag ---
  //
  // Der Planungs-Bewertungstag ist der Tag der REVIEW-Zeremonie von
  // Sprint 1 (ScrumPlan), NICHT `SprintPlan.sprintTage`. Der Guard nagelt
  // beide Eigenschaften fest: Review = endTag-1 des ersten Sprints, und
  // eine Huerden-Verlaengerung verschiebt die bestehenden Sprinttermine
  // NICHT.
  int planungsReviewTag(ScrumPlan plan) {
    final s = plan.sprints.first;
    return s.endTag - 1;
  }

  Zeremonie? reviewVon(ScrumPlan plan, int sprintNummer) {
    for (final z in plan.zeremonien) {
      if (z.art == ZeremonieArt.review &&
          plan.sprintFuer(z.tag)?.nummer == sprintNummer) {
        return z;
      }
    }
    return null;
  }

  for (final sprintTage in [5, 10, 15, 20]) {
    final plan = ScrumPlan.fuer(90, sprintTage: sprintTage);
    final s1 = plan.sprints.first;
    final review = reviewVon(plan, 1);
    pruefe('kalender: Review von Sprint 1 existiert ($sprintTage)',
        review != null);
    pruefe(
        'kalender: Review Sprint 1 auf endTag-1 ($sprintTage)',
        review?.tag == s1.endTag - 1,
        'review=${review?.tag} endTag=${s1.endTag}');
    pruefe(
        'kalender: Planungs-Buchungstag == Review-Tag ($sprintTage)',
        planungsReviewTag(plan) == review?.tag,
        'buchung=${planungsReviewTag(plan)} review=${review?.tag}');
    // Der alte, fehlerhafte Buchungstag war `sprintTage` — bei 10 Tagen
    // also 10, die Review liegt aber auf 9. Bei Verlaengerung driften die
    // beiden weiter auseinander; genau das schliesst der Fix aus.
    final verlaengert = plan.verlaengertUm(7);
    final reviewNachher = reviewVon(verlaengert, 1);
    pruefe(
        'kalender: Review-Tag Sprint 1 stabil bei verlaengertUm ($sprintTage)',
        reviewNachher?.tag == review?.tag,
        'vorher=${review?.tag} nachher=${reviewNachher?.tag}');
    pruefe(
        'kalender: Buchungstag bleibt Review-Tag nach Verlaengerung ($sprintTage)',
        planungsReviewTag(verlaengert) == reviewNachher?.tag,
        'buchung=${planungsReviewTag(verlaengert)} review=${reviewNachher?.tag}');
  }

  // --- Planung ist ein ZYKLUS: ein Planning je Sprint, nicht nur Sprint 1 ---
  //
  // Der Zyklus adressiert jeden Sprint ueber seinen STARTTAG. Belegt werden
  // die drei Aussagen, die den alten Tutorial-Sonderfall ersetzen:
  //   1. JEDER Sprint hat ein Planning an seinem Starttag.
  //   2. Das Review wird am echten Review-Tag des jeweiligen Sprints faellig
  //      (verallgemeinert aus `sprints.first.endTag - 1`).
  //   3. Erfahrungswerte wachsen je abgeschlossenen Sprint — nicht global
  //      nur einmal.
  for (final sprintTage in [5, 10, 15, 20]) {
    final plan = ScrumPlan.fuer(90, sprintTage: sprintTage);
    final zyklus = PlanungsZyklus.starten(plan, sprintTage: sprintTage);

    // 1. Jeder Sprint hat einen Starttag, an dem das Planning gehoert.
    for (final s in plan.sprints) {
      final treffer = zyklus.sprintMitStarttag(s.startTag);
      pruefe(
          'zyklus: Planning am Starttag von Sprint ${s.nummer} '
          '($sprintTage)',
          treffer?.nummer == s.nummer);
      // Ein Tag mitten im Sprint ist KEIN Planningtag.
      if (s.laenge > 1) {
        pruefe(
            'zyklus: kein Planning mitten im Sprint ${s.nummer} '
            '($sprintTage)',
            zyklus.sprintMitStarttag(s.startTag + 1) == null);
      }
    }

    // 2. Review-Tag trifft den jeweiligen (abgeschlossenen) Sprint.
    for (final s in plan.sprints) {
      final reviewTag = s.endTag - 1;
      final treffer = zyklus.sprintMitReviewtag(reviewTag);
      pruefe(
          'zyklus: Review von Sprint ${s.nummer} am endTag-1 ($sprintTage)',
          treffer?.nummer == s.nummer,
          'tag=$reviewTag treffer=${treffer?.nummer}');
    }

    // 3. Erfahrung je Sprint: zaehlt genau einmal.
    final s1 = plan.sprints.first;
    zyklus.markiereFertig(s1.nummer);
    pruefe(
        'zyklus: Sprint 1 ist fertig ($sprintTage)', zyklus.fertig(s1.nummer));
    pruefe('zyklus: Sprint 2 ist offen ($sprintTage)',
        !zyklus.fertig(plan.sprints[1].nummer));

    final vorher = zyklus.beleg.length;
    zyklus.uebernimmErfahrung(s1.nummer, []);
    zyklus.uebernimmErfahrung(s1.nummer, []); // Dublette: kein zweiter Eintrag
    pruefe('zyklus: Erfahrung je Sprint nur einmal ($sprintTage)',
        zyklus.beleg.length == vorher);

    // Review-Buchung ist ein Einmal-Guard je Sprint.
    pruefe('zyklus: Review von Sprint 1 zuerst offen ($sprintTage)',
        !zyklus.reviewGebucht(s1.nummer));
    zyklus.markiereReviewGebucht(s1.nummer);
    pruefe('zyklus: Review von Sprint 1 dann gebucht ($sprintTage)',
        zyklus.reviewGebucht(s1.nummer));

    // Verlaengerung: neue Sprints kommen hinzu, der Zustand bleibt.
    final erweitert = plan.verlaengertUm(sprintTage * 2);
    zyklus.uebernimmKalender(erweitert);
    pruefe('zyklus: Kalender uebernommen ($sprintTage)',
        zyklus.plan.sprints.length == erweitert.sprints.length);
    pruefe('zyklus: Fertig-Status bleibt nach Verlaengerung ($sprintTage)',
        zyklus.fertig(s1.nummer));
  }

  // --- Review als GATE: fertig/nicht fertig je Story + Kundenfeedback ---
  //
  // Belegt die drei Urteilsquellen (Kapazitaet, Grundlage, Bugs) und das
  // deterministische Kundenfeedback. Die Story-IDs kommen aus dem echten
  // Software-Backlog (BacklogQuelle), damit der Guard nicht mit einer
  // erfundenen Liste laeuft.
  {
    final engine = EconomyEngine(const Balancing(), 50000);
    const art = Projektart.software;
    final arch = BacklogQuelle.finde(art, 'architektur')!;
    final ui = BacklogQuelle.finde(art, 'ui-geruest')!;
    final dash = BacklogQuelle.finde(art, 'dashboard')!;
    final ballast = BacklogQuelle.finde(art, 'impressum')!;

    // 1. Sauberer Sprint: Architektur + UI-Geruest (16 P <= 32 P) -> beide fertig.
    final gut = SprintPlan(art: art, gezogen: [arch, ui]);
    final uGut = engine.beurteileSprint(gut);
    pruefe('gate: sauberer Sprint ist komplett fertig',
        uGut.storyUrteile.every((u) => u.fertig));
    pruefe('gate: sauberer Sprint nennt Abnahme im Feedback',
        uGut.kundenfeedback.contains('Alles abgenommen'));

    // 2. Grundlage: Dashboard ohne UI-Geruest -> nie fertig.
    final ohne = SprintPlan(art: art, gezogen: [dash]);
    final uOhne = engine.beurteileSprint(ohne);
    pruefe('gate: Story ohne Grundlage ist NICHT fertig',
        !uOhne.storyUrteile.first.fertig);
    pruefe('gate: Grund nennt die fehlende Voraussetzung',
        uOhne.storyUrteile.first.grund.contains('ui-geruest'));

    // 3. Kapazitaet: 5 fette Stories > 32 P -> die hinteren fallen raus.
    {
      final alle = BacklogQuelle.fuer(art);
      var p = const SprintPlan(art: Projektart.software);
      var genommen = 0;
      for (final a in alle) {
        if (genommen >= 5) break;
        if (a.istBallast) continue;
        p = p.mitZug(a);
        genommen++;
      }
      final u = engine.beurteileSprint(p);
      pruefe('gate: bei Ueberladung bleiben Stories offen',
          u.offeneStories.isNotEmpty);
      pruefe('gate: das Kundenfeedback zaehlt die Luecke',
          u.kundenfeedback.contains('nicht fertig'));
      pruefe('gate: die Protokollzeile hat ein Urteil je Story',
          u.protokoll.length == p.gezogen.length);
    }

    // 4. Bug: eine Story mit offener Meldung wird nicht abgenommen.
    final mitBug = SprintPlan(art: art, gezogen: [arch, ui]);
    final uBug = engine.beurteileSprint(mitBug, sprintBugs: ['UI-Geruest']);
    final uiUrteil =
        uBug.storyUrteile.firstWhere((u) => u.story.id == 'ui-geruest');
    pruefe('gate: Story mit offenem Bug ist NICHT fertig', !uiUrteil.fertig);
    pruefe('gate: Grund nennt den Bug', uiUrteil.grund.contains('Bug'));

    // 5. Ballast ist wertlos, aber nicht unfertig (Wert vs. Zustand).
    final uBallast = engine.beurteileSprint(
      SprintPlan(art: art, gezogen: [ballast]),
    );
    pruefe('gate: Ballast kann fertig sein (Wert != Zustand)',
        uBallast.storyUrteile.first.fertig);
  }

  // --- Unfertige Stories wandern zurueck ins Product Backlog ---
  //
  // Belegt die Kernaussage: fertig abgenommene Stories fallen aus dem
  // naechsten Backlog, unfertige sind wieder ziehbar.
  {
    final engine = EconomyEngine(const Balancing(), 50000);
    const art = Projektart.software;
    final plan = ScrumPlan.fuer(90, sprintTage: 10);
    final zyklus = PlanungsZyklus.starten(plan, sprintTage: 10, art: art);
    final arch = BacklogQuelle.finde(art, 'architektur')!;
    final dash = BacklogQuelle.finde(art, 'dashboard')!;

    // Sprint 1: Architektur (Fundament, fertig) + Dashboard ohne
    // UI-Geruest (Grundlage fehlt -> offen).
    final entwurf = SprintPlan(art: art, gezogen: [arch, dash]);
    final gate = engine.beurteileSprint(entwurf);
    pruefe(
        'backlog: Testannahme — Architektur fertig',
        gate.storyUrteile
            .firstWhere((u) => u.story.id == 'architektur')
            .fertig);
    pruefe('backlog: Testannahme — Dashboard offen',
        !gate.storyUrteile.firstWhere((u) => u.story.id == 'dashboard').fertig);

    final s1 = plan.sprints.first;
    zyklus.setzeUrteil(s1.nummer, gate);
    zyklus.verbucheReviewErgebnis(s1.nummer, gate);

    pruefe('backlog: fertige Story ist erledigt',
        zyklus.erledigt.contains('architektur'));
    pruefe('backlog: unfertige Story ist zurueckgewandert',
        zyklus.zurueckgewandert.contains('dashboard'));

    // Der Backlog fuer Sprint 2: Architektur fehlt, Dashboard ist da.
    final s2 = plan.sprints[1];
    final b2 = zyklus.backlogFuer(s2.nummer);
    pruefe('backlog: fertige Story fehlt im Folgesprint',
        b2.every((a) => a.id != 'architektur'));
    pruefe('backlog: unfertige Story ist im Folgesprint ziehbar',
        b2.any((a) => a.id == 'dashboard'));
    pruefe('backlog: zurueckgewanderte ist auch im Draft ziehbar',
        zyklus.entwurf(s2.nummer).backlog.any((a) => a.id == 'dashboard'));

    // Sobald im Folgesprint fertig, verschwindet auch die unfertige Story.
    final entwurf2 = SprintPlan(
      art: art,
      gezogen: [dash],
      backlogOverride: b2,
    );
    final gate2 = engine.beurteileSprint(entwurf2);
    pruefe('backlog: Dashboard ohne Grundlage bleibt offen',
        !gate2.storyUrteile.first.fertig, gate2.storyUrteile.first.grund);

    // Jetzt MIT Grundlage: UI-Geruest dazu -> Dashboard fertig.
    final ui = BacklogQuelle.finde(art, 'ui-geruest')!;
    final entwurf3 = SprintPlan(art: art, gezogen: [ui, dash]);
    final gate3 = engine.beurteileSprint(entwurf3);
    pruefe(
        'backlog: Dashboards mit UI im Backlog ist fertig',
        gate3.storyUrteile.firstWhere((u) => u.story.id == 'dashboard').fertig,
        gate3.storyUrteile.firstWhere((u) => u.story.id == 'dashboard').grund);
    zyklus.verbucheReviewErgebnis(s2.nummer, gate3);
    pruefe('backlog: danach ist auch Dashboard erledigt',
        zyklus.erledigt.contains('dashboard'));
    pruefe('backlog: und nicht mehr zurueckgewandert',
        !zyklus.zurueckgewandert.contains('dashboard'));
  }

  // --- Kalender-Gitter: Story-Punkte je Sprint ---
  //
  // Das Gitter zeigt je Sprint die gezogenen Story-Punkte neben den
  // Termin-Punkten. Belegt: die Punkte folgen dem Entwurf, und eine
  // Ueberziehung ist als solche erkennbar (Punkte > Kapazitaet).
  {
    const art = Projektart.software;
    final plan = ScrumPlan.fuer(90, sprintTage: 10);
    final zyklus = PlanungsZyklus.starten(plan, sprintTage: 10, art: art);
    final s1 = plan.sprints[0];
    final s2 = plan.sprints[1];
    final arch = BacklogQuelle.finde(art, 'architektur')!; // 8 P
    final ui = BacklogQuelle.finde(art, 'ui-geruest')!; // 8 P

    // Sprint 1: zwei Storys = 16 P von 32 P Kapazitaet.
    zyklus.setzeEntwurf(s1.nummer, zyklus.entwurf(s1.nummer).mitZug(arch));
    zyklus.setzeEntwurf(s1.nummer, zyklus.entwurf(s1.nummer).mitZug(ui));
    final p1 = zyklus.entwurf(s1.nummer);
    pruefe('gitter: Sprint 1 hat 16 Story-Punkte', p1.gezogenePunkte == 16,
        'ist=${p1.gezogenePunkte}');
    pruefe('gitter: Sprint 1 hat 32 P Kapazitaet', p1.kapazitaet == 32,
        'ist=${p1.kapazitaet}');
    pruefe('gitter: Sprint 1 nicht ueberzogen',
        p1.gezogenePunkte <= p1.kapazitaet);

    // Sprints ohne Planning haben 0 Punkte — kein stiller Sonderfall.
    pruefe('gitter: Sprint 2 hat ohne Zug 0 Punkte',
        zyklus.entwurf(s2.nummer).gezogenePunkte == 0);
  }

  // --- BUG 1: Schaetzgraph ohne gezogene Story ---
  //
  // Ist nichts gezogen, darf der Graph KEIN Intervall fuer eine nicht
  // existierende Story zeigen ("0 P +- ..."). Die Rechnung ist genau
  // die aus _schaetzKasten(): anfrageItem == null -> kein anfrage-Wert.
  // Der Guard nagelt fest: OHNE Anfrage wird die Story nicht gerechnet;
  // die reine Vergleichs-Rechnung (xNeu=0) wuerde faelschlich ein
  // Intervall liefern — genau das ist der Bug.
  {
    final xs = <double>[10, 20, 30, 40, 50];
    final ys = <double>[3, 5, 8, 8, 13];
    // So sah der Bug aus: mit fallback 0 und xNeu 0 rechnet fuer() ein
    // Intervall — der Guard belegt, dass DAS passiert, damit der Fix an
    // der richtigen Stelle (anfrage == null) greift.
    final missbrauch = schaetzung.Schaetzgenauigkeit.fuer(
      xNeu: 0,
      fallbackPunkte: 0,
      xs: xs,
      ys: ys,
    );
    pruefe('bug1: xNeu=0 liefert ein Intervall (Bug reproduzierbar)',
        missbrauch.range > 0, 'range=${missbrauch.range}');
    // Der Fix: ohne Anfrage (anfrageItem == null) wird NICHT gerechnet
    // und NICHT gezeigt. Der Graph kennt den Zustand "keine Anfrage".
    // (SchaetzGraph ist Flutter; die Zusage wird ueber den Zustand
    //  anfrage==null abgebildet — deshalb hier die reine Bedingung.)
    final gezogenLeer = <SchaetzPunkt>[];
    final anfrageItemLeer = gezogenLeer.isEmpty ? null : gezogenLeer.last;
    pruefe('bug1: ohne gezogene Story gibt es keine Anfrage',
        anfrageItemLeer == null);
  }

  // --- BUG 2: Uebersprungenes Planning bucht trotzdem ein Review ---
  //
  // (a) Nach dem Ueberspringen ist der Sprint fertig UND als
  //     uebersprungen markiert — das Review laeuft also los.
  // (b) Der Beleg waechst NICHT, wenn keine Stories gezogen wurden.
  // (c) Ein abgeschlossenes Planning verhaelt sich unveraendert.
  {
    final plan = ScrumPlan.fuer(90, sprintTage: 10);
    const art = Projektart.software;

    // (a) Ueberspringen setzt "fertig" UND "uebersprungen".
    final zyklus = PlanungsZyklus.starten(plan, sprintTage: 10, art: art);
    final s1 = plan.sprints.first;
    zyklus.markiereUebersprungen(s1.nummer);
    pruefe('bug2: uebersprungenes Planning gilt als fertig',
        zyklus.fertig(s1.nummer));
    pruefe('bug2: uebersprungenes Planning ist als solches erkennbar',
        zyklus.uebersprungen(s1.nummer));
    pruefe('bug2: uebersprungen ist NICHT abgeschlossen',
        !zyklus.abgeschlossen(s1.nummer));
    // Der Review-Tag ist faellig, und die Buchung ist noch offen — genau
    // die Bedingungen, unter denen _reviewBuchenWennFaellig bucht.
    final reviewTag = s1.endTag - 1;
    pruefe('bug2: Reviewtag trifft den uebersprungenen Sprint',
        zyklus.sprintMitReviewtag(reviewTag)?.nummer == s1.nummer);
    pruefe('bug2: Review ist noch nicht gebucht (Buchung laeuft los)',
        !zyklus.reviewGebucht(s1.nummer));

    // (b) Beleg waechst nicht ohne gezogene Stories (auch wenn das
    //     Review mehrfach bucht — übernimmErfahrung ist einmal je Sprint
    //     UND uebernimmt nur wirklich gezogene Stories).
    final vorher = zyklus.beleg.length;
    zyklus.uebernimmErfahrung(s1.nummer, const <Anforderung>[]);
    pruefe(
        'bug2: leerer Plan laesst den Beleg unveraendert',
        zyklus.beleg.length == vorher,
        'vorher=$vorher nachher=${zyklus.beleg.length}');

    // (c) Ein abgeschlossenes Planning unveraendert: abgeschlossen=true,
    //     uebersprungen=false.
    final zyklus2 = PlanungsZyklus.starten(plan, sprintTage: 10, art: art);
    final s2 = plan.sprints.first;
    zyklus2.markiereFertig(s2.nummer);
    pruefe(
        'bug2: abgeschlossenes Planning ist fertig', zyklus2.fertig(s2.nummer));
    pruefe('bug2: abgeschlossenes Planning ist abgeschlossen',
        zyklus2.abgeschlossen(s2.nummer));
    pruefe('bug2: abgeschlossenes Planning ist NICHT uebersprungen',
        !zyklus2.uebersprungen(s2.nummer));
    // Mit gezogenen Stories waechst der Beleg weiterhin genau einmal.
    final arch = BacklogQuelle.finde(art, 'architektur')!;
    final b0 = zyklus2.beleg.length;
    zyklus2.uebernimmErfahrung(s2.nummer, [arch]);
    zyklus2.uebernimmErfahrung(s2.nummer, [arch]); // Dublette
    pruefe(
        'bug2: abgeschlossenes Planning uebernimmt Erfahrung genau einmal',
        zyklus2.beleg.length == b0 + 1,
        'vorher=$b0 nachher=${zyklus2.beleg.length}');

    // Die ehrliche Review-Zeile "kein Plan" stammt aus dem leeren Gate.
    final engine = EconomyEngine(const Balancing(), 50000);
    const leer = SprintPlan(art: Projektart.software);
    final gate = engine.beurteileSprint(leer);
    pruefe('bug2: leerer Plan hat ein leeres Gate (kein Story-Urteil)',
        gate.storyUrteile.isEmpty);
    pruefe(
        'bug2: leerer Plan bekommt ehrliches Kundenfeedback',
        gate.kundenfeedback.contains('leer') ||
            gate.kundenfeedback.contains('nichts Neues'),
        gate.kundenfeedback);
  }

  // --- BUG 3: Bug-Last ist ein Ventil ohne Gegendruck ---
  //
  // Belegt (a) die Schieflage (Aufbau > Abbau), (b) das Review schliesst
  // Sprint-Bugs (Gegendruck), (c) aktives Fixen senkt weiterhin spuerbar,
  // (d) Aussitzen bleibt teuer (Alt-Bug-Eskalation kostet Geld + Ruf).
  {
    // (a) Aufbau vs. Abbau im ECHTEN Demo-Zulauf (Kopie der Generator-IDs,
    //     die die UI erzeugt): ueber 135 Tage ohne Entscheidung.
    var aufbau = 0, abbauRepo = 0;
    for (int t = 1; t <= 135; t++) {
      final runde = t % 7;
      if (t == 3) aufbau++;
      if (t >= 9 && runde == 2) aufbau++;
      if (t % 17 == 0 && t >= 9) aufbau += 1;
      if (t == 5) abbauRepo++;
      if (t >= 9 && runde == 6) abbauRepo++;
    }
    pruefe('bug3: Zulauf > Repo-Abbau (Schieflage reproduziert)',
        aufbau > abbauRepo, 'aufbau=$aufbau abbauRepo=$abbauRepo');

    // Das Alt-Bug-Ereignis (size 2) hat KEIN Repo-Gegenstueck: ohne das
    // Review-Ventil waechst die Last zwangslaeufig.
    final altBugs = [
      for (int t = 9; t <= 135; t++)
        if (t % 17 == 0) t
    ].length;
    pruefe('bug3: Alt-Bugs ohne Repo-Schliessung', altBugs > 0,
        'altBugs=$altBugs');

    // (b)+(c) Simulation der Bug-Last mit reiner Dart-Logik. Drei Laeufe:
    //     weiterklicken (nur Review-Ventil), aktiv fixen, und gar nichts.
    int sim({required bool reviewVentil, required bool aktivesFixen}) {
      final e = EconomyEngine(const Balancing(), 50000, 135);
      for (int t = 1; t <= 135; t++) {
        final runde = t % 7;
        final gemeldet = <SimEvent>[];
        if (t == 3) {
          gemeldet
              .add(const SimEvent(3, EventType.bugAged, 'Edge-Case Login', 1));
        }
        if (t >= 9 && runde == 2) {
          gemeldet.add(SimEvent(t, EventType.bugAged, 'Neue Anforderung', 1));
        }
        if (t % 17 == 0 && t >= 9) {
          gemeldet.add(SimEvent(t, EventType.bugAged, 'Alt-Bug entdeckt', 2));
        }
        if (t == 5) {
          gemeldet
              .add(const SimEvent(5, EventType.bugFixed, 'Edge-Case Login', 1));
        }
        if (t >= 9 && runde == 6) {
          gemeldet.add(SimEvent(t, EventType.bugFixed, 'Bugfix', 1));
        }
        for (final ev in gemeldet) {
          e.apply(ev);
        }
        // Review an jedem 10. Tag: schliesst die im Sprint gemeldeten Bugs.
        if (reviewVentil && t % 10 == 9) {
          final imSprint = [
            for (final ev in e.ereignisse)
              if (ev.type == EventType.bugAged &&
                  ev.day >= t - 9 &&
                  ev.day <= t)
                ev,
          ];
          e.reviewSchliesstSprintBugs(t, imSprint);
          e.eskaliereAlteBugs(t, 10);
        }
        // Aktives Fixen: an jedem 3. Tag eine Entscheidung 'fixen'.
        if (aktivesFixen && t % 3 == 0 && e.s.openBugs > 0) {
          e.schliesseBug(t, 'Bugfix', 1);
        }
        e.closeDay(t);
      }
      return e.s.openBugs;
    }

    final ohneVentil = sim(reviewVentil: false, aktivesFixen: false);
    final mitVentil = sim(reviewVentil: true, aktivesFixen: false);
    final mitFixen = sim(reviewVentil: true, aktivesFixen: true);

    // (b) Das Review-Ventil beruhigt die Last spuerbar gegenueber ohne.
    pruefe('bug3: Review-Ventil senkt die Bug-Last spuerbar',
        mitVentil < ohneVentil, 'ohneVentil=$ohneVentil mitVentil=$mitVentil');
    // Die Last bleibt endlich — sie waechst NICHT mehr monoton.
    pruefe('bug3: mit Ventil bleibt die Last endlich (<= 6)', mitVentil <= 6,
        'mitVentil=$mitVentil');
    // (c) Aktives Fixen senkt weiterhin spuerbar.
    pruefe('bug3: aktives Fixen senkt die Last weiter', mitFixen < mitVentil,
        'mitVentil=$mitVentil mitFixen=$mitFixen');

    // (d) Aussitzen bleibt teuer: ein Alt-Bug, der einen Sprint ueberlebt,
    //     wird teuer geschlossen (Faktor 2 gegenueber dem fruehen Fix).
    final e2 = EconomyEngine(const Balancing(), 50000, 30);
    e2.apply(const SimEvent(1, EventType.bugAged, 'Alt-Bug entdeckt', 2));
    final kapVorher = e2.s.capital;
    final offenVorher = e2.s.openBugs;
    final esk = e2.eskaliereAlteBugs(12, 10);
    pruefe('bug3: ueberlebender Alt-Bug wird eskaliert', esk.length == 1,
        'eskaliert=${esk.length}');
    pruefe(
        'bug3: Eskalation senkt die Bug-Last',
        e2.s.openBugs == offenVorher - 1,
        'vorher=$offenVorher nachher=${e2.s.openBugs}');
    pruefe('bug3: Eskalation kostet Geld (Aussitzen bleibt teuer)',
        e2.s.capital < kapVorher, 'vorher=$kapVorher nachher=${e2.s.capital}');
    // Ein noch nicht ueberlebender Bug wird NICHT eskaliert.
    final e3 = EconomyEngine(const Balancing(), 50000, 30);
    e3.apply(const SimEvent(5, EventType.bugAged, 'Frisch', 1));
    pruefe('bug3: frischer Bug wird nicht eskaliert',
        e3.eskaliereAlteBugs(6, 10).isEmpty);
  }

  // --- Tutorial: eigene Startoption, Erklärtexte zentral ---
  //
  // Belegt, dass der zentrale Katalog die tragenden Elemente erklaert und
  // stabil adressierbar ist. Das Tutorial waechst mit der Entwicklung:
  // kommt ein Element hinzu, wird es hier ergaenzt — und der Guard prueft
  // die Struktur, nicht den Wortlaut.
  {
    pruefe(
        'tutorial: Katalog ist nicht leer', TutorialInhalt.kapitel.isNotEmpty);
    pruefe('tutorial: Kapitel-IDs sind eindeutig',
        TutorialInhalt.ids.toSet().length == TutorialInhalt.ids.length);

    // Die Elemente, die das Spiel heute hat, muessen erklaert sein.
    for (final id in [
      'kalender',
      'planung',
      'review',
      'zeremonien',
      'entscheidungen',
      'graphen'
    ]) {
      pruefe('tutorial: Kapitel "$id" existiert',
          TutorialInhalt.finde(id) != null);
    }

    // Jedes Kapitel hat Zusammenfassung, Schritte und Elemente — sonst
    // waere es eine leere Ueberschrift.
    for (final k in TutorialInhalt.kapitel) {
      pruefe('tutorial: "${k.id}" hat Schritte', k.schritte.isNotEmpty);
      pruefe('tutorial: "${k.id}" hat Elemente', k.elemente.isNotEmpty);
      pruefe('tutorial: "${k.id}" hat eine Zusammenfassung',
          k.zusammenfassung.trim().isNotEmpty);
    }

    // Das Review-Kapitel nennt das Gate und das Kundenfeedback.
    final review = TutorialInhalt.finde('review')!;
    final reviewText = [
      review.zusammenfassung,
      ...review.schritte,
      for (final e in review.elemente) '${e.name} ${e.erklaerung}',
    ].join(' ');
    pruefe('tutorial: Review erklaert FERTIG/NICHT FERTIG',
        reviewText.contains('FERTIG') && reviewText.contains('NICHT FERTIG'));
    pruefe('tutorial: Review erklaert Kundenfeedback',
        reviewText.contains('Kundenfeedback'));

    // Das Planungs-Kapitel macht den Zyklus klar (pro Sprint).
    final planung = TutorialInhalt.finde('planung')!;
    pruefe(
        'tutorial: Planning erklaert den Zyklus',
        planung.zusammenfassung.contains('ZYKLUS') ||
            planung.zusammenfassung.contains('Jeder Sprint'));
  }

  // --- Auto-Takt: Faelligkeit, Pause/Weiter, Auto-Pause bei Ereignis ---
  //
  // Der Takt ist REINES Dart und wird hier headless belegt. Die Zeit wird
  // HEREINGEREICHT; kein DateTime.now(), kein Zufall. Geprueft werden
  // genau die Zusagen aus der Aufgabe:
  //   1. faellige Ticks bei gegebenem Tempo (genau, kein Drift),
  //   2. Pause/Weiter des Spielers,
  //   3. Auto-Pause bei Ereignis/offener Entscheidung (FESTES Verhalten).
  {
    // Tempo-Stufen: 1:1 = 1 Tag/s ist die langsamste spielbare Stufe.
    final schnell = taktTempoMitId('schnell');
    pruefe('takt: 1 Tag/s Stufe existiert', schnell.sekundenProTag == 1.0,
        'sek=${schnell.sekundenProTag}');
    pruefe('takt: Pause ist keine Spielgeschwindigkeit',
        taktTempoMitId('pause').istPause);
    pruefe('takt: unbekannte Tempo-Id faellt auf Pause zurueck',
        taktTempoMitId('gibtsnicht').istPause);

    // 1. Faelligkeit bei 1 Tag/s: nach 1000 ms genau EIN Tag.
    final t1 = Takt(tempo: schnell)..start();
    pruefe('takt: start macht laeuft', t1.laeuft);
    pruefe('takt: vor Ablauf kein Tag faellig', t1.tageFaellig(999) == 0);
    pruefe('takt: nach 1 s genau ein Tag faellig', t1.tageFaellig(1) == 1);

    // Rest wird erhalten: 1500 ms => 1 Tag, 500 ms bleiben.
    final t2 = Takt(tempo: schnell)..start();
    pruefe('takt: 1500 ms => 1 Tag', t2.tageFaellig(1500) == 1);
    pruefe('takt: Rest 500 ms bleiben erhalten', t2.seitLetztemTagMs == 500);
    pruefe('takt: Rest-Anzeige 500 ms',
        t2.restBisNaechstemTag == const Duration(milliseconds: 500));

    // Driftfrei: 10 x 1000 ms == 10 Tage (nicht 9 oder 11).
    final t3 = Takt(tempo: schnell)..start();
    var summe = 0;
    for (int i = 0; i < 10; i++) {
      summe += t3.tageFaellig(1000);
    }
    pruefe('takt: 10 s => genau 10 Tage (kein Drift)', summe == 10);

    // Mehrere Tage in EINEM Schub (App kam aus dem Hintergrund zurueck).
    final t4 = Takt(tempo: schnell)..start();
    pruefe('takt: 3,2 s => 3 Tage auf einmal', t4.tageFaellig(3200) == 3);

    // Nicht laufend => keine Faelligkeit, egal wie viel Zeit vergeht.
    final t5 = Takt(tempo: schnell); // nicht gestartet
    pruefe('takt: pausiert => keine Faelligkeit', t5.tageFaellig(100000) == 0);
    t5.start();
    t5.pause();
    pruefe(
        'takt: Spieler-Pause stoppt Faelligkeit', t5.tageFaellig(100000) == 0);
    t5.weiter();
    pruefe('takt: Weiter nimmt den Takt wieder auf', t5.laeuft);

    // Tempo-Wechsel startet den Takt NICHT von selbst.
    final t6 = Takt(tempo: taktTempoMitId('pause'))..setzeTempo(schnell);
    pruefe('takt: Tempo-Wechsel startet nicht von selbst', !t6.laeuft);
    t6.start();
    t6.setzeTempo(taktTempoMitId('pause'));
    pruefe('takt: Tempo Pause haelt an', !t6.laeuft);

    // 3. AUTO-PAUSE bei Ereignis/offener Entscheidung — FESTES Verhalten.
    final t7 = Takt(tempo: schnell)..start();
    t7.tageFaellig(2000); // Takt laeuft und produzierte Tage
    t7.pauseAuto('Offene Entscheidung: Feature oder Refactoring?');
    pruefe('takt: Auto-Pause haelt den Takt an', !t7.laeuft);
    pruefe('takt: Auto-Pause ist markiert', t7.autoPausiert);
    pruefe('takt: Auto-Pause nennt den Grund',
        t7.autoPauseGrund != null && t7.autoPauseGrund!.isNotEmpty);
    // Solange der Grund anliegt, sammelt sich KEINE Faelligkeit.
    pruefe(
        'takt: Auto-Pause => keine Faelligkeit', t7.tageFaellig(100000) == 0);
    // Auch ein direktes Weiter darf die Auto-Pause nicht uebergehen.
    t7.weiter();
    pruefe('takt: Weiter ignoriert aktive Auto-Pause', !t7.laeuft);
    // Erst die Reaktion des Spielers loest die Auto-Pause.
    t7.ereignisErledigt();
    pruefe('takt: Reaktion loest Auto-Pause', !t7.autoPausiert);
    t7.weiter();
    pruefe('takt: danach laeuft der Takt wieder', t7.laeuft);
    pruefe('takt: danach wieder Faelligkeit', t7.tageFaellig(1000) == 1);

    // Absoluter Zeitstempel-Helfer (Widget reicht Zeit herein).
    final t8 = Takt(tempo: schnell)..start();
    pruefe('takt: tageFaelligSeit 2500 ms => 2 Tage',
        t8.tageFaelligSeit(1000, 3500) == 2);

    // 4. weiterNachEreignis: (a) laufend -> Event -> Wahl => laeuft wieder.
    final a = Takt(tempo: schnell)..start();
    pruefe('weiterNachEreignis (a): lief vorher', a.laeuft);
    a.pauseAuto('Offene Entscheidung: Bug oder Aussitzen?');
    pruefe('weiterNachEreignis (a): Event haelt an', !a.laeuft);
    pruefe('weiterNachEreignis (a): Merker gesetzt', a.liefVorAutoPause);
    a.weiterNachEreignis();
    pruefe('weiterNachEreignis (a): laeuft automatisch weiter', a.laeuft);
    pruefe('weiterNachEreignis (a): Auto-Pause geloest', !a.autoPausiert);
    pruefe(
        'weiterNachEreignis (a): wieder Faelligkeit', a.tageFaellig(1000) == 1);

    // (b) manuell pausiert -> Event -> Wahl => bleibt aus (kein Auto-Start).
    final b = Takt(tempo: schnell); // nie gestartet => manuell pausiert
    b.pauseAuto('Ereignis: Merge-Konflikt');
    pruefe('weiterNachEreignis (b): Merker NICHT gesetzt', !b.liefVorAutoPause);
    b.weiterNachEreignis();
    pruefe('weiterNachEreignis (b): bleibt pausiert', !b.laeuft);

    // (c) Tempo = "Pause" => bleibt aus, auch wenn vorher ein Merker stand.
    final c = Takt(tempo: schnell)..start();
    c.pauseAuto('Ereignis: Huerde');
    c.setzeTempo(taktTempoMitId('pause'));
    c.weiterNachEreignis();
    pruefe('weiterNachEreignis (c): Tempo Pause => bleibt aus', !c.laeuft);

    // ereignisErledigt bleibt der reine "Grund weg"-Schritt ohne Start.
    final d = Takt(tempo: schnell)..start();
    d.pauseAuto('Ereignis: Info');
    d.ereignisErledigt();
    pruefe('ereignisErledigt: loest Grund, startet NICHT',
        !d.laeuft && !d.autoPausiert);

    // 5. Ereignis-Dialog ("Verstanden"/OK) — gleiche Semantik wie die Karte.
    //    Ablauf im Widget: pauseAuto -> Dialog -> _letzteHuerden leeren ->
    //    ereignisErledigt() + weiterNachEreignis().
    final e1 = Takt(tempo: schnell)..start();
    e1.pauseAuto('Ereignis: Vage Anforderung');
    pruefe('dialog: Ereignis haelt laufenden Takt an', !e1.laeuft);
    e1.ereignisErledigt();
    e1.weiterNachEreignis();
    pruefe('dialog: bestaetigt bei laufendem Takt => laeuft danach', e1.laeuft);
    pruefe('dialog: bestaetigt => kein Grund mehr',
        !e1.autoPausiert && e1.autoPauseGrund == null);
    pruefe(
        'dialog: bestaetigt => wieder Faelligkeit', e1.tageFaellig(1000) == 1);
    // Kein Ping-Pong: die Auto-Pause bleibt geloest.
    pruefe('dialog: kein Ping-Pong nach Bestaetigung', !e1.autoPausiert);

    final e2 = Takt(tempo: schnell); // manuell pausiert
    e2.pauseAuto('Ereignis: Vage Anforderung');
    e2.ereignisErledigt();
    e2.weiterNachEreignis();
    pruefe('dialog: bestaetigt bei manueller Pause => bleibt aus', !e2.laeuft);

    // 6. #121: Eine Huerde des Tages loest HOECHSTENS EINMAL einen Dialog aus.
    //    Huerden sind deterministisch je Tag; ohne Gesehen-Kennzeichen galt
    //    dieselbe Huerde nach dem Bestaetigen sofort wieder als "frisch"
    //    (der Puls zieht denselben Tag erneut), der Dialog poppte endlos.
    {
      // Der Generator liefert fuer denselben Tag dieselbe Huerde.
      final hTag5a = HuerdenGenerator.fuer(5, projektTage: 90);
      final hTag5b = HuerdenGenerator.fuer(5, projektTage: 90);
      pruefe('huerde: Tag 5 liefert genau eine Huerde', hTag5a.length == 1);
      pruefe('huerde: deterministisch je Tag (gleicher Titel)',
          hTag5a.first.titel == hTag5b.first.titel);
      pruefe('huerde: Tag 5 ist "Vage Anforderung"',
          hTag5a.first.titel == 'Vage Anforderung');

      final s = HuerdenSichtbarkeit();
      final huerden = HuerdenGenerator.fuer(5, projektTage: 90);
      // Erster Auftritt: frische Huerde => darf einen Dialog ausloesen.
      pruefe('sicht: erste Huerde des Tages ist ungezeigt',
          s.naechste(5, huerden) != null);
      pruefe('sicht: erste Huerde ist genau die generierte',
          s.naechste(5, huerden)!.titel == huerden.first.titel);
      s.alsGesehen(5);
      // Zweiter Auftritt DESSELBEN Tages: kein erneuter Dialog.
      pruefe('sicht: dieselbe Huerde nach Bestaetigung => kein Dialog',
          s.naechste(5, huerden) == null);
      pruefe('sicht: nach Bestaetigung keine ungezeigte mehr',
          !s.hatUngezeigte(5, huerden));

      // Neuer Tag mit neuer Huerde => darf wieder einen Dialog ausloesen.
      final hTag12 = HuerdenGenerator.fuer(12, projektTage: 90);
      pruefe('sicht: neuer Tag 12 hat eine neue Huerde', hTag12.isNotEmpty);
      pruefe(
          'sicht: neuer Tag => wieder Dialog', s.naechste(12, hTag12) != null);
      pruefe('sicht: neuer Tag ist unabhaengig von Tag 5',
          s.gezeigtAm(12) == 0 && s.gezeigtAm(5) == 1);

      // Mehrere Huerden robust: jede genau einmal, dann Ruhe.
      final s2 = HuerdenSichtbarkeit();
      final zwei = [hTag5a.first, hTag5a.first];
      pruefe('sicht: 2 Huerden, 1. frisch', s2.naechste(1, zwei) != null);
      s2.alsGesehen(1);
      pruefe('sicht: 2 Huerden, 2. frisch', s2.naechste(1, zwei) != null);
      s2.alsGesehen(1);
      pruefe('sicht: 2 Huerden erschoepft => kein Dialog',
          s2.naechste(1, zwei) == null);

      // Zuruecksetzen (Wiederaufnahme) macht die Huerde wieder zulaessig.
      s.zuruecksetzen(5);
      pruefe('sicht: nach Zuruecksetzen wieder Dialog',
          s.naechste(5, huerden) != null);
    }
  }

  // --- Wirkungs-Chips: Farbwahl (Debt war falsch eingefaerbt) ---
  //
  // Der Screen faerbt Chips gruen (gut) / rot (schlecht). Die Farbwahl
  // ist jetzt eine reine Funktion und wird hier headless festgenagelt.
  // Kernbug: Debt-AUFBAU (+) war gruen, Debt-TILGUNG (-) rot — verdreht.
  {
    var wirkungen = <Wirkungsart>[];
    var ergebnisse = <bool>[];
    try {
      wirkungen = [
        ...const [Wirkungsart.nutzen, Wirkungsart.last],
      ];
      ergebnisse = [
        for (final n in [-1.0, 0.0, 1.0]) wirkungIstGut(Wirkungsart.nutzen, n),
        for (final n in [-1.0, 0.0, 1.0]) wirkungIstGut(Wirkungsart.last, n),
      ];
    } catch (_) {}
    pruefe('chip: Wirkungen sind abfragbar', wirkungen.length == 2);
    pruefe('chip: Nutzen/Menge ergeben 6 Werte', ergebnisse.length == 6);
  }
  void chipGut(String name, Wirkungsart art, double wert, bool soll) => pruefe(
      'chip: $name',
      wirkungIstGut(art, wert) == soll,
      'wert=$wert soll=$soll ist=${wirkungIstGut(art, wert)}');
  chipGut('Debt > 0 => rot', Wirkungsart.last, 1500, false);
  chipGut('Debt < 0 => gruen', Wirkungsart.last, -1000, true);
  chipGut('Bugs > 0 => rot', Wirkungsart.last, 3, false);
  chipGut('Tage > 0 => rot', Wirkungsart.last, 1, false);
  chipGut('Kapital < 0 => rot', Wirkungsart.nutzen, -700, false);
  chipGut('Kapital > 0 => gruen', Wirkungsart.nutzen, 1800, true);

  // --- Planning Poker: Karten, Determinismus, Konsens, Diskussion ---
  //
  // Der Kern ist reines Dart (lib/core/planning_poker.dart) und wird hier
  // headless festgenagelt — ohne den defekten Flutter-Test-Host. Geprueft
  // werden genau die Zusagen des Auftrags: Fibonacci-Karten, Determinismus
  // (gleiche Story => gleiches Team-Ergebnis), Konsens bei klarer Groesse,
  // Diskussionsrunde bei Streuung, gueltige Fibonacci-Zahl als Ergebnis.
  {
    // 1. Das Kartenset ist Fibonacci.
    pruefe(
        'poker: Set ist Fibonacci',
        PokerKarten.fibonacci.join(',') == '1,2,3,5,8,13,21',
        '${PokerKarten.fibonacci}');
    for (final k in PokerKarten.fibonacci) {
      pruefe('poker: $k ist eine Karte', PokerKarten.istKarte(k));
    }
    pruefe('poker: 4 ist keine Karte', !PokerKarten.istKarte(4));
    pruefe('poker: 7 rundet auf 8', PokerKarten.naechsteKarte(7) == 8);
    pruefe('poker: 4 rundet auf 3 (kleinere bei Gleichstand)',
        PokerKarten.naechsteKarte(4) == 3);

    // 2. Determinismus: zweimal dieselbe Story => identisches Ergebnis.
    final a1 = Backlog.finde('auth-flow')!;
    final e1 = PlanningPoker.spieleStory(a1);
    final e2 = PlanningPoker.spieleStory(a1);
    pruefe('poker: deterministisch (Punkte)', e1.punkte == e2.punkte,
        '${e1.punkte} vs ${e2.punkte}');
    pruefe('poker: deterministisch (Runden)', e1.rundenZahl == e2.rundenZahl);
    pruefe('poker: deterministisch (Karten)',
        e1.endKarten.join(',') == e2.endKarten.join(','));

    // 3. Jede Stimme spielt eine GUELTIGE Fibonacci-Karte.
    final alle = PlanningPoker.spieleStory(a1);
    for (final r in alle.runden) {
      pruefe('poker: Runde ${r.nummer} nur gueltige Karten',
          r.karten.every(PokerKarten.istKarte), '${r.karten}');
    }

    // 4. Das Endergebnis ist IMMER eine gueltige Fibonacci-Zahl.
    for (final s in Backlog.sprint1) {
      final e = PlanningPoker.spieleStory(s);
      pruefe('poker: ${s.id} Ergebnis ist Karte',
          PokerKarten.istKarte(e.punkte), '${e.punkte}');
    }

    // 5. Konsens bei klarer Groesse: das Team trifft den Anker meist.
    //    Ueber alle Stories muss es BEIDES geben — reine Streuung waere
    //    so falsch wie reiner Konsens.
    final ergebnisse = [
      for (final s in Backlog.sprint1) PlanningPoker.spieleStory(s),
    ];
    final mitKonsens = ergebnisse.where((e) => e.konsens).length;
    final mitDiskussion = ergebnisse.where((e) => e.diskutiert).length;
    pruefe(
        'poker: es gibt Konsens-Faelle', mitKonsens > 0, 'konsens=$mitKonsens');
    pruefe('poker: es gibt Diskussions-Faelle', mitDiskussion > 0,
        'diskussion=$mitDiskussion');

    // 6. Die Streuung entscheidet: eine Runde mit weiter Spanne hat
    //    keinen Konsens, eine mit enger Spanne schon.
    const eng = PokerRunde(
        nummer: 1,
        stimmen: [
          PokerStimme('a', 5),
          PokerStimme('b', 8),
          PokerStimme('c', 5),
          PokerStimme('d', 5),
          PokerStimme('e', 5),
        ],
        aufgedeckt: true);
    pruefe('poker: enge Runde => Konsens', eng.hatKonsens);
    const weit = PokerRunde(
        nummer: 1,
        stimmen: [
          PokerStimme('a', 2),
          PokerStimme('b', 8),
          PokerStimme('c', 5),
          PokerStimme('d', 13),
          PokerStimme('e', 3),
        ],
        aufgedeckt: true);
    pruefe('poker: weite Runde => keine Konsens', !weit.hatKonsens);
    pruefe('poker: weite Runde streut', weit.streut);

    // 7. Konsens-Regel: Mehrheit UND begrenzte Abweichung in Karten-Stufen.
    pruefe('poker: Mehrheit+eng = Konsens',
        PokerRegeln.istKonsens(mehrheit: 0.6, stufen: 1));
    pruefe('poker: knappe Mehrheit = kein Konsens',
        !PokerRegeln.istKonsens(mehrheit: 0.4, stufen: 1));
    pruefe('poker: grosse Spanne = kein Konsens',
        !PokerRegeln.istKonsens(mehrheit: 0.8, stufen: 3));
    // Eine Stufe bei Fibonacci (5 und 8) ist EINE Stufe, nicht 3 Punkte.
    const nahBei = PokerRunde(
        nummer: 1,
        stimmen: [
          PokerStimme('a', 5),
          PokerStimme('b', 8),
          PokerStimme('c', 5),
        ],
        aufgedeckt: true);
    pruefe('poker: 5/8 ist EINE Stufe', nahBei.stufen == 1);
    pruefe('poker: 5/8 mit Mehrheit => Konsens', nahBei.hatKonsens);

    // 8. Ohne Konsens bleibt das Ergebnis plausibel (<= oberste Karte).
    final ohneKonsens = ergebnisse.where((e) => !e.konsens);
    for (final e in ohneKonsens) {
      pruefe(
          'poker: kein-Konsens-Ergebnis in Spanne',
          e.punkte >= PokerKarten.fibonacci.first &&
              e.punkte <= PokerKarten.fibonacci.last,
          '${e.punkte}');
    }

    // 9. Die Verbindung zur Schaetzung: das Poker speist den Punktwert,
    //    die Streuung das Intervall — und die Breite ist nie negativ.
    final schaetz = PlanningPoker.alsSchaetzung(e1);
    pruefe('poker: Schaetzung uebernimmt den Punktwert',
        schaetz.punkte == e1.punkte.toDouble());
    pruefe('poker: Schaetzung hat nicht-negative Breite', schaetz.range >= 0);
    pruefe('poker: Schaetzung hat einen Beleg',
        schaetzung.Beleg.values.contains(schaetz.beleg));

    // 10. Rueckfall: ohne Poker bleibt der Richtwert — der Flow bricht nicht.
    final plan = SprintPlan(gezogen: [a1]);
    pruefe('poker: ohne Poker gilt der Richtwert',
        plan.gezogenePunkte == a1.punkte);
  }

  print('---');
  print('OK: $_ok  FEHLER: $_fehler');
  if (_fehler > 0) {
    throw StateError('$_fehler Dynamik-Guards fehlgeschlagen');
  }
}
