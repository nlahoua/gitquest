// SP-03: Folgen sichtbar machen.
//
// Abnahmekriterien:
// 1. Nach einer richtigen Review-Antwort erscheint der Hinweis
//    „Dein Review am Tag X hat den Fehler in ‚...‘ gefunden – kein Rückruf.“
//    spätestens im nächsten Sprint-Review.
// 2. Rutscht ein Bug durch, erscheint
//    „Dieser Bug wäre im Review an Tag X sichtbar gewesen.“
// 3. Das Sprint-Review zeigt die Zusammenfassung:
//    „Reviews: X von Y Fehlern gefunden“.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/sprint_report.dart';
import 'package:gitquest/spiel/abschluss_ansichten.dart';
import 'package:gitquest/spiel/heute_karte.dart';

Widget _huelle(Widget w) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: SingleChildScrollView(child: w)),
    );

void main() {
  group('SP-03: Folgen sichtbar machen', () {
    testWidgets(
        'Tagesrückblick auf der Heute-Karte zeigt Hinweis auf gelöstes Review',
        (tester) async {
      final engine = EconomyEngine();
      final firma = Firma('Testfirma', engine, dayOf90: 4);

      // Review an Tag 4 gelöst
      engine.beantworteRaetsel(
        raetselId: 'CR-001',
        gewaehlt: 0,
        richtig: 0,
        bonus: 0,
        tag: 4,
        titel: 'Warenkorb-Summe',
      );

      final hinweise = firma.reviewHinweiseFuerTag(4);
      expect(
          hinweise,
          contains(
              'Dein Review am Tag 4 hat den Fehler in ‚Warenkorb-Summe‘ gefunden – kein Rückruf.'));

      await tester.pumpWidget(_huelle(HeuteKarte(
        sachen: const [],
        kasseDelta: 0,
        meldungen: hinweise,
        onHauptaktion: (_) {},
      )));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
            'Dein Review am Tag 4 hat den Fehler in ‚Warenkorb-Summe‘ gefunden – kein Rückruf.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Sprint-Review zeigt „Reviews: X von Y Fehlern gefunden“ und Hinweise',
        (tester) async {
      final engine = EconomyEngine();

      // Zwei Reviews richtig gelöst an Tag 2 und 4
      engine.beantworteRaetsel(
        raetselId: 'CR-001',
        gewaehlt: 0,
        richtig: 0,
        bonus: 0,
        tag: 2,
        titel: 'Warenkorb-Summe',
      );
      engine.beantworteRaetsel(
        raetselId: 'CR-002',
        gewaehlt: 0,
        richtig: 0,
        bonus: 0,
        tag: 4,
        titel: 'Rabatt-Berechnung',
      );

      // Ein Review falsch gelöst an Tag 6 (Bug rutscht durch)
      engine.beantworteRaetsel(
        raetselId: 'CR-003',
        gewaehlt: 1,
        richtig: 0,
        bonus: 0,
        tag: 6,
        titel: 'Kassen-Export',
      );

      final firma = Firma('Commit & Co.', engine, dayOf90: 10);
      final hinweise = firma.reviewHinweiseFuerBereich(1, 10);
      final aufzeichnungen = engine.reviewAufzeichnungen
          .where((r) => r.tag >= 1 && r.tag <= 10)
          .toList();
      final gefundeneFehler = aufzeichnungen.where((r) => r.richtig).length;
      final gesamtFehler = aufzeichnungen.length;

      final report = baueSprintReport(
        firmenname: firma.name,
        sprintNummer: 1,
        startTag: 1,
        endTag: 10,
        sprintZiel: 'Erster Sprint',
        fertigeStories: 3,
        offeneStories: 0,
        fertigePunkte: 24,
        offenePunkte: 0,
        kundenreaktion: 'Sehr zufrieden.',
        buchungen: firma.buchungen,
        vorherigeSprints: const [],
        reviewsGefunden: gefundeneFehler,
        reviewsGesamt: gesamtFehler,
        reviewHinweise: hinweise,
      );

      expect(report.reviewsSatz, 'Reviews: 2 von 3 Fehlern gefunden');
      expect(report.reviewHinweise, hasLength(3));
      expect(
        report.reviewHinweise,
        contains(
            'Dein Review am Tag 2 hat den Fehler in ‚Warenkorb-Summe‘ gefunden – kein Rückruf.'),
      );
      expect(
        report.reviewHinweise,
        contains('Dieser Bug wäre im Review an Tag 6 sichtbar gewesen.'),
      );

      // Widget-Test: Rendern des Sprint-Report-Blatts
      await tester.pumpWidget(_huelle(SprintReportBlatt(report: report)));
      await tester.pumpAndSettle();

      expect(find.text('Reviews: 2 von 3 Fehlern gefunden'), findsOneWidget);
      expect(
        find.textContaining(
            'Dein Review am Tag 2 hat den Fehler in ‚Warenkorb-Summe‘ gefunden – kein Rückruf.'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
            'Dieser Bug wäre im Review an Tag 6 sichtbar gewesen.'),
        findsOneWidget,
      );
    });
  });
}
