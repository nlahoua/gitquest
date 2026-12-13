// Tests fuer das Planning Poker — die Team-Schaetzung nach Azure-DevOps-
// Vorbild.
//
// Der Test prueft die ZUSAGEN des Kerns, nicht nur einzelne Zahlen:
//   * das Kartenset ist Fibonacci,
//   * das Team spielt deterministisch (SIM-01: gleiche Story => gleiche
//     Karten, kein Random, kein DateTime),
//   * bei klarer Groesse einigt sich das Team (Konsens),
//   * bei Streuung gibt es eine Diskussionsrunde, die enger wird,
//   * das Ergebnis ist IMMER eine gueltige Fibonacci-Zahl,
//   * das Poker-Ergebnis speist den bestehenden Schaetzung-Mechanismus
//     (Punktwert vom Poker, Unsicherheit aus der Streuung).
//
// Hinweis: Der Flutter-Test-Host ist in dieser Umgebung defekt
// (WebSocket-502). Der Kern ist deshalb zusaetzlich im headless-Guard
// (tool/dynamik_guard_check.dart) abgesichert, der per `dart run` laeuft.
// Diese Datei ist der regulaere Test fuer eine intakte Umgebung.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/planning_poker.dart';
import 'package:gitquest/core/schaetzung.dart';

