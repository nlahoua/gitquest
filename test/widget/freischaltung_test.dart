// NAV-08: Schrittweise Freischaltung der Bereiche.
//
// Abnahme: Mit Freischaltung AUS (Default) sind ab Tag 1 alle fuenf Bereiche
// sichtbar. Mit Freischaltung AN erscheinen Team/Firma/Finanzen erst spaeter.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/spiel/navigation.dart';
import 'package:gitquest/spiel/spiel_shell_navigation.dart';

Widget _huelle(Widget child) => MaterialApp(
      home: Scaffold(body: child),
    );

void main() {
  group('NAV-08 — schrittweise Freischaltung', () {
    testWidgets('Default (Freischaltung aus): alle fuenf Bereiche sichtbar',
        (tester) async {
      await tester.pumpWidget(_huelle(SpielShellBereichsLeiste(
        aktiv: Bereich.buero,
        onBereich: (_) {},
      )));
      for (final b in Bereich.values) {
        expect(find.byKey(Key('bereich-${b.name}')), findsOneWidget,
            reason: '${b.name} muss sichtbar sein');
      }
    });

    testWidgets('Freischaltung an: frueh nur Buero + Werkzeuge sichtbar',
        (tester) async {
      await tester.pumpWidget(_huelle(SpielShellBereichsLeiste(
        aktiv: Bereich.buero,
        onBereich: (_) {},
        sichtbar: const [Bereich.buero, Bereich.werkzeuge],
      )));
      expect(find.byKey(const Key('bereich-buero')), findsOneWidget);
      expect(find.byKey(const Key('bereich-werkzeuge')), findsOneWidget);
      expect(find.byKey(const Key('bereich-finanzen')), findsNothing);
      expect(find.byKey(const Key('bereich-team')), findsNothing);
      expect(find.byKey(const Key('bereich-firma')), findsNothing);
    });
  });
}
