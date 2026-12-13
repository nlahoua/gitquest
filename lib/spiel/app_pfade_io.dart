// SPS-01: IO-Implementierung der App-Pfade (App-Support-Verzeichnis + Migration).

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class AppPfade {
  static Directory? _testBasisVerzeichnis;
  static Future<Directory> Function() _verzeichnisErmittler =
      getApplicationSupportDirectory;

  @visibleForTesting
  static void setBasisVerzeichnisFuerTest(Directory? dir) {
    _testBasisVerzeichnis = dir;
  }

  @visibleForTesting
  static void setVerzeichnisErmittlerFuerTest(
    Future<Directory> Function()? ermittler,
  ) {
    _verzeichnisErmittler = ermittler ?? getApplicationSupportDirectory;
  }

  /// Das Basisverzeichnis fuer dauerhafte Spielerdaten.
  /// Nutzt [getApplicationSupportDirectory] von path_provider (oder das
  /// injizierte Testverzeichnis). Scheitert `path_provider` auf dem Geraet,
  /// wird ein [StateError] geworfen statt still in ein Ersatzverzeichnis
  /// (wie `~/.gitquest`) zu schreiben (SPS-05 / ARC-06).
  static Future<Directory> basisVerzeichnis() async {
    if (_testBasisVerzeichnis != null) {
      if (!_testBasisVerzeichnis!.existsSync()) {
        await _testBasisVerzeichnis!.create(recursive: true);
      }
      return _testBasisVerzeichnis!;
    }
    try {
      final dir = await _verzeichnisErmittler();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (e) {
      throw StateError(
        'App-Support-Verzeichnis konnte nicht ermittelt werden: $e',
      );
    }
  }

  static Future<String> spielstandPfad() async {
    final dir = await basisVerzeichnis();
    return '${dir.path}/gitquest_spielstand.json';
  }

  static Future<String> rekordePfad() async {
    final dir = await basisVerzeichnis();
    return '${dir.path}/gitquest_rekorde.json';
  }

  static Future<String> profilPfad() async {
    final dir = await basisVerzeichnis();
    return '${dir.path}/gitquest_profil.json';
  }

  static String tempSpielstandPfad() =>
      '${Directory.systemTemp.path}/gitquest_spielstand.json';

  static String tempRekordePfad() =>
      '${Directory.systemTemp.path}/gitquest_rekorde.json';

  static Future<void> migriereDateiAusTemp({
    required String tempPfad,
    required String zielPfad,
  }) async {
    try {
      final alt = File(tempPfad);
      final neu = File(zielPfad);
      if (alt.existsSync() && !neu.existsSync()) {
        await neu.parent.create(recursive: true);
        await alt.copy(zielPfad);
      }
    } catch (e) {
      debugPrint('SPS-01: Migration aus Temp fehlgeschlagen: $e');
    }
  }

  /// SPS-01: Migriert Spielstand und Rekorde aus dem Temp-Verzeichnis,
  /// falls sie dort noch liegen und am Ziel noch keine Datei existiert.
  static Future<void> migriereAusTempFallsVorhanden() async {
    try {
      final neuerSpielstandPfad = await spielstandPfad();
      await migriereDateiAusTemp(
        tempPfad: tempSpielstandPfad(),
        zielPfad: neuerSpielstandPfad,
      );

      final neueRekordePfad = await rekordePfad();
      await migriereDateiAusTemp(
        tempPfad: tempRekordePfad(),
        zielPfad: neueRekordePfad,
      );
    } catch (e) {
      debugPrint('SPS-01: Migration aus Temp fehlgeschlagen: $e');
    }
  }
}
