// TR-03: Lernkarte vor dem Üben — Widget Tests.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/code_review_sheet.dart';
import 'package:gitquest/ui/komponenten/code_block.dart';

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: child,
    );

void main() {
  group('TR-03 — Lernkarte vor dem Üben Widget Tests', () {
    testWidgets('Tipp auf freigeschaltetes Modul öffnet zuerst die Lernkarte',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      // Tipp auf MOD-01
      await tester.tap(find.byKey(const Key('akademie-modul-MOD-01')));
      await tester.pumpAndSettle();

      // Lernkarte-Sheet ist geöffnet mit allen Elementen
      expect(
          find.byKey(const Key('akademie-lernkarte-MOD-01')), findsOneWidget);
      expect(find.textContaining('Variablen & Datentypen verstehen'),
          findsOneWidget);
      expect(find.text('Kernkonzepte:'), findsOneWidget);
      expect(find.byType(CodeBlock), findsOneWidget);
      expect(find.byKey(const Key('lernkarte-fallen')), findsOneWidget);
      expect(
          find.textContaining('Typische Fallen & Denkfehler'), findsOneWidget);
      expect(find.byKey(const Key('lernkarte-starten')), findsOneWidget);
    });

    testWidgets('Lernkarte-Button auf Modulkarte öffnet direkt die Lernkarte',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      final knopf = find.byKey(const Key('modul-lernkarte-knopf-MOD-01'));
      expect(knopf, findsOneWidget);

      await tester.tap(knopf);
      await tester.pumpAndSettle();

      expect(
          find.byKey(const Key('akademie-lernkarte-MOD-01')), findsOneWidget);

      // Schließen-Knopf schließt die Lernkarte
      await tester.tap(find.byKey(const Key('lernkarte-schliessen')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('akademie-lernkarte-MOD-01')), findsNothing);
    });

    testWidgets('Jetzt üben auf Lernkarte startet Modulaufgabe im RaetselSheet',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('akademie-modul-MOD-01')));
      await tester.pumpAndSettle();

      // Tipp auf 'Jetzt üben' (nach Scrollen in Sichtweite)
      final startenFinder = find.byKey(const Key('lernkarte-starten'));
      await tester.ensureVisible(startenFinder);
      await tester.pumpAndSettle();

      await tester.tap(startenFinder);
      await tester.pumpAndSettle();

      // RaetselSheet ist geöffnet
      expect(find.byType(RaetselSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RaetselSheet),
          matching: find.textContaining('Variablen'),
        ),
        findsWidgets,
      );
    });
  });
}
