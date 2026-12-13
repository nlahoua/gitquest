// Widget-Tests fuer SD-07 — Kampagnen-Karte und Rekord-Feier.
//
// Die Karte zeigt den Weg mit Sternen und sperrt verschlossene Stufen; die
// Rekord-Feier benutzt die vorhandene Sterne-Feier-Mechanik und nennt den
// neuen Rekord beim Namen. Beide muessen auf Handybreite sauber rendern.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/kampagne.dart';
import 'package:gitquest/core/lehrplan.dart';
import 'package:gitquest/core/sterne.dart';
import 'package:gitquest/render/kampagne_skin.dart';

Sterne _sterne(int anzahl) => Sterne(
      released: anzahl >= 1,
      imPlus: anzahl >= 2,
      ohneVerzug: anzahl >= 3,
      qualitaet: anzahl >= 3 ? 90 : 50,
    );

void main() {
  group('SD-07 KampagnenKarte', () {
    testWidgets('zeigt den Weg, Sterne und gesperrte Stufen', (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final buch = Rekordbuch();
      buch.aufnehmen(LaufErgebnis(
        szenarioId: 'erstes-produkt',
        seed: '',
        sterne: _sterne(2),
        score: 4000,
      ));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: KampagnenKarte(
              kampagne: Kampagne.standard(),
              rekorde: buch,
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('Kampagne'), findsOneWidget);
      expect(find.textContaining('Erstes Produkt'), findsOneWidget);
      // Eine verschlossene Stufe nennt die fehlenden Sterne.
      expect(find.textContaining('Noch'), findsWidgets);
    });

    testWidgets('ein Tap auf eine OFFENE Stufe meldet die Kennung',
        (tester) async {
      String? gewaehlt;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: KampagnenKarte(
              kampagne: Kampagne.standard(),
              rekorde: Rekordbuch(),
              onWaehlen: (id) => gewaehlt = id,
            ),
          ),
        ),
      ));
      await tester.tap(find.byKey(const Key('kampagne-erstes-produkt')));
      expect(gewaehlt, 'erstes-produkt');
    });
  });

  group('MEC-04 KampagnenKarte als Lehrplan', () {
    testWidgets('zeigt den Lehrplan-Stand und das Lernziel der offenen Stufe',
        (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final plan = Lehrplan.standard();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: KampagnenKarte(
              kampagne: Kampagne.standard(),
              rekorde: Rekordbuch(),
              lehrplan: plan,
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(
        find.text('Lehrplan: ${plan.abgedecktAnzahl} von '
            '${plan.gesamtAnzahl} Lernzielen'),
        findsOneWidget,
      );
      // Die erste (offene) Stufe nennt ihr Lernziel — die verschlossenen
      // bleiben ruhig.
      expect(find.byKey(const Key('lernziel-erstes-produkt')), findsOneWidget);
      expect(find.textContaining('Lernziel:'), findsOneWidget);
    });

    testWidgets('ohne Lehrplan bleibt die Karte die reine Sternen-Karte',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: KampagnenKarte(
              kampagne: Kampagne.standard(),
              rekorde: Rekordbuch(),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('lehrplan-stand')), findsNothing);
      expect(find.textContaining('Lernziel:'), findsNothing);
    });
  });

  group('SD-07 RekordFeier', () {
    testWidgets('nennt den neuen Rekord und rendert kein Overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: RekordFeier(
            sterne: _sterne(3),
            neuerRekord: true,
            score: 12345,
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Neuer Rekord'), findsOneWidget);
      expect(find.textContaining('12.345 €'), findsOneWidget);
    });

    testWidgets('ohne neuen Rekord fehlt das Rekord-Band', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: RekordFeier(
            sterne: _sterne(1),
            neuerRekord: false,
            score: 100,
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.textContaining('Neuer Rekord'), findsNothing);
    });
  });
}
