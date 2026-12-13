import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/code_review_sheet.dart';

void main() {
  group('TR-05: Wiederholen, was schiefging - Widget Tests', () {
    testWidgets('Leerer Fehlerstapel zeigt Leerzustand ohne Aktionsknopf',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: LernpfadFortschritt(),
          ),
        ),
      );

      // Wiederholungskarte vorhanden
      expect(
          find.byKey(const Key('akademie-wiederholungskarte')), findsOneWidget);
      expect(
          find.byKey(const Key('akademie-wiederholen-leer')), findsOneWidget);
      expect(
          find.text(
              'Keine offenen Fehler — alle wiederholten Aufgaben gemeistert!'),
          findsOneWidget);

      // Kein Wiederholungs-Knopf bei 0 Fehlern
      expect(find.byKey(const Key('akademie-wiederholen-knopf')), findsNothing);
      expect(find.byKey(const Key('akademie-fehler-anzahl')), findsNothing);
    });

    testWidgets('Gefüllter Fehlerstapel zeigt Zähler und öffnet Wiederholung',
        (tester) async {
      LernpfadFortschritt? letzterFortschritt;

      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: const LernpfadFortschritt(
              fehlerStapel: {'CR-001'},
            ),
            onFortschrittGeaendert: (f) {
              letzterFortschritt = f;
            },
          ),
        ),
      );

      // Zähler und Knopf vorhanden
      expect(
          find.byKey(const Key('akademie-wiederholungskarte')), findsOneWidget);
      expect(find.byKey(const Key('akademie-fehler-anzahl')), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      final knopfFinder = find.byKey(const Key('akademie-wiederholen-knopf'));
      expect(knopfFinder, findsOneWidget);
      expect(find.text('Fehler wiederholen (1)'), findsOneWidget);

      // Klick auf Wiederholen öffnet RaetselSheet mit der fehlerhaften Aufgabe
      await tester.tap(knopfFinder);
      await tester.pumpAndSettle();

      expect(find.byType(RaetselSheet), findsOneWidget);
      expect(find.textContaining('Wiederholung'), findsOneWidget);

      // Richtige Option wählen (bei CR-001 ist Option 0 richtig)
      final optionFinder = find.byKey(const Key('raetsel-option-0'));
      expect(optionFinder, findsOneWidget);
      await tester.tap(optionFinder);
      await tester.pumpAndSettle();

      // Nach richtiger Lösung ist CR-001 aus dem Fehlerstapel entfernt
      expect(letzterFortschritt, isNotNull);
      expect(letzterFortschritt!.istAufgabeGeloest('CR-001'), isTrue);
      expect(letzterFortschritt!.istImFehlerStapel('CR-001'), isFalse);
      expect(letzterFortschritt!.anzahlFehler, equals(0));
    });

    testWidgets(
        'Falsch beantwortete Aufgabe im Freien Training landet im Fehlerstapel',
        (tester) async {
      LernpfadFortschritt? letzterFortschritt;

      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: const LernpfadFortschritt(),
            onFortschrittGeaendert: (f) {
              letzterFortschritt = f;
            },
          ),
        ),
      );

      // Freies Training starten
      final trainingKnopf = find.byKey(const Key('akademie-freies-training'));
      expect(trainingKnopf, findsOneWidget);
      await tester.tap(trainingKnopf);
      await tester.pumpAndSettle();

      // RaetselSheet ist geöffnet
      expect(find.byType(RaetselSheet), findsOneWidget);

      // Eine falsche Antwort wählen (bei CR-001 ist Option 1 falsch)
      final falscheOption = find.byKey(const Key('raetsel-option-1'));
      expect(falscheOption, findsOneWidget);
      await tester.tap(falscheOption);
      await tester.pumpAndSettle();

      // Aufgabe ist im Fehlerstapel gelandet
      expect(letzterFortschritt, isNotNull);
      expect(letzterFortschritt!.hatFehler, isTrue);
      expect(letzterFortschritt!.anzahlFehler, equals(1));
    });
  });
}
