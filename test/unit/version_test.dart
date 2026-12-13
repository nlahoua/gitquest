// AV-05: Version, Changelog und Commit in der 'Ueber'-Ansicht.
//
// ABNAHME: Die App zeigt im Menue 'Ueber' Version UND Commit. Dieser Test
// haelt die Werte aus version.dart und pubspec.yaml zusammen (damit sie nicht
// auseinanderlaufen) und belegt, dass die Ueber-Ansicht beide zeigt.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/render/hauptmenue.dart';
import 'package:gitquest/render/version.dart';

void main() {
  group('AV-05 — Version und Commit', () {
    test('appVersion stimmt mit pubspec.yaml ueberein', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final m = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)',
              multiLine: true)
          .firstMatch(pubspec);
      expect(m, isNotNull, reason: 'pubspec.yaml muss eine Version tragen.');
      expect(m!.group(1), appVersion,
          reason: 'pubspec-Version und appVersion muessen gleich sein.');
      expect(int.parse(m.group(2)!), appBuild,
          reason: 'pubspec-Build und appBuild muessen gleich sein.');
    });

    test('versionText enthaelt Version und Build', () {
      expect(versionText, '$appVersion+$appBuild');
    });

    test('ohne eingebetteten Commit erscheint ein ehrlicher Hinweis', () {
      // In der Testumgebung ist GIT_COMMIT nicht gesetzt.
      expect(commitText, isNotEmpty);
      expect(commitText == 'lokal (kein Commit)' || commitText.length >= 7,
          isTrue);
    });

    test('der CHANGELOG nennt die neue Version 0.3.0', () {
      final text = File('CHANGELOG.md').readAsStringSync();
      expect(text.contains('## [0.3.0]'), isTrue,
          reason: 'Der Changelog muss die Version 0.3.0 fuehren.');
    });

    testWidgets('die Ueber-Ansicht zeigt Version UND Commit', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: UeberAnsicht(version: '0.3.0+5', commit: 'abc1234'),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ueber-version')), findsOneWidget);
      expect(find.byKey(const Key('ueber-commit')), findsOneWidget);
      expect(find.text('Version 0.3.0+5'), findsOneWidget);
      expect(find.text('Commit abc1234'), findsOneWidget);
    });

    test('TXT-02: Keine hardcodierten Versions-Literale in hauptmenue.dart',
        () {
      final code = File('lib/render/hauptmenue.dart').readAsStringSync();
      expect(code.contains("'1.0.0'"), isFalse,
          reason: 'hauptmenue.dart darf kein Versionsliteral 1.0.0 enthalten');
      expect(code.contains("'0.2.0'"), isFalse,
          reason: 'hauptmenue.dart darf kein Versionsliteral 0.2.0 enthalten');
    });
  });
}
