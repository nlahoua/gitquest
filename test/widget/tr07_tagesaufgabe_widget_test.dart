import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/code_review_sheet.dart';

void main() {
  group('TR-07: Aufgabe des Tages - Widget Tests', () {
    final festesDatum = DateTime(2026, 10, 21);

    testWidgets(
        'Karte zeigt Tagesaufgabe mit formatiertem Datum und Start-Knopf',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            datum: festesDatum,
            initialerFortschritt: const LernpfadFortschritt(),
          ),
        ),
      );

      // Tagesaufgabe-Karte vorhanden
      expect(find.byKey(const Key('akademie-aufgabe-des-tages-karte')),
          findsOneWidget);
      expect(find.text('Aufgabe des Tages'), findsOneWidget);
      expect(find.textContaining('21. Oktober 2026'), findsOneWidget);

      // Start-Knopf vorhanden
      final knopf = find.byKey(const Key('akademie-aufgabe-des-tages-knopf'));
      expect(knopf, findsOneWidget);
      expect(find.textContaining('Tages-Challenge starten'), findsOneWidget);
      expect(find.byKey(const Key('tagesaufgabe-geloest-badge')), findsNothing);
    });

    testWidgets('Lösen der Tagesaufgabe schaltet Gelöst-Status frei',
        (tester) async {
      LernpfadFortschritt? letzterFortschritt;
      final tagesAufgabe = AkademieTagesAufgabe.fuerDatum(festesDatum);

      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            datum: festesDatum,
            initialerFortschritt: const LernpfadFortschritt(),
            onFortschrittGeaendert: (f) {
              letzterFortschritt = f;
            },
          ),
        ),
      );

      // Challenge starten
      await tester
          .tap(find.byKey(const Key('akademie-aufgabe-des-tages-knopf')));
      await tester.pumpAndSettle();

      // RaetselSheet ist geöffnet
      expect(find.byType(RaetselSheet), findsOneWidget);
      expect(find.textContaining('Aufgabe des Tages'), findsOneWidget);

      // Richtige Option wählen (QS-03: Scrollen vor dem Interagieren)
      final richtigeOptionFinder =
          find.byKey(Key('raetsel-option-${tagesAufgabe.richtig}'));
      await tester.ensureVisible(richtigeOptionFinder);
      await tester.pumpAndSettle();
      await tester.tap(richtigeOptionFinder);
      await tester.pumpAndSettle();

      // Prüfen, dass der Fortschritt aktualisiert wurde
      expect(letzterFortschritt, isNotNull);
      expect(letzterFortschritt!.istTagesAufgabeGeloest(festesDatum), isTrue);
    });

    testWidgets('Bereits gelöste Tagesaufgabe zeigt Gelöst-Badge',
        (tester) async {
      final tagesAufgabe = AkademieTagesAufgabe.fuerDatum(festesDatum);
      final fortschrittGeloest = const LernpfadFortschritt()
          .mitGeloesterTagesAufgabe(festesDatum, tagesAufgabe.id);

      await tester.pumpWidget(
        MaterialApp(
          home: AkademieAnsicht(
            datum: festesDatum,
            initialerFortschritt: fortschrittGeloest,
          ),
        ),
      );

      // Gelöst-Badge vorhanden
      expect(
          find.byKey(const Key('tagesaufgabe-geloest-badge')), findsOneWidget);
      expect(find.text('Gelöst'), findsOneWidget);
      expect(find.textContaining('Heute bereits erfolgreich gelöst'),
          findsOneWidget);
      expect(find.text('Nochmal ansehen'), findsOneWidget);
    });
  });
}
