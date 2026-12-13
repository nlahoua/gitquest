import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/heute.dart';
import 'package:gitquest/core/planung_zyklus.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/scrum.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/render/akademie_ansicht.dart';
import 'package:gitquest/spiel/app_wurzel.dart';
import 'package:gitquest/spiel/heute_karte.dart';
import 'package:gitquest/spiel/spiel_shell_kopf.dart';
import 'package:gitquest/spiel/spieler_profil.dart';
import 'package:gitquest/ui/komponenten/komponenten.dart';

void main() {
  group('Review 11 Welle 1 — SPS-04, UX-13, UX-14', () {
    testWidgets(
      'SPS-04: Partie mit Sieg beenden -> Freischaltungen zeigen Punkte > 0 '
      '-> Polster kaufen -> neue Partie startet mit 12.000 € und Kauf bleibt nach Neustart erhalten',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final profilSpeicher = SpielerProfilSpeicherImSpeicher();
        final spielstandSpeicher = SpeicherImSpeicher();

        // Vorbereiteter Spielstand kurz vor dem Projektende (Tag 134 bei 90 geplanten Tagen -> Tag 135 loest EndeStatus.abschluss aus)
        final engine = EconomyEngine(
          const Balancing(),
          10000,
          90,
          Projektart.software,
        );
        engine.abnahme(10, 'Sprint 1 Abnahme', 18000, formel: 'Test');
        engine.s.setzeFuerEngine(
          capital: 25000,
          quality: 75,
          reputation: 70,
          openBugs: 0,
          releaseVerzug: 45,
          projektTage: 135,
        );
        final firma = Firma(
          'SiegFirma GmbH',
          engine,
          projektart: Projektart.software,
          startKapital: 10000,
          scrum: ScrumPlan.fuer(135, sprintTage: 10),
        );
        final zyklus = PlanungsZyklus.starten(
          firma.scrum,
          sprintTage: 10,
          art: Projektart.software,
        );
        final stand = Spielstand.aus(
          firmenname: 'SiegFirma GmbH',
          projektart: Projektart.software,
          startKapital: 10000,
          projektTage: 90,
          sprintTage: 10,
          mitDailies: true,
          mitTutorial: false,
          tag: 134,
          phaseIndex: 0,
          firma: firma,
          zyklus: zyklus,
        );
        await spielstandSpeicher.schreib(jsonEncode(stand.toJson()));

        await tester.pumpWidget(
          CommitCoApp(
            profilSpeicher: profilSpeicher,
            spielstandSpeicher: spielstandSpeicher,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // 1. Laufende Partie fortsetzen und an Tag 135 mit Sieg abschliessen
        await tester.tap(find.byKey(const Key('menue-fortsetzen')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('naechsterTag')));
        await tester.pumpAndSettle();

        // Abschluss ist offen -> Punkte wurden im Spielerprofil gutgeschrieben
        final profilNachSieg = await profilSpeicher.lade();
        final punkteNachSieg =
            (profilNachSieg.freischaltungen['punkte'] as num?)?.toInt() ?? 0;
        expect(punkteNachSieg, greaterThanOrEqualTo(30));

        // 2. Zurueck ins Hauptmenue und Freischaltungen oeffnen
        final hauptmenueKnopf = find.byKey(const Key('abschluss-hauptmenue'));
        await tester.ensureVisible(hauptmenueKnopf);
        await tester.pumpAndSettle();
        await tester.tap(hauptmenueKnopf);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('menue-freischaltungen')));
        await tester.pumpAndSettle();

        expect(find.text('$punkteNachSieg'), findsOneWidget);

        // 3. Upgrade "Polster" (+2.000 € Startkapital) kaufen
        final kaufenKnopf =
            find.byKey(const Key('freischaltung-kaufen-startkapital-plus'));
        expect(kaufenKnopf, findsOneWidget);
        await tester.tap(kaufenKnopf);
        await tester.pumpAndSettle();

        expect(find.text('Frei'), findsOneWidget);

        // Zurueck ins Hauptmenue
        Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
        await tester.pumpAndSettle();

        // 4. Neue Partie starten -> Startkapital ist 12.000 €
        await tester.tap(find.byKey(const Key('menue-neues-spiel')));
        await tester.pumpAndSettle();

        final startLos = find.byKey(const Key('start-los'));
        await tester.ensureVisible(startLos);
        await tester.pumpAndSettle();
        await tester.tap(startLos);
        await tester.pumpAndSettle();

        expect(find.textContaining('12.000 €'), findsWidgets);

        // 5. Nach App-Neustart bleibt der Kauf erhalten
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          CommitCoApp(
            profilSpeicher: profilSpeicher,
            spielstandSpeicher: spielstandSpeicher,
          ),
        );
        await tester.pumpAndSettle(const Duration(seconds: 2));

        await tester.tap(find.byKey(const Key('menue-freischaltungen')));
        await tester.pumpAndSettle();

        expect(find.text('Frei'), findsOneWidget);
      },
    );

    testWidgets(
      'UX-13: Akademie-Karte Lernpfad & Einstufung bricht Titel nicht mehrzeilig um und laeuft bei 130 % Schrift nicht ueber',
      (tester) async {
        for (final breite in [393.0, 360.0]) {
          for (final skala in [1.0, 1.3]) {
            tester.view.physicalSize = Size(breite, 852);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(breite, 852),
                    textScaler: TextScaler.linear(skala),
                  ),
                  child: const AkademieAnsicht(),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason:
                  'AkademieAnsicht darf bei ${breite}dp und Skala $skala keinen Overflow werfen',
            );

            final titelFinder = find.text('Lernpfad & Einstufung');
            expect(titelFinder, findsOneWidget);
            final titelBox = tester.renderObject<RenderBox>(titelFinder);
            expect(
              titelBox.size.width,
              greaterThanOrEqualTo(120.0),
              reason:
                  'Titel der Einstufungskarte muss mindestens 120 dp breit sein (war ${titelBox.size.width})',
            );
          }
        }
      },
    );

    testWidgets(
      'UX-14: Kopfzeile haelt Tagestext >= 12 pt ohne FittedBox-Schrumpfung und zeigt nie 999 Tage',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final progression = Progression.fuerQuartal(115);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SpielShellKopfzeile(
                tag: 30,
                projektTage: 115,
                verzugTage: 25,
                kapital: 14000,
                reichweiteTage: 999,
                warnStufe: 0,
                zielFortschritt: 0.4,
                zielSiegKurz: progression.siegKurz,
                spannungsbogen: null,
                offeneDinge: 0,
                onKasse: () {},
                onGlocke: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final tagTextFinder = find.byKey(const Key('kopf-tag-text'));
        expect(tagTextFinder, findsOneWidget);

        // Kein FittedBox über dem Tagestext, das ihn verkleinern würde
        final fittedBoxes = find.ancestor(
          of: tagTextFinder,
          matching: find.byType(FittedBox),
        );
        expect(fittedBoxes, findsNothing);

        final textWidget = tester.widget<Text>(tagTextFinder);
        expect(textWidget.style?.fontSize ?? 14.0, greaterThanOrEqualTo(12.0));

        // Platzhalterwert 999 erscheint nie, stattdessen "über 99 Tage"
        expect(find.textContaining('999'), findsNothing);
        expect(find.textContaining('über 99 Tage'), findsOneWidget);
      },
    );

    testWidgets(
      'INH-04: Heute-Karte fuer eine Review-Anfrage bewirbt Wirkung statt Bargeld (kein €)',
      (tester) async {
        final eng = EconomyEngine();
        for (var i = 1; i <= 3; i++) {
          eng.apply(SimEvent(i, EventType.featureMerged, 'PR-$i', 2));
        }
        final firma = Firma('Test GmbH', eng, dayOf90: 3);
        final sachen = offeneSachen(
          firma,
          offeneEntscheidung: false,
          sprintNichtGeplant: false,
          tag: 3,
        );
        final reviewSachen =
            sachen.where((s) => s.art == OffeneArt.raetsel).toList();
        expect(reviewSachen, isNotEmpty);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: HeuteKarte(
                sachen: reviewSachen,
                kasseDelta: 0,
                meldungen: const [],
                onHauptaktion: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final knopf = tester.widget<SpielKnopf>(
          find.byKey(const Key('heute-hauptaktion')),
        );
        expect(knopf.beschriftung, 'Review: verhindert einen Bug');
        expect(knopf.beschriftung, isNot(contains('€')));
      },
    );
  });
}