void main() {
  group('Kartenset', () {
    test('ist die Fibonacci-Reihe', () {
      expect(PokerKarten.fibonacci, [1, 2, 3, 5, 8, 13, 21]);
    });

    test('jede Karte des Sets ist gueltig, 4/7 sind es nicht', () {
      for (final k in PokerKarten.fibonacci) {
        expect(PokerKarten.istKarte(k), isTrue);
      }
      expect(PokerKarten.istKarte(4), isFalse);
      expect(PokerKarten.istKarte(7), isFalse);
    });

    test('rundet auf die naechste Karte, bei Gleichstand die kleinere', () {
      expect(PokerKarten.naechsteKarte(7), 8);
      expect(PokerKarten.naechsteKarte(4), 3);
      expect(PokerKarten.naechsteKarte(1), 1);
      expect(PokerKarten.naechsteKarte(100), 21);
    });
  });

  group('Runde — Streuung und Konsens', () {
    test('eine enge Runde traegt einen Konsens', () {
      const r = PokerRunde(
          nummer: 1,
          stimmen: [
            PokerStimme('a', 5),
            PokerStimme('b', 8),
            PokerStimme('c', 5),
            PokerStimme('d', 5),
            PokerStimme('e', 5),
          ],
          aufgedeckt: true);
      expect(r.hatKonsens, isTrue);
      expect(r.konsensKarte, 5);
      expect(r.mehrheit, 0.8);
    });

    test('5 und 8 sind EINE Karten-Stufe, nicht acht Punkte', () {
      const r = PokerRunde(
          nummer: 1,
          stimmen: [
            PokerStimme('a', 5),
            PokerStimme('b', 8),
          ],
          aufgedeckt: true);
      expect(r.spannweite, 3); // Punkte
      expect(r.stufen, 1); // Karten
    });

    test('eine weite Runde streut und hat keinen Konsens', () {
      const r = PokerRunde(
          nummer: 1,
          stimmen: [
            PokerStimme('a', 2),
            PokerStimme('b', 13),
            PokerStimme('c', 5),
            PokerStimme('d', 8),
          ],
          aufgedeckt: true);
      expect(r.hatKonsens, isFalse);
      expect(r.streut, isTrue);
    });

    test('aufdecken setzt nur das Flag, nicht die Karten', () {
      const r = PokerRunde(nummer: 1, stimmen: [
        PokerStimme('a', 5),
        PokerStimme('b', 5),
      ]);
      expect(r.aufgedeckt, isFalse);
      final offen = r.aufdecken;
      expect(offen.aufgedeckt, isTrue);
      expect(offen.karten, r.karten);
    });
  });

  group('Konsens-Regel', () {
    test('Mehrheit plus Naehe ergibt Konsens', () {
      expect(PokerRegeln.istKonsens(mehrheit: 0.6, stufen: 1), isTrue);
      expect(PokerRegeln.istKonsens(mehrheit: 0.5, stufen: 1), isTrue);
    });

    test('ohne Mehrheit oder bei weiter Spanne kein Konsens', () {
      expect(PokerRegeln.istKonsens(mehrheit: 0.4, stufen: 1), isFalse);
      expect(PokerRegeln.istKonsens(mehrheit: 0.8, stufen: 2), isFalse);
    });
  });

  group('Determinismus (SIM-01)', () {
    test('dieselbe Story ergibt dasselbe Team-Ergebnis', () {
      final a = Backlog.finde('auth-flow')!;
      final e1 = PlanningPoker.spieleStory(a);
      final e2 = PlanningPoker.spieleStory(a);
      expect(e1.punkte, e2.punkte);
      expect(e1.rundenZahl, e2.rundenZahl);
      expect(e1.endKarten, e2.endKarten);
    });

    test('alle Stimmen spielen gueltige Fibonacci-Karten', () {
      final a = Backlog.finde('dashboard')!;
      final e = PlanningPoker.spieleStory(a);
      for (final r in e.runden) {
        expect(r.karten.every(PokerKarten.istKarte), isTrue,
            reason: 'Runde ${r.nummer}: ${r.karten}');
      }
    });

    test('das Ergebnis ist immer eine gueltige Fibonacci-Zahl', () {
      for (final s in Backlog.sprint1) {
        final e = PlanningPoker.spieleStory(s);
        expect(PokerKarten.istKarte(e.punkte), isTrue,
            reason: '${s.id} -> ${e.punkte}');
      }
    });
  });

  group('Der Ablauf — Konsens und Diskussion kommen beide vor', () {
    final ergebnisse = [
      for (final s in Backlog.sprint1) PlanningPoker.spieleStory(s),
    ];

    test('es gibt Konsens-Faelle', () {
      expect(ergebnisse.where((e) => e.konsens), isNotEmpty);
    });

    test('es gibt Diskussions-Faelle (mehr als eine Runde)', () {
      expect(ergebnisse.where((e) => e.diskutiert), isNotEmpty);
    });

    test('eine Diskussionsrunde ist nicht weiter als die erste', () {
      for (final e in ergebnisse.where((e) => e.diskutiert)) {
        expect(e.runden.last.stufen, lessThanOrEqualTo(e.runden.first.stufen),
            reason: '${e.story?.id}: die Folgerunde muss enger sein');
      }
    });

    test('am Ende steht immer eine gueltige Karte', () {
      for (final e in ergebnisse) {
        expect(PokerKarten.istKarte(e.punkte), isTrue);
      }
    });

    test('das Protokoll nennt Story und Ergebnis', () {
      final e = ergebnisse.first;
      expect(e.protokoll, contains(e.story!.titel));
      expect(e.protokoll, contains('${e.punkte} P'));
    });
  });

  group('Bruecke zur Schaetzung', () {
    test('der Punktwert kommt vom Poker, die Breite aus der Streuung', () {
      final a = Backlog.finde('auth-flow')!;
      final e = PlanningPoker.spieleStory(a);
      final s = PlanningPoker.alsSchaetzung(e);
      expect(s.punkte, e.punkte.toDouble());
      expect(s.range, greaterThanOrEqualTo(0));
      expect(s.hatGrundlage, e.beleg != Beleg.ohneGrundlage);
      expect(Beleg.values.contains(s.beleg), isTrue);
    });

    test('ohne Konsens bleibt der Wert plausibel (in der Karten-Spanne)', () {
      for (final s in Backlog.sprint1) {
        final e = PlanningPoker.spieleStory(s);
        if (!e.konsens) {
          expect(e.punkte, greaterThanOrEqualTo(PokerKarten.fibonacci.first));
          expect(e.punkte, lessThanOrEqualTo(PokerKarten.fibonacci.last));
        }
      }
    });
  });

  group('Rueckfall ohne Poker', () {
    test('ohne Poker-Ergebnis gilt der Richtwert aus der Diff-Groesse', () {
      final a = Backlog.finde('auth-flow')!;
      final plan = SprintPlan(gezogen: [a]);
      // Der Plan rechnet ohne Poker mit dem Richtwert — der bestehende
      // Flow bricht nicht.
      expect(plan.gezogenePunkte, a.punkte);
    });
  });
}
