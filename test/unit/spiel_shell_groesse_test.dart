// TEC-06 — der Groessen-Waechter der Spiel-Shell.
//
// WARUM ES DIESEN TEST GIBT
//   `lib/spiel/spiel_shell.dart` war 3.686 Zeilen lang: der Bildschirm-Apparat
//   (Zustand, Spieltag, Planning, Overlays, Dialoge) lag komplett in EINER
//   Datei. Welle 37 hat den Rumpf (Felder, Konstanten, Lebenszyklus) dort
//   gelassen und das VERHALTEN in acht Teile gezogen — als Erweiterungen
//   DERSELBEN Bibliothek (`part`), damit die privaten Felder geteilt bleiben.
//   Kein Verhalten geaendert, nur verschoben.
//
//   Ohne diesen Test wuerde die naechste Welle bequem in `spiel_shell.dart`
//   weiterschreiben, und die Datei waechst still wieder zu. Der Test haelt
//   die Grenze aus der Anforderung fest ("unter 1.000 Zeilen") und prueft,
//   dass die Teile WIRKLICH Teile dieser Bibliothek sind (nicht Kopien).
//
// WARUM OBERGRENZE UND NICHT EXAKTE ZAHL
//   Spaetere Wellen duerfen weiter verkleinern. Der Test faellt nur, wenn die
//   Datei die Grenze REISST oder ein Teil seine Bindung an die Bibliothek
//   verliert.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Obergrenze aus TEC-06 (`spiel_shell.dart` unter 1.000 Zeilen).
const _grenze = 1000;

/// Die acht Teile der Bibliothek `spiel_shell.dart`.
const _teile = [
  'spiel_shell_teil_zustand.dart',
  'spiel_shell_teil_planung.dart',
  'spiel_shell_teil_rettung.dart',
  'spiel_shell_teil_spieltag.dart',
  'spiel_shell_teil_overlay.dart',
  'spiel_shell_teil_bericht.dart',
  'spiel_shell_teil_ansicht.dart',
  'spiel_shell_teil_fusszeile.dart',
];

String _lies(String pfad) => File(pfad).readAsStringSync();

void main() {
  test('TEC-06: spiel_shell.dart bleibt unter 1.000 Zeilen', () {
    final zeilen = _lies('lib/spiel/spiel_shell.dart').split('\n').length;
    expect(zeilen, lessThan(_grenze),
        reason: 'spiel_shell.dart ist auf $zeilen Zeilen gewachsen — '
            'neues Verhalten gehoert in einen Teil (spiel_shell_teil_*.dart).');
  });

  test('TEC-06: die acht Teile sind Teile DIESER Bibliothek', () {
    final haupt = _lies('lib/spiel/spiel_shell.dart');
    for (final teil in _teile) {
      final quelle = _lies('lib/spiel/$teil');
      expect(quelle, contains("part of 'spiel_shell.dart';"),
          reason: '$teil muss ein part der Shell-Bibliothek sein.');
      expect(haupt, contains("part '$teil';"),
          reason: '$teil ist in spiel_shell.dart nicht als part gemeldet.');
    }
  });

  test('TEC-06: kein Teil traegt seinen eigenen Import (eine Bibliothek)', () {
    // Ein `import` in einem part-Datei waere ein Analyse-Fehler; der Test
    // haelt die Regel auch dann fest, wenn jemand den Teil zur eigenen
    // Bibliothek umbaut (dann faellt der Erreichbarkeits-/Struktur-Anker).
    for (final teil in _teile) {
      final zeilen = _lies('lib/spiel/$teil').split('\n');
      expect(zeilen.where((z) => z.startsWith('import ')), isEmpty,
          reason: '$teil darf keine eigenen Importe haben — die Bibliothek '
              'spiel_shell.dart bringt sie mit.');
    }
  });

  test('TEC-06: das Verhalten steht in Erweiterungen der Shell', () {
    final quelle = _lies('lib/spiel/spiel_shell_teil_planung.dart');
    expect(quelle, contains('extension on _SpielShellState'));
    // Der EINE Zugang zum Neuzeichnen: `setState` ist in [State] als
    // `@protected` markiert und darf aus einer Erweiterung nicht gerufen
    // werden. Die Teile rufen darum den Rumpf.
    expect(quelle, isNot(contains('setState(')),
        reason: 'Teile rufen `_neuZeichnen` (Rumpf), nicht `setState`.');
  });
}
