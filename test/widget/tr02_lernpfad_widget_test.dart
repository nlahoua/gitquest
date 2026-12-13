// TR-02: Lernpfad mit Modulen und Einstufung — Widget Tests.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/code_review_sheet.dart';

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: child,
    );

void main() {
  group('TR-02 — Lernpfad mit Modulen und Einstufung Widget Tests', () {
    testWidgets('AkademieAnsicht zeigt Einstufungskarte mit aktueller Stufe 1',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const Key('akademie-einstufungskarte')), findsOneWidget);
      expect(find.byKey(const Key('akademie-aktuelle-stufe')), findsOneWidget);
      expect(find.textContaining('Stufe 1 · Einsteiger'), findsOneWidget);
      expect(
          find.byKey(const Key('akademie-einstufung-knopf')), findsOneWidget);
      expect(find.textContaining('Einstufungstest starten'), findsOneWidget);
    });

    testWidgets('Lernpfad-Module zeigen Sperrstatus auf Stufe 1 an',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      // MOD-01 und MOD-02 (Stufe 1) sind freigeschaltet
      expect(find.byKey(const Key('akademie-modul-MOD-01')), findsOneWidget);
      expect(find.byKey(const Key('modul-gesperrt-MOD-01')), findsNothing);
      expect(find.byKey(const Key('akademie-modul-MOD-02')), findsOneWidget);
      expect(find.byKey(const Key('modul-gesperrt-MOD-02')), findsNothing);

      // Höhere Module (MOD-03..MOD-07) sind gesperrt
      expect(find.byKey(const Key('modul-gesperrt-MOD-03')), findsOneWidget);
      expect(find.byKey(const Key('modul-gesperrt-MOD-07')), findsOneWidget);
    });

    testWidgets('Tipp auf gesperrtes Modul zeigt Hinweis-SnackBar',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      final modul3Finder = find.byKey(const Key('akademie-modul-MOD-03'));
      await tester.scrollUntilVisible(modul3Finder, 100);
      await tester.pumpAndSettle();

      await tester.tap(modul3Finder);
      await tester.pump(); // SnackBar anzeigen

      expect(find.textContaining('Modul gesperrt'), findsOneWidget);
      expect(find.byType(RaetselSheet), findsNothing);
    });

    testWidgets(
        'Einstufungstest-Ablauf: 3 Fragen beantworten schaltet Stufe 3 frei',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      // Einstufung starten
      await tester.tap(find.byKey(const Key('akademie-einstufung-knopf')));
      await tester.pumpAndSettle();

      // Frage 1: CR-001 (Stufe 1) -> Option 0 ('8') ist richtig
      expect(find.byType(RaetselSheet), findsOneWidget);
      expect(find.textContaining('Einstufungstest (1/3)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('raetsel-option-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('raetsel-weiter')));
      await tester.pumpAndSettle();

      // Frage 2: CR-027 (Stufe 2) -> Option 0 ('ungerade') ist richtig
      expect(find.byType(RaetselSheet), findsOneWidget);
      expect(find.textContaining('Einstufungstest (2/3)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('raetsel-option-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('raetsel-weiter')));
      await tester.pumpAndSettle();

      // Frage 3: CR-052 (Stufe 3) -> Option 0 ('2') ist richtig
      expect(find.byType(RaetselSheet), findsOneWidget);
      expect(find.textContaining('Einstufungstest (3/3)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('raetsel-option-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('raetsel-weiter')));
      await tester.pumpAndSettle();

      // Ergebnis-Dialog erscheint
      expect(find.byKey(const Key('einstufung-ergebnis')), findsOneWidget);
      expect(find.textContaining('3 von 3 Aufgaben richtig gelöst'),
          findsOneWidget);
      expect(find.textContaining('Stufe 3 · Profi'), findsOneWidget);

      // Dialog abschließen
      await tester.tap(find.byKey(const Key('einstufung-abschliessen')));
      await tester.pumpAndSettle();

      // Nun auf Stufe 3 eingestuft und alle Module freigeschaltet
      expect(find.textContaining('Stufe 3 · Profi'), findsOneWidget);
      expect(find.byKey(const Key('modul-gesperrt-MOD-03')), findsNothing);
      expect(find.byKey(const Key('modul-gesperrt-MOD-07')), findsNothing);
      expect(find.textContaining('Einstufung wiederholen'), findsOneWidget);
    });

    testWidgets('Initialer Fortschritt auf Stufe 2 schaltet bis Stufe 2 frei',
        (tester) async {
      const fortschritt = LernpfadFortschritt(
        aktuelleStufe: 2,
        einstufungAbsolviert: true,
        einstufungPunkte: 2,
      );

      await tester.pumpWidget(_huelle(const AkademieAnsicht(
        initialerFortschritt: fortschritt,
      )));
      await tester.pumpAndSettle();

      expect(find.textContaining('Stufe 2 · Fortgeschritten'), findsOneWidget);
      // Stufe 1 und 2 Module sind frei
      expect(find.byKey(const Key('modul-gesperrt-MOD-01')), findsNothing);
      expect(find.byKey(const Key('modul-gesperrt-MOD-03')), findsNothing);
      // Stufe 3 Modul ist gesperrt
      expect(find.byKey(const Key('modul-gesperrt-MOD-07')), findsOneWidget);
    });
  });
}
