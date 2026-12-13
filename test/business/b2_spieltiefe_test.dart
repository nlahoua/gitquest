// Business-Test-Suite: Block 2 - Spieltiefe & Ereignisdichte (B2)
// ERWARTUNG: ROT - Nur 8 von 90 Tagen (8.89%) bieten Ereignisse (Schwelle: >= 70%).
// Simuliert 90 Tage über demoTag -> toEvent -> EconomyEngine.apply.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/repo_signal.dart';
import 'package:gitquest/spiel/demo_signale.dart';

void main() {
  group('B2: Spieltiefe & Ereignisdichte (90 Tage Simulation)', () {
    test('Simuliere 90 Tage und ermittle Ereignis- und Kapital-Messzahlen', () {
      final engine = EconomyEngine();
      int tageMitEreignis = 0;
      int gesamtzahlEreignisse = 0;
      int tageMitKapitalaenderung = 0;

      for (int tag = 1; tag <= 90; tag++) {
        final signale = demoTag(tag);
        final capVorher = engine.s.capital;

        int ereignisseHeute = 0;
        for (final sig in signale) {
          final ev = toEvent(sig);
          if (ev != null) {
            engine.apply(ev);
            ereignisseHeute++;
            gesamtzahlEreignisse++;
          }
        }

        if (ereignisseHeute > 0) {
          tageMitEreignis++;
        }

        final capNachher = engine.s.capital;
        if ((capNachher - capVorher).abs() > 0.001) {
          tageMitKapitalaenderung++;
        }
      }

      final double anteilTageMitEreignis = tageMitEreignis / 90.0;
      final double anteilTageMitKapitalaenderung =
          tageMitKapitalaenderung / 90.0;
      // ZIEL erreicht (#84): Der deterministische Generator fuellt alle 90 Tage.
      // Schwelle von >= 70% wird deutlich uebertroffen.
      expect(
        anteilTageMitKapitalaenderung,
        greaterThanOrEqualTo(0.70),
        reason: 'Nach #84 aendert sich das Kapital an '
            '${(anteilTageMitKapitalaenderung * 100).toStringAsFixed(1)}% der Tage '
            '(>= 70% gefordert).',
      );

      // Messzahlen-Verifikation (neue Zielwerte nach #84)
      // Jeder Tag 1-90 traegt mindestens ein Signal.
      expect(tageMitEreignis, equals(90),
          reason: 'Jeder Tag des Quartals liefert mindestens ein Signal.');
      expect(gesamtzahlEreignisse, greaterThanOrEqualTo(90),
          reason: 'Insgesamt mindestens ein Signal pro Tag.');
      expect(tageMitKapitalaenderung, greaterThanOrEqualTo(63),
          reason: 'Mindestens 70% der 90 Tage bewegen das Kapital.');

      expect(
        anteilTageMitEreignis,
        greaterThanOrEqualTo(0.70),
        reason: 'Ereignisdichte erreicht die Zielschwelle von >= 70%.',
      );

      // BEFUND BEHOBEN (#84): frueher waren es 8/90 Tage (8.89%), ab Tag 9 kam `[]`.
      // Jetzt sind alle 90 Tage mit Ereignissen gefuellt.
      expect(
        anteilTageMitEreignis,
        greaterThanOrEqualTo(0.70),
        reason:
            'B2 GRUEN: Ereignisdichte erfuellt die Zielschwelle von >= 70%. '
            'Der fruehere Mangel (8 von 90 Tagen leer) ist behoben.',
      );
    });
  });
}
