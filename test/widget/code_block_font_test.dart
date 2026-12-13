// FIX-07: Eigene Monospace-Schrift für Code.
//
// Prüft, dass CodeBlock JetBrainsMono verwendet und Einrückungen erhalten bleiben.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/ui/komponenten/code_block.dart';

void main() {
  setUpAll(() async {
    final fontFile = File('assets/fonts/JetBrainsMono-Regular.ttf');
    if (fontFile.existsSync()) {
      final bytes = await fontFile.readAsBytes();
      final mono = FontLoader('JetBrainsMono')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await mono.load();
    }
  });

  testWidgets(
      'CodeBlock verwendet JetBrainsMono und stellt Zeilen mit Einrückung dar',
      (tester) async {
    const pythonCode = [
      'def berechne_summe(n):',
      '    total = 0',
      '    for i in range(n):',
      '        total += i',
      '    return total',
    ];

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CodeBlock(code: pythonCode),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('code-block')), findsOneWidget);

    // Prüfe Text-Widgets im Codeblock: sie müssen JetBrainsMono verwenden
    final textWidgets = tester.widgetList<Text>(find.byType(Text));
    final richTexts = tester.widgetList<RichText>(find.byType(RichText));

    // Mindestens eine Zeilennummer hat JetBrainsMono
    final nummerStyle = textWidgets.firstWhere((t) => t.data == '1').style;
    expect(nummerStyle?.fontFamily, equals('JetBrainsMono'));

    // Der RichText des Codes hat JetBrainsMono
    final codeStyle = richTexts.first.text.style;
    expect(codeStyle?.fontFamily, equals('JetBrainsMono'));

    // Semantics für eingerückten Code bleibt intakt
    final semanticsLabels = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .where((s) => s.properties.label != null)
        .map((s) => s.properties.label)
        .toList();

    expect(semanticsLabels, contains('Zeile 2:     total = 0'));
    expect(semanticsLabels, contains('Zeile 4:         total += i'));
  });
}
