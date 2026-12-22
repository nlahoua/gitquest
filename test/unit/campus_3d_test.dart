import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/campus_katalog.dart';
import 'package:gitquest/core/campus_lagebild.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/investitionen.dart';
import 'package:gitquest/core/projektart.dart';

Firma _bauFirma(Projektart art, {double startKapital = 25000}) {
  final engine = EconomyEngine(const Balancing(), startKapital, 90, art);
  return Firma(
    'TestCorp ${art.name}',
    engine,
    dayOf90: 1,
    projektart: art,
  );
}

void main() {
  group('CampusKatalog & Alpha-WebP-Assets', () {
    test('Alle 4 Projektarten besitzen 7-8 Gewerke, gültige Anker und Pfade',
        () {
      final pfade = <String>{};
      for (final art in Projektart.values) {
        final gewerke = CampusKatalog.gewerkeFuer(art);
        expect(
          gewerke.length,
          inInclusiveRange(7, 8),
          reason: '${art.name}: erwartet 7–8 Gewerke',
        );

        final kategorien = gewerke.map((g) => g.kategorie).toSet();
        expect(kategorien, contains(GewerkKategorie.kern));
        expect(kategorien, contains(GewerkKategorie.rueckgrat));
        expect(kategorien, contains(GewerkKategorie.nachhaltigkeit));

        for (final g in gewerke) {
          expect(g.ankerU, inInclusiveRange(0.05, 0.95));
          expect(g.ankerV, inInclusiveRange(0.05, 0.95));
          expect(g.titel, isNotEmpty);
          expect(g.kurzname, isNotEmpty);
          expect(g.zielLabel, isNotEmpty);
        }

        final lieferPfade = CampusKatalog.lieferPfadeFuer(art);
        expect(lieferPfade, isNotEmpty);
        for (final p in lieferPfade) {
          expect(p.punkte.length, greaterThanOrEqualTo(2));
        }

        final assetPfad = CampusKatalog.assetPfadFuer(art);
        expect(pfade.add(assetPfad), isTrue,
            reason: 'Jede Branche benötigt ein eigenes Asset');
        final file = File(assetPfad);
        expect(file.existsSync(), isTrue, reason: '$assetPfad muss existieren');
        expect(
          file.lengthSync(),
          lessThanOrEqualTo(450 * 1024),
          reason: '$assetPfad darf maximal 450 KB groß sein',
        );
      }
    });
  });

  group('CampusLagebildRechner — Baustatus & Diegetik', () {
    test('Fundament-Status wechselt geplant -> imBau -> aktiv', () {
      final f = _bauFirma(Projektart.software);

      final sGeplant = CampusLagebildRechner.berechne(
        firma: f,
        tag: 1,
      ).gewerke.firstWhere((g) => g.gewerk.id == 'sw-architektur');
      expect(sGeplant.bauStatus, GewerkBauStatus.geplant);

      final sImBau = CampusLagebildRechner.berechne(
        firma: f,
        tag: 2,
        gezogeneStoryIds: {'architektur'},
        sprintKapazitaet: 20,
        sprintGezogenePunkte: 12,
      ).gewerke.firstWhere((g) => g.gewerk.id == 'sw-architektur');
      expect(sImBau.bauStatus, GewerkBauStatus.imBau);
      expect(sImBau.auslastungProzent, 60);

      final sAktiv = CampusLagebildRechner.berechne(
        firma: f,
        tag: 5,
        erledigteStoryIds: {'architektur'},
      ).gewerke.firstWhere((g) => g.gewerk.id == 'sw-architektur');
      expect(sAktiv.bauStatus, GewerkBauStatus.aktiv);
      expect(sAktiv.lieferPulsAktiv, isTrue);
    });

    test('Störungen & rote CI lösen diegetikWarnung aus', () {
      final f = _bauFirma(Projektart.software);
      f.engine.s.setzeFuerEngine(ciGreen: false, openBugs: 6);

      final snap = CampusLagebildRechner.berechne(firma: f, tag: 3);
      final cloud = snap.gewerke.firstWhere((g) => g.gewerk.id == 'sw-cloud');
      final support =
          snap.gewerke.firstWhere((g) => g.gewerk.id == 'sw-support');

      expect(cloud.bauStatus, GewerkBauStatus.gestoert);
      expect(cloud.diegetikWarnung, isTrue);
      expect(support.bauStatus, GewerkBauStatus.gestoert);
      expect(support.diegetikWarnung, isTrue);
      expect(snap.gestoerteAnzahl, greaterThanOrEqualTo(2));
    });

    test(
        'Medizinprodukt zeigt Audit-Readiness und Bestandsertrag nach Zulassung',
        () {
      final f = _bauFirma(Projektart.medizinprodukt);

      final vor = CampusLagebildRechner.berechne(
        firma: f,
        tag: 2,
      ).gewerke.firstWhere((g) => g.gewerk.id == 'md-zulassung');
      expect(vor.branchenKpis.last.wert, 'Nach Zulassung');

      final nach = CampusLagebildRechner.berechne(
        firma: f,
        tag: 15,
        erledigteStoryIds: {'zulassung'},
      ).gewerke.firstWhere((g) => g.gewerk.id == 'md-zulassung');
      expect(nach.branchenKpis.first.wert, 'Freigegeben');
      expect(nach.branchenKpis.last.wert, contains('/Mon.'));
    });
  });

  group('Stufe 3 — ESG-CapEx-Investition', () {
    test(
        'InvestitionsKatalog.fuer bleibt bei 4 Basis-Items, alleFuer ergänzt ESG',
        () {
      expect(InvestitionsKatalog.fuer(1).length, 4);
      for (final art in Projektart.values) {
        final alle = InvestitionsKatalog.alleFuer(1, art);
        expect(alle.length, 5);
        expect(alle.last.art, InvestitionsArt.nachhaltigkeit);
      }
    });

    test(
        'ESG-Ausbau bucht Aktivierung, senkt Fixkosten, hebt Ruf und sperrt Doppelkauf',
        () {
      final f = _bauFirma(Projektart.maschine, startKapital: 20000);
      final esg = InvestitionsKatalog.nachhaltigkeitFuer(3, f.projektart);
      final rufVorher = f.reputation;
      final nachlassVorher = f.engine.s.fixkostenNachlass;

      expect(f.engine.investiere(esg, investieren: true), isTrue);
      expect(
        f.engine.s.fixkostenNachlass,
        nachlassVorher + esg.wirkung.fixkostenNachlass,
      );
      expect(f.reputation, rufVorher + esg.wirkung.reputation);
      expect(
        f.buchungen.any((b) => b.art == LedgerArt.aktivierung),
        isTrue,
      );

      final snap = CampusLagebildRechner.berechne(firma: f, tag: 4);
      expect(snap.esgAktiv, isTrue);
      final esgGewerk = snap.gewerke.firstWhere((g) => g.gewerk.id == 'ma-esg');
      expect(esgGewerk.bauStatus, GewerkBauStatus.aktiv);
      expect(esgGewerk.esgBereitsAktiv, isTrue);

      // Doppelkauf am nächsten Tag ist über den Präfix-Check bereits aktiv
      final esgFolgeTag =
          InvestitionsKatalog.nachhaltigkeitFuer(4, f.projektart);
      expect(esgGewerk.esgInvestition?.id, isNotNull);
      expect(f.engine.investiere(esgFolgeTag, investieren: true), isTrue);
      // Zweite identische Buchung am selben Tag wird durch Engine-Guard blockiert
      expect(f.engine.investiere(esgFolgeTag, investieren: true), isFalse);
    });
  });
}
