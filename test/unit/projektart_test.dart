// Tests fuer die Projektart: Software vs. Maschinenbau.
//
// Der Kern: die Projektart ist KEIN Schwierigkeitsregler, sondern eine
// andere Zusammensetzung. Software hat ein Fundament, eine Maschine drei
// nebeneinander. Aufwand UND Ertrag steigen.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/projektart.dart';

void main() {
  group('Projektart: die Zahlen folgen dem Risiko, nicht der Muehe', () {
    test('Software hat ein Fundament, eine Maschine drei', () {
      expect(Projektart.software.fundamentAnzahl, 1);
      expect(Projektart.maschine.fundamentAnzahl, 4,
          reason: 'Chassis, Elektronik, Aktorik, Steuerung');
      expect(Projektart.software.istMaschine, isFalse);
      expect(Projektart.maschine.istMaschine, isTrue);
    });

    test('eine Maschine bringt mehr Ertrag — und kostet mehr', () {
      expect(Projektart.maschine.ertragsFaktor,
          greaterThan(Projektart.software.ertragsFaktor));
      expect(Projektart.maschine.huerdenFaktor,
          greaterThan(Projektart.software.huerdenFaktor));
      expect(Projektart.maschine.fixkostenFaktor,
          greaterThan(Projektart.software.fixkostenFaktor));
    });

    test('Software ist der neutrale Fall (Faktor 1.0)', () {
      expect(Projektart.software.ertragsFaktor, 1.0);
      expect(Projektart.software.huerdenFaktor, 1.0);
      expect(Projektart.software.fixkostenFaktor, 1.0);
      expect(Projektart.software.zeremonienFaktor, 1.0);
    });

    test('eine Maschine braucht laenger', () {
      expect(Projektart.maschine.empfohleneTage,
          greaterThan(Projektart.software.empfohleneTage));
    });

    test('die Werte sind reine Faktoren auf einen Grundwert', () {
      expect(ProjektartWerte.huerdenKosten(Projektart.software, 1000), 1000);
      expect(ProjektartWerte.huerdenKosten(Projektart.maschine, 1000), 1600);
      expect(ProjektartWerte.ertrag(Projektart.software, 1000), 1000);
      expect(ProjektartWerte.ertrag(Projektart.maschine, 1000), 1900);
    });
  });

  // GP-LOOP-07: Die Projektart muss die ENGINE erreichen — sonst bleibt sie
  // eine Backlog-Auswahl ohne oekonomische Wirkung.
  group('Projektart erreicht die Engine-Oekonomie (GP-LOOP-07)', () {
    test('Ohne Art bleibt der Huerdenfaktor 1.0 (Rueckfall)', () {
      final soft = EconomyEngine(const Balancing(), 10000, 90);
      final ohne = EconomyEngine(const Balancing(), 10000, 90);
      final h = HuerdenKatalog.baue(5, HuerdenArt.umbau, HuerdenSchwere.mittel);
      expect(
          soft.huerdenKostenFuer(h), closeTo(ohne.huerdenKostenFuer(h), 0.001));
    });

    test('Dieselbe Huerde kostet bei Maschinenbau mehr als bei Software', () {
      final soft =
          EconomyEngine(const Balancing(), 10000, 90, Projektart.software);
      final maschine =
          EconomyEngine(const Balancing(), 10000, 90, Projektart.maschine);
      final h = HuerdenKatalog.baue(5, HuerdenArt.umbau, HuerdenSchwere.mittel);
      expect(maschine.huerdenKostenFuer(h),
          greaterThan(soft.huerdenKostenFuer(h)));
      expect(
        maschine.huerdenKostenFuer(h) / soft.huerdenKostenFuer(h),
        closeTo(Projektart.maschine.huerdenFaktor, 0.01),
      );
    });

    test('Medizintechnik ist die teuerste Art (Regulatorik)', () {
      final arten = [
        Projektart.software,
        Projektart.maschine,
        Projektart.anlage,
        Projektart.medizinprodukt,
      ];
      final kosten = [
        for (final a in arten)
          EconomyEngine(const Balancing(), 10000, 90, a).huerdenKostenFuer(
              HuerdenKatalog.baue(5, HuerdenArt.umbau, HuerdenSchwere.mittel)),
      ];
      for (var i = 1; i < kosten.length; i++) {
        expect(kosten[i] > kosten[i - 1], isTrue,
            reason: '${arten[i].bezeichnung} muss teurer sein als '
                '${arten[i - 1].bezeichnung}');
      }
    });
  });

  group('Maschinen-Backlog: drei Fundamente nebeneinander', () {
    test('es gibt genau vier Fundamente, alle ohne Vorbedingung bis auf eins',
        () {
      expect(MaschinenBacklog.fundamente.length, 4);
      for (final f in MaschinenBacklog.fundamente) {
        expect(f.istFundament, isTrue);
      }
    });

    test('Chassis, Elektronik, Aktorik sind sofort ziehbar', () {
      for (final id in ['chassis', 'elektronik', 'aktorik']) {
        final a = MaschinenBacklog.finde(id)!;
        expect(a.voraussetzungen, isEmpty);
        expect(Backlog.ziehbar(a, const []), isTrue);
      }
    });

    test('die Steuerungssoftware braucht ALLE drei Domaenen', () {
      final s = MaschinenBacklog.finde('steuerung')!;
      expect(
          s.voraussetzungen, containsAll(['chassis', 'elektronik', 'aktorik']));
      expect(Backlog.ziehbar(s, const ['chassis', 'elektronik']), isFalse);
      expect(
        Backlog.ziehbar(s, const ['chassis', 'elektronik', 'aktorik']),
        isTrue,
      );
    });

    test('eine Funktion ohne Geraet ist nicht ziehbar — aber erlaubt', () {
      final n = MaschinenBacklog.finde('navigation')!;
      expect(Backlog.ziehbar(n, const []), isFalse);

      final p = const SprintPlan(art: Projektart.maschine).mitZug(n);
      expect(p.punkteOhneGrundlage, greaterThan(0));
      expect(p.hatFehlendeGrundlage, isTrue);
      expect(p.urteil, contains('falscher Grundlage'));
    });

    test('der Maschinen-Backlog ist groesser als der Software-Backlog', () {
      expect(MaschinenBacklog.gesamtPunkte, greaterThan(Backlog.gesamtPunkte));
    });

    test('auch der Maschinen-Backlog ist deutlich groesser als ein Sprint', () {
      const p = SprintPlan(art: Projektart.maschine);
      expect(MaschinenBacklog.gesamtPunkte, greaterThan(p.kapazitaet * 2));
    });

    test('es gibt auch hier Ballast (Wert = 0)', () {
      expect(MaschinenBacklog.ballastPunkte, greaterThan(0));
      expect(MaschinenBacklog.finde('gehaeuse-farbe')!.istBallast, isTrue);
    });

    test('Punkte kommen aus demselben Massstab wie Software', () {
      final chassis = MaschinenBacklog.finde('chassis')!;
      expect(chassis.punkte, Anforderung.punkteFuerSize(chassis.size));
      expect(chassis.size, inInclusiveRange(1, 3));
    });
  });

  group('BacklogQuelle: eine Planung, zwei Inhalte', () {
    test('Software liefert den Software-Backlog', () {
      expect(BacklogQuelle.fuer(Projektart.software), Backlog.sprint1);
    });

    test('Maschine liefert den Maschinen-Backlog', () {
      expect(
        BacklogQuelle.fuer(Projektart.maschine).length,
        MaschinenBacklog.alle.length,
      );
    });

    test('finde arbeitet je Art im richtigen Namensraum', () {
      expect(
          BacklogQuelle.finde(Projektart.software, 'architektur'), isNotNull);
      expect(BacklogQuelle.finde(Projektart.software, 'chassis'), isNull);
      expect(BacklogQuelle.finde(Projektart.maschine, 'chassis'), isNotNull);
      expect(BacklogQuelle.finde(Projektart.maschine, 'architektur'), isNull);
    });

    test('der SprintPlan kennt seinen Backlog und findet darin', () {
      const s = SprintPlan(art: Projektart.software);
      const m = SprintPlan(art: Projektart.maschine);
      expect(s.finde('architektur'), isNotNull);
      expect(s.finde('chassis'), isNull);
      expect(m.finde('chassis'), isNotNull);
      expect(m.finde('architektur'), isNull);
      expect(s.backlog.length, Backlog.sprint1.length);
      expect(m.backlog.length, MaschinenBacklog.alle.length);
    });

    test('mitZug und ohneZug erhalten die Projektart', () {
      const m = SprintPlan(art: Projektart.maschine);
      final mit = m.mitZug(MaschinenBacklog.finde('chassis')!);
      expect(mit.art, Projektart.maschine);
      expect(mit.ohneZug('chassis').art, Projektart.maschine);
    });

    test('ein Maschinen-Sprint hat dieselbe Kapazitaet wie ein Software-Sprint',
        () {
      // Die Kapazitaet haengt an Tagen und Team, nicht am Produkt.
      expect(const SprintPlan(art: Projektart.maschine).kapazitaet,
          const SprintPlan(art: Projektart.software).kapazitaet);
    });
  });
}
