import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/investitionen.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/render/tool_skin_2.dart';
import 'package:gitquest/ui/komponenten/spiel_knopf.dart';

void main() {
  group('SP-04: Weiterbildung als Spielentscheidung - Widget Tests', () {
    testWidgets(
        'EntwicklungSkin zeigt Weiterbildungskarte und löst Investition aus',
        (tester) async {
      final engine = EconomyEngine(
        const Balancing(),
        10000,
        90,
        Projektart.software,
      );
      final firma = Firma('TestFirma', engine);

      Investition? gewaehlteInvestition;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EntwicklungSkin(
              firma: firma,
              untertab: 'codeReview',
              tag: 2,
              onInvestieren: (inv) {
                gewaehlteInvestition = inv;
              },
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('weiterbildung-entscheidung-karte')),
          findsOneWidget);
      expect(find.byKey(const Key('code-review-weiterbildung-knopf')),
          findsOneWidget);
      expect(find.text('Weiterbildung buchen (1.800 €)'), findsOneWidget);

      await tester
          .tap(find.byKey(const Key('code-review-weiterbildung-knopf')));
      await tester.pumpAndSettle();

      expect(gewaehlteInvestition, isNotNull);
      expect(gewaehlteInvestition!.art, equals(InvestitionsArt.weiterbildung));
      expect(gewaehlteInvestition!.tag, equals(2));
    });

    testWidgets(
        'Weiterbildungsknopf ist deaktiviert, wenn heute bereits gebucht',
        (tester) async {
      final engine = EconomyEngine(
        const Balancing(),
        10000,
        90,
        Projektart.software,
      );
      final firma = Firma('TestFirma', engine);
      firma.engine
          .investiere(InvestitionsKatalog.weiterbildung(5), investieren: true);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EntwicklungSkin(
              firma: firma,
              untertab: 'codeReview',
              tag: 5,
              onInvestieren: (_) {},
            ),
          ),
        ),
      );

      final buttonFinder =
          find.byKey(const Key('code-review-weiterbildung-knopf'));
      expect(buttonFinder, findsOneWidget);
      expect(find.text('Weiterbildung heute gebucht'), findsOneWidget);

      final spielKnopf = tester.widget<SpielKnopf>(buttonFinder);
      expect(spielKnopf.onDruck, isNull);
    });

    testWidgets(
        'AkademieAnsicht zeigt Weiterbildungs-Chip und Schulungs-Pate-Abzeichen',
        (tester) async {
      const fortschritt = LernpfadFortschritt(
        weiterbildungsEntscheidungen: 3,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AkademieAnsicht(
              initialerFortschritt: fortschritt,
            ),
          ),
        ),
      );

      expect(
          find.byKey(const Key('akademie-schulungen-anzahl')), findsOneWidget);
      expect(find.text('3 Team-Weiterbildungen im Projekt gefördert'),
          findsOneWidget);

      final abzeichenFinder = find
          .byKey(const Key('akademie-abzeichen-weiterbildungs-entscheider'));
      expect(abzeichenFinder, findsOneWidget);
      expect(find.text('Schulungs-Pate'), findsOneWidget);
    });
  });
}
