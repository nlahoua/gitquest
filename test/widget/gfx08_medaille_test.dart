import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/medaille_grafik.dart';

void main() {
  group('GFX-08: Medaillen-Grafiken und Freischaltung - Widget Tests', () {
    testWidgets('alle 14 Abzeichen rendern mit MedailleGrafik in der Akademie',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AkademieAnsicht(
              initialerFortschritt: LernpfadFortschritt(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Alle 14 Abzeichen sind vorhanden und besitzen eine MedailleGrafik
      final medaillenFinder = find.byType(MedailleGrafik);
      expect(
          medaillenFinder, findsNWidgets(AkademieAbzeichenKatalog.alle.length));

      // Stichprobe: Gesperrter Zustand
      final ersteMedaille =
          tester.widget<MedailleGrafik>(medaillenFinder.first);
      expect(ersteMedaille.aktiv, isFalse);
    });

    testWidgets('freigeschaltete Abzeichen zeigen aktive Medaillen-Grafik',
        (tester) async {
      const fortschrittMitErfolgen = LernpfadFortschritt(
        aktuelleStufe: 2,
        einstufungAbsolviert: true,
        einstufungPunkte: 2,
        geloesteAufgaben: {'CR-001', 'CR-008', 'CR-018', 'TRC-01'},
        wiederholteFehlerAnzahl: 1,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AkademieAnsicht(
              initialerFortschritt: fortschrittMitErfolgen,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final einstufungChip =
          find.byKey(const Key('akademie-abzeichen-einstufung-absolviert'));
      expect(einstufungChip, findsOneWidget);

      final medailleInChip = find.descendant(
        of: einstufungChip,
        matching: find.byType(MedailleGrafik),
      );
      expect(medailleInChip, findsOneWidget);

      final medailleWidget = tester.widget<MedailleGrafik>(medailleInChip);
      expect(medailleWidget.aktiv, isTrue);
    });

    testWidgets('Tippen auf ein Abzeichen zeigt den Info-Dialog mit Medaille',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AkademieAnsicht(
              initialerFortschritt: LernpfadFortschritt(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final einstufungChip =
          find.byKey(const Key('akademie-abzeichen-einstufung-absolviert'));
      await tester.ensureVisible(einstufungChip);
      await tester.pumpAndSettle();
      await tester.tap(einstufungChip);
      await tester.pumpAndSettle();

      // Info-Dialog ist sichtbar
      expect(find.byKey(const Key('abzeichen-info-dialog')), findsOneWidget);
      expect(find.byKey(const Key('abzeichen-info-medaille')), findsOneWidget);

      // Dialog lässt sich schließen
      await tester.tap(find.byKey(const Key('abzeichen-info-schliessen')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('abzeichen-info-dialog')), findsNothing);
    });

    testWidgets('zeigeMedailleFreigeschaltetDialog zeigt Medaille animiert',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => zeigeMedailleFreigeschaltetDialog(
                context: context,
                titel: 'Meisterleistung',
                beschreibung: 'Du hast alle Kriterien perfekt erfüllt.',
                abzeichenId: 'meisterleistung',
                iconKey: 'workspace_premium',
              ),
              child: const Text('Freischalten'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Freischalten'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('medaille-freischaltung-dialog')),
          findsOneWidget);
      expect(find.text('Meisterleistung'), findsOneWidget);
      expect(find.byKey(const Key('medaille-freigeschaltet-gross')),
          findsOneWidget);
    });
  });
}
