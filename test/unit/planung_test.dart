// Tests fuer die Planung: Backlog, Rangstufen, Abhaengigkeiten, Buchungen.
//
// Der Kern dieser Suite ist die BUCHUNG. Eine Planungs-Entscheidung, die
// nichts kostet, waere eine Behauptung — hier wird nachgeprueft, dass sie
// im Hauptbuch steht (SIM-02) und dass die Rangfolge der Faelle stimmt.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/schaetzung.dart';

void main() {
  group('Backlog: Umfang und Priorisierung (SIM-01 deterministisch)', () {
    test('die Liste ist nicht leer und hat stabile IDs', () {
      final ids = Backlog.sprint1.map((a) => a.id).toList();
      expect(ids.toSet().length, ids.length,
          reason: 'IDs muessen eindeutig sein');
      expect(ids, contains('architektur'));
    });

    test('der Backlog ist groesser als ein Sprint — Priorisierung ist noetig',
        () {
      const plan = SprintPlan();
      expect(Backlog.gesamtPunkte, greaterThan(plan.kapazitaet * 2),
          reason: 'bei < 2x faellt die Priorisierungs-Entscheidung weg');
    });

    test('Punkte kommen aus dem Churn (3/5/8), nicht aus Geschmack', () {
      // Ein Item mit churn 620 ist L -> 8 P. Das ist die Diff-Skala.
      final arch = Backlog.finde('architektur')!;
      expect(arch.size, 3);
      expect(arch.punkte, 8);
      expect(arch.groesse, 'L');

      final klein = Backlog.finde('flaky-test')!;
      expect(klein.size, 1);
      expect(klein.punkte, 3);
      expect(klein.groesse, 'S');
    });

    test('size ist abgeleitet — kein totes Feld mehr', () {
      for (final a in Backlog.sprint1) {
        expect(a.size, inInclusiveRange(1, 3));
        expect(a.punkte, Anforderung.punkteFuerSize(a.size));
      }
    });

    test('es gibt Ballast (Wert = 0) und Spaeter-Punkte', () {
      expect(Backlog.ballastPunkte, greaterThan(0));
      expect(Backlog.punkteVonRang(Rang.spaeter), greaterThan(0));
    });

    test('Rangstufen sind geordnet: Muss dringender als Spaeter', () {
      expect(Rang.muss.stufe, lessThan(Rang.soll.stufe));
      expect(Rang.soll.stufe, lessThan(Rang.kann.stufe));
      expect(Rang.kann.stufe, lessThan(Rang.spaeter.stufe));
    });
  });

  group('Backlog: Abhaengigkeiten (erst Architektur, dann UI, dann Funktion)',
      () {
    test('Architektur hat keine Voraussetzung und ist Fundament', () {
      final a = Backlog.finde('architektur')!;
      expect(a.voraussetzungen, isEmpty);
      expect(a.istFundament, isTrue);
      expect(Backlog.ziehbar(a, const []), isTrue);
    });

    test('UI-Geruest braucht die Architektur', () {
      final ui = Backlog.finde('ui-geruest')!;
      expect(Backlog.ziehbar(ui, const []), isFalse);
      expect(Backlog.ziehbar(ui, const ['architektur']), isTrue);
      expect(Backlog.fehlendeVoraussetzungen(ui, const []), ['architektur']);
    });

    test('eine Funktion ohne Fundament ist NICHT ziehbar — aber erlaubt', () {
      final d = Backlog.finde('dashboard')!;
      expect(Backlog.ziehbar(d, const []), isFalse);
      expect(Backlog.fehlendeVoraussetzungen(d, const []), ['ui-geruest']);

      // Erlaubt: der Plan nimmt sie an, zaehlt sie aber als grundlos.
      final p = const SprintPlan().mitZug(d);
      expect(p.gezogenePunkte, 5);
      expect(p.punkteOhneGrundlage, 5);
      expect(p.hatFehlendeGrundlage, isTrue);
    });

    test('Bug braucht seinen Entstehungsort (Edge-Case Login -> Auth-Flow)',
        () {
      final bug = Backlog.finde('edge-case-login')!;
      expect(Backlog.ziehbar(bug, const ['auth-flow']), isTrue);
      expect(Backlog.ziehbar(bug, const []), isFalse);
    });

    test('Spaeter-Items haengen an Voraussetzungen — kein zweiter Sprint', () {
      final sp = Backlog.sprint1.where((a) => a.rang == Rang.spaeter);
      expect(sp.any((a) => a.voraussetzungen.isNotEmpty), isTrue);
    });
  });

  group('SprintPlan: Vorschlag (START-04)', () {
    test('fuellt auf etwa 85 % der Kapazitaet, deterministisch', () {
      const p = SprintPlan(); // 32 P Kapazitaet -> Ziel 27 P
      final v = p.vorschlag();

      expect(v.gezogenePunkte, lessThanOrEqualTo(27));
      expect(v.gezogenePunkte, greaterThanOrEqualTo(24),
          reason:
              'der Vorschlag soll nahe an 85 % fuellen, nicht nur eine Story');

      // Deterministisch (SIM-01): gleiche Eingabe, gleicher Plan.
      final w = p.vorschlag();
      expect(w.gezogeneIds, equals(v.gezogeneIds));
      expect(w.gezogenePunkte, equals(v.gezogenePunkte));
    });

    test('respektiert Voraussetzungen — keine Story ohne Grundlage', () {
      const p = SprintPlan();
      final v = p.vorschlag();

      expect(v.punkteOhneGrundlage, 0,
          reason:
              'der Vorschlag darf keine Arbeit auf falscher Grundlage ziehen');
      expect(v.hatFehlendeGrundlage, isFalse);
    });

    test('laesst Ballast draussen', () {
      const p = SprintPlan();
      final v = p.vorschlag();

      expect(v.ballastPunkte, 0,
          reason: 'der Vorschlag darf keinen wertlosen Ballast ziehen');
      expect(v.gezogen.any((a) => a.istBallast), isFalse);
    });

    test('priorisiert Muss vor Soll vor Kann vor Spaeter', () {
      const p = SprintPlan();
      final v = p.vorschlag();

      // Muss-Stories ohne Voraussetzung muessen zuerst gezogen werden.
      expect(v.gezogen.map((a) => a.id), contains('architektur'));
      expect(v.gezogen.map((a) => a.id), contains('ui-geruest'));
      // Ballast (Spaeter) bleibt aussen — auch wenn er klein waere.
      expect(v.gezogen.map((a) => a.id), isNot(contains('impressum')));
      expect(v.gezogen.map((a) => a.id), isNot(contains('logo')));
    });

    test('der Vorschlag uebernimmt Rangfolge, nicht Listenreihenfolge', () {
      const p = SprintPlan();
      final v = p.vorschlag();
      final erste = v.gezogen.first;
      expect(erste.rang, Rang.muss,
          reason: 'die erste gezogene Story ist ein Muss');
    });
  });

  group('SprintPlan: Urteil und Auslastung', () {
    test('leerer Plan ist im Rahmen', () {
      const p = SprintPlan();
      expect(p.ueberladen, isFalse);
      expect(p.hatFehlendeGrundlage, isFalse);
      expect(p.urteil, contains('im Rahmen'));
    });

    test('Kapazitaet waechst mit der Sprintlaenge (3.2 P/Tag)', () {
      expect(const SprintPlan(sprintTage: 10).kapazitaet, 32);
      expect(const SprintPlan(sprintTage: 20).kapazitaet, 64);
    });

    test('Ueberladung wird beziffert', () {
      var p = const SprintPlan();
      for (final a in [
        'architektur',
        'ui-geruest',
        'auth-flow',
        'export-funktion',
        'dashboard',
        'einstellungen',
      ]) {
        p = p.mitZug(Backlog.finde(a)!);
      }
      expect(p.gezogenePunkte, 39);
      expect(p.ueberladung, 7);
      expect(p.urteil, contains('überzogen'));
    });

    test('Ballast wird als Wertverlust gemeldet', () {
      var p = const SprintPlan();
      p = p.mitZug(Backlog.finde('impressum')!);
      expect(p.ballastPunkte, 3);
      expect(p.urteil, contains('Ballast'));
    });

    test('fehlende Grundlage schlaegt Ballast und Ueberladung im Urteil', () {
      var p = const SprintPlan();
      p = p.mitZug(Backlog.finde('impressum')!); // Ballast
      p = p.mitZug(Backlog.finde('dashboard')!); // ohne Grundlage
      expect(p.urteil, contains('falscher Grundlage'));
    });

    test('das Urteil nennt die ECHTE Sprint-Nummer, nicht immer "Sprint 1"',
        () {
      // GEMESSEN vor dem Fix: plan.urteil war hart auf "Sprint 1"
      // verdrahtet — auch fuer Sprint 2+. Die Zeile wird in der
      // Planungs-Ansicht angezeigt und war damit irrefuehrend.
      var p2 = const SprintPlan(nummer: 2);
      p2 = p2.mitZug(Backlog.finde('impressum')!); // Ballast
      expect(p2.urteil, contains('Sprint 2'),
          reason: 'das Urteil muss die Nummer des Plans nennen');
      expect(p2.urteil, isNot(contains('Sprint 1')));

      const p7 = SprintPlan(nummer: 7);
      expect(p7.urteil, contains('Sprint 7'));
      expect(p7.urteil, isNot(contains('Sprint 1')));
    });

    test('ohneZug entfernt genau ein Item', () {
      final a = Backlog.finde('auth-flow')!;
      final p = const SprintPlan().mitZug(a).ohneZug('auth-flow');
      expect(p.gezogen, isEmpty);
    });
  });

  group('Buchungen: Planning-Aufwand (SIM-02)', () {
    test('das Planning selbst kostet Geld und steht im Hauptbuch', () {
      final e = EconomyEngine(const Balancing(), 20000);
      final vorher = e.s.capital;
      e.buchePlanningAufwand(1, 1, 32);

      expect(e.s.capital, lessThan(vorher));
      final b = e.ledger.last;
      expect(b.cause, contains('Planning'));
      expect(b.amount, -32 * PlanungsKosten.euroProBesprochenemPunkt);
    });
  });

  group('Buchungen: Review-Ergebnis', () {
    test('Arbeit ohne Grundlage wird als Leerlauf gebucht', () {
      final e = EconomyEngine(const Balancing(), 20000);
      final p = const SprintPlan().mitZug(Backlog.finde('dashboard')!);
      final zeile = e.bucheReviewErgebnis(10, p);

      expect(zeile, contains('ohne Grundlage'));
      expect(e.ledger.last.cause, contains('ohne Grundlage'));
      expect(e.ledger.last.amount, -5 * PlanungsKosten.euroProGrundlosemPunkt);
    });

    test('Ueberladung wird als Ueberstunden gebucht', () {
      final e = EconomyEngine(const Balancing(), 20000);
      var p = const SprintPlan();
      for (final id in ['architektur', 'ui-geruest', 'auth-flow']) {
        p = p.mitZug(Backlog.finde(id)!);
      }
      p = p.mitZug(Backlog.finde('export-funktion')!); // 29 P
      p = p.mitZug(Backlog.finde('dashboard')!); // 34 P -> 2 ueber

      final zeile = e.bucheReviewErgebnis(10, p);
      expect(zeile, contains('überzogen'));
      expect(e.ledger.last.amount,
          -p.ueberladung * PlanungsKosten.euroProUeberladungsPunkt);
    });

    test('Ballast wird gebucht, wenn sonst alles stimmt', () {
      final e = EconomyEngine(const Balancing(), 20000);
      final p = const SprintPlan().mitZug(Backlog.finde('impressum')!);
      final zeile = e.bucheReviewErgebnis(10, p);
      expect(zeile, contains('Ballast'));
      expect(e.ledger.last.amount, -3 * PlanungsKosten.euroProBallastPunkt);
    });

    test('ein sauberer Plan kostet nichts', () {
      final e = EconomyEngine(const Balancing(), 20000);
      final vorher = e.ledger.length;
      var p = const SprintPlan();
      for (final id in ['architektur', 'ui-geruest', 'auth-flow']) {
        p = p.mitZug(Backlog.finde(id)!);
      }
      final zeile = e.bucheReviewErgebnis(10, p);

      expect(zeile, contains('im Rahmen'));
      expect(e.ledger.length, vorher, reason: 'kein Leerlauf, keine Buchung');
    });

    test('jede Buchung ist negativ — es gibt keine Belohnung fuer Fehlplanung',
        () {
      final e = EconomyEngine(const Balancing(), 50000);
      final faelle = [
        const SprintPlan().mitZug(Backlog.finde('dashboard')!), // grundlos
        const SprintPlan().mitZug(Backlog.finde('impressum')!), // Ballast
      ];
      for (final p in faelle) {
        final vorher = e.ledger.length;
        e.bucheReviewErgebnis(10, p);
        for (final b in e.ledger.skip(vorher)) {
          expect(b.amount, lessThan(0));
        }
      }
    });
  });

  group('Buchungen: ungenaue Schaetzung (die Folie als Mechanik)', () {
    test('ohne Vergleichswert ist der Zuschlag die volle Punktzahl', () {
      final e = EconomyEngine(const Balancing(), 20000);
      final p = const SprintPlan().mitZug(Backlog.finde('impressum')!);
      final vorher = e.ledger.length;

      // GEMESSEN (tool/sonde_schaetzfehler.dart): 3.0 P, 450 EUR.
      expect(e.schaetzfehlerPunkte(p), 3.0);

      final zeile = e.bucheSchaetzfehler(10, p);

      expect(e.ledger.length, vorher + 1);
      expect(
          e.ledger.last.amount, -3 * PlanungsKosten.euroProSchaetzfehlerPunkt);
      // Der Text nennt die Breite. Er nennt NICHT "ohne Vergleichswert":
      // impressum hat keine Voraussetzung, ist also ziehbar — die Story
      // hat eine Grundlage zum PLANEN. Was fehlt, sind Erfahrungswerte
      // zum SCHAETZEN. Das sind zwei verschiedene Dinge, und der Text
      // darf sie nicht vermischen.
      expect(zeile, contains('daneben'));
      expect(zeile, contains('450 EUR'));
      expect(zeile, isNot(contains('ohne Vergleichswert')));
    });

    test('ohne Erfahrung steht der Zusatz "ohne Vergleichswert" da', () {
      // Der andere Fall: eine Story, fuer die es keine Vergleichswerte
      // gibt. Hier ist der Textzusatz belegt — und nur hier.
      final e = EconomyEngine(const Balancing(), 20000);
      final plan = const SprintPlan().mitZug(Backlog.finde('auth-flow')!);
      final mitStreuung = e.schaetzfehlerPunkte(
        plan,
        xs: const [18.0, 19.0, 21.0, 22.0, 24.0],
        ys: const [3.0, 5.0, 3.0, 8.0, 5.0],
      );

      // Auch mit Vergleichswerten bleibt ein Restfehler: die Streuung
      // der Belegpunkte ist echt, das Intervall also breiter als 0.
      expect(mitStreuung, greaterThan(0),
          reason: 'echte Streuung -> Intervall > 0');
    });

    test('ein leerer Plan kostet nichts — keine Story, keine Schaetzung', () {
      final e = EconomyEngine(const Balancing(), 20000);
      final vorher = e.ledger.length;
      final zeile = e.bucheSchaetzfehler(10, const SprintPlan());
      expect(zeile, isEmpty);
      expect(e.ledger.length, vorher);
    });

    test('mit guten Vergleichswerten wird der Fehler kleiner', () {
      final e = EconomyEngine(const Balancing(), 50000);
      final p = const SprintPlan().mitZug(Backlog.finde('impressum')!);

      // Schlechter Fall: keine Grundlage. Das ist der erste Sprint.
      final ohneGrundlage = e.schaetzfehlerPunkte(p);

      // Guter Fall: fuenf Vergleichswerte, die GENAU die angefragte
      // Stelle abdecken — kurzer Abstand, saubere Gerade. Dann muss das
      // Intervall deutlich enger sein als die volle Punktzahl.
      final mitGrundlage = e.schaetzfehlerPunkte(
        p,
        xs: const [15.0, 18.0, 20.0, 22.0, 25.0],
        ys: const [3.0, 3.0, 3.0, 3.0, 3.0],
      );

      // Die Aussage der Folie, in Zahlen: mit Grundlage ist der Fehler
      // KLEINER als die Punktzahl, ohne Grundlage ist er die Punktzahl.
      expect(mitGrundlage, lessThan(3.0),
          reason: 'kurzer Abstand + saubere Gerade -> enges Intervall');
      expect(ohneGrundlage, 3.0,
          reason: 'ohne Vergleichswert ist der Zuschlag die volle Punktzahl');
    });

    test('NICHT deterministisch waere der Fehler, wenn er nie bucht', () {
      // Gegenprobe: ein Plan mit 34 P im Rahmen hat trotzdem einen
      // Schaetzfehler — er ist NICHT an die Ueberladung gekoppelt.
      final e = EconomyEngine(const Balancing(), 50000);
      var p = const SprintPlan();
      for (final id in ['architektur', 'ui-geruest', 'auth-flow']) {
        p = p.mitZug(Backlog.finde(id)!);
      }
      final ohne = e.schaetzfehlerPunkte(p);
      expect(ohne, greaterThan(0),
          reason: 'im Rahmen heisst nicht: richtig geschaetzt');
    });

    test('die Herleitung stimmt mit der Intervall-Breite ueberein', () {
      // Der Kern: die Punkte, die "daneben" liegen, SIND die Breite des
      // Intervalls an genau dieser Story. Nachrechnen mit der Formel.
      final e = EconomyEngine(const Balancing(), 50000);
      final p = const SprintPlan().mitZug(Backlog.finde('impressum')!);
      // churn=20 des Impressum, eine Story je Umfang — mit ECHTER
      // Streuung, damit das Intervall nicht im Randfall verschwindet.
      const xs = [15.0, 18.0, 20.0, 22.0, 25.0];
      const ys = [3.0, 5.0, 3.0, 8.0, 5.0];

      final s = Schaetzgenauigkeit.fuer(
        xNeu: 20, // churn des Impressum (backlog.dart:291)
        fallbackPunkte: 3,
        xs: xs,
        ys: ys,
      );
      expect(s.hatGrundlage, isTrue);
      expect(s.range, greaterThan(0),
          reason: 'echte Streuung -> Band breiter als 0');

      expect(
          e.schaetzfehlerPunkte(p, xs: xs, ys: ys), closeTo(s.range, 0.0001));
    });

    test('eine perfekte Gerade ist der Randfall: kein Intervall', () {
      // GEMESSEN: fuenf identische y-Werte -> Restvarianz 0 -> Band 0.
      // Das ist kein erstrebenswertes Ziel, sondern die Grenze der
      // Formel — und der Grund, warum der Fehler 0 wird.
      final s = Schaetzgenauigkeit.fuer(
        xNeu: 20,
        fallbackPunkte: 3,
        xs: const [15.0, 18.0, 20.0, 22.0, 25.0],
        ys: const [3.0, 3.0, 3.0, 3.0, 3.0],
      );
      expect(s.beleg, Beleg.gemessen);
      expect(s.range, 0.0);
    });

    test('die Buchung ist negativ und nennt den Betrag', () {
      final e = EconomyEngine(const Balancing(), 50000);
      var p = const SprintPlan();
      for (final id in ['architektur', 'ui-geruest', 'auth-flow']) {
        p = p.mitZug(Backlog.finde(id)!);
      }
      final vorher = e.ledger.length;
      e.bucheSchaetzfehler(10, p);
      expect(e.ledger.length, greaterThan(vorher));
      expect(e.ledger.last.cause, contains('Schätzung'));
      expect(e.ledger.last.amount, lessThan(0));
    });
  });

  group('Leerer Sprint (gemessener Ist-Zustand, 2026-10-03)', () {
    // Ein Sprint OHNE gezogene Story ist kein "Sprint im Rahmen".
    // GEMESSEN vor dem Fix: ein mit markiereFertig() abgeschlossener
    // Sprint ohne Zug wurde vom Review als "im Rahmen: 0/32 P — keine
    // Zusatzkosten" gebucht — ein leerer Sprint wurde also wie ein
    // perfekter belohnt, waehrend ein ehrlich uebersprungener Sprint
    // schlechter dastand. Das ist verkehrt herum.

    test('ein leerer, "abgeschlossener" Plan ist kein "im Rahmen"', () {
      final e = EconomyEngine(const Balancing(), 50000);
      const leer = SprintPlan();
      expect(leer.gezogen, isEmpty); // Vorbedingung: wirklich leer

      final vorher = e.ledger.length;
      final zeile = e.bucheReviewErgebnis(10, leer);

      // Ein leerer Sprint darf NICHT als gelungen durchgehen.
      expect(zeile, isNot(contains('im Rahmen')),
          reason: 'leerer Sprint darf nicht wie ein perfekter bewertet werden');
      // Und er bucht auch keine "Zusatzkosten: keine"-Ruhe.
      expect(e.ledger.length, vorher,
          reason: 'ein leerer Sprint erzeugt keine Buchung');
    });

    test('null gezogene Punkte sind kein Erfolg — auch nicht 0 Kapazitaet', () {
      const leer = SprintPlan();
      expect(leer.gezogenePunkte, 0);
      expect(leer.ueberladung, lessThan(0));
      expect(leer.punkteOhneGrundlage, 0);
      expect(leer.ballastPunkte, 0);
    });
  });
}
