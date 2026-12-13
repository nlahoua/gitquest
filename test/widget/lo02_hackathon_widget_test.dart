import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/hackathon.dart';
import 'package:gitquest/render/hackathon_sheet.dart';
import 'package:gitquest/render/tool_skin_2.dart';

void main() {
  group('LO-02: Hackathon-Wochenende (Widget-Tests)', () {
    testWidgets(
        'HackathonSheet erlaubt Auswahl und zeigt Erfolgszusammenfassung',
        (tester) async {
      final projekte = HackathonKatalog.alle.take(2).toList();
      HackathonProjekt? gewaehltesProjekt;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HackathonSheet(
                projekte: projekte,
                onHackathonAbgeschlossen: (p) {
                  gewaehltesProjekt = p;
                },
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('hackathon-sheet')), findsOneWidget);
      expect(
          find.byKey(Key('hackathon-karte-${projekte[0].id}')), findsOneWidget);
      expect(
          find.byKey(Key('hackathon-karte-${projekte[1].id}')), findsOneWidget);

      // Erstes Projekt auswählen
      await tester.tap(find.byKey(Key('hackathon-karte-${projekte[0].id}')));
      await tester.pumpAndSettle();

      // Starten
      expect(find.byKey(const Key('hackathon-durchfuehren-knopf')),
          findsOneWidget);
      await tester.tap(find.byKey(const Key('hackathon-durchfuehren-knopf')));
      await tester.pumpAndSettle();

      expect(gewaehltesProjekt?.id, equals(projekte[0].id));
      expect(find.byKey(const Key('hackathon-erfolg-zusammenfassung')),
          findsOneWidget);
      expect(find.textContaining('Hackathon-Erfolg: ${projekte[0].titel}'),
          findsOneWidget);
      expect(
          find.byKey(const Key('hackathon-schliessen-knopf')), findsOneWidget);
    });

    testWidgets('EntwicklungSkin zeigt Hackathon-Karte mit Öffnen-Knopf',
        (tester) async {
      final eng = EconomyEngine();
      final firma = Firma('Testfirma', eng, dayOf90: 2);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EntwicklungSkin(
              firma: firma,
              untertab: 'codeReview',
              tag: 2,
              seed: 'test-seed',
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('hackathon-karte')), findsOneWidget);
      expect(find.byKey(const Key('hackathon-oeffnen-knopf')), findsOneWidget);
    });
  });
}
