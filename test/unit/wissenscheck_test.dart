// LRN-05 (Review 5): Wissenscheck aus dem Spielverlauf.
//
// Der Test haelt vier Dinge fest:
//   1. Die richtige Antwort ist die RECHNUNG des Spiels — nicht Geschmack.
//   2. Jede Frage ist EINDEUTIG: mindestens zwei Optionen, kein Wert doppelt,
//      genau eine richtige. Laesst sich das nicht erfuellen, faellt die Frage
//      weg (lieber keine Frage als eine mit zwei richtigen Antworten).
//   3. Die Fragen haengen an der Lernschicht: jede nennt ein existierendes
//      Lernziel und dessen Prueffrage (Leitfrage).
//   4. Der Check kommt wirklich AUS dem Verlauf: er entsteht aus dem
//      Abschluss-Report, also aus dem Hauptbuch der Partie.
//
// Reine Werte — kein UI, kein Geraet, kein Random (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/wissenscheck.dart';

/// Dieselbe Formatierung wie im Check — damit der Test die Optionstexte
/// benennen kann, ohne sie abzuschreiben.
String eur(double v) {
  final negativ = v < 0;
  final s = v
      .abs()
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');
  return '${negativ ? '-' : ''}$s €';
}

/// Ein kleiner, aber echter Spielverlauf: Einnahme, Fixkosten, eine Huerde.
Firma firmaMitBuchungen() {
  final eng = EconomyEngine(const Balancing(), 10000, 90);
  eng.buche(1, 'Merge: Auth-Flow', 'size 3 * basis', 2500, LedgerArt.merge);
  eng.buche(2, 'Fixkosten Tag 2', '220 EUR/Tag', -220, LedgerArt.fixkosten);
  eng.buche(
      3, 'Huerde: CI rot', 'verlorene Arbeitstage', -1800, LedgerArt.huerde);
  eng.buche(4, 'Fixkosten Tag 4', '220 EUR/Tag', -220, LedgerArt.fixkosten);
  return Firma(
    'Testfirma',
    eng,
    projektart: Projektart.software,
    startKapital: 10000,
  );
}

/// Der Check zu einem festen Verlauf (keine Firma noetig, reine Zahlen).
List<WissensFrage> standardCheck() => WissenscheckKatalog.aus(
      umsatz: 2500,
      aufwand: 2200,
      ergebnis: 300,
      firmenwert: 800,
      geplanteTage: 90,
      tatsaechlicheTage: 104,
      huerden: 3,
      verloreneTage: 6,
      eigenkapital: 4000,
      schulden: 1500,
      rueckstellungen: 500,
      kasse: 4500,
    );

/// Eine Frage ueber ihr Lernziel finden.
WissensFrage frageZu(List<WissensFrage> fragen, String lernziel) =>
    fragen.firstWhere((f) => f.lernziel == lernziel,
        orElse: () => throw StateError('Keine Frage zu $lernziel.'));

