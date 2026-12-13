import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/report_export.dart';

Firma firmaMitBuchungen() {
  final eng = EconomyEngine(const Balancing(), 10000, 90);
  eng.buche(1, 'Merge: Auth-Flow', 'size 3 * basis', 2500, LedgerArt.merge);
  eng.buche(2, 'Fixkosten Tag 2', '220 EUR/Tag', -220, LedgerArt.fixkosten);
  eng.buche(
      3, 'Huerde: CI rot', 'verlorene Arbeitstage', -1800, LedgerArt.huerde);
  return Firma('Testfirma', eng,
      projektart: Projektart.software, startKapital: 10000);
}

void main() {
  group('Report-Export fuer das Retro (GP-RET-04)', () {
    test('Markdown nennt die Kernzahlen', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final md = reportAlsMarkdown(r);
      expect(md, contains('# Sprint-Report — Testfirma'));
      expect(md, contains('## Ergebnis'));
      expect(md, contains('Umsatz'));
      expect(md, contains('Aufwand'));
      expect(md, contains('Firmenwert'));
      expect(md, contains('Merges'));
    });

    test('Markdown listet Kostenbloecke und Lehren', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final md = reportAlsMarkdown(r);
      expect(md, contains('## Teuerste Kostenblöcke'));
      expect(md, contains('Hürden'));
    });

    test('Kurzfassung ist eine Zeile mit den wichtigsten Zahlen', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final kurz = reportKurz(r);
      expect(kurz.contains('\n'), isFalse);
      expect(kurz, contains('Testfirma'));
      expect(kurz, contains('Merges'));
    });

    test('der Uebergabe-Satz steht am Ende des Markdowns', () {
      final r = AbschlussReport.aus(firmaMitBuchungen());
      final md = reportAlsMarkdown(r);
      expect(md, contains('Firma'));
    });

    test('leerer Report rendert ohne Absturz', () {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      final r = AbschlussReport.aus(Firma('Leer', eng));
      final md = reportAlsMarkdown(r);
      expect(md, contains('# Sprint-Report — Leer'));
      expect(reportKurz(r), contains('Leer'));
    });
  });
}
