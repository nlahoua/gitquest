// GP-RET-04: Der Sprint-/Abschluss-Report als TEXT.
//
// Der Report (abschluss.dart) kennt die Zahlen und die Lehren. Fuer das
// Retro braucht das Team etwas, das es TEILEN kann — ein dokumentiertes
// Ergebnis, keine App-Silhouette. Dieses Modul uebersetzt den Report in
// Markdown: reiner Text, Flutter-frei, damit testbar und ohne UI kopierbar.
//
// Bewusst KEIN PDF-/Bild-Renderer in dieser Datei: das Rendern braucht
// Flutter (RepaintBoundary/Druck). Hier steht der Inhalt; die UI rendert.

import 'abschluss.dart';

/// Baut aus einem [AbschlussReport] ein Markdown-Dokument fuer das Retro.
String reportAlsMarkdown(AbschlussReport r) {
  final b = StringBuffer();
  b.writeln('# Sprint-Report — ${r.firmenname}');
  b.writeln();
  b.writeln('*Projektart:* ${r.projektart}  ');
  b.writeln('*Zeitraum:* Tag 1 bis ${r.tatsaechlicheTage} '
      '(geplant: ${r.geplanteTage})');
  b.writeln();

  b.writeln('## Ergebnis');
  b.writeln();
  b.writeln('- Umsatz: ${_eur(r.umsatz)}');
  b.writeln('- Aufwand: ${_eur(r.aufwand)}');
  b.writeln('- Ergebnis: ${_eur(r.ergebnis)}');
  b.writeln('- Firmenwert: ${_eur(r.firmenwert)}');
  b.writeln('- Deckung: ${r.deckung.toStringAsFixed(0)} %');
  b.writeln('- Repo-Anteil am Umsatz: '
      '${(r.repoUmsatzAnteil * 100).toStringAsFixed(0)} %');
  b.writeln();

  b.writeln('## Verlauf');
  b.writeln();
  b.writeln('- Merges: ${r.merges}');
  b.writeln('- Hürden: ${r.huerden} (verlorene Tage: ${r.verloreneTage})');
  b.writeln('- Zeremonien: ${r.zeremonienGehalten} gehalten, '
      '${r.zeremonienUebersprungen} uebersprungen');
  b.writeln('- Qualität am Ende: ${r.endQualitaet.toStringAsFixed(0)}/100');
  b.writeln('- Reputation am Ende: ${r.endReputation.toStringAsFixed(0)}/100');
  b.writeln('- Offene Bugs: ${r.offeneBugs}');
  b.writeln();

  if (r.kosten.isNotEmpty) {
    b.writeln('## Teuerste Kostenblöcke');
    b.writeln();
    for (final p in r.kosten.take(5)) {
      b.writeln('- ${p.titel}: ${_eur(p.betrag)}');
    }
    b.writeln();
  }

  if (r.lehren.isNotEmpty) {
    b.writeln('## Was wir besser machen können');
    b.writeln();
    for (final l in r.lehren) {
      b.writeln('### ${l.titel}');
      b.writeln();
      b.writeln('- ${l.beobachtung}');
      b.writeln('- Empfehlung: ${l.empfehlung}');
      if (l.ersparnis > 0) {
        b.writeln('- Potenzial: ${_eur(l.ersparnis)}');
      }
      b.writeln();
    }
  }

  b.writeln('---');
  b.writeln();
  b.writeln('*${r.uebergabeSatz()}*');
  return b.toString();
}

/// Der Report als Kurzfassung (fuer Teilen/Chat) — die wichtigsten Zahlen.
String reportKurz(AbschlussReport r) {
  final zeichen = r.ergebnis >= 0 ? '+' : '';
  return '${r.firmenname}: ${r.merges} Merges, '
      'Ergebnis $zeichen${_eur(r.ergebnis)}, '
      '${r.huerden} Hürden, '
      'Deckung ${r.deckung.toStringAsFixed(0)} %.';
}

String _eur(double v) =>
    '${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')} EUR';
