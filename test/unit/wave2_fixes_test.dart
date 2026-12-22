import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/takt.dart';

void main() {
  group('Wave 2 Fixes — AbschlussReport, CodeRaetselKatalog & Takt', () {
    test('AbschlussReport.aus nutzt gespielteTage und doppelt "-Projekt" nicht',
        () {
      final firma = Firma(
        'Test GmbH',
        EconomyEngine(const Balancing(), 10000, 90),
        projektart: Projektart.software,
        startKapital: 10000,
      );
      final report = AbschlussReport.aus(firma, gespielteTage: 102);

      expect(report.gespielteTage, 102);
      final startKapitel = report.kapitel.firstWhere(
        (k) => k.titel == 'Der Start',
      );
      expect(startKapitel.text, isNot(contains('-Projekt-Projekt')));
      expect(
        startKapitel.text,
        contains(Projektart.software.bezeichnung),
      );
    });

    test('CR-024 hat 4 visuell unterscheidbare Antwortoptionen', () {
      final cr024 = CodeRaetselKatalog.alle.firstWhere((r) => r.id == 'CR-024');
      final getrimmt = cr024.optionen.map((o) => o.trim()).toSet();
      expect(getrimmt.length, cr024.optionen.length);
      expect(cr024.optionen, isNot(contains('HALLO ')));
    });

    test('Alle Rätsel im CodeRaetselKatalog haben getrimmt eindeutige Optionen',
        () {
      final duplikate = <String>[];
      for (final r in CodeRaetselKatalog.alle) {
        if (r.optionen.length < 2) continue;
        final gesehen = <String>{};
        for (final o in r.optionen) {
          final key = o.trim();
          if (!gesehen.add(key)) {
            duplikate.add('${r.id}: "$o"');
          }
        }
      }
      expect(
        duplikate,
        isEmpty,
        reason: 'Visuell identische Optionen (Whitespace-Duplikate) gefunden: '
            '$duplikate',
      );
    });

    test('taktTempoMitId("normal") liefert spielbares Nicht-Pause-Tempo', () {
      final normal = taktTempoMitId('normal');
      expect(normal.istPause, isFalse);
      expect(normal.tagDauer, greaterThan(Duration.zero));
    });
  });
}
