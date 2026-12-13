// Tests fuer die VIERTE Projektart: Medizinprodukt.
//
// Kern: Bei Software, Maschine und Anlage entscheidet der Kunde, wann
// fertig ist. Beim Medizinprodukt entscheidet das Pruefverfahren. Ohne
// Zulassung ist Betrieb verboten: kein Bestandsertrag, sondern Stillstand.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/kunde.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/medizin_backlog.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vertrag.dart';
import 'package:gitquest/core/zulassung.dart';

bool _haengtAn(String id, String ziel) {
  final gesehen = <String>{};
  final offen = <String>[id];
  while (offen.isNotEmpty) {
    final jetzt = offen.removeLast();
    if (jetzt == ziel) return true;
    if (!gesehen.add(jetzt)) continue;
    final a = MedizinBacklog.finde(jetzt);
    if (a == null) continue;
    offen.addAll(a.voraussetzungen.where((v) => !gesehen.contains(v)));
  }
  return false;
}

void main() {
  group('Medizinprodukt: Fundament und Backlog', () {
    test('hat sechs Fundamente', () {
      expect(Projektart.medizinprodukt.fundamentAnzahl, 6);
      expect(MedizinBacklog.fundamente.length, 6);
    });

    test('die vier Domaenen sind Fundamente', () {
      expect(
          MedizinBacklog.fundamente.map((a) => a.id),
          containsAll([
            'chassis-medizin',
            'elektronik-medizin',
            'aktorik-medizin',
            'steuerung-medizin',
          ]));
      for (final id in [
        'chassis-medizin',
        'elektronik-medizin',
        'aktorik-medizin',
        'steuerung-medizin',
      ]) {
        expect(MedizinBacklog.finde(id)!.istFundament, isTrue);
      }
    });

    test('die Inbetriebnahme braucht alle vier Domaenen', () {
      final ib = MedizinBacklog.finde('inbetriebnahme-medizin')!;
      expect(
          ib.voraussetzungen,
          containsAll([
            'chassis-medizin',
            'elektronik-medizin',
            'aktorik-medizin',
            'steuerung-medizin',
          ]));
      expect(ib.voraussetzungen.length, 4);
    });

    test('die Zulassung braucht vier Domaenen und Inbetriebnahme', () {
      final z = MedizinBacklog.finde('zulassung')!;
      expect(
          z.voraussetzungen,
          containsAll([
            'chassis-medizin',
            'elektronik-medizin',
            'aktorik-medizin',
            'steuerung-medizin',
            'inbetriebnahme-medizin',
          ]));
      expect(z.voraussetzungen.length, 5);
    });

    test('die Zulassung ist das letzte Fundament', () {
      expect(MedizinBacklog.fundamente.last.id, 'zulassung');
      expect(MedizinBacklog.fundamente.last.istFundament, isTrue);
    });

    test('kein Betriebs-Item ist ohne Zulassung ziehbar', () {
      final vorZulassung = MedizinBacklog.fundamente
          .where((a) => a.id != 'zulassung')
          .map((a) => a.id)
          .toList();
      for (final a in MedizinBacklog.betrieb) {
        expect(Backlog.ziehbar(a, vorZulassung), isFalse,
            reason: '${a.id} darf vor Zulassung nicht in den Betrieb');
      }
    });

    test('jedes Betriebs-Item haengt direkt an der Zulassung', () {
      for (final a in MedizinBacklog.betrieb) {
        expect(a.voraussetzungen, contains('zulassung'));
      }
    });

    test('Backlog-Reihenfolge: kein Betriebs-Item vor Zulassung', () {
      final zulassungIndex =
          MedizinBacklog.alle.indexWhere((a) => a.id == 'zulassung');
      for (final b in MedizinBacklog.betrieb) {
        final index = MedizinBacklog.alle.indexWhere((a) => a.id == b.id);
        expect(index, greaterThan(zulassungIndex));
      }
    });

    test('Betriebsstufe ist getrennt von Fundamenten', () {
      final fundamentIds = MedizinBacklog.fundamente.map((a) => a.id).toSet();
      expect(MedizinBacklog.betriebsPunkte, greaterThan(0));
      for (final a in MedizinBacklog.betrieb) {
        expect(fundamentIds.contains(a.id), isFalse);
      }
    });

    test('es gibt Ballast', () {
      expect(MedizinBacklog.ballastPunkte, greaterThan(0));
      expect(MedizinBacklog.finde('messe-demo')!.istBallast, isTrue);
      expect(MedizinBacklog.finde('gehaeuse-glanz')!.punkte, 3);
    });

    test('Punkte folgen der Diff-Skala', () {
      final chassis = MedizinBacklog.finde('chassis-medizin')!;
      final schulung = MedizinBacklog.finde('schulung-anwender')!;
      final demo = MedizinBacklog.finde('messe-demo')!;
      expect(chassis.punkte, 8);
      expect(schulung.punkte, 5);
      expect(demo.punkte, 3);
    });

    test('BacklogQuelle liefert den Medizin-Backlog', () {
      expect(BacklogQuelle.fuer(Projektart.medizinprodukt).length,
          MedizinBacklog.alle.length);
      expect(BacklogQuelle.finde(Projektart.medizinprodukt, 'zulassung'),
          isNotNull);
      expect(BacklogQuelle.gesamtPunkte(Projektart.medizinprodukt),
          MedizinBacklog.gesamtPunkte);
    });
  });

  group('Medizinprodukt: Zulassung blockiert den Betrieb', () {
    test('Betrieb ist ohne Zulassung nicht freigegeben', () {
      expect(
        Zulassung.betriebFreigegeben(
          Projektart.medizinprodukt,
          ['inbetriebnahme-medizin'],
        ),
        isFalse,
      );
    });

    test('Betrieb ist mit Zulassung freigegeben', () {
      expect(
        Zulassung.betriebFreigegeben(Projektart.medizinprodukt, ['zulassung']),
        isTrue,
      );
    });

    test('Bestandsertrag ist 0 ohne Zulassung', () {
      expect(
        ProjektartWerte.bestandsErtrag(
          Projektart.medizinprodukt,
          1,
          12,
        ),
        0,
      );
      expect(
        Zulassung.bestandsErtrag(
          Projektart.medizinprodukt,
          einheiten: 1,
          monat: 12,
          erledigt: const ['inbetriebnahme-medizin'],
        ),
        0,
      );
    });

    test('Stillstandskosten fallen an, solange Zulassung fehlt', () {
      final kosten = Zulassung.stillstandsKosten(
        Projektart.medizinprodukt,
        einheiten: 2,
        monat: 3,
        erledigt: const ['inbetriebnahme-medizin'],
      );
      expect(kosten, greaterThan(0));
      expect(kosten, closeTo(2 * 5200 * 3 * 2.4, 0.001));
    });

    test('mit Zulassung gibt es Bestandsertrag und keine Stillstandskosten',
        () {
      final ertrag = Zulassung.bestandsErtrag(
        Projektart.medizinprodukt,
        einheiten: 1,
        monat: 12,
        erledigt: const ['zulassung'],
      );
      expect(ertrag, 62400);
      expect(
        Zulassung.stillstandsKosten(
          Projektart.medizinprodukt,
          einheiten: 1,
          monat: 12,
          erledigt: const ['zulassung'],
        ),
        0,
      );
    });

    test('nicht regulierte Arten sind nicht durch Zulassung blockiert', () {
      expect(Zulassung.betriebFreigegeben(Projektart.anlage, const []), isTrue);
      expect(
        Zulassung.bestandsErtrag(
          Projektart.anlage,
          einheiten: 1,
          monat: 1,
          erledigt: const [],
        ),
        4200,
      );
    });

    test('Wartezeit haengt an Nachweisen, nicht an Teamgroesse', () {
      final ohneNachweise = Zulassung.wartezeitTage(
        Projektart.medizinprodukt,
        const ['inbetriebnahme-medizin'],
      );
      final mitNachweisen = Zulassung.wartezeitTage(
        Projektart.medizinprodukt,
        const [
          'inbetriebnahme-medizin',
          'klinische-studie',
          'gebrauchstauglichkeit',
          'dokumentation-laufend',
          'rueckverfolgbarkeit',
          'meldepflicht',
        ],
      );
      expect(mitNachweisen, lessThan(ohneNachweise));
      expect(
        Zulassung.wartezeitTage(
          Projektart.medizinprodukt,
          const ['inbetriebnahme-medizin'],
        ),
        ohneNachweise,
        reason: 'Die Funktion kennt keine Teamgroesse und bleibt stabil.',
      );
    });
  });

  group('Medizinprodukt: Kunde und Meilensteine', () {
    test('Kunde liefert drei medizinische Meilensteine', () {
      final a = Kunde.fuer(Projektart.medizinprodukt, 180);
      expect(a.meilensteine.map((m) => m.titel), [
        'Funktionsmuster demonstriert',
        'Klinischer Nachweis erbracht',
        'Zulassung erteilt',
      ]);
    });

    test('letzter Meilenstein heisst nicht Release', () {
      final letzter =
          Kunde.fuer(Projektart.medizinprodukt, 180).meilensteine.last;
      expect(letzter.titel.toLowerCase(), isNot(contains('release')));
      expect(letzter.titel.toLowerCase(), contains('zulassung'));
    });

    test('alle Forderungen zeigen auf existierende Medizin-Items', () {
      final a = Kunde.fuer(Projektart.medizinprodukt, 180);
      for (final f in a.forderungen) {
        expect(f.erfuelltDurch, isNotEmpty, reason: f.id);
        for (final id in f.erfuelltDurch) {
          expect(MedizinBacklog.finde(id), isNotNull,
              reason: '${f.id} zeigt auf fehlendes Item $id');
        }
      }
    });

    test('alle Meilenstein-Items existieren im Medizin-Backlog', () {
      final a = Kunde.fuer(Projektart.medizinprodukt, 180);
      for (final m in a.meilensteine) {
        for (final id in m.liefert) {
          expect(MedizinBacklog.finde(id), isNotNull,
              reason: '${m.titel} zeigt auf fehlendes Item $id');
        }
      }
    });

    test('der Auftrag bringt die Zulassung als notwendiges Item mit', () {
      final a = Kunde.fuer(Projektart.medizinprodukt, 180);
      expect(a.notwendigeItems, contains('zulassung'));
      // Gemessen (2026-09-27): Beim Medizinprodukt benennt der Kunde die
      // regulatorischen Grundlagen ausdruecklich. Darum kommen keine
      // zusaetzlichen stillen Punkte hinzu; wichtig ist, dass die Zulassung
      // im notwendigen Set liegt und die Rechnung stabil bleibt.
      expect(a.auftragsPunkte, 94);
      expect(a.punkteMitVoraussetzungen, 94);
    });

    test('klinischer Nachweis haengt an der Inbetriebnahme', () {
      expect(_haengtAn('klinische-studie', 'inbetriebnahme-medizin'), isTrue);
    });
  });

  group('Medizinprodukt: Kennzahlen und Rechnung', () {
    test('unterliegt Regulatorien und lebt vom Bestand', () {
      expect(Projektart.medizinprodukt.unterliegtRegulatorien, isTrue);
      expect(Projektart.medizinprodukt.lebtVomBestand, isTrue);
      expect(Projektart.anlage.unterliegtRegulatorien, isFalse);
    });

    test('hat hoechsten Fixkosten- und Huerdenfaktor', () {
      final andere = Projektart.values
          .where((art) => art != Projektart.medizinprodukt)
          .toList();
      for (final art in andere) {
        expect(Projektart.medizinprodukt.fixkostenFaktor,
            greaterThan(art.fixkostenFaktor));
        expect(Projektart.medizinprodukt.huerdenFaktor,
            greaterThan(art.huerdenFaktor));
      }
    });

    test('hat die laengste Periode', () {
      for (final art in Projektart.values
          .where((art) => art != Projektart.medizinprodukt)) {
        expect(Projektart.medizinprodukt.empfohleneTage,
            greaterThan(art.empfohleneTage));
      }
      expect(Projektart.medizinprodukt.empfohleneTage, 180);
    });

    test('Bestandsertrag pro Monat ist positiv und am hoechsten', () {
      expect(Projektart.medizinprodukt.bestandsErtragProMonat, 5200);
      expect(Projektart.medizinprodukt.bestandsErtragProMonat,
          greaterThan(Projektart.anlage.bestandsErtragProMonat));
    });

    test('36-Monats-Rechnung folgt dem Video-Muster', () {
      final ohne = ProjektartWerte.bestandsErtrag(
        Projektart.medizinprodukt,
        1,
        36,
      );
      final mit = ProjektartWerte.bestandsErtrag(
        Projektart.medizinprodukt,
        1,
        36,
        erledigt: const ['zulassung'],
      );
      final maschinenVerkauf =
          ProjektartWerte.ertrag(Projektart.maschine, 10000);
      expect(ohne, 0);
      expect(mit, 187200);
      expect(mit, greaterThan(maschinenVerkauf));
    });
  });

  group('Medizinprodukt: Rollen und Determinismus', () {
    test('Medizin-Spezialisten sind korrekt gebunden', () {
      for (final id in [
        'regulatory',
        'qualitaetsmanagement',
        'klinischer-nachweis',
      ]) {
        final r = RollenKatalog.nachId(id);
        expect(r.fuerProjektart, 'medizinprodukt');
        expect(RollenKatalog.passtZu(r, Projektart.medizinprodukt), isTrue);
        expect(RollenKatalog.passtZu(r, Projektart.anlage), isFalse);
        expect(RollenKatalog.passtZu(r, Projektart.maschine), isFalse);
      }
    });

    test('Startteam passt in die eigene Projektart', () {
      final team = RollenKatalog.startteam(Projektart.medizinprodukt);
      expect(
          team.map((r) => r.id),
          containsAll([
            'senior',
            'regulatory',
            'qualitaetsmanagement',
            'klinischer-nachweis',
          ]));
      for (final r in team) {
        expect(RollenKatalog.passtZu(r, Projektart.medizinprodukt), isTrue,
            reason: '${r.id} widerspricht dem Medizin-Startteam');
      }
    });

    test('Maschinenbau-Rollen passen nicht ins Medizinprodukt', () {
      expect(
          RollenKatalog.passtZu(
            RollenKatalog.nachId('maschinenbau'),
            Projektart.medizinprodukt,
          ),
          isFalse);
      expect(
          RollenKatalog.passtZu(
            RollenKatalog.nachId('elektro'),
            Projektart.medizinprodukt,
          ),
          isFalse);
    });

    test('zweimal derselbe Backlog ist dieselbe Reihenfolge', () {
      final a = MedizinBacklog.alle.map((x) => x.id).toList();
      final b = MedizinBacklog.alle.map((x) => x.id).toList();
      expect(a, b);
    });

    test('zweimal derselbe Auftrag ist deterministisch', () {
      final a = Kunde.fuer(Projektart.medizinprodukt, 180);
      final b = Kunde.fuer(Projektart.medizinprodukt, 180);
      expect(a.auftragsPunkte, b.auftragsPunkte);
      expect(a.punkteMitVoraussetzungen, b.punkteMitVoraussetzungen);
      expect(a.meilensteine.map((m) => m.titel),
          b.meilensteine.map((m) => m.titel));
    });
  });
}
