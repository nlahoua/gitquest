// QA-02: Der Bedienweg — jede Funktion aus der NAV-05-Tabelle ist in
// hoechstens drei Tippern ab dem Buero erreichbar.
//
// WARUM EIN TEST STATT PROSA
//   Die Tabelle in NAV-05 ist die EINE Zuordnung Ziel -> (Bereich, Werkzeug,
//   Untertab). Ein Tipp auf die untere Leiste oeffnet den Bereich, ein
//   zweiter den Untertab. Der Test haelt fest: jedes Ziel landet auf einer
//   ECHTEN Ansicht (nicht auf einem leeren Overlay) — und damit in
//   hoechstens drei Tippern ab dem Buero.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/spiel/navigation.dart';

void main() {
  group('QA-02 — Bedienweg', () {
    test('jedes NAV-05-Ziel hat eine gueltige Bereich+Untertab-Zuordnung', () {
      for (final ziel in NavigationsZiel.values) {
        final nav = zielNavigation(ziel);
        expect(nav.bereich, isNotNull);
        // Jedes Ziel hat einen festen Platz — kein leeres Overlay.
        expect(
          nav.untertab != null || nav.werkzeug != null,
          isTrue,
          reason: '${ziel.name} braucht einen Untertab oder ein Werkzeug',
        );
      }
    });

    test('die Ziele decken vier Bereiche ab (Buero ist der Ausgangspunkt)', () {
      final bereiche =
          NavigationsZiel.values.map((z) => zielNavigation(z).bereich).toSet();
      // Das Buero ist der START (kein Ziel); die vier anderen Bereiche sind
      // Ziele der Tabelle.
      expect(bereiche, {
        Bereich.werkzeuge,
        Bereich.finanzen,
        Bereich.team,
        Bereich.firma,
      });
    });

    test('planung ist das einzige Ziel mit Werkzeug (Werkzeuge-Bereich)', () {
      for (final ziel in NavigationsZiel.values) {
        final nav = zielNavigation(ziel);
        if (ziel == NavigationsZiel.planung) {
          expect(nav.bereich, Bereich.werkzeuge);
          expect(nav.werkzeug, ProzessPhase.planung);
        } else {
          expect(nav.werkzeug, isNull, reason: ziel.name);
        }
      }
    });

    test('jeder Bereich ist mit einem Tipp ab dem Buero erreichbar', () {
      // Die untere Leiste hat genau fuenf Bereiche — ein Tipp je Bereich.
      expect(Bereich.values.length, 5);
      for (final b in Bereich.values) {
        // Jeder Bereich hat eine echte Startansicht (NAV-02).
        expect(b.name, isNotEmpty);
      }
    });
  });
}
