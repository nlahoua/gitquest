// BAU-05 & ARC-04: Schriftlizenzen, Über-Seite und Fehlerkarte
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/fehler_protokoll.dart';
import 'package:gitquest/main.dart';
import 'package:gitquest/render/hauptmenue.dart';

void main() {
  group('BAU-05: Schriftlizenz für JetBrains Mono', () {
    test('assets/fonts/OFL.txt ist vorhanden', () {
      final file = File('assets/fonts/OFL.txt');
      expect(file.existsSync(), isTrue);
      final text = file.readAsStringSync();
      expect(text, contains('SIL OPEN FONT LICENSE'));
      expect(text, contains('JetBrains Mono'));
    });

    test('initialisiereApp registriert JetBrains Mono in LicenseRegistry',
        () async {
      initialisiereApp();

      var gefunden = false;
      await for (final license in LicenseRegistry.licenses) {
        if (license.packages.contains('JetBrains Mono')) {
          gefunden = true;
          break;
        }
      }
      expect(gefunden, isTrue,
          reason: 'LicenseRegistry muss JetBrains Mono enthalten');
    });
  });

  group('ARC-04 & BAU-03/05: Über-Ansicht & Fehlerprotokoll', () {
    testWidgets('UeberAnsicht zeigt Datenschutz, Lizenzen und Fehlerprotokoll',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      fehlerProtokoll.leeren();
      fehlerProtokoll.erfasse(
          'Test-Fehler 1', StackTrace.current, 'TestKontext');

      await tester.pumpWidget(const MaterialApp(
        home: UeberAnsicht(version: '0.3.0', commit: 'abc1234'),
      ));
      await tester.pumpAndSettle();

      // Version und Commit
      expect(find.text('Version 0.3.0'), findsOneWidget);
      expect(find.text('Commit abc1234'), findsOneWidget);

      // BAU-03: Datenschutz
      expect(find.byKey(const Key('ueber-datenschutz-knopf')), findsOneWidget);

      // BAU-05: Lizenzen
      expect(find.byKey(const Key('lizenzen-oeffnen-knopf')), findsOneWidget);

      // ARC-04: Fehlerprotokoll
      expect(find.byKey(const Key('fehler-kopieren-knopf')), findsOneWidget);
      expect(find.textContaining('1 erfasst'), findsOneWidget);
    });

    testWidgets(
        'Unerwarteter Fehler im Aufbau zeigt freundliche Fehlerkarte und erfasst in Protokoll',
        (tester) async {
      initialisiereApp();
      fehlerProtokoll.leeren();

      final alterOnError = FlutterError.onError;
      final fehlerListe = <FlutterErrorDetails>[];
      FlutterError.onError = (details) {
        fehlerListe.add(details);
        fehlerProtokoll.erfasse(
            details.exception, details.stack, 'WidgetBuild');
      };
      addTearDown(() => FlutterError.onError = alterOnError);

      // Ein Widget, das absichtlich eine Exception im build() wirft
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) {
            throw StateError('Absichtlicher Fehler für ARC-04 Test');
          },
        ),
      ));

      // Das ErrorWidget.builder muss nun die FehlerKarte anzeigen
      expect(find.text('Etwas ist schiefgelaufen – Spielstand ist gesichert'),
          findsOneWidget);
      expect(find.textContaining('Absichtlicher Fehler für ARC-04 Test'),
          findsOneWidget);

      // Fehlerprotokoll enthält den Eintrag
      expect(fehlerProtokoll.istLeer, isFalse);
      expect(fehlerProtokoll.alsText(),
          contains('Absichtlicher Fehler für ARC-04 Test'));
    });
  });
}
