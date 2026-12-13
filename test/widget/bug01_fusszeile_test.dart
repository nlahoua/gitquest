import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/huerden.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/prozess.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/core/takt.dart';
import 'package:gitquest/spiel/spiel_shell.dart';
import 'package:gitquest/spiel/spiel_shell_fusszeile.dart';

void main() {
  group('BUG-01: Tagesmeldungen und Fusszeile', () {
    testWidgets(
        'Fusszeile bleibt unter Maximalhoehe selbst bei 30 leichten Huerden',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Erzeuge 30 Huerden mit Duplikaten
      final huerden = <Huerde>[];
      for (int i = 1; i <= 30; i++) {
        huerden.add(Huerde(
          day: i,
          art: HuerdenArt.unklareSpezifikation,
          schwere: HuerdenSchwere.leicht,
          titel: 'Vage Anforderung',
          beschreibung: 'Der Kunde ist sich unsicher.',
          warum: 'Kunde weiß nicht was er will.',
          lektion: 'Immer nachfragen.',
        ));
      }

      const zusammenfassung = SprungZusammenfassung(
        tage: 30,
        kapitalDelta: 1500,
        grund: 'Sprint-Planning steht an',
      );

      bool naechsterTagGeklickt = false;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const Expanded(
                key: Key('inhalts-bereich'),
                child: Center(child: Text('Hauptinhalt')),
              ),
              SpielShellFusszeile(
                tag: 30,
                projektTage: 60,
                takt: Takt(),
                sprungZusammenfassung: zusammenfassung,
                leichteHuerdenFeed: huerden,
                animationenAn: false,
                kapital: 12000,
                kapitalWarnStufe: 0,
                onNaechsterTag: () => naechsterTagGeklickt = true,
                onAbschlussOeffnen: () {},
                onVorspulen: () {},
                onBisEreignis: () {},
                onBisEntscheidung: () {},
                onTaktUmschalten: () {},
                onTempoWaehlen: (_) {},
              ),
            ],
          ),
        ),
      ));

      await tester.pumpAndSettle();

      // 1. Fusszeile pruefen: Hohe muss kompakt sein (<= 220 dp)
      final fusszeileBox = tester.renderObject<RenderBox>(
        find.byType(SpielShellFusszeile),
      );
      expect(fusszeileBox.size.height, lessThanOrEqualTo(220));

      // 2. Inhaltsbereich muss mehr als 50% der Bildschirmhoehe haben (1000dp * 0.5 = 500dp)
      final inhaltBox = tester.renderObject<RenderBox>(
        find.byKey(const Key('inhalts-bereich')),
      );
      expect(inhaltBox.size.height, greaterThanOrEqualTo(500));

      // 3. Knopf 'Weiter' (naechsterTag) ist voll sichtbar und klickbar
      final weiterFinder = find.byKey(const Key('naechsterTag'));
      expect(weiterFinder, findsOneWidget);
      await tester.tap(weiterFinder);
      expect(naechsterTagGeklickt, isTrue);

      // 4. Details-Knopf oeffnet das aggregierte Bottom-Sheet
      final detailsKnopf = find.byKey(const Key('sprung-details-knopf'));
      expect(detailsKnopf, findsOneWidget);
      await tester.tap(detailsKnopf);
      await tester.pumpAndSettle();

      // Bottom Sheet sichtbar mit Titel
      expect(find.text('Meldungen des Sprungs'), findsOneWidget);

      // Gleiche Meldungen aggregiert: 'Vage Anforderung · 30× zwischen Tag 1 und 30'
      expect(
        find.text('Vage Anforderung · 30× zwischen Tag 1 und 30'),
        findsOneWidget,
      );

      // Schliessen-Knopf schliesst das Sheet
      final schliessenKnopf = find.byKey(const Key('details-schliessen'));
      expect(schliessenKnopf, findsOneWidget);
      await tester.tap(schliessenKnopf);
      await tester.pumpAndSettle();

      expect(find.text('Meldungen des Sprungs'), findsNothing);
    });

    testWidgets(
        'Nach Weiter ist die Zusammenfassung und der Feed in der Shell geleert',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const konfig = SpielKonfiguration(
        firmenname: 'TestGmbH',
        projektart: Projektart.software,
        projektTage: 30,
        sprintTage: 10,
        startKapital: 20000,
        mitDailies: false,
        mitTutorial: false,
        gefuehrterSprint: false,
        seed: '42',
      );

      await tester.pumpWidget(MaterialApp(
        home: SpielShell(
          konfig: konfig,
          spielstandSpeicher: SpeicherImSpeicher(),
        ),
      ));
      await tester.pumpAndSettle();

      // Zeit-Sheet oeffnen und vorspulen (+5 Tage)
      final zeitKnopf = find.byKey(const Key('weiter-sheet'));
      expect(zeitKnopf, findsOneWidget);
      await tester.tap(zeitKnopf);
      await tester.pumpAndSettle();

      final plus5Knopf = find.byKey(const Key('tagVorspulen'));
      expect(plus5Knopf, findsOneWidget);
      await tester.tap(plus5Knopf);
      await tester.pumpAndSettle();

      // Pruefen, dass die Sprungzusammenfassung sichtbar ist
      expect(find.byKey(const Key('tages-zusammenfassung')), findsOneWidget);

      // Jetzt "Weiter" druecken
      final weiterKnopf = find.byKey(const Key('naechsterTag'));
      await tester.tap(weiterKnopf);
      await tester.pumpAndSettle();

      // Zusammenfassung muss nun weg sein!
      expect(find.byKey(const Key('tages-zusammenfassung')), findsNothing);
    });
  });
}
