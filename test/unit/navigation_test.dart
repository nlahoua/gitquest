// NAV-01: Unit-Tests fuer den Navigationszustand (lib/spiel/navigation.dart).
//
// WARUM: Der Zustand ersetzt zwoelf boolesche Flags. Diese Tests belegen,
// dass er genau EINE Quelle der Wahrheit ist: Bereich, Werkzeug, Untertab
// und Modal sind unveraenderlich, und die Zurueck-Geste geht immer genau
// EINE Ebene hoeher (Modal -> Untertab -> Bereich -> Buero).
import 'package:flutter_test/flutter_test.dart';

import 'package:gitquest/spiel/navigation.dart';
import 'package:gitquest/core/prozess.dart';

void main() {
  group('SpielNavigation — Start und Unveraenderlichkeit', () {
    test('start ist Buero ohne Werkzeug/Untertab/Modal', () {
      const n = SpielNavigation.start;
      expect(n.bereich, Bereich.buero);
      expect(n.werkzeug, isNull);
      expect(n.untertab, isNull);
      expect(n.modal, Modal.keine);
      expect(n.modalOffen, isFalse);
    });

    test('Kopier-Methoden veraendern das Original nicht', () {
      const n = SpielNavigation.start;
      final m = n.imBereich(Bereich.finanzen, untertab: 'guv');
      expect(n.bereich, Bereich.buero); // Original unberuehrt
      expect(m.bereich, Bereich.finanzen);
      expect(m.untertab, 'guv');
    });
  });

  group('SpielNavigation — Bereich und Werkzeug', () {
    test('werkzeug ist nur im Bereich werkzeuge gesetzt', () {
      final n = SpielNavigation.start.mitWerkzeug(ProzessPhase.integration);
      expect(n.bereich, Bereich.werkzeuge);
      expect(n.werkzeug, ProzessPhase.integration);
      // Bereichswechsel ausserhalb Werkzeuge raeumt das Werkzeug.
      final buero = n.imBereich(Bereich.buero);
      expect(buero.werkzeug, isNull);
    });

    test('imBereich werkzeuge behaelt das Werkzeug, wenn nicht neu gesetzt',
        () {
      final n = SpielNavigation.start.mitWerkzeug(ProzessPhase.planung);
      final w = n.imBereich(Bereich.werkzeuge);
      expect(w.werkzeug, ProzessPhase.planung);
    });
  });

  group('SpielNavigation — Zurueck-Geste (eine Ebene je Schritt)', () {
    test('Modal schliessen ist der erste Schritt', () {
      final n = SpielNavigation.start.mitModal(Modal.einstellungen);
      final z = n.zurueck();
      expect(z.modal, Modal.keine);
      expect(z.bereich, Bereich.buero);
    });

    test('Untertab verlassen kommt vor dem Bereichswechsel', () {
      final n = SpielNavigation.start
          .imBereich(Bereich.finanzen, untertab: 'geldfluss');
      final z = n.zurueck();
      expect(z.bereich, Bereich.finanzen); // Bereich bleibt
      expect(z.untertab, isNull); // nur der Untertab faellt weg
    });

    test('Bereichswechsel zurueck ins Buero', () {
      final n = SpielNavigation.start.imBereich(Bereich.team);
      final z = n.zurueck();
      expect(z.bereich, Bereich.buero);
    });

    test('Im Buero ohne alles bleibt zurueck() unveraendert', () {
      const n = SpielNavigation.start;
      expect(n.zurueck(), n);
    });

    test('Modal -> Untertab -> Bereich -> Buero in drei Schritten', () {
      var n = SpielNavigation.start
          .imBereich(Bereich.werkzeuge, werkzeug: ProzessPhase.integration)
          .mitUntertab('branches')
          .mitModal(Modal.abschluss);
      expect(n.modal, Modal.abschluss);
      n = n.zurueck(); // Modal zu
      expect(n.modal, Modal.keine);
      expect(n.untertab, 'branches');
      n = n.zurueck(); // Untertab weg
      expect(n.untertab, isNull);
      expect(n.bereich, Bereich.werkzeuge);
      n = n.zurueck(); // Bereich -> Buero
      expect(n.bereich, Bereich.buero);
      n = n.zurueck(); // nichts mehr
      expect(n.bereich, Bereich.buero);
    });
  });

  group('SpielNavigation — Gleichheit', () {
    test('gleiche Felder sind gleich', () {
      const a = SpielNavigation(bereich: Bereich.team, untertab: 'kalender');
      const b = SpielNavigation(bereich: Bereich.team, untertab: 'kalender');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('verschiedene Untertabs sind verschieden', () {
      const a = SpielNavigation(bereich: Bereich.team, untertab: 'kalender');
      const b = SpielNavigation(bereich: Bereich.team, untertab: 'besetzung');
      expect(a, isNot(b));
    });
  });

  nav05Zuordnung();
}

// NAV-05: Die Zuordnungstabelle ist verbindlich und deckt alle acht Ziele ab.
void nav05Zuordnung() {
  test('jedes Ziel hat genau einen festen Platz (Bereich + Untertab)', () {
    expect(zielNavigation(NavigationsZiel.kalender),
        const SpielNavigation(bereich: Bereich.team, untertab: 'kalender'));
    expect(zielNavigation(NavigationsZiel.team),
        const SpielNavigation(bereich: Bereich.team, untertab: 'besetzung'));
    expect(zielNavigation(NavigationsZiel.ziele),
        const SpielNavigation(bereich: Bereich.firma, untertab: 'ziele'));
    expect(zielNavigation(NavigationsZiel.analyse),
        const SpielNavigation(bereich: Bereich.firma, untertab: 'analyse'));
    expect(zielNavigation(NavigationsZiel.simulation),
        const SpielNavigation(bereich: Bereich.firma, untertab: 'prognose'));
    expect(
        zielNavigation(NavigationsZiel.investitionen),
        const SpielNavigation(
            bereich: Bereich.finanzen, untertab: 'investitionen'));
    expect(
        zielNavigation(NavigationsZiel.firmenakte),
        const SpielNavigation(
            bereich: Bereich.finanzen, untertab: 'geldfluss'));
    expect(
        zielNavigation(NavigationsZiel.planung),
        const SpielNavigation(
            bereich: Bereich.werkzeuge,
            werkzeug: ProzessPhase.planung,
            untertab: 'sprint'));
  });

  test('die acht Ziele sind paarweise verschieden', () {
    final ziele = [
      for (final z in NavigationsZiel.values) zielNavigation(z),
    ];
    expect(ziele.toSet().length, ziele.length);
  });
}