void main() {
  group('LRN-05 — die Fragen rechnen wie das Spiel', () {
    test('Ergebnis-Frage: richtig ist Umsatz MINUS Aufwand', () {
      final f = WissenscheckKatalog.fuerErgebnis(
        umsatz: 2500,
        aufwand: 2200,
        ergebnis: 300,
        firmenwert: 800,
      )!;
      expect(f.istGueltig, isTrue);
      expect(f.richtigeOption, eur(300));
      expect(f.frage, contains(eur(2500)));
      expect(f.frage, contains(eur(2200)));
      // Die Verwechslung steht als Ablenkung bereit: Umsatz und Aufwand.
      expect(f.optionen, contains(eur(2500)));
      expect(f.optionen, contains(eur(2200)));
      expect(f.aufloesung, contains(eur(300)));
    });

    test('Deckungs-Frage: Ja genau dann, wenn der Umsatz reicht', () {
      final gedeckt =
          WissenscheckKatalog.fuerDeckung(umsatz: 2500, aufwand: 2200)!;
      expect(gedeckt.richtigeOption, 'Ja');
      expect(gedeckt.aufloesung, contains('114 %')); // 2500/2200 = 113,6 %

      final nicht =
          WissenscheckKatalog.fuerDeckung(umsatz: 1000, aufwand: 2000)!;
      expect(nicht.richtigeOption, 'Nein');
      expect(nicht.aufloesung, contains('50 %'));
    });

    test('Huerden-Frage: richtig sind die verlorenen TAGE', () {
      final f = WissenscheckKatalog.fuerHuerdenVerlust(
        geplanteTage: 90,
        tatsaechlicheTage: 104,
        huerden: 3,
        verloreneTage: 6,
      )!;
      expect(f.richtigeOption, '6 Tage');
      // Die nahen Verwechslungen sind als Ablenkung da.
      expect(f.optionen, contains('3 Tage')); // Zahl der Huerden
      expect(f.optionen, contains('14 Tage')); // Verzug
      expect(f.optionen, contains('104 Tage')); // Projektdauer
    });

    test('Eigenkapital-Frage: Fremdkapital lenkt ab', () {
      final f = WissenscheckKatalog.fuerEigenkapital(
        eigenkapital: 4000,
        schulden: 1500,
        rueckstellungen: 500,
        kasse: 4500,
      )!;
      expect(f.richtigeOption, eur(4000));
      expect(f.optionen, contains(eur(1500))); // Schulden = Fremdkapital
      expect(f.optionen, contains(eur(500))); // Rueckstellungen
      expect(f.optionen, contains(eur(4500))); // Kasse
    });

    test('gleiche Werte fallen zusammen — nie zwei richtige Antworten', () {
      // Aufwand = 0: Umsatz und Ergebnis sind dieselbe Zahl. Die Option darf
      // nur EINMAL vorkommen, sonst gaebe es zwei richtige Antworten.
      final f = WissenscheckKatalog.fuerErgebnis(
        umsatz: 1000,
        aufwand: 0,
        ergebnis: 1000,
        firmenwert: 0,
      )!;
      final einmal = f.optionen.where((o) => o == eur(1000)).length;
      expect(einmal, 1);
      final richtigTreffer =
          f.optionen.where((o) => o == f.richtigeOption).length;
      expect(richtigTreffer, 1);
    });
  });

  group('LRN-05 — der Check behauptet nur, was er belegen kann', () {
    test('ein unterscheidbarer Verlauf ergibt alle vier Fragen', () {
      final fragen = standardCheck();
      expect(fragen, hasLength(4));
      expect(fragen.map((f) => f.lernziel).toList(),
          ['LZ-14', 'LZ-09', 'LZ-13', 'LZ-06']);
      for (final f in fragen) {
        expect(f.istGueltig, isTrue, reason: '${f.id}: nicht eindeutig.');
        expect(f.beleg.length, greaterThan(20),
            reason: '${f.id}: der Beleg ist keine Worthuelle.');
        expect(f.aufloesung.length, greaterThan(20),
            reason: '${f.id}: die Aufloesung ist keine Worthuelle.');
      }
    });

    test('ohne Firmenakte faellt die Bilanz-Frage weg', () {
      final fragen = WissenscheckKatalog.aus(
        umsatz: 2500,
        aufwand: 2200,
        ergebnis: 300,
        firmenwert: 800,
        geplanteTage: 90,
        tatsaechlicheTage: 104,
        huerden: 3,
        verloreneTage: 6,
      );
      expect(fragen.map((f) => f.lernziel), isNot(contains('LZ-06')));
      expect(fragen, hasLength(3));
    });

    test('ein nicht unterscheidbarer Wert ergibt KEINE Frage', () {
      // Alle Zahlen 0: keine zwei Antworten sind unterscheidbar. Dann wird
      // nichts erfragt statt geraten.
      final fragen = WissenscheckKatalog.aus(
        umsatz: 0,
        aufwand: 0,
        ergebnis: 0,
        firmenwert: 0,
        geplanteTage: 0,
        tatsaechlicheTage: 0,
        huerden: 0,
        verloreneTage: 0,
      );
      expect(fragen.map((f) => f.lernziel), isNot(contains('LZ-14')));
      expect(fragen.map((f) => f.lernziel), isNot(contains('LZ-13')));
      for (final f in fragen) {
        expect(f.istGueltig, isTrue);
      }
    });

    test('derselbe Verlauf ergibt dieselben Fragen und Antworten', () {
      final a = standardCheck();
      final b = standardCheck();
      expect([for (final f in a) f.id], [for (final f in b) f.id]);
      expect([for (final f in a) f.frage], [for (final f in b) f.frage]);
      expect([for (final f in a) f.richtig], [for (final f in b) f.richtig]);
      expect(
          [for (final f in a) f.aufloesung], [for (final f in b) f.aufloesung]);
    });
  });

  group('LRN-05 — die Fragen haengen an der Lernschicht', () {
    test('jede Frage nennt ein existierendes Lernziel und dessen Frage', () {
      final bekannt = {for (final z in LernzielKatalog.alle) z.id};
      for (final f in standardCheck()) {
        expect(bekannt, contains(f.lernziel),
            reason: '${f.id}: unbekanntes Lernziel ${f.lernziel}.');
        final ziel = LernzielKatalog.nachId(f.lernziel)!;
        expect(f.leitfrage, ziel.prueffrage,
            reason: '${f.id}: die Leitfrage ist nicht die Prueffrage.');
        expect(f.leitfrage.trim(), isNotEmpty);
        expect(f.kennzahl, ziel.kennzahl,
            reason: '${f.id}: die Kennzahl weicht vom Lernziel ab.');
      }
    });
  });

  group('LRN-05 — das Ergebnis des Checks', () {
    WissensFrage frage(String id, String lernziel) => WissensFrage(
          id: id,
          lernziel: lernziel,
          kennzahl: Kennzahl.ergebnis,
          leitfrage: 'Leitfrage $id?',
          frage: 'Frage $id?',
          optionen: const ['Ja', 'Nein'],
          richtig: 0,
          aufloesung: 'Aufloesung $id.',
          beleg: 'Beleg $id.',
        );

    test('ohne Antworten ist die Quote 0 (nicht 1)', () {
      final e = WissenscheckErgebnis();
      expect(e.gestellt, 0);
      expect(e.quote, 0);
      expect(e.offeneLernziele, isEmpty);
      expect(e.rueckmeldung.trim(), isNotEmpty);
    });

    test('zaehlt richtig und falsch und nennt die offenen Lernziele', () {
      final e = WissenscheckErgebnis();
      e.beantworte(frage('a', 'LZ-14'), 0); // richtig
      e.beantworte(frage('b', 'LZ-09'), 1); // falsch
      e.beantworte(frage('c', 'LZ-13'), 0); // richtig
      expect(e.gestellt, 3);
      expect(e.richtig, 2);
      expect(e.falsch, 1);
      expect(e.quote, closeTo(2 / 3, 1e-9));
      expect(e.offeneLernziele, ['LZ-09']);
      expect(e.rueckmeldung, contains('2 von 3'));
      expect(e.rueckmeldung, contains('LZ-09'));
    });

    test('dieselbe Frage zaehlt nur einmal', () {
      final e = WissenscheckErgebnis();
      e.beantworte(frage('a', 'LZ-14'), 0); // richtig
      e.beantworte(frage('a', 'LZ-14'), 1); // darf nicht zaehlen
      expect(e.gestellt, 1);
      expect(e.richtig, 1);
      expect(e.hat('a'), isTrue);
      expect(e.offeneLernziele, isEmpty);
    });

    test('alles richtig laesst kein Lernziel offen', () {
      final e = WissenscheckErgebnis();
      e.beantworte(frage('a', 'LZ-14'), 0);
      e.beantworte(frage('b', 'LZ-06'), 0);
      expect(e.offeneLernziele, isEmpty);
      expect(e.rueckmeldung, contains('Alles richtig'));
    });
  });

  group('LRN-05 — der Check kommt aus dem Spielverlauf', () {
    test('der Abschluss-Report liefert seinen eigenen Wissenscheck', () {
      final report = AbschlussReport.aus(firmaMitBuchungen());
      final check = report.wissenscheck;
      expect(check, isNotEmpty);
      for (final f in check) {
        expect(f.istGueltig, isTrue, reason: '${f.id}: nicht eindeutig.');
      }
      // Die Fragen nennen die Zahlen DIESES Verlaufs, nicht irgendwelche.
      final ergebnisFrage = frageZu(check, 'LZ-14');
      expect(ergebnisFrage.frage, contains(eur(report.umsatz)));
      expect(ergebnisFrage.frage, contains(eur(report.aufwand)));
      // Mit Firmenakte ist auch die Bilanz-Frage dabei.
      expect(check.map((f) => f.lernziel), contains('LZ-06'));
    });

    test('derselbe Report ergibt denselben Check', () {
      final report = AbschlussReport.aus(firmaMitBuchungen());
      expect([for (final f in report.wissenscheck) f.id],
          [for (final f in report.wissenscheck) f.id]);
    });
  });
}
