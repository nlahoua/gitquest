// Golden-Tests Welle 10c (AAA-QA-03): weitere Bestands-Ansichten.
//
// WARUM ES DIESE VIERTE DATEI GIBT
//   Neben den sechs Werkzeug-Skins, Buero, Kalender und Analyse gibt es
//   weitere eigenstaendige Ansichten, die bisher in KEINEM Bild standen:
//   die Menue-Kachel, das Tutorial, die Reiter-Varianten. Sie sind
//   deterministisch (feste Texte, keine Uhren), also golden-faehig — und
//   genau darum hier.
//
// DETERMINISMUS (SIM-01): feste Inhalte, bewegungReduzieren AN.
//
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/barrierefreiheit.dart';
import 'package:gitquest/render/hauptmenue.dart';
import 'package:gitquest/render/tutorial_skin.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';
import 'package:gitquest/ui/tokens/tokens.dart';

Widget _huelle(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(body: child),
    );

void _handy(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => bewegungReduzieren.value = true);
  tearDown(() => bewegungReduzieren.value = false);

  // ---------------------------------------------------------------------
  // 1. Menue-Kachel in aktivem und inaktivem Zustand.
  // ---------------------------------------------------------------------
  group('Golden W10c — Menue-Kachel', () {
    Widget kachel({VoidCallback? onTap}) => _huelle(
          Padding(
            padding: const EdgeInsets.all(16),
            child: MenueKachel(
              icon: Icons.play_arrow,
              titel: 'Neue Partie',
              untertitel: 'Starte ein frisches Quartal',
              onTap: onTap,
            ),
          ),
        );

    testWidgets('aktiv (antippbar)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(kachel(onTap: () {}));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MenueKachel),
          matchesGoldenFile('goldens/w10c_menuekachel_aktiv.png'));
    });

    testWidgets('inaktiv (gedaempft)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(kachel());
      await tester.pumpAndSettle();
      await expectLater(find.byType(MenueKachel),
          matchesGoldenFile('goldens/w10c_menuekachel_inaktiv.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 2. Tutorial-Ansicht (fester Inhalt, ein Standbild).
  // ---------------------------------------------------------------------
  group('Golden W10c — Tutorial', () {
    testWidgets('TutorialAnsicht baut wie festgehalten', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(TutorialAnsicht(onFertig: () {})));
      await tester.pumpAndSettle();
      await expectLater(find.byType(TutorialAnsicht),
          matchesGoldenFile('goldens/w10c_tutorial.png'));
    });
  });

  // ---------------------------------------------------------------------
  // 3. Weitere Kit-Achsen (Rest).
  // ---------------------------------------------------------------------
  group('Golden W10c — Kit-Restachsen', () {
    testWidgets('ZahlTicker ohne Tabellenziffern (proportional)',
        (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const ZahlTicker(
          von: 0,
          auf: 777,
          farbe: Farben.warnung,
          tabellenziffern: false,
          stufe: Typo.ueberschrift,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ZahlTicker),
          matchesGoldenFile('goldens/w10c_zahlticker_proportional.png'));
    });

    testWidgets('Reiter: aktiver Reiter am Ende der Reihe', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const Reiter(
          beschriftungen: ['Planung', 'Integration', 'Finanzen'],
          aktiv: 2,
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Reiter),
          matchesGoldenFile('goldens/w10c_reiter_aktiv_ende.png'));
    });

    testWidgets('Meter mit anderer Sockelfarbe', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 240,
          child: Meter(
            wert: 0.72,
            farbe: Farben.auszeichnung,
            sockel: Farben.flaeche3,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(Meter),
          matchesGoldenFile('goldens/w10c_meter_sockel.png'));
    });

    testWidgets('SpielChip lang (Ellipse im engen Slot)', (tester) async {
      _handy(tester);
      await tester.pumpWidget(_huelle(
        const SizedBox(
          width: 120,
          child: SpielChip(
            beschriftung: 'Sehr lange Beschriftung fuer einen engen Slot',
            icon: Icons.label,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(SpielChip),
          matchesGoldenFile('goldens/w10c_chip_ellipse.png'));
    });
  });
}
