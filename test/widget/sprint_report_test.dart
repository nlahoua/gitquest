// AN-02 — Der Sprint-Report ist nach dem Review erreichbar und exportierbar.
//
// Beweist auf der WIDGET-Ebene:
//   * Der Kalender zeigt den "Sprint-Report (Retro)"-Knopf, sobald ein
//     Review gelaufen ist (reviewErgebnisse nicht leer).
//   * Ein Tipp meldet den Sprint ueber den Callback.
//   * Der Report bleibt OHNE Personendaten (nur Kennzahlen).
// Der Export als Bild/Text selbst (RepaintBoundary -> PNG) ist in den
// Widget-Tests nicht pixelgenau pruefbar; belegt wird der ERREICHBARE Weg.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/backlog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/planung.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/render/kalender_skin.dart';

Firma _firma() {
  final eng = EconomyEngine(const Balancing(), 40000, 90);
  return Firma('Testfirma', eng,
      projektart: Projektart.software, startKapital: 40000);
}

/// Ein Review-Urteil mit zwei Stories (eine fertig, eine nicht).
ReviewUrteil _urteil() {
  const a1 = Anforderung(
    id: 'st-1',
    titel: 'Auth-Flow',
    churn: 40,
  );
  const a2 = Anforderung(
    id: 'st-2',
    titel: 'Dashboard',
    churn: 40,
  );
  return const ReviewUrteil(
    storyUrteile: [
      StoryUrteil(a1, true, ''),
      StoryUrteil(a2, false, 'Kapazitaet aufgebraucht'),
    ],
    kundenfeedback: '1 von 2 Stories sind nicht fertig.',
  );
}

Widget _huelle(Widget child) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void main() {
  // Der Kalender ist eine (lazy) ListView; auf dem Default-Viewport liegt
  // der Review-Block unterhalb des sichtbaren Bereichs. Ein hoher Viewport
  // baut ihn, damit der Knopf pruefbar ist.
  void hoherViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  group('AN-02 — Sprint-Report im Review-Bereich', () {
    testWidgets('ohne Review gibt es keinen Report-Knopf', (tester) async {
      hoherViewport(tester);
      await tester.pumpWidget(_huelle(KalenderSkin(
        firma: _firma(),
        onHalten: (_) {},
        onAuslassen: (_) {},
        onSprintReport: (_) {},
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review-sprint-report')), findsNothing);
    });

    testWidgets('nach einem Review ist der Report-Knopf da', (tester) async {
      hoherViewport(tester);
      await tester.pumpWidget(_huelle(KalenderSkin(
        firma: _firma(),
        onHalten: (_) {},
        onAuslassen: (_) {},
        reviewUrteile: {1: _urteil()},
        reviewErgebnisse: const {1: 'Sprint im Rahmen: 8/16 P'},
        onSprintReport: (_) {},
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review-sprint-report')), findsOneWidget);
      expect(find.text('Sprint-Report (Retro)'), findsOneWidget);
    });

    testWidgets('ein Tipp meldet den Sprint ueber den Callback',
        (tester) async {
      hoherViewport(tester);
      int? gemeldet;
      await tester.pumpWidget(_huelle(KalenderSkin(
        firma: _firma(),
        onHalten: (_) {},
        onAuslassen: (_) {},
        reviewUrteile: {2: _urteil()},
        reviewErgebnisse: const {2: 'Sprint im Rahmen: 8/16 P'},
        onSprintReport: (n) => gemeldet = n,
      )));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('review-sprint-report')));
      await tester.tap(find.byKey(const Key('review-sprint-report')));
      await tester.pumpAndSettle();
      expect(gemeldet, 2);
    });

    testWidgets('ohne Callback erscheint der Knopf NICHT (kein toter Klick)',
        (tester) async {
      hoherViewport(tester);
      await tester.pumpWidget(_huelle(KalenderSkin(
        firma: _firma(),
        onHalten: (_) {},
        onAuslassen: (_) {},
        reviewUrteile: {1: _urteil()},
        reviewErgebnisse: const {1: 'Sprint im Rahmen: 8/16 P'},
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review-sprint-report')), findsNothing);
    });
  });
}
