// SD-05 — die Gegenspieler auf FIRMA-Ebene (Abnahme Review 3).
//
// Die Abnahme verlangt: „Rivalen-Balken und Kundenlaune auf dem
// Hauptbildschirm; BEIDE reagieren auf Entscheidungen." Der Kern ist in
// `gegenspieler.dart` geprueft; hier wird belegt, dass die [Firma] — das
// Objekt, das der Hauptbildschirm liest — die beiden Werte fuehrt und dass
// sie sich mit den Entscheidungen des Spielers AENDERN (messbar).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/gegenspieler.dart';
import 'package:gitquest/core/projektart.dart';

Firma _firma({double qualitaet = 60, double kapital = 10000}) {
  final eng = EconomyEngine(const Balancing(), kapital);
  eng.s.setzeFuerEngine(quality: qualitaet, reputation: 50);
  return Firma('Testfirma', eng,
      projektart: Projektart.software, startKapital: kapital, dayOf90: 10);
}

void main() {
  group('Firma führt die Gegenspieler', () {
    test('kundenlaune und marktRennen sind abrufbar und konsistent', () {
      final f = _firma();
      expect(f.kundenlaune, isA<Kundenlaune>());
      expect(f.marktRennen, isA<MarktRennen>());
      // Der Rivale hat ein eigenes Release-Datum: 90 * 8/9 = 80.
      expect(f.marktRennen.releaseTag, 80);
    });

    test('die Kundenlaune REAGIERT auf gute Entscheidungen (hebt sich)', () {
      final f = _firma();
      final vorher = f.kundenlaune.wert;
      // Eine gute Entscheidung des Katalogs (fixen) wird gebucht.
      f.engine
          .entscheide(EntscheidungsKatalog.bugOderAussitzen(3, 'B-3'), 'fixen');
      expect(f.guteEntscheidungen, 1);
      expect(f.kundenlaune.wert, greaterThan(vorher));
    });

    test('die Kundenlaune REAGIERT auf schlechte Entscheidungen (sinkt)', () {
      final f = _firma();
      final vorher = f.kundenlaune.wert;
      f.engine.entscheide(
          EntscheidungsKatalog.bugOderAussitzen(3, 'B-3'), 'aussitzen');
      expect(f.schlechteEntscheidungen, 1);
      expect(f.kundenlaune.wert, lessThan(vorher));
    });

    test('mehr gute als schlechte Entscheidungen => bessere Laune', () {
      final gut = _firma();
      for (var t = 1; t <= 4; t++) {
        gut.engine.entscheide(
            EntscheidungsKatalog.bugOderAussitzen(t, 'B-$t'), 'fixen');
      }
      final schlecht = _firma();
      for (var t = 1; t <= 4; t++) {
        schlecht.engine.entscheide(
            EntscheidungsKatalog.bugOderAussitzen(t, 'B-$t'), 'aussitzen');
      }
      expect(gut.kundenlaune.wert, greaterThan(schlecht.kundenlaune.wert));
      expect(gut.kundenlaune.stufe.index,
          lessThanOrEqualTo(schlecht.kundenlaune.stufe.index));
    });

    test('der Rivalen-Vorsprung REAGIERT auf das Kapital des Spielers', () {
      final schwach = Firma(
        'A',
        EconomyEngine(const Balancing(), 2000),
        dayOf90: 10,
      );
      final stark = Firma(
        'B',
        EconomyEngine(const Balancing(), 40000),
        dayOf90: 10,
      );
      expect(stark.rivalenVorsprung, greaterThan(schwach.rivalenVorsprung));
      expect(
          stark.marktRennen.platzierung(spieler: stark.firmenwert, tag: 10),
          lessThanOrEqualTo(schwach.marktRennen
              .platzierung(spieler: schwach.firmenwert, tag: 10)));
    });
  });
}
