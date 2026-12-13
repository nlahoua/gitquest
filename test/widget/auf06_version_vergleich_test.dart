// AUF-06: Welche Version würdest du mergen? — Widget-Test.
// Akzeptanzkriterium: Widget-Test: beide Schritte, Auflösung nennt das Kriterium.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/render/code_review_sheet.dart';

Widget _huelle(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: child,
    ),
  );
}

void main() {
  group('AUF-06 Versionen vergleichen - Widget Test', () {
    testWidgets('Beide Schritte durchlaufen und Auflösung nennt das Kriterium',
        (tester) async {
      RaetselAntwort? antwort;
      final raetsel = CodeRaetsel.versionVergleich(
        id: 'VER-WIDGET-01',
        sprache: RaetselSprache.dart,
        stufe: 2,
        thema: 'Fehlerbehandlung',
        codeA: ['int parse(String s) => int.parse(s);'],
        codeB: ['int? parse(String s) => int.tryParse(s);'],
        frage: 'Welche Version würdest du mergen?',
        bessereVersion: 1, // Version B ist besser
        kriterien: [
          'Besser lesbar und kürzer',
          'Behandelt den Fehlerfall ohne Exception',
          'Einfacher testbar',
        ],
        richtigesKriterium: 1, // Kriterium 1
        erklaerung:
            'int.tryParse verhindert ungefangene Abstürze bei ungültigen Eingaben.',
      );

      await tester.pumpWidget(_huelle(
        RaetselSheet(
          raetsel: raetsel,
          bonusBetrag: 140,
          prTitel: 'PR #55: Safe Parser',
          onAntwort: (a) => antwort = a,
        ),
      ));
      await tester.pumpAndSettle();

      // Schritt 1: Version A und Version B werden angezeigt
      expect(find.textContaining('Version A'), findsWidgets);
      expect(find.textContaining('Version B'), findsWidgets);

      // Noch keine Kriterien sichtbar
      expect(find.byKey(const Key('kriterium-0')), findsNothing);

      // Schritt 1 durchführen: Version B wählen
      final btnB = find.byKey(const Key('version-b'));
      expect(btnB, findsOneWidget);
      await tester.tap(btnB);
      await tester.pumpAndSettle();

      // Schritt 2: Kriterien-Auswahl wird angezeigt
      expect(find.text('Warum ist Version B besser?'), findsOneWidget);
      expect(find.byKey(const Key('kriterium-0')), findsOneWidget);
      expect(find.byKey(const Key('kriterium-1')), findsOneWidget);
      expect(find.byKey(const Key('kriterium-2')), findsOneWidget);

      // Schritt 2 durchführen: Kriterium 1 ('Behandelt den Fehlerfall ohne Exception') wählen
      await tester.tap(find.byKey(const Key('kriterium-1')));
      await tester.pumpAndSettle();

      expect(antwort, isNotNull);
      expect(antwort!.richtig, isTrue);

      // Auflösung prüfen: nennt das Kriterium explizit
      expect(find.byKey(const Key('raetsel-aufloesung')), findsOneWidget);
      expect(find.textContaining('Behandelt den Fehlerfall ohne Exception'),
          findsWidgets);
      expect(
          find.textContaining(
              'Entscheidungskriterium: Behandelt den Fehlerfall ohne Exception'),
          findsOneWidget);
    });
  });
}
