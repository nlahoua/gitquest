// INH-01 / INH-03: Werkzeug zur automatischen Prüfung aller 135 Lerninhalte.
// Prüft alle Aufgaben im Gesamtkatalog (Core-Multiple-Choice, Lücken,
// Test-Auswahl, Wert-Verfolgen, Code-Ordnen, Versions-Vergleich, Fehlerzeile, Git)
// auf strukturelle Gültigkeit und führt ausführbare Aufgaben in Python, Node.js
// und Dart aus.

import 'dart:convert';
import 'dart:io';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';

void main() async {
  print(
      '=== INH-01 / INH-03: Rätsel- und Code-Integritätsprüfung (135 Aufgaben) ===\n');

  var fehler = 0;
  var geprueftGesamt = 0;
  var ausgefuehrt = 0;

  final gesamt = CodeRaetselKatalog.gesamterKatalog;
  print(
      '0. Prüfe Grundintegrität des Gesamtkatalogs (${gesamt.length} Aufgaben) ...');
  if (gesamt.length != 135) {
    print('FEHLER: Gesamtkatalog hat ${gesamt.length} statt 135 Aufgaben!');
    fehler++;
  }
  final geseheneIds = <String>{};
  for (final r in gesamt) {
    if (!geseheneIds.add(r.id)) {
      print('FEHLER: Doppelte Aufgaben-ID ${r.id}!');
      fehler++;
    }
    if (!r.istGueltig) {
      print('FEHLER in ${r.id}: r.istGueltig ist false!');
      fehler++;
    }
  }

  // 1. Prüfung aller Lücken-Aufgaben (Core + erweitert)
  print(
      '1. Prüfe Lücken-Aufgaben auf Platzhalter ("???" oder "___") und Lösungslogik ...');
  final alleLuecken = gesamt.where(
      (r) => r.typ == RaetselTyp.luecke || r.format == AufgabenFormat.luecke);

  for (final r in alleLuecken) {
    final codeText = r.code.join('\n');
    final hatLuecke = codeText.contains('???') ||
        codeText.contains('___') ||
        RegExp(r'___+').hasMatch(codeText);

    if (!hatLuecke) {
      print(
          'FEHLER in ${r.id}: Keine Lücke ("???" oder "___") im Code gefunden!');
      fehler++;
    } else if (r.format == AufgabenFormat.multipleChoice &&
        r.optionen.isNotEmpty &&
        r.richtig >= 0 &&
        r.richtig < r.optionen.length) {
      // Prüfen, ob in der Lückenzeile die Lösung bereits vor dem Ersetzen steht
      final antwort = r.optionen[r.richtig].trim();
      for (final zeile in r.code) {
        if (!zeile.contains('???') && !zeile.contains('___')) continue;
        final ohnePlatzhalter =
            zeile.replaceAll('???', '').replaceAll(RegExp(r'___+'), '');
        if (antwort.length > 1 && ohnePlatzhalter.contains(antwort)) {
          print(
            'FEHLER in ${r.id}: Antwort "$antwort" steht bereits in der Lückenzeile "$zeile"!',
          );
          fehler++;
        }
      }
    }

    if (r.format == AufgabenFormat.luecke) {
      final loesungen = r.gueltigeLoesungen ?? const [];
      final bausteine = r.bausteine ?? const [];
      if (loesungen.isEmpty && r.loesungsRegel == null) {
        print('FEHLER in ${r.id}: Keine gültige Lösung definiert!');
        fehler++;
      }
      for (final l in loesungen) {
        if (!r.istGueltigeLueckenLoesung(l)) {
          print(
              'FEHLER in ${r.id}: istGueltigeLueckenLoesung($l) liefert false!');
          fehler++;
        }
        for (final token in l) {
          if (!bausteine.contains(token)) {
            print(
                'FEHLER in ${r.id}: Lösungstoken "$token" fehlt in bausteine!');
            fehler++;
          }
        }
      }
    }
  }

  final tempDir = await Directory.systemTemp.createTemp('gitquest_raetsel_');
  final pythonCmd = Platform.isWindows ? 'python' : 'python3';

  Future<ProcessResult> runPython(String filename, String content) async {
    final file = File('${tempDir.path}/$filename');
    await file.writeAsString(content, encoding: utf8);
    var res = await Process.run(
      pythonCmd,
      [file.path],
      workingDirectory: tempDir.path,
      environment: const {'PYTHONIOENCODING': 'utf-8'},
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    if (res.exitCode != 0 && Platform.isLinux) {
      res = await Process.run(
        'python',
        [file.path],
        workingDirectory: tempDir.path,
        environment: const {'PYTHONIOENCODING': 'utf-8'},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
    }
    return res;
  }

  Future<ProcessResult> runNode(String filename, String content) async {
    final file = File('${tempDir.path}/$filename');
    await file.writeAsString(content, encoding: utf8);
    return Process.run(
      'node',
      [file.path],
      workingDirectory: tempDir.path,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
  }

  Future<ProcessResult> runDart(String filename, String content) async {
    final file = File('${tempDir.path}/$filename');
    await file.writeAsString(content, encoding: utf8);
    return Process.run(
      'dart',
      ['run', file.path],
      workingDirectory: tempDir.path,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
  }

  try {
    // Hilfsdatei für ORD-15 (liest config.json)
    await File('${tempDir.path}/config.json')
        .writeAsString('{"ok": true}', encoding: utf8);

    // 2. Core-Rätsel (60 Aufgaben)
    print('\n2. Prüfe alle 60 Core-Rätsel (inkl. Ausführung) ...');
    for (final r in CodeRaetselKatalog.alle) {
      geprueftGesamt++;
      if (r.sprache == RaetselSprache.git || r.typ == RaetselTyp.fehlerzeile) {
        if (r.optionen.length != 4 || r.fehlschluss.length != 3) {
          print('FEHLER in ${r.id}: Ungültige Optionen/Fehlschlüsse!');
          fehler++;
        }
        continue;
      }

      ausgefuehrt++;
      final erwarteteAntwort = r.optionen[r.richtig].trim();
      String? tatsaechlicheAusgabe;

      var codeLines = List<String>.from(r.code);
      if (r.typ == RaetselTyp.luecke) {
        final loesung = r.optionen[r.richtig].trim();
        codeLines =
            codeLines.map((line) => line.replaceAll('???', loesung)).toList();
      }

      ProcessResult? res;
      switch (r.sprache) {
        case RaetselSprache.python:
          res = await runPython('${r.id}.py', codeLines.join('\n'));
          break;
        case RaetselSprache.javascript:
          res = await runNode('${r.id}.js', codeLines.join('\n'));
          break;
        case RaetselSprache.dart:
          final codeInhalt = codeLines.any((z) => z.contains('void main('))
              ? codeLines.join('\n')
              : 'void main() {\n${codeLines.join('\n')}\n}';
          res = await runDart('${r.id}.dart', codeInhalt);
          break;
        case RaetselSprache.git:
          break;
      }

      if (res != null) {
        if (res.exitCode != 0) {
          tatsaechlicheAusgabe = 'Error (${res.exitCode}): ${res.stderr}';
        } else {
          tatsaechlicheAusgabe = res.stdout.toString().trim();
        }
      }

      if (r.typ == RaetselTyp.luecke) {
        if ((tatsaechlicheAusgabe ?? '').startsWith('Error')) {
          print('FEHLER in Lücken-Aufgabe ${r.id} (${r.sprache.name}):');
          print('  $tatsaechlicheAusgabe');
          fehler++;
        }
      } else {
        final normErwartet =
            erwarteteAntwort.replaceAll(RegExp(r'\s+'), ' ').trim();
        final normIst =
            (tatsaechlicheAusgabe ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
        if (normIst != normErwartet) {
          print('FEHLER in ${r.id} (${r.sprache.name}):');
          print('  Erwartet: "$normErwartet"');
          print('  Erhalten: "$normIst"');
          fehler++;
        }
      }
    }

    // 3. Test-Auswahl-Aufgaben (TST-01..TST-15)
    print(
        '3. Prüfe alle ${CodeRaetselKatalog.testAuswahlAufgaben.length} Test-Auswahl-Aufgaben durch echte Ausführung ...');
    for (final r in CodeRaetselKatalog.testAuswahlAufgaben) {
      geprueftGesamt++;
      ausgefuehrt++;
      final testFaelle = r.testFaelle!;
      final code = r.code.join('\n');
      ProcessResult res;

      switch (r.sprache) {
        case RaetselSprache.python:
          final buf = StringBuffer()
            ..writeln(code)
            ..writeln('ergebnisse = []');
          for (var i = 0; i < testFaelle.length; i++) {
            buf
              ..writeln('try:')
              ..writeln('    ergebnisse.append(bool(${testFaelle[i]}))')
              ..writeln('except Exception:')
              ..writeln('    ergebnisse.append(False)');
          }
          buf.writeln(
              'print(",".join("PASS" if x else "FAIL" for x in ergebnisse))');
          res = await runPython('${r.id}.py', buf.toString());
          break;

        case RaetselSprache.javascript:
          final buf = StringBuffer()
            ..writeln(code)
            ..writeln('const ergebnisse = [];');
          for (var i = 0; i < testFaelle.length; i++) {
            buf
              ..writeln('try {')
              ..writeln('  ergebnisse.push(Boolean(${testFaelle[i]}));')
              ..writeln('} catch (e) {')
              ..writeln('  ergebnisse.push(false);')
              ..writeln('}');
          }
          buf.writeln(
              'console.log(ergebnisse.map(x => x ? "PASS" : "FAIL").join(","));');
          res = await runNode('${r.id}.js', buf.toString());
          break;

        case RaetselSprache.dart:
          final buf = StringBuffer()
            ..writeln(code)
            ..writeln('void main() {')
            ..writeln('  final ergebnisse = <bool>[];');
          for (var i = 0; i < testFaelle.length; i++) {
            buf
              ..writeln('  try {')
              ..writeln('    ergebnisse.add(${testFaelle[i]});')
              ..writeln('  } catch (_) {')
              ..writeln('    ergebnisse.add(false);')
              ..writeln('  }');
          }
          buf
            ..writeln(
                '  print(ergebnisse.map((x) => x ? "PASS" : "FAIL").join(","));')
            ..writeln('}');
          res = await runDart('${r.id}.dart', buf.toString());
          break;

        case RaetselSprache.git:
          continue;
      }

      if (res.exitCode != 0) {
        print(
            'FEHLER in ${r.id} (${r.sprache.name}): Code kompiliert/läuft nicht!');
        print('  ${res.stderr}');
        fehler++;
        continue;
      }

      final parts = res.stdout.toString().trim().split(',');
      final failIndices = <int>[];
      for (var i = 0; i < parts.length; i++) {
        if (parts[i] == 'FAIL') failIndices.add(i);
      }
      if (failIndices.length != 1 ||
          failIndices.first != r.fehlschlagenderTest) {
        print('FEHLER in ${r.id} (${r.sprache.name}):');
        print(
            '  Erwarteter fehlschlagender Test-Index: ${r.fehlschlagenderTest}');
        print(
            '  Tatsächlich fehlgeschlagen: $failIndices (Ausgabe: ${parts.join(", ")})');
        fehler++;
      }
    }

    // 4. Wert-Verfolgen-Aufgaben (TRC-01..TRC-15)
    print(
        '4. Prüfe alle ${CodeRaetselKatalog.wertVerfolgenAufgaben.length} Wert-Verfolgen-Aufgaben durch echte Ausführung ...');
    for (final r in CodeRaetselKatalog.wertVerfolgenAufgaben) {
      geprueftGesamt++;
      ausgefuehrt++;
      final ziel = r.zielVariable!;
      final erwartet = r.optionen[r.richtig].trim();
      final code = r.code.join('\n');
      ProcessResult res;

      switch (r.sprache) {
        case RaetselSprache.python:
          res = await runPython('${r.id}.py', '$code\nprint($ziel)\n');
          break;
        case RaetselSprache.javascript:
          res = await runNode('${r.id}.js', '$code\nconsole.log($ziel);\n');
          break;
        case RaetselSprache.dart:
          res = await runDart(
            '${r.id}.dart',
            'void main() {\n$code\nprint($ziel);\n}\n',
          );
          break;
        case RaetselSprache.git:
          continue;
      }

      final ausgabe = res.exitCode == 0
          ? res.stdout.toString().trim()
          : 'Error (${res.exitCode}): ${res.stderr}';
      if (ausgabe != erwartet) {
        print('FEHLER in ${r.id} (${r.sprache.name}):');
        print('  Variable $ziel erwartet "$erwartet", erhalten "$ausgabe"');
        fehler++;
      }
    }

    // 5. Erweiterte Lücken-Aufgaben (LUE-01..LUE-15)
    print(
        '5. Prüfe alle ${CodeRaetselKatalog.lueckenAufgaben.length} erweiterten Lücken-Aufgaben ...');
    for (final r in CodeRaetselKatalog.lueckenAufgaben) {
      geprueftGesamt++;
      if (r.sprache == RaetselSprache.git) continue;

      for (final loesung in r.gueltigeLoesungen!) {
        ausgefuehrt++;
        var filled = r.code.join('\n');
        for (final token in loesung) {
          filled = filled.replaceFirst(RegExp(r'___+'), token);
        }

        ProcessResult res;
        switch (r.sprache) {
          case RaetselSprache.python:
            res = await runPython('${r.id}.py', filled);
            break;
          case RaetselSprache.javascript:
            final needsName =
                filled.contains('name ') && !filled.contains('{ name');
            final jsPreamble = '${needsName ? "const name = null;\n" : ""}'
                'async function fetch(u) { return { json: async () => ({}) }; }\n';
            res = await runNode('${r.id}.js', '$jsPreamble$filled\n');
            break;
          case RaetselSprache.dart:
            final String dartCode;
            if (filled.contains('class ')) {
              dartCode = '$filled\nvoid main() {}\n';
            } else {
              dartCode = 'void main() {\n  int alter = 20;\n$filled\n}\n';
            }
            res = await runDart('${r.id}.dart', dartCode);
            break;
          case RaetselSprache.git:
            continue;
        }

        if (res.exitCode != 0) {
          print('FEHLER in ${r.id} (${r.sprache.name}) mit Lösung $loesung:');
          print('  ${res.stderr}');
          fehler++;
        }
      }
    }

    // 6. Code-Ordnen-Aufgaben (ORD-01..ORD-15)
    print(
        '6. Prüfe alle ${CodeRaetselKatalog.ordnenAufgaben.length} Code-Ordnen-Aufgaben ...');
    for (final r in CodeRaetselKatalog.ordnenAufgaben) {
      geprueftGesamt++;
      final reihenfolge = r.richtigeReihenfolge!;
      final erwartetIndizes =
          List<int>.generate(r.ungeordneteZeilen!.length, (i) => i);
      final sortiert = List<int>.from(reihenfolge)..sort();
      if (sortiert.join(',') != erwartetIndizes.join(',')) {
        print(
            'FEHLER in ${r.id}: richtigeReihenfolge $reihenfolge ist keine gültige Permutation!');
        fehler++;
      }
      if (r.sprache == RaetselSprache.git) continue;

      ausgefuehrt++;
      final geordnet = [
        for (final idx in r.richtigeReihenfolge!) r.ungeordneteZeilen![idx],
      ].join('\n');

      ProcessResult res;
      switch (r.sprache) {
        case RaetselSprache.python:
          res = await runPython('${r.id}.py', geordnet);
          break;
        case RaetselSprache.javascript:
          const jsPreamble =
              'function fetch(u) { return Promise.resolve({ json: () => ({ ok: true }) }); }\n';
          res = await runNode('${r.id}.js', '$jsPreamble$geordnet\n');
          break;
        case RaetselSprache.dart:
          final String dartCode;
          if (geordnet.contains('main(')) {
            dartCode = 'Future<String> ladeDaten() async => "ok";\n$geordnet\n';
          } else {
            dartCode = 'void main() {\n$geordnet\n}\n';
          }
          res = await runDart('${r.id}.dart', dartCode);
          break;
        case RaetselSprache.git:
          continue;
      }

      if (res.exitCode != 0) {
        print(
            'FEHLER in ${r.id} (${r.sprache.name}): Geordneter Code schlägt fehl!');
        print('  ${res.stderr}');
        fehler++;
      }
    }

    // 7. Versions-Vergleich-Aufgaben (VER-01..VER-15)
    print(
        '7. Prüfe alle ${CodeRaetselKatalog.versionVergleichAufgaben.length} Versions-Vergleich-Aufgaben ...');
    for (final r in CodeRaetselKatalog.versionVergleichAufgaben) {
      geprueftGesamt++;
      if (r.bessereVersion != 0 && r.bessereVersion != 1) {
        print(
            'FEHLER in ${r.id}: Ungültige bessereVersion ${r.bessereVersion}!');
        fehler++;
      }
      if (r.richtigesKriterium == null ||
          r.richtigesKriterium! < 0 ||
          r.richtigesKriterium! >= (r.kriterien?.length ?? 0)) {
        print(
            'FEHLER in ${r.id}: Ungültiges richtigesKriterium ${r.richtigesKriterium}!');
        fehler++;
      }
      if (r.code.join('\n').trim() == r.codeB!.join('\n').trim()) {
        print('FEHLER in ${r.id}: Version A und Version B sind identisch!');
        fehler++;
      }
    }
  } finally {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  }

  print('\n=== Ergebnis ===');
  print(
      'Geprüfte Aufgaben im Gesamtkatalog: $geprueftGesamt / ${gesamt.length}');
  print('Davon live ausgeführt (Python/JS/Dart): $ausgefuehrt');
  print('Gefundene Fehler: $fehler');

  if (fehler > 0 || geprueftGesamt != gesamt.length) {
    print(
        '\nFAILED: Es wurden $fehler Abweichungen/Fehler in den Lerninhalten gefunden.');
    exit(1);
  } else {
    print(
        '\nPASS: Alle $geprueftGesamt Aufgaben im Gesamtkatalog ($ausgefuehrt Ausführungen) sind 100 % valide!');
    exit(0);
  }
}
