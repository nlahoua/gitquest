// Business-Test-Suite: Block 4 - Lerneffekt & Ursache-Wirkung (B4)
// ERWARTUNG: ROT - UI-Skins nutzen hartcodierte Daten und verschweigen Buchungsformeln (Datei:Zeile-Belege vorhanden).
// Prüft die Sichtbarkeit von LedgerEntry.formula sowie die Entkopplung von Engine und UI-Skins.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/tool_skin.dart';
import 'package:gitquest/render/tool_skin_2.dart';

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  group('B4: Lerneffekt & Ursache-Wirkung', () {
    testWidgets(
        'FinanzSkin: Prüfe ob Buchungsformel (LedgerEntry.formula) im UI sichtbar ist',
        (
      tester,
    ) async {
      final engine = EconomyEngine();
      engine.apply(const SimEvent(1, EventType.featureMerged, 'Auth-Flow', 3));
      final firma = Firma('TestFirma', engine);

      final testFormula =
          engine.ledger.first.formula; // U=1000*f_R(50)*f_Q(60)*m_S(3)
      expect(testFormula, isNotEmpty,
          reason: 'Engine generiert Formeln zur Nachvollziehbarkeit.');

      await tester.pumpWidget(_huelle(FinanzSkin(firma: firma)));
      await tester.pumpAndSettle();

      // Neu (Graphen): ueber dem Hauptbuch stehen Bilanz-Kacheln, Budget-,
      // Burn-Rate-, Radar- und Timeline-Graphen. Das Hauptbuch ist eine
      // lazy ListView — ohne Scrollen wird die Buchung nicht gebaut.
      await tester.scrollUntilVisible(
        find.textContaining('Merge: Auth-Flow'),
        300,
        scrollable: find.byType(Scrollable).last,
      );

      // Ursache/Titel (l.cause) ist sichtbar
      expect(find.textContaining('Merge: Auth-Flow'), findsOneWidget);

      // #87 BEHOBEN: Die Erklaerformel wird jetzt im UI gerendert.
      final formulaInUI = find.textContaining(testFormula);
      expect(
        formulaInUI,
        findsOneWidget,
        reason: 'Der FinanzSkin zeigt die Erklaerformel (LedgerEntry.formula).',
      );
      // Und der Kontostand danach.
      expect(find.textContaining('Kontostand danach'), findsWidgets);
    });

    testWidgets(
        'EntwicklungSkin: Prüfe ob PR-Liste dynamisch aus der Engine gespeist wird',
        (
      tester,
    ) async {
      final engine = EconomyEngine();
      // Erzeuge 5 Merges in der Engine
      for (int i = 0; i < 5; i++) {
        engine.apply(SimEvent(
            i + 1, EventType.featureMerged, 'Dynamisches Feature $i', 2));
      }
      final firma = Firma('TestFirma', engine);

      await tester.pumpWidget(_huelle(EntwicklungSkin(firma: firma)));
      await tester.pumpAndSettle();

      // #95 BEHOBEN: Engine-Ereignisse erscheinen jetzt in der PR-Liste.
      final dynamicFeatureInUI = find.textContaining('Dynamisches Feature 0');
      expect(dynamicFeatureInUI, findsOneWidget,
          reason:
              'Engine-Ereignisse muessen im EntwicklungSkin sichtbar sein.');

      // Die alten hartcodierten PRs sind verschwunden.
      expect(find.textContaining('#1041'), findsNothing);
      expect(
        find.text('Offline-Cache implementieren'),
        findsNothing,
        reason: 'EntwicklungSkin speist sich aus der Engine, nicht aus einer '
            'hartcodierten PR-Liste.',
      );
    });

    testWidgets(
        'PlanungSkin & KommunikationSkin: speisen sich aus dem Spielzustand', (
      tester,
    ) async {
      final engine = EconomyEngine();
      engine.apply(const SimEvent(1, EventType.bugAged, 'Auth-Refactor', 2));
      engine.apply(const SimEvent(2, EventType.ciRed, 'Flaky Test', 1));
      final firma = Firma('TestFirma', engine);

      // PlanungSkin
      await tester.pumpWidget(_huelle(PlanungSkin(firma: firma)));
      await tester.pumpAndSettle();

      // #95 BEHOBEN: Das Ticket stammt aus dem Bug-Ereignis.
      expect(
        find.text('Auth-Refactor'),
        findsOneWidget,
        reason: 'PlanungSkin zeigt Tickets aus dem echten Spielverlauf.',
      );

      // KommunikationSkin
      await tester.pumpWidget(_huelle(KommunikationSkin(firma: firma)));
      await tester.pumpAndSettle();

      // Die Nachricht wird aus dem Ereignis erzeugt (kein Personbezug, DAT-05).
      expect(
        find.textContaining('CI ist rot'),
        findsWidgets,
        reason: 'KommunikationSkin erzeugt Nachrichten aus Ereignissen.',
      );
      expect(find.textContaining('Mira'), findsNothing);
    });
  });
}
