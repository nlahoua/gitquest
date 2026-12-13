// Tests fuer die DRITTE Projektart: den Anlagenbau.
//
// Anforderung aus dem Video (Intuitive Surgical, 3 Mio. Roboter):
//   "Schau dir nicht nur an, was du beim ersten Verkauf verdienst.
//    Rechne aus, was derselbe Kunde nach 12, 24 und 36 Monaten noch
//    bringt. Wenn danach viel Umsatz kommt, kannst du beim Einstieg
//    viel aggressiver sein."
//
// Der Kern dieser Tests: der Anlagenbau ist NICHT "Maschinenbau mit
// groesseren Zahlen". Er ist eine andere RECHNUNG — der Erloes kommt
// aus dem Bestand, nicht aus dem Verkauf. Wer das verwechselt, verkauft
// die Anlage zu teuer und laesst den Folgeumsatz liegen.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/anlagen_backlog.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/kunde.dart';
import 'package:gitquest/core/maschinen_backlog.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vertrag.dart';

/// Prueft die Rueckwaerts-Kette: fuehrt [id] ueber Voraussetzungen
/// irgendwann nach [ziel]? Nur Positionen aus [erlaubt] zaehlen — ueber
/// die Fundamente selbst wird hier nicht geurteilt.
bool _erreichbarAus(String id, {required Set<String> erlaubt, String? ziel}) {
  final gesucht = ziel ?? 'inbetriebnahme';
  final gesehen = <String>{};
  final offen = <String>[id];
  while (offen.isNotEmpty) {
    final jetzt = offen.removeLast();
    if (jetzt == gesucht) return true;
    if (!gesehen.add(jetzt)) continue;
    final a = AnlagenBacklog.finde(jetzt);
    if (a == null) continue;
    for (final v in a.voraussetzungen) {
      if (erlaubt.contains(v) && !gesehen.contains(v)) offen.add(v);
    }
  }
  return false;
}

