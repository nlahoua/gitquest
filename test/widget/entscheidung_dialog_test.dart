// REGRESSIONSTEST fuer den gemeldeten Fehler (2026-10-03):
// "Man kann bei den folgenden Sprint Plannings keine neuen Anforderungen
//  in den Sprint ziehen."
//
// Gemessene Ursache: Eine offene Entscheidung darf
// sich nach dem Bestaetigen NICHT sofort wieder als Dialog oeffnen. Sonst
// blockiert die modale Barriere (AbsorbPointer) den "Naechster Tag"-Knopf
// dauerhaft: der Tag bleibt auf 1 stehen, das Planning hängt auf Sprint 1,
// und weil Sprint 1 schon fertig ist, ist Ziehen wirkungslos.
//
// Der Test prueft genau das: nach dem Bestaetigen der Entscheidung muss
// (a) keine Ereigniskarte mehr offen sein UND (b) der Tag wirklich vorruecken.
//
// UI-03 (Review 3): Die Ereignisse sind KEIN AlertDialog mehr, sondern eine
// eingeflogene Ereigniskarte. Statt find.byType(AlertDialog) wird die Karte
// ueber ihre Options-Keys (entscheidung-option-*) gefunden.
//
//   flutter test test/widget/entscheidung_dialog_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

void main() {
  testWidgets(
    'Entscheidung bestaetigen schliesst den Dialog dauerhaft '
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

      // Tag 1 ist Sprint-Starttag. REIHENFOLGE (2026-10-03, Fall A): Hier hat
      // das Planning Vorrang — die erste Entscheidung kommt erst danach.
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planung-overlay')), findsOneWidget,
          reason: 'Am Starttag muss zuerst das Planning stehen.');
      final zurueck = find.byKey(const Key('zurueck'));
      if (zurueck.evaluate().isNotEmpty) {
        await tester.tap(zurueck.first, warnIfMissed: false);
      } else {
        await tester.tap(find.byKey(const Key('planung-ueberspringen')),
            warnIfMissed: false);
      }
      await tester.pumpAndSettle();
      final option = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey &&
            k.value is String &&
            (k.value as String).startsWith('entscheidung-option-sit-');
      });
      expect(option, findsWidgets,
          reason:
              'Nach dem Planning muss die Entscheidung als Karte erscheinen.');

      // Die Entscheidung bestaetigen (der "gruendliche" Weg ist die letzte
      // Option jeder Situation — generisch darueber gefunden).
      final gruendlich = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey &&
            k.value is String &&
            (k.value as String).startsWith('entscheidung-option-sit-') &&
            (k.value as String).endsWith('-gruendlich');
      });
      expect(gruendlich, findsWidgets);
      await tester.tap(gruendlich.first, warnIfMissed: false);
      await tester.pumpAndSettle();

      // (a) KEINE Ereigniskarte mehr offen — kein Wieder-Oeffnen derselben Wahl.
      expect(find.byKey(const Key('buchungs-flug')), findsNothing);
      expect(
        find.byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey &&
              k.value is String &&
              (k.value as String).startsWith('entscheidung-option-');
        }),
        findsNothing,
        reason: 'Nach dem Bestaetigen darf die Entscheidung nicht erneut '
            'aufgehen (Endlos-Dialog).',
      );

      // (b) Der Tag ist wirklich vorgerueckt und der Knopf bedienbar.
      // NAV-04: Die Tagesanzeige („Tag 1 von 91") steht in der KOPFZEILE,
      // der Fusszeilen-Knopf zeigt nur noch „Weiter". Deshalb wird hier die
      // Kopfzeilen-Zahl gesucht — nicht mehr der alte Knopftext
      // „Nächster Tag (Tag 1 von 91)".
      final tagText = tester
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data)
          .whereType<String>()
          .where((s) => RegExp(r'^Tag \d+ von \d+').hasMatch(s.trim()))
          .toList();
      expect(tagText, isNotEmpty);
      // GEMESSEN (2026-10-03): „Gründlich lesen" hat die Wirkung `Tage +1`,
      // die Projektzeit waechst also auf 91. Der Tag selbst bleibt 1 — der
      // Test prueft genau, dass Tag UND Dialog-Zustand stimmen, nicht eine
      // erfundene Periodendauer.
      expect(tagText.first, contains('1 von 90'),
          reason: 'Nach dem ersten Zug steht der Tag auf 1 (gruendlicher Weg '
              'kostet Geld statt Verzugstage).');

      // Ein weiterer Klick muss den Tag wirklich auf 2 bringen — bisher
      // blieb er wegen der modalen Barriere auf 1 stehen.
      await tester.tap(find.byKey(const Key('naechsterTag')),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      // Etwaige neue Dialoge wegklicken (Tag 2 legt keine grosse
      // Situations-Entscheidung an — die kommt nur am Sprint-Starttag —,
      // Tag-Grenzen koennen aber Huerden ausloesen). UI-03: die erste
      // Option der Huerdenkarte wird gewaehlt.
      for (final k in const ['huerde-option-pairing', 'ereignisOk']) {
        final f = find.byKey(Key(k));
        if (f.evaluate().isNotEmpty) {
          await tester.tap(f.first, warnIfMissed: false);
          await tester.pumpAndSettle();
        }
      }
      final tagText2 = tester
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data)
          .whereType<String>()
          .where((s) => RegExp(r'^Tag \d+ von \d+').hasMatch(s.trim()))
          .toList();
      expect(tagText2, isNotEmpty);
      expect(tagText2.first, isNot(contains('1 von 90')),
          reason: 'Der Tag muss nach dem zweiten Klick vorgerueckt sein — '
              'genau das verhinderte der Endlos-Dialog.');
    },
  );
}
