// IO-Implementierung des plattformuebergreifenden Textspeichers (dart:io).
//
// Schreibt atomar ueber `.tmp`- und `.bak`-Dateien und stellt beim Lesen
// abgebrochene Schreibvorgaenge aus `.tmp` oder `.bak` wieder her (SPS-05).

import 'dart:io';

/// Liest Text von [pfad] und stellt bei fehlender oder leerer Hauptdatei
/// aus `.tmp` bzw. `.bak` wieder her.
Future<String?> liesText(String pfad, {bool sessionOnly = false}) async {
  final datei = File(pfad);
  final tmpDatei = File('$pfad.tmp');
  final bakDatei = File('$pfad.bak');

  if (!await datei.exists() && await tmpDatei.exists()) {
    try {
      await tmpDatei.rename(pfad);
    } catch (_) {
      await tmpDatei.copy(pfad);
      await tmpDatei.delete();
    }
  }
  if (!await datei.exists() && await bakDatei.exists()) {
    try {
      await bakDatei.rename(pfad);
    } catch (_) {
      await bakDatei.copy(pfad);
      await bakDatei.delete();
    }
  }
  if (!await datei.exists()) return null;
  final inhalt = (await datei.readAsString()).trim();
  if (inhalt.isEmpty) {
    if (await tmpDatei.exists()) {
      final tmpInhalt = (await tmpDatei.readAsString()).trim();
      if (tmpInhalt.isNotEmpty) {
        await datei.writeAsString(tmpInhalt, flush: true);
        await tmpDatei.delete();
        return tmpInhalt;
      }
    }
    if (await bakDatei.exists()) {
      final bakInhalt = (await bakDatei.readAsString()).trim();
      if (bakInhalt.isNotEmpty) {
        await datei.writeAsString(bakInhalt, flush: true);
        await bakDatei.delete();
        return bakInhalt;
      }
    }
    return null;
  }
  return inhalt;
}

/// Schreibt [inhalt] atomar ueber `.tmp` und `.bak` nach [pfad].
Future<void> schreibText(
  String pfad,
  String inhalt, {
  bool sessionOnly = false,
}) async {
  final datei = File(pfad);
  await datei.parent.create(recursive: true);
  final tmpDatei = File('$pfad.tmp');
  final bakDatei = File('$pfad.bak');
  await tmpDatei.writeAsString(inhalt, flush: true);
  if (await datei.exists()) {
    await datei.copy(bakDatei.path);
  }
  try {
    await tmpDatei.rename(pfad);
  } catch (_) {
    await tmpDatei.copy(pfad);
    if (await tmpDatei.exists()) {
      await tmpDatei.delete();
    }
  }
  if (await bakDatei.exists()) {
    try {
      await bakDatei.delete();
    } catch (_) {}
  }
}

/// Loescht [pfad] inklusive etwaiger `.tmp`- und `.bak`-Reste.
Future<void> loeschText(String pfad, {bool sessionOnly = false}) async {
  for (final p in [pfad, '$pfad.tmp', '$pfad.bak']) {
    final f = File(p);
    if (await f.exists()) await f.delete();
  }
}
