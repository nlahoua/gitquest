import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/render/tool_skin_2.dart';

void main() {
  group('SP-05: Teammitglieder stellen die Aufgaben (Widget-Tests)', () {
    testWidgets('RaetselSheet zeigt Autoren-Banner mit Avatar, Name und Rolle',
        (tester) async {
      const raetsel = CodeRaetsel(
        id: 'test-sp05',
        thema: 'Funktionen',
        frage: 'Was bewirkt diese Funktion?',
        code: ['def foo():', '    return 42'],
        optionen: ['Gibt 42 zurück', 'Gibt 0 zurück'],
        richtig: 0,
        erklaerung: 'Sie gibt 42 zurück.',
        sprache: RaetselSprache.python,
        typ: RaetselTyp.ausgabe,
        stufe: 1,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RaetselSheet(
                raetsel: raetsel,
                bonusBetrag: 150,
                prTitel: 'User-Authentifizierung',
                autorName: 'Kim',
                autorRolle: 'Junior-Entwickler',
                autorAvatar: 'KI',
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('raetsel-autor-banner')), findsOneWidget);
      expect(find.byKey(const Key('raetsel-autor-name')), findsOneWidget);
      expect(find.text('Kim'), findsOneWidget);
      expect(find.byKey(const Key('raetsel-autor-rolle')), findsOneWidget);
      expect(find.text('(Junior-Entwickler)'), findsOneWidget);
      expect(find.byKey(const Key('raetsel-autor-avatar')), findsOneWidget);
      expect(find.text('KI'), findsOneWidget);
    });

    testWidgets('EntwicklungSkin zeigt Autoren-Info in der Review-Anfrage',
        (tester) async {
      final eng = EconomyEngine();
      eng.apply(const SimEvent(1, EventType.featureMerged, 'Login-Maske', 2));
      final firma = Firma('Testfirma', eng, dayOf90: 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EntwicklungSkin(
              firma: firma,
              untertab: 'codeReview',
              tag: 1,
              seed: 'test-seed',
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('code-review-anfrage')), findsOneWidget);
      expect(find.byKey(const Key('review-autor-name')), findsOneWidget);
      expect(find.byKey(const Key('review-autor-rolle')), findsOneWidget);
      expect(find.byKey(const Key('review-autor-avatar')), findsOneWidget);
    });
  });
}
