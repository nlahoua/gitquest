// CR-09: Der Code-Block — Monospace mit Zeilennummern und einfacher
// Hervorhebung, ohne Paket.
//
// WARUM EIGENBAU
//   Ein Codeblock mit Zeilennummern und leichter Faerbung (Schluesselwoerter,
//   Strings, Zahlen, Kommentare) braucht kein Paket. Ein Paket wuerde die
//   pubspec aendern (Leitplanke: keine neuen Abhaengigkeiten). Die Faerbung
//   ist bewusst EINFACH: eine Handvoll Regeln reicht fuer die haeufigsten
//   Token — keine volle Parser-Semantik.
//
// Barrierefreiheit (CR-09): Jede Zeile traegt ein Semantics-Label
// "Zeile n: <text>", damit der Screenreader den Code vorliest.

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'komponenten_masse.dart';

/// Ein Monospace-Codeblock mit Zeilennummern und leichter Hervorhebung.
class CodeBlock extends StatelessWidget {
  final List<String> code;
  final void Function(int zeile)? onZeileTipp;
  final int? gewaehlteZeile;
  final int? richtigeZeile;
  final bool zeigeAufloesung;
  final int? markierteZeile;

  const CodeBlock({
    super.key,
    required this.code,
    this.onZeileTipp,
    this.gewaehlteZeile,
    this.richtigeZeile,
    this.zeigeAufloesung = false,
    this.markierteZeile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('code-block'),
      width: double.infinity,
      padding: const EdgeInsets.all(Abstaende.m),
      decoration: BoxDecoration(
        color: Farben.flaeche2,
        borderRadius: BorderRadius.circular(KitRadien.karte),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < code.length; i++) _zeile(i + 1, code[i]),
        ],
      ),
    );
  }

  Widget _zeile(int nummer, String text) {
    final istGewaehlt = gewaehlteZeile == nummer;
    final istRichtig = richtigeZeile == nummer;
    final istMarkiert = markierteZeile == nummer;

    Color? hintergrund;
    Color? randFarbe;
    if (zeigeAufloesung) {
      if (istRichtig) {
        hintergrund = Farben.erfolg.withValues(alpha: 0.25);
        randFarbe = Farben.erfolg;
      } else if (istGewaehlt && !istRichtig) {
        hintergrund = Farben.rotDunkel.withValues(alpha: 0.25);
        randFarbe = Farben.rotDunkel;
      }
    } else if (istGewaehlt) {
      hintergrund = Farben.akzent.withValues(alpha: 0.2);
      randFarbe = Farben.akzent;
    } else if (istMarkiert) {
      hintergrund = Farben.flaeche4;
      randFarbe = Farben.akzent.withValues(alpha: 0.5);
    }

    Widget content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '$nummer',
              style: TextStyle(
                color: (istRichtig && zeigeAufloesung)
                    ? Farben.erfolg
                    : (istGewaehlt && zeigeAufloesung && !istRichtig)
                        ? Farben.rotDunkel
                        : Farben.textGedaempft,
                fontSize: typoMetaFein,
                fontWeight: (istRichtig || istGewaehlt)
                    ? FontWeight.w700
                    : FontWeight.normal,
                fontFamily: 'JetBrainsMono',
                fontFamilyFallback: const ['monospace'],
              ),
            ),
          ),
          Expanded(
            child: Text.rich(
              _hervorheben(text),
              style: const TextStyle(
                color: Farben.textPrimaer,
                fontSize: typoMikro,
                fontFamily: 'JetBrainsMono',
                fontFamilyFallback: ['monospace'],
              ),
            ),
          ),
          if (zeigeAufloesung && istRichtig)
            const Icon(Icons.check, color: Farben.erfolg, size: 14)
          else if (zeigeAufloesung && istGewaehlt && !istRichtig)
            const Icon(Icons.close, color: Farben.rotDunkel, size: 14),
        ],
      ),
    );

    if (hintergrund != null || randFarbe != null) {
      content = Container(
        decoration: BoxDecoration(
          color: hintergrund,
          borderRadius: BorderRadius.circular(4),
          border:
              randFarbe != null ? Border.all(color: randFarbe, width: 1) : null,
        ),
        child: content,
      );
    }

    if (onZeileTipp != null) {
      content = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Align(
          alignment: Alignment.centerLeft,
          child: content,
        ),
      );
      content = Material(
        color: Farben.transparent,
        child: InkWell(
          key: Key('code-zeile-$nummer'),
          borderRadius: BorderRadius.circular(4),
          onTap: () => onZeileTipp!(nummer),
          child: content,
        ),
      );
    }

    return Semantics(
      button: onZeileTipp != null,
      label: 'Zeile $nummer: $text',
      child: content,
    );
  }

  static final List<String> _schluesselwoerter = [
    'if',
    'else',
    'for',
    'while',
    'return',
    'def',
    'function',
    'const',
    'let',
    'var',
    'int',
    'double',
    'String',
    'bool',
    'void',
    'print',
    'console',
    'log',
    'range',
    'len',
    'new',
    'class',
    'import',
    'git',
    'checkout',
    'merge',
    'branch',
    'tag',
    'push',
    'flow',
    'finish',
    'start',
  ];

  /// Einfache Hervorhebung: Kommentare, Strings, Zahlen, Schluesselwoerter.
  ///
  /// Statt eines fragilen Regex wird der Text Token fuer Token zerlegt:
  /// Kommentare (ab # oder //), Strings ("..." bzw. '...') und Zahlen
  /// bekommen eine Farbe, Schluesselwoerter die Akzentfarbe. Alles andere
  /// bleibt Primaertext.
  TextSpan _hervorheben(String line) {
    final spans = <TextSpan>[];
    var i = 0;
    while (i < line.length) {
      final c = line[i];
      // Kommentar: ab # oder // bis Zeilenende.
      if (c == '#' || (c == '/' && i + 1 < line.length && line[i + 1] == '/')) {
        spans.add(TextSpan(
          text: line.substring(i),
          style: const TextStyle(color: Farben.textGedaempft),
        ));
        break;
      }
      // String: "..." oder '...'.
      if (c == '"' || c == "'") {
        final end = line.indexOf(c, i + 1);
        final bis = end < 0 ? line.length : end + 1;
        spans.add(TextSpan(
          text: line.substring(i, bis),
          style: const TextStyle(color: Farben.erfolg),
        ));
        i = bis;
        continue;
      }
      // Zahl.
      if (RegExp(r'[0-9]').hasMatch(c)) {
        var j = i;
        while (j < line.length && RegExp(r'[0-9]').hasMatch(line[j])) {
          j++;
        }
        spans.add(TextSpan(
          text: line.substring(i, j),
          style: const TextStyle(color: Farben.warnung),
        ));
        i = j;
        continue;
      }
      // Schluesselwort.
      if (RegExp(r'[A-Za-z]').hasMatch(c)) {
        var j = i;
        while (j < line.length && RegExp(r'[A-Za-z]').hasMatch(line[j])) {
          j++;
        }
        final wort = line.substring(i, j);
        final farbe = _schluesselwoerter.contains(wort)
            ? Farben.akzent
            : Farben.textPrimaer;
        spans.add(TextSpan(text: wort, style: TextStyle(color: farbe)));
        i = j;
        continue;
      }
      // Sonstiges Zeichen.
      spans.add(TextSpan(
        text: c,
        style: const TextStyle(color: Farben.textPrimaer),
      ));
      i++;
    }
    return TextSpan(children: spans);
  }
}
