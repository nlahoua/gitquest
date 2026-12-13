// TAB-02: Untertabs nach Funktion, Stil nur als Anmutung.
//
// Abnahme: fuer alle 3 Stile x 6 Phasen hat jede Phase dieselbe Anzahl
// Untertabs mit denselben Schluesseln; kein Untertab erscheint in zwei
// Werkzeugen. Der Stil darf nur die BESCHRIFTUNG tauschen — nie Schluessel,
// Anzahl oder Reihenfolge.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/werkzeug_untertabs.dart';
import 'package:gitquest/render/tool_skin.dart';

void main() {
  group('TAB-02 — Untertabs je Phase', () {
    test('jede Phase hat Untertabs und der Stil tauscht nur Titel', () {
      for (final phase in ProzessPhase.values) {
        final basis = werkzeugUntertabs[phase]!;
        expect(basis, isNotEmpty, reason: 'Phase $phase braucht Untertabs.');
        for (final stil in ToolStil.values) {
          final tabs = anmutungFuer(stil, phase).tabs;
          expect(tabs.length, basis.length,
              reason: '$stil/$phase: Anzahl darf sich nicht aendern.');
          for (var i = 0; i < basis.length; i++) {
            expect(tabs[i].schluessel, basis[i].schluessel,
                reason: '$stil/$phase: Schluessel ist stabil, nur der Titel '
                    'darf tauschen.');
            expect(tabs[i].titel, isNotEmpty);
          }
        }
      }
    });

    test('kein Untertab erscheint in zwei Werkzeugen', () {
      final seen = <String, ProzessPhase>{};
      for (final phase in ProzessPhase.values) {
        for (final tab in werkzeugUntertabs[phase]!) {
          final anderer = seen[tab.schluessel];
          expect(anderer, isNull,
              reason: 'Untertab "${tab.schluessel}" ist schon in $anderer — '
                  'er darf nicht auch in $phase auftauchen.');
          seen[tab.schluessel] = phase;
        }
      }
    });
  });
}
