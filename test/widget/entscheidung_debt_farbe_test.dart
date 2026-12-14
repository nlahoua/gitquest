// Widget-Test: Tech-Debt-Chip ist korrekt eingefaerbt.
//
// Der Nutzer hat den Bug live gesehen: "Jetzt mergen" (+1500 Debt) war
// GRUEN, "Erst refactoring" (-1000 Debt) war ROT — genau verdreht.
//
// Die Farbwahl steckt in der reinen Funktion `wirkungIstGut`; hier wird
// zusaetzlich geprueft, dass der Screen sie auch wirklich benutzt: der
// Chip-Text und seine Textfarbe werden am gerenderten Widget gelesen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/entscheidung.dart';
import 'package:gitquest/core/wirkung_farbe.dart';
import 'package:gitquest/render/entscheidung_skin.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

const _gruen = Farben.erfolgText;
const _rot = Farben.gefahr;

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

/// Liest die Textfarbe des Chips, dessen Text [text] enthaelt.
Color? _farbeVon(WidgetTester tester, String text) {
  for (final t in tester.widgetList<Text>(find.byType(Text))) {
    final data = t.data ?? '';
    if (data.contains(text)) return t.style?.color;
  }
  return null;
}

void main() {
  group('Wirkungs-Chips: Tech-Debt-Farbe', () {
    testWidgets('Debt-Aufbau ist rot, Debt-Tilgung ist gruen', (tester) async {
      await tester.pumpWidget(_huelle(
        EntscheidungsKarte(
          entscheidung: EntscheidungsKatalog.featureOderRefactoring(1, 'Login'),
          onWaehlen: (_) {},
        ),
      ));
      await tester.pumpAndSettle();

      // "Jetzt mergen" baut Debt auf (debt: +1500) -> ROT.
      expect(_farbeVon(tester, 'Debt +1500'), _rot);
      // "Erst refactoring" tilgt Debt (debt: -1000) -> GRUEN.
      expect(_farbeVon(tester, 'Debt -1000'), _gruen);
    });

    test('reine Farbwahl: Nutzen und Last getrennt', () {
      // Debt ist eine Last: Aufbau rot, Tilgung gruen.
      expect(wirkungIstGut(Wirkungsart.last, 1500), isFalse);
      expect(wirkungIstGut(Wirkungsart.last, -1000), isTrue);
      // Bugs/Tage ebenso.
      expect(wirkungIstGut(Wirkungsart.last, 3), isFalse);
      expect(wirkungIstGut(Wirkungsart.last, -1), isTrue);
      // Nutzen: positiv gut, negativ schlecht.
      expect(wirkungIstGut(Wirkungsart.nutzen, 1800), isTrue);
      expect(wirkungIstGut(Wirkungsart.nutzen, -700), isFalse);
    });
  });
}
