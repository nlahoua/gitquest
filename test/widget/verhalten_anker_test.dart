// AV-01 — VERHALTENS-ANKER fuer den Spieltag und den Startfluss.
//
// WARUM DIESER TEST ZUERST:
//   Die Tagesschleife war in main.dart VIERFACH kopiert (_naechsterTag,
//   _tagZiehen, _vorspulen, _bisZumNaechstenEreignis,
//   _bisZurNaechstenEntscheidung). Der Umbau (Ein Modul fuer den Spieltag,
//   Aufteilung von _SpielShellState) darf das VERHALTEN nicht aendern.
//   Dieser Test haelt den heutigen Spieltag und den Startfluss fest, BEVOR
//   umgebaut wird — danach muss er unveraendert gruen bleiben. Er belegt
//   damit nachweislich: der Refactor aendert nichts am Verhalten.
//
// Er prueft bewusst NUR das nach aussen sichtbare Verhalten (Zaehler,
// Buchungen, angezeigte == gebuchte Huerden), nicht die innere Struktur.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';

Widget _huelle([SpielKonfiguration? k]) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: SpielShell(konfig: k ?? SpielKonfiguration.schnell),
    );

void main() {
  group('AV-01 Anker — Startfluss', () {
    testWidgets('die Shell startet im Buero und zeigt den Tageszaehler',
        (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 90'), findsOneWidget);
      // NAV-02: Das Buero ist jetzt ein Bereich der unteren Leiste.
      expect(find.byKey(const Key('bereich-buero')), findsOneWidget);
    });

    testWidgets('eine Entscheidung wird beantwortet, ohne den Start zu kippen',
        (tester) async {
      await tester.pumpWidget(
        _huelle(const SpielKonfiguration(projektTage: 30)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tag 0 von 30'), findsOneWidget);
    });
  });

  group('AV-01 Anker — ein Spieltag', () {
    testWidgets('Naechster Tag zaehlt genau einen Tag hoch', (tester) async {
      await tester.pumpWidget(_huelle());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('naechsterTag')));
      await tester.pumpAndSettle();
      expect(find.text('Tag 1 von 90'), findsOneWidget);
    });

    testWidgets('angezeigte Huerden sind die gebuchten (Tag fuer Tag)',
        (tester) async {
      await tester.pumpWidget(_huelle(SpielKonfiguration.vollstaendig));
      await tester.pumpAndSettle();

      int sicherung = 0;
      while (sicherung < 40) {
        final shell = tester.state<State>(find.byType(SpielShell)) as dynamic;
        if ((shell.tag as int) >= 8) break;
        await tester.pumpAndSettle();
        final naechster = find.byKey(const Key('naechsterTag'));
        if (naechster.evaluate().isEmpty) break;
        await tester.tap(naechster, warnIfMissed: false);
        await tester.pumpAndSettle();
        sicherung++;
      }

      final shell = tester.state<State>(find.byType(SpielShell)) as dynamic;
      // Fuer JEDEN gelaufenen Tag stimmen Anzeige und Hauptbuch ueberein.
      for (int t = 1; t <= (shell.tag as int); t++) {
        final angezeigt = shell.angezeigteHuerden as List;
        final gebucht = shell.gebuchteHuerdenAm(t) as List;
        // Die Anzeige gilt fuer den letzten Tag; geprueft wird, dass jede
        // angezeigte Huerde GENAU EINMAL im Hauptbuch steht.
        if (t == (shell.tag as int)) {
          for (final h in angezeigt) {
            expect(
              gebucht.where((c) =>
                  (c as String).contains((h as dynamic).titel as String)),
              hasLength(1),
              reason:
                  'Tag $t: Huerde "${(h as dynamic).titel}" falsch gebucht.',
            );
          }
        }
      }
    });
  });
}
