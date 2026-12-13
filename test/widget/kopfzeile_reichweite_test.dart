// START-03: Die Kopfzeile zeigt neben der Kasse einen Chip „reicht X Tage"
// (grün ab 15, gelb ab 5, rot darunter). Ohne Verbrauch (reichweiteTage null)
// entfällt der Chip.
//
// WARUM: Reichweite und Burn-Rate kamen aus ZWEI Rechnungen — die Burn-Rate-
// Karte zeigte „im Plus" genau dann, wenn die Firma Geld verbrannte. Die
// Kopfzeile bekam deshalb einen sichtbaren Reichweite-Chip, gespeist aus der
// einen Rechnung [BurnRate.reichweite].

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gitquest/spiel/spiel_shell_kopf.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

Widget _huelle({required int? reichweiteTage}) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        body: SpielShellKopfzeile(
          tag: 7,
          projektTage: 90,
          kapital: 804,
          reichweiteTage: reichweiteTage,
          warnStufe: 0,
          zielFortschritt: 0.5,
          zielSiegKurz: 'Ziel',
          spannungsbogen: null,
          offeneDinge: 0,
          onKasse: () {},
          onGlocke: () {},
        ),
      ),
    );

void main() {
  group('START-03 — Reichweite-Chip in der Kopfzeile', () {
    testWidgets('zeigt den Chip mit Tagen, wenn die Kasse verbrennt',
        (tester) async {
      await tester.pumpWidget(_huelle(reichweiteTage: 7));
      expect(find.byKey(const Key('kopf-reichweite')), findsOneWidget);
      expect(find.text('reicht 7 Tage'), findsOneWidget);
    });

    testWidgets('ohne Verbrauch (null) erscheint kein Chip', (tester) async {
      await tester.pumpWidget(_huelle(reichweiteTage: null));
      expect(find.byKey(const Key('kopf-reichweite')), findsNothing);
    });

    test('die Chip-Farbe folgt den Schwellen 15/5', () {
      // grün ab 15, gelb ab 5, rot darunter.
      expect(reichweiteFarbe(20), Farben.erfolg);
      expect(reichweiteFarbe(15), Farben.erfolg);
      expect(reichweiteFarbe(7), Farben.warnung);
      expect(reichweiteFarbe(5), Farben.warnung);
      expect(reichweiteFarbe(4), Farben.gefahr);
      expect(reichweiteFarbe(0), Farben.gefahr);
    });
  });
}
