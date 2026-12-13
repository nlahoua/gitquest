import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/sterne.dart';

void main() {
  group('ZE-02 — Sterne (★ Release · ★★ im Plus · ★★★ ohne Verzug + Qualitaet)',
      () {
    test('kein Release (Insolvenz) ergibt null Sterne', () {
      final s = Sterne.ausReport(
        imPlus: true,
        insolvent: true,
        ohneVerzug: true,
        qualitaet: 95,
      );
      expect(s.anzahl, 0,
          reason: 'Wer nie release, bekommt keinen Stern — auch mit guten '
              'Zahlen.');
    });

    test('Release allein ergibt einen Stern', () {
      final s = Sterne.ausReport(
        imPlus: false,
        insolvent: false,
        ohneVerzug: false,
        qualitaet: 40,
      );
      expect(s.anzahl, 1);
      expect(s.meisterhaft, isFalse);
    });

    test('Release im Plus ergibt zwei Sterne', () {
      final s = Sterne.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: false,
        qualitaet: 40,
      );
      expect(s.anzahl, 2);
    });

    test('ohne Verzug UND Qualitaet >= 70 ergibt drei Sterne', () {
      final s = Sterne.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: 70,
      );
      expect(s.anzahl, 3);
      expect(s.meisterhaft, isTrue);
    });

    test('Qualitaet knapp unter der Schwelle: nur zwei Sterne', () {
      final s = Sterne.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: 69.9,
      );
      expect(s.anzahl, 2,
          reason: 'Der dritte Stern verlangt die Schwelle — 69,9 genuegt '
              'nicht.');
    });

    test('Verzug trotz Top-Qualitaet: nur zwei Sterne', () {
      final s = Sterne.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: false,
        qualitaet: 99,
      );
      expect(s.anzahl, 2,
          reason: 'Der dritte Stern verlangt BEIDES: Termin UND Handwerk.');
    });

    test(
        'im Minus: der zweite Stern fehlt unabhaengig von Termin und Qualitaet',
        () {
      // Der zweite Stern haengt NUR am Plus. Wer im Minus ist, kommt nicht
      // ueber einen Stern — auch wenn Termin und Qualitaet fuer den dritten
      // Stern spraechen. Die Sterne sind eine SEQUENZ, keine Punktsumme.
      final mitVerzug = Sterne.ausReport(
        imPlus: false,
        insolvent: false,
        ohneVerzug: false,
        qualitaet: 50,
      );
      expect(mitVerzug.anzahl, 1);
      final ohneVerzugTop = Sterne.ausReport(
        imPlus: false,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: 95,
      );
      expect(ohneVerzugTop.anzahl, 1,
          reason: 'Ohne Plus gibt es kein Upgrade auf zwei oder drei Sterne.');
    });

    test('die Sternregel ist aus denselben Schwellen abgeleitet', () {
      expect(Sterne.regel(), contains('$sternQualitaet'));
      expect(Sterne.regel(), contains('Release'));
      expect(Sterne.regel(), contains('Verzug'));
    });

    test('alsZeichen zeigt gefuellte und leere Sterne', () {
      final drei = Sterne.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: 80,
      );
      expect(drei.alsZeichen(), '★★★');
      final einer = Sterne.ausReport(
        imPlus: false,
        insolvent: false,
        ohneVerzug: false,
        qualitaet: 50,
      );
      expect(einer.alsZeichen(), '★☆☆');
      final keiner = Sterne.ausReport(
        imPlus: false,
        insolvent: true,
        ohneVerzug: false,
        qualitaet: 0,
      );
      expect(keiner.alsZeichen(), '☆☆☆');
    });

    test('maximal drei Sterne — nie mehr', () {
      final s = Sterne.ausReport(
        imPlus: true,
        insolvent: false,
        ohneVerzug: true,
        qualitaet: 100,
      );
      expect(s.anzahl, Sterne.maximum);
    });
  });
}
