// SPS-01: Spielerdaten im App-Support-Verzeichnis statt im Temp-Verzeichnis.
//
// Prueft:
// 1. Der Standardpfad liegt nicht unter Directory.systemTemp.
// 2. Migration: ein vorhandener Stand im Temp-Verzeichnis wird ins neue Verzeichnis
//    uebernommen und ist lesbar.
// 3. Atomares Schreiben: DateiSpielstand schreibt ueber temporaere Datei.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/spielstand.dart';
import 'package:gitquest/spiel/app_pfade.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SPS-01: Speicherort & Migration', () {
    late Directory testDir;

    setUp(() async {
      testDir = await Directory.systemTemp.createTemp('gitquest_sps01_test_');
      AppPfade.setBasisVerzeichnisFuerTest(testDir);
    });

    tearDown(() async {
      AppPfade.setBasisVerzeichnisFuerTest(null);
      AppPfade.setVerzeichnisErmittlerFuerTest(null);
      if (await testDir.exists()) {
        await testDir.delete(recursive: true);
      }
    });

    test(
        'Der Standardpfad liegt im App-Support-Verzeichnis, nicht im Temp-Root',
        () async {
      final pfad = await AppPfade.spielstandPfad();
      // Der Pfad darf nicht direkt im systemTemp Wurzelordner liegen
      expect(pfad, isNot(equals(AppPfade.tempSpielstandPfad())));
      expect(pfad, contains('gitquest_spielstand.json'));
      // SPS-05: Kein Pfad zeigt auf ~/.gitquest im Home-Verzeichnis
      expect(pfad, isNot(contains('.gitquest')));
    });

    test(
        'SPS-05: Kein stiller Rueckfall auf ~/.gitquest bei Fehler von path_provider',
        () async {
      AppPfade.setBasisVerzeichnisFuerTest(null);
      AppPfade.setVerzeichnisErmittlerFuerTest(
        () async => throw const FileSystemException('Kein Zugriff'),
      );
      await expectLater(
        AppPfade.basisVerzeichnis(),
        throwsA(isA<StateError>()),
      );
    });

    test('Migration: Stand im Temp-Pfad wird beim Start ins Ziel uebernommen',
        () async {
      final tempFile = File(AppPfade.tempSpielstandPfad());
      const testJson = '{"test": "sps01_migration", "version": 4}';
      await tempFile.writeAsString(testJson, flush: true);

      try {
        final speicher = DauerhafterSpielstandSpeicher(
          pfadErmittler: () async => '${testDir.path}/gitquest_spielstand.json',
        );

        final gelesenerInhalt = await speicher.lies();
        expect(gelesenerInhalt, equals(testJson));

        final zielDatei = File('${testDir.path}/gitquest_spielstand.json');
        expect(await zielDatei.exists(), isTrue);
      } finally {
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      }
    });

    test('Atomares Schreiben: DateiSpielstand schreibt atomar', () async {
      final pfad = '${testDir.path}/atomar_test.json';
      final speicher = DateiSpielstand(pfad);

      await speicher.schreib('{"atomar": true}');
      expect(await File(pfad).exists(), isTrue);
      expect(await File(pfad).readAsString(), equals('{"atomar": true}'));
      expect(await File('$pfad.tmp').exists(), isFalse);
      expect(await File('$pfad.bak').exists(), isFalse);
    });

    test(
        'SPS-05: Absturz-Simulation zwischen Schreiben (.tmp) und Umbenennen -> Stand lesbar',
        () async {
      final pfad = '${testDir.path}/absturz_test.json';
      final tmpDatei = File('$pfad.tmp');
      await tmpDatei.writeAsString('{"gerettet": true, "version": 4}',
          flush: true);
      expect(await File(pfad).exists(), isFalse);

      final speicher = DateiSpielstand(pfad);
      final gelesen = await speicher.lies();
      expect(gelesen, equals('{"gerettet": true, "version": 4}'));
      expect(await File(pfad).exists(), isTrue);
      expect(await tmpDatei.exists(), isFalse);
    });
  });
}
