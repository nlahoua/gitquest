// ARC-02: Architekturtest für Schichtregel Kern -> Oberfläche.
//
// Stellt sicher:
// 1. Dateien unter lib/core/ importieren weder lib/ui/, lib/render/, lib/spiel/ noch package:flutter.
// 2. Erlaubte Ausnahmen für package:flutter sind begründet in einer Liste hinterlegt.
// 3. format.dart liegt in lib/core/ und darf vom Kern importiert werden.

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Begründete Ausnahmen für Kern-Dateien, die package:flutter importieren dürfen.
const Map<String, String> _erlaubteFlutterAusnahmen = {
  'lib/core/barrierefreiheit.dart':
      'Nutzt SemanticsService und foundation für Screenreader-Ansagen.',
  'lib/core/feedback_kanal.dart':
      'Nutzt package:flutter/services.dart (HapticFeedback) als SDK-Bordmittel.',
};

String _normalisierePfad(String pfad) => pfad.replaceAll(r'\', '/');

void main() {
  group('ARC-02 — Schichtregel Kern -> Oberfläche', () {
    test('lib/core/ importiert weder lib/ui/, lib/render/ noch lib/spiel/', () {
      final coreDateien = Directory('lib/core')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      final verletzungen = <String>[];
      final verboteneMuster = [
        RegExp(r"""import\s+['"][^'"]*(?:ui|render|spiel)/[^'"]*['"]"""),
        RegExp(
            r"""import\s+['"]package:gitquest/(?:ui|render|spiel)/[^'"]*['"]"""),
      ];

      for (final datei in coreDateien) {
        final relPfad = _normalisierePfad(datei.path);
        final inhalt = datei.readAsStringSync();
        for (final muster in verboteneMuster) {
          for (final treffer in muster.allMatches(inhalt)) {
            verletzungen.add('$relPfad: ${treffer.group(0)}');
          }
        }
      }

      expect(
        verletzungen,
        isEmpty,
        reason:
            'Dateien in lib/core/ dürfen keine Oberflächenschichten importieren:\n'
            '${verletzungen.join("\n")}',
      );
    });

    test('lib/core/ importiert package:flutter nur mit dokumentierter Ausnahme',
        () {
      final coreDateien = Directory('lib/core')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      final flutterImportMuster =
          RegExp(r"""import\s+['"]package:flutter/[^'"]*['"]""");
      final unerlaubteImports = <String>[];

      for (final datei in coreDateien) {
        final relPfad = _normalisierePfad(datei.path);
        final inhalt = datei.readAsStringSync();
        if (flutterImportMuster.hasMatch(inhalt)) {
          if (!_erlaubteFlutterAusnahmen.containsKey(relPfad)) {
            unerlaubteImports.add(relPfad);
          }
        }
      }

      expect(
        unerlaubteImports,
        isEmpty,
        reason:
            'Folgende Dateien in lib/core/ importieren package:flutter ohne Begründung:\n'
            '${unerlaubteImports.join("\n")}\n'
            'Entweder Flutter-Abhängigkeit entfernen oder mit Begründung in _erlaubteFlutterAusnahmen aufnehmen.',
      );
    });

    test('lib/core/format.dart existiert und ist unabhängig von UI-Schichten',
        () {
      final formatDatei = File('lib/core/format.dart');
      expect(formatDatei.existsSync(), isTrue);

      final inhalt = formatDatei.readAsStringSync();
      expect(inhalt, isNot(contains("import 'package:flutter")));
      expect(inhalt, isNot(contains("import '..")));
      expect(inhalt, isNot(contains("import 'package:gitquest/ui")));
      expect(inhalt, isNot(contains("import 'package:gitquest/render")));
      expect(inhalt, isNot(contains("import 'package:gitquest/spiel")));
    });
  });
}
