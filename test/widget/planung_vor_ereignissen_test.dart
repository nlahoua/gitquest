// REGRESSIONSTEST fuer den gemeldeten logischen Fehler (2026-10-03):
// "Schon beim ersten Sprint beim Planning passieren Events wie PR, die
//  keinen Sinn machen."
//
// GEMESSENER Ist-Zustand vor dem Fix: Am Sprint-Starttag (Tag 1) liefen die
// Tagesereignisse dem Planning VORRAUS:
//   * der handgepflegte Tages-Feed buchte sofort einen gemergten PR
//     ("Auth-Flow"), bevor irgendetwas geplant war, und
//   * der Entscheidungsrhythmus (`art = tag % 3`) legte an Tag 1 einen
//     Dialog "Review: PR #1" vor — ein PR, den es noch gar nicht gibt.
//
// Ziel (vom Nutzer als Fall A bestaetigt): Erst das Planning des Sprints,
// DANN die Tagesereignisse. Solange das Planning am Starttag offen ist, darf
// kein Entscheidungs-Dialog erscheinen.
//
//   flutter test test/widget/planung_vor_ereignissen_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/ereignis_karte.dart';

void main() {
  testWidgets(
    'Am Sprint-Starttag kommt ERST das Planning, kein PR-Event davor '
    '(gemessener Ist-Zustand, 2026-10-03)',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const SpielShell(konfig: SpielKonfiguration()),
      ));
      await tester.pumpAndSettle();

      // Tag 1 ziehen: Sprint-1-Starttag, Planning ist noch offen.
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();

      // (1) Das Planning-Overlay MUSS offen sein ...
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget,
          reason: 'Am Sprint-Starttag muss das Planning offen sein.');

      // (2) ... und KEIN Entscheidungs-Dialog (der "Review: PR #1"-Dialog)
      //     darf sich davorschieben, solange nicht geplant wurde.
      expect(find.byType(AlertDialog), findsNothing,
          reason: 'Vor dem Abschluss des Plannings darf kein '
              'Entscheidungs-Dialog (z.B. "Review: PR #1") erscheinen.');
      // UI-03: Auch keine Ereigniskarte (die neue Darstellung der Ereignisse).
      expect(find.byType(EreignisKarte), findsNothing,
          reason: 'Vor dem Abschluss des Plannings darf keine Ereigniskarte '
              '(z.B. "Review: PR #1") erscheinen.');

      // (3) Ohne Plan gibt es noch keinen PR: der Review-Dialog-Text darf
      //     nirgends stehen.
      expect(find.textContaining('Review: PR'), findsNothing,
          reason: 'Ein PR-Review ohne PR ergibt keinen Sinn.');
    },
  );
}
