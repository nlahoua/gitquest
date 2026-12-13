// MEC-03 (Review 5): Wirtschaftliche SIEGBEDINGUNGEN.
//
// „Gewonnen" heisst hier nicht „irgendwie durchgekommen", sondern: geliefert,
// tragfaehig, zahlungsfaehig, termingerecht und handwerklich. Der Test nagelt
// die Bedingungen und ihre Verankerung im Abschluss fest.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/core/sterne.dart';
import 'package:gitquest/spiel/demo_signale.dart';

Firma _firma(int tage) {
  final eng = EconomyEngine();
  for (var tag = 1; tag <= tage; tag++) {
    for (final sig in demoTag(tag)) {
      final ev = toEvent(sig);
      if (ev != null) eng.apply(ev);
    }
    eng.closeDay(tag);
  }
  return Firma('Siegfirma', eng);
}

void main() {
  group('MEC-03 — die Bedingungen', () {
    test('eine gesunde Partie erfuellt alle fuenf Bedingungen', () {
      final s = Siegbedingungen.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: 80,
        endKapital: 50000,
      );
      expect(s.liste.length, 5);
      expect(s.alleErfuellt, isTrue);
      expect(s.offene, isEmpty);
      expect(s.anzahlErfuellt, 5);
    });

    test('eine insolvente Partie erfuellt nicht alle', () {
      final s = Siegbedingungen.ausReport(
        imPlus: false,
        insolvent: true,
        ohneVerzug: false,
        qualitaet: 40,
        endKapital: -100,
      );
      expect(s.alleErfuellt, isFalse);
      expect(s.anzahlErfuellt, 0);
      expect(s.offene.map((b) => b.name), contains('Geliefert'));
    });

    test('jede Bedingung nennt Regel UND Begruendung', () {
      final s = Siegbedingungen.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: 80,
        endKapital: 50000,
      );
      for (final b in s.liste) {
        expect(b.name.trim(), isNotEmpty);
        expect(b.regel.trim(), isNotEmpty);
        expect(b.warum.trim(), isNotEmpty,
            reason: '${b.name} ohne wirtschaftliche Begruendung.');
      }
    });

    test('Termin und Handwerk haengen an den Schwellen des Spiels', () {
      final knapp = Siegbedingungen.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: sternQualitaet.toDouble() - 0.1,
        endKapital: 10000,
      );
      expect(knapp.handwerklich, isFalse,
          reason: 'Knapp unter der Schwelle ist nicht handwerklich.');
    });
  });

  group('MEC-03 — die Siegbedingungen im Abschluss', () {
    test('das Kapitel steht im Bericht', () {
      final r = AbschlussReport.aus(_firma(40));
      final titel = r.kapitel.map((k) => k.titel).toList();
      expect(titel, contains('Die Siegbedingungen'));
      final k = r.kapitel.firstWhere((k) => k.titel == 'Die Siegbedingungen');
      expect(k.text, contains('Erfuellt:'));
      expect(k.text, anyOf(contains('Geliefert'), contains('Tragfähig')));
    });

    test('der Report kennt den Insolvenz-Ausgang', () {
      final normal = AbschlussReport.aus(_firma(10));
      expect(normal.insolvent, isFalse);
    });

    test('Determinismus (SIM-01): gleicher Verlauf, gleiche Bedingungen', () {
      String text(int tage) {
        final r = AbschlussReport.aus(_firma(tage));
        return r.kapitel
            .firstWhere((k) => k.titel == 'Die Siegbedingungen')
            .text;
      }

      expect(text(40), text(40));
    });
  });
}
