// TR-08: Katalog ausbauen und pflegen — Unit-Tests.
//
// Anforderungen:
// 1. Core-Katalog Integrität: 60 Aufgaben, 20 je Stufe, alle gültig, keine Duplikate.
// 2. Rechtschreibung: Echte deutsche Umlaute (ä, ö, ü, ß) in sichtbaren Texten.
// 3. Korrektur CR-032: Logische Korrektheit von Bedingung, Optionen und Fehlschlüssen.
// 4. Erweiterte Formate: ordnen, luecke, wertVerfolgen, versionVergleich, testAuswahl
//    (mindestens je 5 Aufgaben, alle gültig und lösbar).
// 5. Akademie-Module: Ausgewogene Aufgabenpools für alle 7 Module und Stufenfilterung.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/akademie.dart';
import 'package:gitquest/core/code_raetsel.dart';
import 'package:gitquest/core/code_raetsel_katalog.dart';

void main() {
  group('TR-08 — Core-Katalog Integrität & Grenzen', () {
    final alle = CodeRaetselKatalog.alle;

    test('Katalog umfasst genau 60 Core-Aufgaben mit genau 20 je Stufe', () {
      expect(alle.length, 60);
      expect(CodeRaetselKatalog.jeStufe(1).length, 20);
      expect(CodeRaetselKatalog.jeStufe(2).length, 20);
      expect(CodeRaetselKatalog.jeStufe(3).length, 20);
    });

    test('jede Core-Aufgabe erfüllt alle harten Grenzen', () {
      final ids = <String>{};
      for (final r in alle) {
        expect(ids.add(r.id), isTrue, reason: 'Doppelte ID ${r.id}');
        expect(r.istGueltig, isTrue, reason: '${r.id} ist ungültig');
        expect(r.code.length, inInclusiveRange(1, 8), reason: r.id);
        for (final z in r.code) {
          expect(z.length, lessThanOrEqualTo(38),
              reason: '${r.id}: Zeile "$z" überschreitet 38 Zeichen');
        }
        expect(r.optionen.length, 4, reason: r.id);
        expect(r.richtig, inInclusiveRange(0, 3), reason: r.id);
        expect(r.erklaerung.trim().isNotEmpty, isTrue, reason: r.id);
        for (var i = 0; i < 4; i++) {
          if (i == r.richtig) continue;
          expect(r.fehlschluss[i], isNotNull,
              reason: '${r.id}: Fehlender Fehlschluss für Option $i');
          expect(r.fehlschluss[i]!.trim().isNotEmpty, isTrue,
              reason: '${r.id}: Leerer Fehlschluss für Option $i');
        }
      }
    });

    test('alle vier Sprachen und Fragetypen sind gleichmäßig vertreten', () {
      for (final sp in RaetselSprache.values) {
        final count = alle.where((r) => r.sprache == sp).length;
        expect(count, greaterThanOrEqualTo(10), reason: sp.name);
      }
      for (final typ in RaetselTyp.values) {
        final count = alle.where((r) => r.typ == typ).length;
        expect(count, greaterThanOrEqualTo(8), reason: typ.name);
      }
    });
  });

  group('TR-08 — Rechtschreibung & Echte Umlaute in Core-Aufgaben', () {
    final alle = CodeRaetselKatalog.alle;

    test('Fragen, Optionen, Erklärungen und Fehlschlüsse nutzen echte Umlaute',
        () {
      // Verbotene typische Ersatzschreibungen in Anzeigetexten
      final verboteneErsatzschreibungen = [
        'gehoert',
        'waere',
        'Aenderungen',
        'aendert',
        'Loeschen',
        'loescht',
        'fuegt',
        'gross',
        'groesser',
        'faellt',
        'schliesst',
        'laeuft',
        'zurueck',
        'vollstaendige',
        'enthaelt',
        'angehaengt',
        'Durchlaeufe',
        'Ternaer',
        'fuenf',
        'Zaehlung',
        'eingerueckt',
        'fuer ',
        'gefaehrlich',
        'rueckgaengig',
        'muendet',
        'unabhaengig',
        'ausserhalb',
        'Ruecknahme',
      ];

      for (final r in alle) {
        final alleTexte = [
          r.frage,
          ...r.optionen,
          r.erklaerung,
          ...r.fehlschluss.values,
        ].join(' ');

        for (final verboten in verboteneErsatzschreibungen) {
          expect(
            alleTexte.contains(verboten),
            isFalse,
            reason:
                '${r.id} enthält Ersatzschreibung "$verboten": "$alleTexte"',
          );
        }
      }
    });
  });

  group('TR-08 — Korrektur CR-032 (JavaScript Falsy / Bedingungen)', () {
    test('CR-032 besitzt logisch korrekte Lösung und stichhaltige Fehlschlüsse',
        () {
      final cr32 = CodeRaetselKatalog.alle.firstWhere((r) => r.id == 'CR-032');
      expect(cr32.frage, contains('damit "falsch" ausgegeben wird'));

      // Richtige Option ist 'x', da 0 in JS falsy ist und in den else-Zweig führt
      expect(cr32.richtigeOption, 'x');
      expect(cr32.erklaerung, contains('falsy'));

      // Fehlschlüsse für !x, x === 0 und x = 0
      final optAuswahl = cr32.optionen;
      final nichtXIdx = optAuswahl.indexOf('!x');
      final vergleichIdx = optAuswahl.indexWhere((o) => o.contains('=='));
      final zuweisungIdx = optAuswahl.indexOf('x = 0');

      expect(nichtXIdx, isNonNegative);
      expect(vergleichIdx, isNonNegative);
      expect(zuweisungIdx, isNonNegative);

      expect(cr32.fehlschluss[nichtXIdx], contains('wahr'));
      expect(cr32.fehlschluss[vergleichIdx], contains('wahr'));
      expect(cr32.fehlschluss[zuweisungIdx], contains('Zuweisung'));
    });
  });

  group('TR-08 — Erweiterte Formate im Katalog', () {
    test('ordnenAufgaben enthält mindestens 5 valide Aufgaben', () {
      final ordnen = CodeRaetselKatalog.ordnenAufgaben;
      expect(ordnen.length, greaterThanOrEqualTo(5));

      for (final r in ordnen) {
        expect(r.istGueltig, isTrue, reason: r.id);
        expect(r.format, AufgabenFormat.ordnen);
        expect(r.ungeordneteZeilen, isNotNull);
        expect(r.ungeordneteZeilen!.length, inInclusiveRange(3, 6));
        expect(r.richtigeReihenfolge, isNotNull);
        expect(r.richtigeReihenfolge!.length, r.ungeordneteZeilen!.length);
        expect(r.erklaerung.isNotEmpty, isTrue);
      }
    });

    test('lueckenAufgaben enthält mindestens 5 valide Aufgaben', () {
      final luecken = CodeRaetselKatalog.lueckenAufgaben;
      expect(luecken.length, greaterThanOrEqualTo(5));

      for (final r in luecken) {
        expect(r.istGueltig, isTrue, reason: r.id);
        expect(r.format, AufgabenFormat.luecke);
        expect(r.bausteine, isNotNull);
        expect(r.bausteine!.length, inInclusiveRange(3, 4));
        expect(r.anzahlLuecken, inInclusiveRange(1, 2));
        expect(
          r.gueltigeLoesungen != null || r.loesungsRegel != null,
          isTrue,
        );
        expect(r.erklaerung.isNotEmpty, isTrue);
      }
    });

    test('wertVerfolgenAufgaben enthält mindestens 5 valide Aufgaben', () {
      final wert = CodeRaetselKatalog.wertVerfolgenAufgaben;
      expect(wert.length, greaterThanOrEqualTo(5));

      for (final r in wert) {
        expect(r.istGueltig, isTrue, reason: r.id);
        expect(r.format, AufgabenFormat.wertVerfolgen);
        expect(r.zielVariable, isNotNull);
        expect(r.zielZeile, inInclusiveRange(1, r.code.length));
        expect(r.optionen.length, 4);
        expect(r.richtig, inInclusiveRange(0, 3));
        expect(r.spuren, isNotNull);
        expect(r.spuren!.isNotEmpty, isTrue);
        expect(r.erklaerung.isNotEmpty, isTrue);
      }
    });

    test('versionVergleichAufgaben enthält mindestens 5 valide Aufgaben', () {
      final versionen = CodeRaetselKatalog.versionVergleichAufgaben;
      expect(versionen.length, greaterThanOrEqualTo(5));

      for (final r in versionen) {
        expect(r.istGueltig, isTrue, reason: r.id);
        expect(r.format, AufgabenFormat.versionVergleich);
        expect(r.codeB, isNotNull);
        expect(r.codeB!.length, inInclusiveRange(1, 8));
        expect(r.bessereVersion, isIn([0, 1]));
        expect(r.kriterien, isNotNull);
        expect(r.kriterien!.length, 4);
        expect(r.richtigesKriterium, inInclusiveRange(0, 3));
        expect(r.erklaerung.isNotEmpty, isTrue);
      }
    });

    test('testAuswahlAufgaben enthält mindestens 5 valide Aufgaben', () {
      final tests = CodeRaetselKatalog.testAuswahlAufgaben;
      expect(tests.length, greaterThanOrEqualTo(5));

      for (final r in tests) {
        expect(r.istGueltig, isTrue, reason: r.id);
        expect(r.format, AufgabenFormat.testAuswahl);
        expect(r.testFaelle, isNotNull);
        expect(r.testFaelle!.length, 4);
        expect(r.fehlschlagenderTest, inInclusiveRange(0, 3));
        expect(r.erklaerung.isNotEmpty, isTrue);
      }
    });

    test(
        'gesamterKatalog vereint alle 135 Aufgaben mit eindeutigen IDs (INH-02)',
        () {
      final gesamt = CodeRaetselKatalog.gesamterKatalog;
      for (final r in gesamt) {
        expect(r.istGueltig, isTrue,
            reason: 'Aufgabe ${r.id} muss gültig sein');
      }
      expect(gesamt.length, 135);
      final ids = gesamt.map((r) => r.id).toSet();
      expect(ids.length, 135);

      // INH-02: Jedes erweiterte Format umfasst mindestens 15 Aufgaben über 3 Stufen
      expect(
          CodeRaetselKatalog.ordnenAufgaben.length, greaterThanOrEqualTo(15));
      expect(
          CodeRaetselKatalog.lueckenAufgaben.length, greaterThanOrEqualTo(15));
      expect(CodeRaetselKatalog.wertVerfolgenAufgaben.length,
          greaterThanOrEqualTo(15));
      expect(CodeRaetselKatalog.versionVergleichAufgaben.length,
          greaterThanOrEqualTo(15));
      expect(CodeRaetselKatalog.testAuswahlAufgaben.length,
          greaterThanOrEqualTo(15));

      for (final formatList in [
        CodeRaetselKatalog.ordnenAufgaben,
        CodeRaetselKatalog.lueckenAufgaben,
        CodeRaetselKatalog.wertVerfolgenAufgaben,
        CodeRaetselKatalog.versionVergleichAufgaben,
        CodeRaetselKatalog.testAuswahlAufgaben,
      ]) {
        expect(formatList.where((r) => r.stufe == 1).length,
            greaterThanOrEqualTo(4));
        expect(formatList.where((r) => r.stufe == 2).length,
            greaterThanOrEqualTo(4));
        expect(formatList.where((r) => r.stufe == 3).length,
            greaterThanOrEqualTo(4));
      }

      // findeAufgabe findet Aufgaben aus beiden Pools
      expect(CodeRaetselKatalog.findeAufgabe('CR-001'), isNotNull);
      expect(CodeRaetselKatalog.findeAufgabe('ORD-01'), isNotNull);
      expect(CodeRaetselKatalog.findeAufgabe('LUE-01'), isNotNull);
      expect(CodeRaetselKatalog.findeAufgabe('TRC-01'), isNotNull);
      expect(CodeRaetselKatalog.findeAufgabe('VER-01'), isNotNull);
      expect(CodeRaetselKatalog.findeAufgabe('TST-01'), isNotNull);
      expect(CodeRaetselKatalog.findeAufgabe('NICHT-DA'), isNull);
    });
  });

  group('TR-08 — Akademie-Modul Ausbau & Aufgabenpools', () {
    test('alle 7 Module haben mindestens 4 direkt zugeordnete Aufgaben', () {
      expect(AkademieKatalog.module.length, 7);
      for (final m in AkademieKatalog.module) {
        expect(
          m.aufgabenIds.length,
          greaterThanOrEqualTo(4),
          reason: 'Modul ${m.id} (${m.titel}) hat zu wenige Aufgaben',
        );
        for (final id in m.aufgabenIds) {
          final aufgabe = CodeRaetselKatalog.findeAufgabe(id);
          expect(aufgabe, isNotNull,
              reason: 'Aufgabe $id in Modul ${m.id} nicht gefunden');
        }
      }
    });

    test('aufgabenFuerModul liefert reichhaltigen Pool aus Core und Formaten',
        () {
      for (final m in AkademieKatalog.module) {
        final pool = AkademieKatalog.aufgabenFuerModul(m);
        expect(
          pool.length,
          greaterThanOrEqualTo(5),
          reason: 'Modul ${m.id} (${m.titel}) hat nur ${pool.length} Aufgaben',
        );
      }
    });

    test('aufgabenFuerModulNachStufe filtert deterministisch nach Stufe', () {
      final mod1 = AkademieKatalog.modulNachId('MOD-01')!;
      final stufe1 = AkademieKatalog.aufgabenFuerModulNachStufe(mod1, 1);
      final stufe2 = AkademieKatalog.aufgabenFuerModulNachStufe(mod1, 2);

      expect(stufe1.isNotEmpty, isTrue);
      expect(stufe1.every((r) => r.stufe == 1), isTrue);
      if (stufe2.isNotEmpty) {
        expect(stufe2.every((r) => r.stufe == 2), isTrue);
      }
    });

    test('MOD-07 Fehlersuche enthält Fehlerzeilen und Test-Auswahl', () {
      final mod7 = AkademieKatalog.modulNachId('MOD-07')!;
      final pool = AkademieKatalog.aufgabenFuerModul(mod7);

      final hatFehlerzeile = pool.any((r) =>
          r.typ == RaetselTyp.fehlerzeile ||
          r.format == AufgabenFormat.fehlerzeile);
      final hatTestAuswahl =
          pool.any((r) => r.format == AufgabenFormat.testAuswahl);

      expect(hatFehlerzeile, isTrue,
          reason: 'MOD-07 muss Fehlerzeilen enthalten');
      expect(hatTestAuswahl, isTrue,
          reason: 'MOD-07 muss Test-Auswahl enthalten');
    });
  });
}
