// Widget-Tests fuer #86 — Prozessphasen waehlbar & Betrieb erreichbar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/start_auswahl.dart';

/// UI-04 (Review 3): „Los geht's" startet sofort. Der OPTIONALE
/// Anpassen-Dialog laesst sich mit EINEM Tap (`kette-weiter`) abschliessen.
Future<void> _ketteDurchlaufen(WidgetTester tester) async {
  await tester.pumpAndSettle();
  final weiter = find.byKey(const Key('kette-weiter'));
  if (weiter.evaluate().isEmpty) return;
  await tester.ensureVisible(weiter);
  await tester.tap(weiter);
  await tester.pumpAndSettle();
}

void main() {
  group('#86 Startauswahl: Phasen waehlbar', () {
    testWidgets('im eigenen Modus erscheinen Phasen-Chips inkl. Betrieb', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: StartAuswahl(onStart: (_) {})));
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      // Alle sechs Phasen sind als Chips sichtbar.
      for (final t in prozessTools) {
        expect(find.text(t.titel), findsWidgets,
            reason: 'Phase ${t.titel} muss waehlbar sein.');
      }
      expect(find.text('Betrieb'), findsOneWidget);
    });

    testWidgets('Betrieb ist zuschaltbar und wird uebernommen', (tester) async {
      SpielKonfiguration? erhalten;
      await tester.pumpWidget(
        MaterialApp(home: StartAuswahl(onStart: (k) => erhalten = k)),
      );
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      // Betrieb einschalten (Chip ggf. in den sichtbaren Bereich scrollen).
      final betrieb = find.text('Betrieb');
      await tester.ensureVisible(betrieb);
      await tester.pumpAndSettle();
      await tester.tap(betrieb);
      await tester.pumpAndSettle();
      final start = find.text('Los geht\'s');
      await tester.ensureVisible(start);
      await tester.pumpAndSettle();
      await tester.tap(start);
      // TW-02: Im Wahlweg fuehrt der Start-Knopf durch die Dialogkette.
      await _ketteDurchlaufen(tester);
      expect(erhalten, isNotNull);
      expect(erhalten!.aktivePhasen, contains(ProzessPhase.betrieb));
    });

    testWidgets('die letzte aktive Phase laesst sich nicht abwaehlen', (
      tester,
    ) async {
      SpielKonfiguration? erhalten;
      await tester.pumpWidget(
        MaterialApp(home: StartAuswahl(onStart: (k) => erhalten = k)),
      );
      await tester.ensureVisible(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Firma einrichten'));
      await tester.pumpAndSettle();
      // Ziel: nur noch EINE Phase aktiv. Startzustand: alle ausser Betrieb an.
      // Also: alle ausser Planung, Entwicklung, Integration, Kommunikation,
      // Finanz abschalten (Betrieb bleibt aus) und vier der fuenf abwaehlen.
      for (final p in [
        ProzessPhase.entwicklung,
        ProzessPhase.integration,
        ProzessPhase.kommunikation,
        ProzessPhase.finanz,
      ]) {
        final titel = prozessTools.firstWhere((t) => t.phase == p).titel;
        final chip = find.text(titel);
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }
      // Nur noch Planung ist aktiv. Ein weiterer Klick darf sie NICHT entfernen.
      final planung = find.text('Planung');
      await tester.ensureVisible(planung);
      await tester.pumpAndSettle();
      await tester.tap(planung);
      await tester.pumpAndSettle();
      final start = find.text('Los geht\'s');
      await tester.ensureVisible(start);
      await tester.pumpAndSettle();
      await tester.tap(start);
      // TW-02: Im Wahlweg fuehrt der Start-Knopf durch die Dialogkette.
      await _ketteDurchlaufen(tester);
      expect(erhalten!.aktivePhasen, hasLength(1));
      expect(erhalten!.aktivePhasen, contains(ProzessPhase.planung));
    });
  });

  group('#86 SpielShell: phaseIndex bezieht sich auf aktive Phasen', () {
    testWidgets('ohne Planung startet die Shell auf der ersten aktiven Phase', (
      tester,
    ) async {
      // Planung ist abgewaehlt -> erste aktive Phase ist Entwicklung.
      const k = SpielKonfiguration(
        aktivePhasen: {
          ProzessPhase.entwicklung,
          ProzessPhase.finanz,
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const SpielShell(konfig: k),
        ),
      );
      await tester.pumpAndSettle();
      // NAV-02: Die Shell startet im Buero; erst in den Bereich Werkzeuge
      // wechseln, dort ist die Phasenleiste. Entwicklung ist die erste aktive
      // Phase (Planung abgewaehlt).
      await tester.tap(find.byKey(const Key('bereich-werkzeuge')));
      await tester.pumpAndSettle();
      expect(find.text('Planung'), findsNothing);
      expect(find.text('Entwicklung'), findsWidgets);
    });
  });
}
