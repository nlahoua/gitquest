import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/render/akademie_ansicht.dart';

void main() {
  group('TR-06: Abzeichen und Fortschrittskarte - Widget Tests', () {
    testWidgets('Fortschrittskarte zeigt Metriken und Abzeichen-Chips an',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: LernpfadFortschritt(),
          ),
        ),
      );

      // Fortschrittskarte ist vorhanden
      expect(
          find.byKey(const Key('akademie-fortschrittskarte')), findsOneWidget);
      expect(find.text('Lernfortschritt & Meilensteine'), findsOneWidget);
      expect(find.text('0 %'), findsOneWidget);
      expect(find.text('0 von 7 Modulen abgeschlossen · 0 Aufgaben gelöst'),
          findsOneWidget);

      // Abzeichen-Bereich ist vorhanden
      expect(
          find.byKey(const Key('akademie-abzeichen-bereich')), findsOneWidget);
      expect(
          find.text(
              '0 von ${AkademieAbzeichenKatalog.alle.length} freigeschaltet'),
          findsOneWidget);

      // Einzelne Abzeichen-Chips sind auffindbar
      expect(find.byKey(const Key('akademie-abzeichen-einstufung-absolviert')),
          findsOneWidget);
      expect(find.byKey(const Key('akademie-abzeichen-modul-1-meister')),
          findsOneWidget);
      expect(find.byKey(const Key('akademie-abzeichen-akademie-absolvent')),
          findsOneWidget);
    });

    testWidgets('Freigeschaltete Abzeichen werden aktiv hervorgehoben',
        (tester) async {
      const fortschrittMitErfolgen = LernpfadFortschritt(
        aktuelleStufe: 2,
        einstufungAbsolviert: true,
        einstufungPunkte: 2,
        geloesteAufgaben: {
          'CR-001',
          'CR-008',
          'CR-018',
          'TRC-01'
        }, // MOD-01 komplett
        wiederholteFehlerAnzahl: 1,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: AkademieAnsicht(
            initialerFortschritt: fortschrittMitErfolgen,
          ),
        ),
      );

      expect(
          find.byKey(const Key('akademie-fortschrittskarte')), findsOneWidget);
      expect(find.text('1 von 7 Modulen abgeschlossen · 4 Aufgaben gelöst'),
          findsOneWidget);

      // Freigeschaltete Abzeichen zählen: Einstufung, Modul 1, Stufe 2, Fehler-Bezwinger = 4
      expect(
          find.text(
              '4 von ${AkademieAbzeichenKatalog.alle.length} freigeschaltet'),
          findsOneWidget);

      // Einstufungs-Pionier ist freigeschaltet
      final einstufungChip =
          find.byKey(const Key('akademie-abzeichen-einstufung-absolviert'));
      expect(einstufungChip, findsOneWidget);

      // Variablen-Meister ist freigeschaltet
      final mod1Chip =
          find.byKey(const Key('akademie-abzeichen-modul-1-meister'));
      expect(mod1Chip, findsOneWidget);

      // Fehler-Bezwinger ist freigeschaltet
      final fehlerChip =
          find.byKey(const Key('akademie-abzeichen-fehler-bezwinger'));
      expect(fehlerChip, findsOneWidget);
    });
  });
}
