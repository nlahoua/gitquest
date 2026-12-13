// AN-01: Jeder der zwoelf Graphen aus lib/render/dynamik.dart wird von
// mindestens EINER Ansicht GEBAUT (Konstruktor-Aufruf, nicht nur Import).
//
// WARUM EIN QUELLTEXT-TEST:
//   Ein reiner Widget-Test kann nicht alle zwoelf Graphen erzwingen — die
//   Analyse-Seite baut sie zwar, aber ein spaeterer Umbau koennte einen
//   Graphen still entfernen. Dieser Test liest den Quelltext ALLER
//   render-Dateien und prueft, dass jeder Graph-Konstruktor irgendwo
//   tatsaechlich aufgerufen wird.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Die zwoelf Graph-Widgets aus lib/render/dynamik.dart.
  const graphen = [
    'BurnRateGraph',
    'GesundheitsRadar',
    'ZielFortschrittGraph',
    'MomentumCockpit',
    'TradeoffPlot',
    'EntscheidungsTimelineGraph',
    'EreignisKapitalGraph',
    'BurndownGraph',
    'HeatmapGraph',
    'VorNachBalken',
    'KiDurchsatzGraph',
    'KiWirkungKarte',
  ];

  test('alle zwoelf Graphen werden irgendwo GEBAUT (Konstruktor-Aufruf)', () {
    // Alle Render-Quellen einlesen — die Graphen koennen in jeder Ansicht
    // gebaut werden.
    final verzeichnis = Directory('lib/render');
    expect(verzeichnis.existsSync(), isTrue,
        reason: 'lib/render muss existieren (relativ zum Paketwurzel).');
    final quellen = <String, String>{};
    for (final f in verzeichnis.listSync().whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      // Die Definitionsdatei selbst zaehlt NICHT als "gebaut" — sonst
      // faende der Test immer einen Treffer.
      if (f.path.endsWith('render/dynamik.dart')) continue;
      quellen[f.path] = f.readAsStringSync();
    }
    // Auch main.dart kann Graphen bauen.
    final main = File('lib/main.dart');
    if (main.existsSync()) quellen['lib/main.dart'] = main.readAsStringSync();

    final fehlend = <String>[];
    for (final g in graphen) {
      final regExp = RegExp('\\b$g\\s*\\(');
      final gebaut = quellen.entries.any((e) => regExp.hasMatch(e.value));
      if (!gebaut) fehlend.add(g);
    }

    expect(fehlend, isEmpty,
        reason: 'Diese Graphen werden von KEINER Ansicht gebaut: '
            '${fehlend.join(', ')}');
  });

  test('die Analyse-Seite baut die sieben zuvor ungenutzten Graphen', () {
    final seite = File('lib/render/analyse_seite.dart');
    expect(seite.existsSync(), isTrue,
        reason: 'Die Analyse-Seite muss existieren.');
    final text = seite.readAsStringSync();
    // Genau die Graphen, die vorher von KEINER Ansicht gebaut wurden.
    for (final g in [
      'ZielFortschrittGraph',
      'MomentumCockpit',
      'TradeoffPlot',
      'EreignisKapitalGraph',
      'BurndownGraph',
      'HeatmapGraph',
      'VorNachBalken',
    ]) {
      expect(RegExp('\\b$g\\s*\\(').hasMatch(text), isTrue,
          reason: '$g muss auf der Analyse-Seite gebaut werden.');
    }
  });

  test('die Analyse ist aus Menue UND Spiel erreichbar', () {
    // AV-01: main.dart ist ein schlanker Einstieg. Der Menue-Weg und der
    // Spiel-Knopf leben jetzt in spiel/app_wurzel.dart bzw. den
    // spiel-Shell-Modulen. Der Test pruefe dieselbe Zusicherung ueber
    // die Module — der Analyse-Weg darf NICHT verschwinden.
    //
    // R4-SON-02 (Variante b): Die Ansichten der Shell sind ausgelagert;
    // der Analyse-Knopf sitzt in spiel/spiel_shell_kopf.dart. Der Test
    // liest daher die Shell UND ihre ausgelagerten Ansichts-Module.
    final main = File('lib/main.dart').readAsStringSync();
    final appWurzel = File('lib/spiel/app_wurzel.dart').readAsStringSync();
    final shell = File('lib/spiel/spiel_shell.dart').readAsStringSync();
    final kopf = File('lib/spiel/spiel_shell_kopf.dart').readAsStringSync();
    expect(appWurzel.contains('onAnalyse'), isTrue,
        reason: 'Das Hauptmenue muss einen Analyse-Weg haben.');
    expect(shell.contains('analyse-knopf') || kopf.contains('analyse-knopf'),
        isTrue,
        reason: 'Im Spiel muss ein Analyse-Knopf stehen.');
    expect(main.contains('analyse-liste'), isFalse,
        reason: 'Der Key der Liste gehoert in die Seite, nicht in main.');
    expect(shell.contains('analyse-liste') || kopf.contains('analyse-liste'),
        isFalse,
        reason: 'Der Key der Liste gehoert in die Seite, nicht in die Shell.');
  });
}