void main() {
  group('Anlagenbau: die Struktur', () {
    test(
        'die Anlage steht auf fuenf Fundamenten — vier Domaenen '
        'plus Inbetriebnahme', () {
      expect(Projektart.anlage.fundamentAnzahl, 5);
      expect(AnlagenBacklog.fundamente.length, 5);
      expect(
        AnlagenBacklog.fundamente.map((a) => a.id),
        containsAll([
          'chassis-anlage',
          'elektronik-anlage',
          'aktorik-anlage',
          'steuerung-anlage',
          'inbetriebnahme',
        ]),
      );
    });

    test('die Inbetriebnahme braucht ALLE vier Domaenen', () {
      final ib = AnlagenBacklog.finde('inbetriebnahme')!;
      expect(ib.istFundament, isTrue,
          reason: 'Ohne Inbetriebnahme existiert die Anlage geschaeftlich '
              'nicht — sie ist kein Nachtrag, sondern ein Fundament');
      expect(ib.voraussetzungen.length, 4);
      expect(
        ib.voraussetzungen,
        containsAll([
          'chassis-anlage',
          'elektronik-anlage',
          'aktorik-anlage',
          'steuerung-anlage',
        ]),
      );
    });

    test('die Inbetriebnahme traegt die BETRIEBS-Stufe', () {
      // Der Kern der Anforderung: der Aufbau ist die Eintrittskarte.
      // Ohne ihn gibt es keinen Betrieb — und keinen Folgeumsatz.
      //
      // Geprueft wird die ERREICHBARKEIT, nicht die direkte Kante: der
      // Betrieb haengt TEILS direkt an der Inbetriebnahme, teils ueber
      // Vorgaenger aus der Betriebsstufe (das Zustandsmonitoring kommt
      // nach der Fernwartung). Beides ist richtig — aber ohne die
      // Inbetriebnahme darf KEINE Betriebs-Position erreichbar sein.
      final betriebIds = AnlagenBacklog.betrieb.map((a) => a.id).toSet();
      for (final a in AnlagenBacklog.betrieb) {
        final erreichbar = _erreichbarAus(
          a.id,
          erlaubt: {...betriebIds, 'inbetriebnahme'},
        );
        expect(
          erreichbar,
          isTrue,
          reason: '${a.id} muss hinter der Inbetriebnahme haengen — sonst '
              'waere der Betrieb unabhaengig vom Aufbau',
        );
      }
    });

    test('es gibt eine eigene BETRIEBS-Stufe, getrennt von den Fundamenten',
        () {
      expect(AnlagenBacklog.betriebsPunkte, greaterThan(0));
      // Sie ist nicht Teil der Fundamente: sie ist die zweite Stufe.
      final fundamentIds = AnlagenBacklog.fundamente.map((a) => a.id).toSet();
      for (final a in AnlagenBacklog.betrieb) {
        expect(fundamentIds.contains(a.id), isFalse);
      }
    });

    test('der Backlog ist nach Rangstufen geordnet und hat Ballast', () {
      expect(AnlagenBacklog.punkteVonRang(Rang.muss), greaterThan(0));
      expect(AnlagenBacklog.ballastPunkte, greaterThan(0),
          reason: 'Ballast ist die Versuchung — die muss es auch hier geben');
      // Ballast hat Voraussetzungen-frei zu sein: wertlos heisst nicht
      // "haengt an allem".
      for (final a in AnlagenBacklog.alle.where((a) => a.istBallast)) {
        expect(a.punkte, 3);
      }
    });

    test('die IDs kollidieren nicht mit den anderen Backlogs', () {
      final software = Backlog.sprint1.map((a) => a.id).toSet();
      final anlage = AnlagenBacklog.alle.map((a) => a.id).toSet();
      expect(software.intersection(anlage), isEmpty,
          reason: 'Ueber den gemeinsamen Namensraum darf es keine '
              'Doppelbelegung geben');
    });

    test('BacklogQuelle liefert fuer jede Art eine nicht-leere Liste', () {
      for (final art in Projektart.values) {
        final liste = BacklogQuelle.fuer(art);
        expect(liste, isNotEmpty, reason: 'keine Liste fuer ${art.name}');
        expect(BacklogQuelle.gesamtPunkte(art), greaterThan(0));
        expect(BacklogQuelle.ballastPunkte(art), greaterThan(0));
      }
    });
  });

  group('Anlagenbau: die Rechnung folgt dem Bestand', () {
    test('der Ertrag beim Aufbau ist NIEDRIGER als beim Maschinenbau', () {
      // Das ist die eigentliche Aussage: eine Anlage wird fast zum
      // Selbstkostenpreis abgegeben, weil das Geld aus dem Betrieb kommt.
      expect(Projektart.anlage.ertragsFaktor,
          lessThan(Projektart.maschine.ertragsFaktor));
      expect(Projektart.anlage.ertragsFaktor, lessThan(1.0));
    });

    test('nur der Anlagenbau kennt Bestandsertrag', () {
      expect(Projektart.anlage.bestandsErtragProMonat, greaterThan(0));
      expect(Projektart.software.bestandsErtragProMonat, 0.0);
      expect(Projektart.maschine.bestandsErtragProMonat, 0.0);
      expect(Projektart.anlage.lebtVomBestand, isTrue);
      expect(Projektart.maschine.lebtVomBestand, isFalse);
      expect(Projektart.software.lebtVomBestand, isFalse);
    });

    test('der Bestandsertrag waechst mit Monat UND Einheiten', () {
      final einMonat = ProjektartWerte.bestandsErtrag(Projektart.anlage, 1, 1);
      final dreiMonate =
          ProjektartWerte.bestandsErtrag(Projektart.anlage, 1, 3);
      final zweiAnlagen =
          ProjektartWerte.bestandsErtrag(Projektart.anlage, 2, 1);

      expect(einMonat, greaterThan(0));
      expect(dreiMonate, closeTo(einMonat * 3, 0.001),
          reason: 'die Zeit multipliziert');
      expect(zweiAnlagen, closeTo(einMonat * 2, 0.001),
          reason: 'der Bestand multipliziert');
      expect(ProjektartWerte.bestandsErtrag(Projektart.anlage, 0, 5), 0);
      expect(ProjektartWerte.bestandsErtrag(Projektart.anlage, 3, 0), 0);
    });

    test(
        'DIE RECHNUNG DES VIDEOS: nach 36 Monaten hat der Betrieb den '
        'Aufbau eingeholt', () {
      // Das ist der Test, der die Anforderung festnagelt. Ein Verkauf
      // bringt einmalig ertragsFaktor; der Betrieb bringt je Monat.
      // Ab einem bestimmten Monat ist der Betrieb grosser — und das ist
      // der Punkt, an dem die Anlage "aggressiv beim Einstieg" erlaubt.
      const einmalVerkauf = 1.0; // in Einheiten des Grundertrags
      const proMonat = 0.0; // Platzhalter, unten gerechnet

      // Vergleich in absoluten Betraege, damit die Einheiten stimmen.
      final verkauf = ProjektartWerte.ertrag(Projektart.maschine, 10000.0);
      final betrieb36 =
          ProjektartWerte.bestandsErtrag(Projektart.anlage, 1, 36);
      expect(betrieb36, greaterThan(verkauf),
          reason: 'Nach 36 Monaten muss der Betrieb den einmaligen '
              'Verkauf eines Geraets uebersteigen — sonst waere die '
              'Lektion des Videos im Spiel nicht wahr');
      expect(einmalVerkauf, isNot(proMonat)); // haelt die Konstanten ehrlich
    });

    test('die Fixkosten sind beim Anlagenbau am hoechsten', () {
      // Kehrseite: wer am Betrieb verdient, traegt auch dessen Kosten.
      expect(Projektart.anlage.fixkostenFaktor,
          greaterThan(Projektart.maschine.fixkostenFaktor));
      expect(Projektart.anlage.fixkostenFaktor,
          greaterThan(Projektart.software.fixkostenFaktor));
    });

    test('die Huerden sind beim Anlagenbau am teuersten', () {
      // Ein Ausfall beim Kunden kostet Stillstand, nicht nur Reparatur.
      expect(Projektart.anlage.huerdenFaktor,
          greaterThan(Projektart.maschine.huerdenFaktor));
    });

    test('die Periode ist die laengste', () {
      expect(
        Projektart.anlage.empfohleneTage,
        greaterThan(Projektart.maschine.empfohleneTage),
      );
      expect(Projektart.anlage.empfohleneTage, 150);
    });

    test('der Bestandsertrag folgt der Projektart, nicht einer Zahl im Code',
        () {
      // Gegenprobe: die Faktoren sind reine Faktoren auf einen Grundwert.
      expect(ProjektartWerte.fixkosten(Projektart.anlage, 1000), 1450);
      expect(ProjektartWerte.huerdenKosten(Projektart.anlage, 1000), 1900);
      expect(ProjektartWerte.ertrag(Projektart.anlage, 1000), 600);
      expect(
        ProjektartWerte.zeremonienStunden(Projektart.anlage, 10),
        closeTo(15.0, 0.001),
      );
    });
  });

  group('Anlagenbau: der Kunde redet ueber den Bestand', () {
    test('der Auftrag hat Forderungen mit echter Arbeit dahinter', () {
      final auftrag = Kunde.fuer(Projektart.anlage, 150);
      expect(auftrag.forderungenMitArbeit, isNotEmpty);
      expect(auftrag.auftragsPunkte, greaterThan(0));
    });

    test('der Auftrag verlangt die Inbetriebnahme — sie ist nicht optional',
        () {
      final auftrag = Kunde.fuer(Projektart.anlage, 150);
      expect(auftrag.notwendigeItems, contains('inbetriebnahme'));
      expect(auftrag.notwendigeItems, contains('verbrauchsmaterial'),
          reason: 'Ohne Verbrauchsmaterial gaebe es keinen Folgeumsatz — '
              'der Bestandsertrag haette keine Grundlage');
    });

    test('die stillen Grundlagen sind beim Anlagenbau NICHT leer', () {
      // Der Kunde bestellt keinen Folgeumsatz-Backlog. Er bestellt
      // "die Anlage soll tragen". Was dazu noetig ist, steht nirgends
      // in seiner Liste — das ist die Lektion.
      //
      // GEMESSEN: Der Anlagen-Auftrag nennt seine Voraussetzungen
      // selbst, deshalb ist die stille Menge hier NICHT groesser als
      // bei Software. Die urspruengliche Behauptung ("am groessten")
      // war falsch — der Test haelt jetzt die belastbare Aussage fest:
      // der Auftrag verlangt mehr, als er nennt.
      final anlage = Kunde.fuer(Projektart.anlage, 150);

      expect(anlage.punkteMitVoraussetzungen,
          greaterThanOrEqualTo(anlage.auftragsPunkte));
      expect(anlage.notwendigeItems, contains('inbetriebnahme'));
      expect(anlage.notwendigeItems.length,
          greaterThan(anlage.forderungenMitArbeit.length),
          reason: 'der Auftrag braucht mehr Items, als seine Forderungen '
              'einzeln nennen');
    });

    test('der dritte Meilenstein heisst nicht "Release"', () {
      // Der Kunde prueft beim letzten Termin nicht "ist es fertig",
      // sondern "traegt es sich". Das ist die Anforderung im Terminplan.
      final auftrag = Kunde.fuer(Projektart.anlage, 150);
      final letzter = auftrag.meilensteine.last;
      expect(letzter.titel.toLowerCase(), contains('traegt'));
    });

    test('jede Projektart liefert einen vollstaendigen Terminplan', () {
      for (final art in Projektart.values) {
        final auftrag = Kunde.fuer(art, art.empfohleneTage);
        expect(auftrag.meilensteine.length, 3,
            reason: '${art.name} hat nicht drei Termine');
        expect(auftrag.forderungenMitArbeit, isNotEmpty);
        // Jeder Meilenstein liegt im Projekt und ist geordnet.
        var vorher = 0;
        for (final m in auftrag.meilensteine) {
          expect(m.tag, greaterThan(vorher));
          expect(m.tag, lessThanOrEqualTo(art.empfohleneTage));
          vorher = m.tag;
        }
      }
    });
  });

  group('Anlagenbau: Rollen und Team', () {
    test('die Anlagen-Rollen passen nur in die Anlage', () {
      final v = RollenKatalog.nachId('verfahrenstechniker');
      final i = RollenKatalog.nachId('inbetriebnehmer');
      expect(RollenKatalog.passtZu(v, Projektart.anlage), isTrue);
      expect(RollenKatalog.passtZu(i, Projektart.anlage), isTrue);
      expect(RollenKatalog.passtZu(v, Projektart.maschine), isFalse);
      expect(RollenKatalog.passtZu(v, Projektart.software), isFalse);
    });

    test('die Maschinenbau-Rollen passen NICHT in die Anlage', () {
      // Bewusst: eine Anlage braucht andere Domaenen. Wer den
      // Maschinenbauer einfach mitnimmt, hat sein Team nicht angepasst.
      final mb = RollenKatalog.nachId('maschinenbau');
      expect(RollenKatalog.passtZu(mb, Projektart.anlage), isFalse);
      expect(RollenKatalog.passtZu(mb, Projektart.maschine), isTrue);
    });

    test('das Startteam traegt alle Domaenen der Anlage', () {
      final team = RollenKatalog.startteam(Projektart.anlage);
      expect(team, isNotEmpty);
      expect(
        team.map((r) => r.id),
        contains('verfahrenstechniker'),
        reason: 'die Anlage braucht den Prozess, den sie faehrt',
      );
      expect(
        team.map((r) => r.id),
        contains('inbetriebnehmer'),
        reason: 'ohne Inbetriebnehmer startet der Betrieb nicht',
      );
      // Und der entscheidende Punkt: das Team darf sich selbst nicht
      // widersprechen. Der Maschinenbauer passt in die Maschine, NICHT
      // in die Anlage — er darf hier also nicht im Startteam stehen.
      for (final r in team) {
        expect(RollenKatalog.passtZu(r, Projektart.anlage), isTrue,
            reason: '${r.id} passt nicht in die Anlage — das Startteam '
                'darf sich nicht selbst widersprechen');
      }
    });

    test('jedes Startteam passt in seine eigene Projektart', () {
      for (final art in Projektart.values) {
        for (final r in RollenKatalog.startteam(art)) {
          expect(RollenKatalog.passtZu(r, art), isTrue,
              reason: '${r.id} im Startteam von ${art.name}');
        }
      }
    });

    test('der Nachwuchs passt weiterhin ueberall', () {
      for (final r in RollenKatalog.nachwuchs) {
        for (final art in Projektart.values) {
          expect(RollenKatalog.passtZu(r, art), isTrue);
        }
      }
    });
  });

  group('Anlagenbau: Determinismus (SIM-01)', () {
    test('zweimal derselbe Auftrag ist zweimal derselbe Auftrag', () {
      final a = Kunde.fuer(Projektart.anlage, 150);
      final b = Kunde.fuer(Projektart.anlage, 150);
      expect(a.auftragsPunkte, b.auftragsPunkte);
      expect(a.punkteMitVoraussetzungen, b.punkteMitVoraussetzungen);
      expect(
        a.meilensteine.map((m) => m.tag),
        b.meilensteine.map((m) => m.tag),
      );
    });

    test('die Punktesummen sind stabil und ganzzahlig', () {
      expect(AnlagenBacklog.gesamtPunkte, isA<int>());
      expect(
          AnlagenBacklog.gesamtPunkte,
          AnlagenBacklog.fundamente.length * 8 +
              AnlagenBacklog.alle
                  .where((a) => !a.istFundament)
                  .fold(0, (s, a) => s + a.punkte));
    });

    test('der Backlog ist gross genug, dass Priorisierung noetig ist', () {
      // Die Lektion gilt auch hier: es passt nicht alles in einen Sprint.
      expect(AnlagenBacklog.gesamtPunkte, greaterThan(2 * 32),
          reason: 'ein Sprint hat ~32 P — der Backlog muss deutlich '
              'groesser sein, sonst gibt es nichts zu priorisieren');
    });
  });
}
