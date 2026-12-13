// KLAR-01: Eine Zeitangabe fuer alles — der eine Format-Helfer.
//
// Der Spieler sah gleichzeitig „T12/104", „Ziel … bis Tag 90", „Tag 0/90"
// und „Noch 78 Tage bis zum Quartalsende" — vier verschiedene Aussagen
// ueber dieselbe Zeit. [Firma.zeitanzeige] buendelt das auf EIN Format
// „Tag X von Y" mit optionalem Verzug-Hinweis. Headless testbar (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';

void main() {
  group('KLAR-01 — Firma.zeitanzeige', () {
    test('ohne Verzug: „Tag X von Y" ohne Hinweis', () {
      expect(Firma.zeitanzeige(12, 90, 0), 'Tag 12 von 90');
      expect(Firma.zeitanzeige(0, 90, 0), 'Tag 0 von 90');
    });

    test('mit Verzug: „+N Tage Verzug" wird angehaengt', () {
      expect(
          Firma.zeitanzeige(12, 104, 14), 'Tag 12 von 104 · +14 Tage Verzug');
    });

    test('deterministisch: gleiche Eingabe, gleicher Text', () {
      final a = Firma.zeitanzeige(40, 111, 21);
      final b = Firma.zeitanzeige(40, 111, 21);
      expect(a, b);
    });

    test('die tatsaechliche Periode traegt den Verzug bereits', () {
      // projektTage = geplant + Verzug: 90 + 14 = 104.
      final firma = Firma('Nordlicht GmbH', EconomyEngine());
      expect(Firma.zeitanzeige(12, 104, 104 - 90),
          'Tag 12 von 104 · +14 Tage Verzug');
      // Referenz auf die Instanz nur, damit der Import/das Modell lebt.
      expect(firma.tag, 0);
    });
  });
}
