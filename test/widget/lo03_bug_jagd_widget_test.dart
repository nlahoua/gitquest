import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/bug_jagd.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/render/bug_jagd_sheet.dart';
import 'package:gitquest/render/tool_skin_2.dart';

void main() {
  group('LO-03: Bug-Jagd (Widget-Tests)', () {
    testWidgets('BugJagdSheet führt durch Aufgaben und zeigt Abschluss an',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final aufgaben = BugJagdKatalog.alle.take(3).toList();
      BugJagdErgebnis? ergebnis;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BugJagdSheet(
                aufgaben: aufgaben,
                offeneProjektBugs: 2,
                onBeendet: (e) {
                  ergebnis = e;
                },
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('bug-jagd-sheet')), findsOneWidget);
      expect(find.byKey(const Key('bug-jagd-schritt')), findsOneWidget);
      expect(find.textContaining('Bug 1 von 3'), findsOneWidget);

      // Für jede der 3 Aufgaben die richtige Zeile antippen und weitergehen
      for (var i = 0; i < 3; i++) {
        final a = aufgaben[i];
        // Richtige Zeile im Code antippen
        await tester.tap(find.text(a.code[a.fehlerZeile - 1]));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('bug-jagd-erklaerung')), findsOneWidget);
        expect(find.byKey(const Key('bug-jagd-weiter-knopf')), findsOneWidget);

        await tester.tap(find.byKey(const Key('bug-jagd-weiter-knopf')));
        await tester.pumpAndSettle();
      }

      expect(ergebnis, isNotNull);
      expect(ergebnis!.gefundeneBugs, equals(3));
      expect(find.byKey(const Key('bug-jagd-abschluss-karte')), findsOneWidget);
      expect(find.textContaining('3 von 3 gefangen!'), findsOneWidget);
      expect(find.byKey(const Key('bug-jagd-beenden-knopf')), findsOneWidget);
    });

    testWidgets('EntwicklungSkin zeigt Bug-Jagd-Karte mit Start-Knopf',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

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

      expect(find.byKey(const Key('bug-jagd-karte')), findsOneWidget);
      expect(find.byKey(const Key('bug-jagd-starten-knopf')), findsOneWidget);
    });
  });
}
