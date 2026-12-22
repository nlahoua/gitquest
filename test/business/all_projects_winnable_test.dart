// Beweis-Suite: Alle 4 Projektarten (Software, Maschinenbau, Anlagenbau,
// Medizintechnik) sowie das Szenario "Wachstum" sind für einen planenden/geübten
// Spieler tatsächlich gewinnbar — sowohl im Schnellstart (Standard-Fixkostenblock)
// als auch mit dem empfohlenen Fach-Startteam aus RollenKatalog.startteam(art).
//
// Gegenprobe: Ein passiver Spieler gewinnt in keiner Projektart.
// Bilanz-Invariante: Aktiva == Passiva nach JEDEM Spieltag.
// Zulassungs-/Inbetriebnahme-Gate: Bestandsertrag ist 0 EUR vor Freigabe.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/firmenakte.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/situationen.dart';
import 'package:gitquest/core/sterne.dart';
import 'package:gitquest/core/szenario.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/spiel/demo_signale.dart';

int _seedAlsInt(String seed) {
  var h = 0;
  for (final c in seed.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h;
}

double _kapazitaet(List<Rolle> team, int projektTage) {
  if (team.isEmpty) return 0;
  var summe = 0.0;
  for (var t = 0; t < projektTage; t++) {
    for (final r in team) {
      summe += r.punkteProTag * (t < 8 ? 0.4 : 1.0);
    }
  }
  return summe / projektTage;
}

typedef _LaufErgebnis = ({
  SpielAusgang ausgang,
  bool insolvent,
  double kapital,
  double ergebnis,
  double qualitaet,
  int bugs,
  int entscheidungen,
  int sterne,
  bool imPlus,
  int tag,
  double bestandsErtragGesamt,
  double bestandsErtragVorGate,
  bool bilanzImmerAusgeglichen,
  bool gateErledigt,
});

_LaufErgebnis _simuliere({
  required Projektart art,
  required int projektTage,
  required double startKapital,
  double anzahlung = 8000,
  required List<Rolle> team,
  required bool aktiv,
  String seed = 'win-check',
}) {
  final engine =
      EconomyEngine(const Balancing(), startKapital, projektTage, art);
  final firma = Firma(
    'Test-${art.name}',
    engine,
    projektart: art,
    startKapital: startKapital,
    scrum: ScrumPlan.fuer(projektTage, sprintTage: 10),
  );
  engine.teamRollenFuerKi = team;
  final kapOverride = team.isEmpty ? null : _kapazitaet(team, projektTage);
  final zyklus = PlanungsZyklus.starten(
    firma.scrum,
    sprintTage: 10,
    art: art,
    kapazitaetProTagOverride: kapOverride,
  );
  final prog = Progression.fuerQuartal(
    projektTage,
    startKapital: startKapital,
  );
  final seedInt = _seedAlsInt(seed);
  var tag = 0;
  var entscheidungen = 0;
  var bilanzOk = true;
  var bestandsErtragGesamt = 0.0;
  var bestandsErtragVorGate = 0.0;
  final gateId = switch (art) {
    Projektart.anlage => 'inbetriebnahme',
    Projektart.medizinprodukt => 'zulassung',
    _ => '',
  };

  while (tag < firma.projektTage && !engine.s.insolvent) {
    tag++;
    if (tag == 1 && anzahlung > 0) {
      engine.abnahme(
        1,
        'Vertragsanzahlung',
        anzahlung,
        formel: 'Anzahlung bei Projektstart',
      );
    }
    for (final sig in demoTag(tag, projektTage: firma.projektTage)) {
      final ev = toEvent(sig);
      if (ev != null) engine.apply(ev);
    }
    for (final h in HuerdenGenerator.fuer(
      tag,
      projektTage: firma.projektTage,
      geplanteTage: firma.geplanteTage,
      seed: seed,
    )) {
      engine.wendeHuerdeAn(h);
      engine.verlaengereRelease(h);
    }
    firma.synchronisiereVerzug();
    zyklus.uebernimmKalender(firma.scrum);

    engine.closeDay(tag);
    engine.huerdenTagAbschluss();

    final revSprint = zyklus.sprintMitReviewtag(tag);
    if (revSprint != null && !zyklus.reviewGebucht(revSprint.nummer)) {
      final plan = zyklus.entwurf(revSprint.nummer);
      engine.bucheReviewErgebnis(tag, plan);
      final sprintBugs = [
        for (final e in firma.ereignisse)
          if (e.type == EventType.bugAged &&
              e.day >= revSprint.startTag &&
              e.day <= revSprint.endTag)
            e.title,
      ];
      final gate = engine.beurteileSprint(plan, sprintBugs: sprintBugs);
      final erledigtNachGate = <String>{
        ...zyklus.erledigt,
        for (final su in gate.storyUrteile)
          if (su.fertig) su.story.id,
      };
      engine.bucheSprintAbnahme(
        tag,
        revSprint.nummer,
        gate.fertigePunkte,
        erledigt: erledigtNachGate,
      );
      final ledgerVorher = engine.ledger.length;
      engine.bucheBestandsErtrag(
        tag,
        revSprint.nummer,
        sprintTage: firma.sprintLaenge,
        erledigt: erledigtNachGate,
      );
      for (var i = ledgerVorher; i < engine.ledger.length; i++) {
        final b = engine.ledger[i];
        if (b.cause.startsWith('Abnahme: Bestandsertrag')) {
          bestandsErtragGesamt += b.amount;
          if (gateId.isNotEmpty && !erledigtNachGate.contains(gateId)) {
            bestandsErtragVorGate += b.amount;
          }
        }
      }
      final imSprintGemeldet = [
        for (final e in firma.ereignisse)
          if (e.type == EventType.bugAged &&
              e.day >= revSprint.startTag &&
              e.day <= revSprint.endTag)
            e,
      ];
      engine.reviewSchliesstSprintBugs(tag, imSprintGemeldet);
      engine.eskaliereAlteBugs(tag, firma.sprintLaenge);
      zyklus.verbucheReviewErgebnis(revSprint.nummer, gate);
      for (final sp in firma.scrum.sprints) {
        if (sp.nummer != revSprint.nummer) {
          zyklus.aktualisiereBacklog(sp.nummer);
        }
      }
      zyklus.setzeUrteil(revSprint.nummer, gate);
      zyklus.markiereReviewGebucht(revSprint.nummer);
    }

    firma.synchronisiereVerzug();
    zyklus.uebernimmKalender(firma.scrum);

    final startSprint = zyklus.sprintMitStarttag(tag);
    if (startSprint != null && !zyklus.fertig(startSprint.nummer)) {
      if (!aktiv) {
        zyklus.markiereUebersprungen(startSprint.nummer);
      } else {
        final vorschlag = zyklus.entwurf(startSprint.nummer).vorschlag();
        zyklus.setzeEntwurf(startSprint.nummer, vorschlag);
        engine.buchePlanningAufwand(
          tag,
          startSprint.nummer,
          vorschlag.gezogenePunkte,
        );
        zyklus.markiereFertig(startSprint.nummer);
      }
    }

    if (startSprint != null && aktiv) {
      final situationen = SituationsKatalog.fuerSprint(
        sprint: startSprint.nummer,
        seed: seedInt,
        proSprint: 2,
      );
      for (final sit in situationen) {
        final e = Entscheidung(
          id: sit.id,
          tag: tag,
          art: EntscheidungsArt.merge,
          titel: sit.titel,
          kontext: sit.szene,
          optionen: [
            for (final o in sit.optionen)
              EntscheidungsOption(
                id: o.id,
                titel: o.titel,
                handel: o.handel,
                wirkung: o.wirkung,
                buchungCause: o.buchungCause,
                formel: o.formel,
              ),
          ],
        );
        final wahl = e.optionen
            .firstWhere(
              (o) => o.id.endsWith('-mitte'),
              orElse: () => e.optionen.first,
            )
            .id;
        if (engine.entscheide(e, wahl)) {
          entscheidungen++;
        }
      }
    }

    if (aktiv && tag % 6 == 0) {
      final offeneBugs = firma.ereignisse
          .where((e) => e.type == EventType.bugAged)
          .map((e) => e.title)
          .toList();
      engine.beantworteRaetsel(
        raetselId: 'win-raetsel-$tag',
        gewaehlt: 0,
        richtig: 0,
        bonus: engine.tagesPersonalkosten / 4,
        tag: tag,
        titel: offeneBugs.isNotEmpty ? offeneBugs.last : 'PR-$tag',
      );
    }

    final akte = Firmenakte.aus(
      buchungen: engine.ledger,
      kasse: engine.s.capital,
      ergebnis: engine.s.ergebnisAus(engine.ledger),
      startKapital: startKapital,
      schulden: engine.s.debt,
      punkte: engine.s.merged,
    );
    if (!akte.bilanzAusgeglichen) bilanzOk = false;
  }

  final report = AbschlussReport.aus(firma, gespielteTage: tag);
  final sterne = Sterne.ausReport(
    imPlus: report.imPlus,
    insolvent: engine.s.insolvent,
    ohneVerzug: report.verzugTage <= 0,
    qualitaet: report.endQualitaet,
  );
  return (
    ausgang: prog.ausgang(engine.s, tag),
    insolvent: engine.s.insolvent,
    kapital: engine.s.capital,
    ergebnis: engine.s.ergebnisAus(engine.ledger),
    qualitaet: engine.s.quality,
    bugs: engine.s.openBugs,
    entscheidungen: entscheidungen,
    sterne: sterne.anzahl,
    imPlus: report.imPlus,
    tag: tag,
    bestandsErtragGesamt: bestandsErtragGesamt,
    bestandsErtragVorGate: bestandsErtragVorGate,
    bilanzImmerAusgeglichen: bilanzOk,
    gateErledigt: gateId.isEmpty || zyklus.erledigt.contains(gateId),
  );
}

void main() {
  group('Alle 4 Projektarten sind gewinnbar (Bilanz immer ausgeglichen)', () {
    for (final art in Projektart.values) {
      test(
          '${art.bezeichnung} (${art.empfohleneTage}T, Schnellstart) ist gewinnbar',
          () {
        final r = _simuliere(
          art: art,
          projektTage: art.empfohleneTage,
          startKapital: art.empfohlenesStartKapital.toDouble(),
          team: const [],
          aktiv: true,
        );
        expect(r.bilanzImmerAusgeglichen, isTrue,
            reason: '${art.bezeichnung}: Bilanz muss täglich aufgehen.');
        expect(r.insolvent, isFalse,
            reason: '${art.bezeichnung}: Kapital=${r.kapital}');
        expect(r.ausgang, SpielAusgang.sieg,
            reason:
                '${art.bezeichnung}: K=${r.kapital.toStringAsFixed(0)} Q=${r.qualitaet.toStringAsFixed(1)} Bugs=${r.bugs} E=${r.entscheidungen}');
        expect(r.imPlus, isTrue);
        expect(r.sterne, greaterThanOrEqualTo(2));
        expect(r.bestandsErtragVorGate, 0.0,
            reason: 'Kein Bestandsertrag vor Inbetriebnahme/Zulassung.');
        if (art.lebtVomBestand && r.gateErledigt) {
          expect(r.bestandsErtragGesamt, greaterThan(0),
              reason:
                  '${art.bezeichnung}: Bestandsertrag muss nach Gate fließen.');
        }
      });

      test(
          '${art.bezeichnung} (${art.empfohleneTage}T, mit Fach-Startteam) ist gewinnbar',
          () {
        final r = _simuliere(
          art: art,
          projektTage: art.empfohleneTage,
          startKapital: art.empfohlenesStartKapital.toDouble(),
          team: RollenKatalog.startteam(art),
          aktiv: true,
        );
        expect(r.bilanzImmerAusgeglichen, isTrue,
            reason: '${art.bezeichnung} (Team): Bilanz muss täglich aufgehen.');
        expect(r.insolvent, isFalse,
            reason: '${art.bezeichnung} (Team): Kapital=${r.kapital}');
        expect(r.ausgang, SpielAusgang.sieg,
            reason:
                '${art.bezeichnung} (Team): K=${r.kapital.toStringAsFixed(0)} Q=${r.qualitaet.toStringAsFixed(1)} Bugs=${r.bugs} E=${r.entscheidungen}');
        expect(r.imPlus, isTrue);
        expect(r.sterne, greaterThanOrEqualTo(2));
        expect(r.bestandsErtragVorGate, 0.0);
        if (art.lebtVomBestand && r.gateErledigt) {
          expect(r.bestandsErtragGesamt, greaterThan(0));
        }
      });

      test('${art.bezeichnung}: passiver Spieler gewinnt NICHT', () {
        final r = _simuliere(
          art: art,
          projektTage: art.empfohleneTage,
          startKapital: art.empfohlenesStartKapital.toDouble(),
          team: const [],
          aktiv: false,
        );
        expect(r.bilanzImmerAusgeglichen, isTrue);
        expect(r.ausgang, isNot(SpielAusgang.sieg));
      });
    }

    test('Szenario Wachstum (Software 90T, 6.000 EUR Start) ist gewinnbar', () {
      final sz = SzenarioKatalog.nachId('wachstum')!;
      final r = _simuliere(
        art: sz.art,
        projektTage: sz.projektTage,
        startKapital: sz.startKapital,
        anzahlung: sz.anzahlung,
        team: const [],
        aktiv: true,
      );
      expect(r.bilanzImmerAusgeglichen, isTrue);
      expect(r.insolvent, isFalse);
      expect(r.ausgang, SpielAusgang.sieg,
          reason:
              'Wachstum: K=${r.kapital.toStringAsFixed(0)} Q=${r.qualitaet.toStringAsFixed(1)} Bugs=${r.bugs} E=${r.entscheidungen}');
      expect(r.sterne, greaterThanOrEqualTo(2));
    });
  });

  group('Explizites Bestandsertrag-Gate (Anlagenbau & Medizintechnik)', () {
    test('Anlagenbau bucht 0 EUR vor inbetriebnahme, danach positiv', () {
      final eng =
          EconomyEngine(const Balancing(), 40000, 150, Projektart.anlage);
      eng.bucheBestandsErtrag(
        20,
        2,
        sprintTage: 10,
        erledigt: const ['chassis-anlage', 'elektronik-anlage'],
      );
      expect(eng.ledger, isEmpty);

      eng.bucheBestandsErtrag(
        30,
        3,
        sprintTage: 10,
        erledigt: const ['inbetriebnahme', 'verbrauchsmaterial'],
      );
      expect(eng.ledger, hasLength(1));
      expect(eng.ledger.single.amount, closeTo(2 * 4200.0 * (10 / 30.0), 0.01));
    });

    test('Medizintechnik bucht 0 EUR vor zulassung, danach positiv', () {
      final eng = EconomyEngine(
        const Balancing(),
        60000,
        180,
        Projektart.medizinprodukt,
      );
      eng.bucheBestandsErtrag(
        30,
        3,
        sprintTage: 10,
        erledigt: const ['inbetriebnahme-medizin'],
      );
      expect(eng.ledger, isEmpty);

      eng.bucheBestandsErtrag(
        40,
        4,
        sprintTage: 10,
        erledigt: const ['inbetriebnahme-medizin', 'zulassung'],
      );
      expect(eng.ledger, hasLength(1));
      expect(eng.ledger.single.amount, closeTo(5200.0 * (10 / 30.0), 0.01));
    });
  });
}
