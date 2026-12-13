// TR-01: Akademie als eigener Ort — Widget-Tests.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/hauptmenue.dart';
import 'package:gitquest/render/code_review_sheet.dart';

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: child,
    );

void main() {
  group('TR-01 — Akademie als eigener Ort Widget Tests', () {
    testWidgets('AkademieAnsicht zeigt Header, Freies Training und Modulliste',
        (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      expect(find.text('Akademie'), findsOneWidget);
      expect(find.byKey(const Key('akademie-zurueck')), findsOneWidget);
      expect(find.byKey(const Key('akademie-freies-training')), findsOneWidget);
      expect(find.byKey(const Key('akademie-modul-liste')), findsOneWidget);
      expect(find.byKey(const Key('akademie-modul-MOD-01')), findsOneWidget);
    });

    testWidgets('Freies Training öffnet RaetselSheet zum Üben', (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('akademie-freies-training')));
      await tester.pumpAndSettle();

      expect(find.byType(RaetselSheet), findsOneWidget);
      expect(find.textContaining('Akademie-Training'), findsOneWidget);
    });

    testWidgets('Tipp auf Modul öffnet passende Übung', (tester) async {
      await tester.pumpWidget(_huelle(const AkademieAnsicht()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('akademie-modul-MOD-01')));
      await tester.pumpAndSettle();

      if (find.byKey(const Key('lernkarte-starten')).evaluate().isNotEmpty) {
        final knopf = find.byKey(const Key('lernkarte-starten'));
        await tester.ensureVisible(knopf);
        await tester.pumpAndSettle();
        await tester.tap(knopf);
        await tester.pumpAndSettle();
      }

      expect(find.byType(RaetselSheet), findsOneWidget);
    });

    testWidgets('Hauptmenü enthält Akademie-Kachel und ruft Callback auf',
        (tester) async {
      var akademieGeoeffnet = false;
      await tester.pumpWidget(_huelle(Hauptmenue(
        onNeuesSpiel: () {},
        onAkademie: () => akademieGeoeffnet = true,
      )));
      await tester.pumpAndSettle();

      final kachel = find.byKey(const Key('menue-akademie'));
      expect(kachel, findsOneWidget);

      await tester.tap(kachel);
      await tester.pumpAndSettle();

      expect(akademieGeoeffnet, isTrue);
    });
  });
}
