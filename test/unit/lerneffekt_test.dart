// LRN-12 (Review 5): Lerneffekt messen.
//
// Der Test haelt vier Dinge fest:
//   1. Der Zuwachs wird JE LERNZIEL gerechnet (Vor- gegen Nachtest), nicht
//      als eine Gesamtquote — sonst verschwindet ein Ziel hinter dem Mittel.
//   2. Eine Antwort zaehlt einmal, und „nichts geantwortet" ist kein Wissen:
//      aus Schweigen entsteht kein Fortschritt.
//   3. Das Gate der Phase 3 ist eine GRUPPEN-Aussage: fuenf Lernende und
//      Zuwachs in JEDEM gemessenen Lernziel — sonst faellt es.
//   4. Die Anzeigetexte tragen echte Umlaute, und die Spiellogik ist rein
//      (kein Random, kein DateTime, SIM-01).
//
// Reine Werte — kein UI, kein Geraet.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/lerneffekt.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/wissenscheck.dart';

/// Eine Prueffrage zu einem Lernziel (zwei Optionen, eine richtig).
WissensFrage frage(String id, String lernziel) => WissensFrage(
      id: id,
      lernziel: lernziel,
      kennzahl: Kennzahl.ergebnis,
      leitfrage: 'Leitfrage zu $lernziel',
      frage: 'Frage $id',
      optionen: const ['A', 'B'],
      richtig: 0,
      aufloesung: 'A ist richtig.',
      beleg: 'Steht im Hauptbuch.',
    );

/// Ein Ergebnis, in dem genau die Fragen aus [richtig] getroffen sind.
/// Alle anderen werden falsch beantwortet — sie zaehlen mit Quote 0.
WissenscheckErgebnis ergebnis(
  List<WissensFrage> fragen,
  Set<String> richtig,
) {
  final e = WissenscheckErgebnis();
  for (final f in fragen) {
    e.beantworte(f, richtig.contains(f.id) ? f.richtig : 1 - f.richtig);
  }
  return e;
}

/// Ein Lernender mit JE LERNZIEL gleicher Trefferzahl vorher/nachher.
///
/// [vorher] und [nachher] sind die Trefferquoten 0..1 je Lernziel. Gebaut aus
/// vier Fragen je Ziel, damit auch Viertel-Schritte moeglich sind.
Lerneffekt person(String name, Map<String, (double, double)> quoten) {
  final vorFragen = <WissensFrage>[];
  final nachFragen = <WissensFrage>[];
  final vorRichtig = <String>{};
  final nachRichtig = <String>{};
  quoten.forEach((lz, q) {
    for (var i = 0; i < 4; i++) {
      final vId = 'vor-$lz-$i';
      final nId = 'nach-$lz-$i';
      vorFragen.add(frage(vId, lz));
      nachFragen.add(frage(nId, lz));
      if (i < (q.$1 * 4).round()) vorRichtig.add(vId);
      if (i < (q.$2 * 4).round()) nachRichtig.add(nId);
    }
  });
  return Lerneffekt.aus(
    lernende: name,
    vorher: ergebnis(vorFragen, vorRichtig),
    nachher: ergebnis(nachFragen, nachRichtig),
  );
}

void main() {
  group('LRN-12 — die Bilanz je Lernziel', () {
    test('zaehlt Antworten und Treffer je Lernziel', () {
      final fragen = [
        frage('a', 'LZ-14'),
        frage('b', 'LZ-14'),
        frage('c', 'LZ-09'),
      ];
      final e = ergebnis(fragen, {'a'});
      final bilanz = e.bilanzJeLernziel;
      expect(bilanz.keys.toSet(), {'LZ-14', 'LZ-09'});
      expect(bilanz['LZ-14']!.gestellt, 2);
      expect(bilanz['LZ-14']!.richtig, 1);
      expect(bilanz['LZ-14']!.quote, 0.5);
      expect(bilanz['LZ-09']!.gestellt, 1);
      expect(bilanz['LZ-09']!.richtig, 0);
    });

    test('ohne Antworten ist die Quote 0, nicht 1', () {
      const b = LernzielBilanz(lernziel: 'LZ-14');
      expect(b.istLeer, isTrue);
      expect(b.quote, 0);
    });

    test('eine Frage ohne Lernziel zaehlt nicht mit', () {
      final e = WissenscheckErgebnis();
      e.beantworte(
        const WissensFrage(
          id: 'ohne-ziel',
          lernziel: '',
          kennzahl: Kennzahl.ergebnis,
          leitfrage: '—',
          frage: 'Frage ohne Ziel',
          optionen: ['A', 'B'],
          richtig: 0,
          aufloesung: 'A.',
          beleg: 'Beleg.',
        ),
        0,
      );
      expect(e.bilanzJeLernziel, isEmpty,
          reason: 'es wird nichts behauptet, was kein Ziel hat');
    });
  });

  group('LRN-12 — der Zuwachs je Lernziel', () {
    test('gleiche Ziele werden verglichen: Vorher gegen Nachher', () {
      final vorher = ergebnis([frage('a', 'LZ-14'), frage('b', 'LZ-14')], {});
      final nachher =
          ergebnis([frage('c', 'LZ-14'), frage('d', 'LZ-14')], {'c', 'd'});
      final e = Lerneffekt.aus(
        lernende: 'Anna',
        vorher: vorher,
        nachher: nachher,
      );
      expect(e.jeLernziel, hasLength(1));
      final z = e.fuer('LZ-14')!;
      expect(z.vorherQuote, 0);
      expect(z.nachherQuote, 1);
      expect(z.zuwachs, 1);
      expect(z.istFortschritt, isTrue);
      expect(e.mittlererZuwachs, 1);
    });

    test('unveraendert ist kein Fortschritt', () {
      final fragen = [frage('a', 'LZ-14'), frage('b', 'LZ-14')];
      final e = Lerneffekt.aus(
        lernende: 'Ben',
        vorher: ergebnis(fragen, {'a'}),
        nachher: ergebnis(fragen, {'a'}),
      );
      final z = e.fuer('LZ-14')!;
      expect(z.istUnveraendert, isTrue);
      expect(z.istFortschritt, isFalse);
      expect(e.fortschritte, isEmpty);
      expect(e.ohneFortschritt, hasLength(1));
    });

    test('ein Rueckschritt wird benannt, nicht verschwiegen', () {
      final vorher =
          ergebnis([frage('a', 'LZ-06'), frage('b', 'LZ-06')], {'a', 'b'});
      final nachher = ergebnis([frage('c', 'LZ-06'), frage('d', 'LZ-06')], {});
      final e = Lerneffekt.aus(
        lernende: 'Cara',
        vorher: vorher,
        nachher: nachher,
      );
      final z = e.fuer('LZ-06')!;
      expect(z.zuwachs, -1);
      expect(z.istRueckschritt, isTrue);
      expect(e.rueckschritte.map((z) => z.lernziel), ['LZ-06']);
      expect(e.bericht, contains('Rückschritt'));
      expect(e.bericht, contains('LZ-06'));
    });

    test('ein Ziel nur im Nachtest hat im Vortest die Quote 0', () {
      final e = Lerneffekt.aus(
        lernende: 'Dana',
        vorher: ergebnis([frage('a', 'LZ-14')], {}),
        nachher: ergebnis([frage('b', 'LZ-09')], {'b'}),
      );
      expect(e.fuer('LZ-09')!.vorherQuote, 0,
          reason: 'fehlendes Vorwissen wird nicht erfunden');
      expect(e.fuer('LZ-09')!.nachherQuote, 1);
    });

    test('ohne jede Antwort gibt es keine Messung und keinen Fortschritt', () {
      final e = Lerneffekt.aus(
        lernende: '',
        vorher: WissenscheckErgebnis(),
        nachher: WissenscheckErgebnis(),
      );
      expect(e.istGemessen, isFalse);
      expect(e.jeLernziel, isEmpty);
      expect(e.mittlererZuwachs, 0,
          reason: '"nichts gemessen" ist kein Fortschritt');
      expect(e.bericht, contains('Noch keine Messung'));
    });

    test('der mittlere Zuwachs mittelt ueber die Ziele', () {
      final e = person('Eva', {
        'LZ-01': (0, 1), // +1
        'LZ-02': (0.5, 0.5), // 0
        'LZ-03': (0, 0.5), // +0.5
      });
      expect(e.jeLernziel, hasLength(3));
      expect(e.mittlererZuwachs, closeTo(0.5, 0.001));
      expect(e.fortschritte.map((z) => z.lernziel), ['LZ-01', 'LZ-03']);
    });

    test('derselbe Verlauf ergibt denselben Lerneffekt (SIM-01)', () {
      final a = person('F', {'LZ-01': (0, 1)});
      final b = person('F', {'LZ-01': (0, 1)});
      expect(a.mittlererZuwachs, b.mittlererZuwachs);
      expect(a.bericht, b.bericht);
      expect(a.toJson(), b.toJson());
    });
  });

  group('LRN-12 — die Gruppe ist das Gate (Phase 3)', () {
    test('fuenf Lernende mit Zuwachs in jedem Ziel erfuellen das Gate', () {
      final gruppe = Lerngruppe([
        for (var i = 0; i < 5; i++)
          person('L$i', {
            'LZ-01': (0, 1),
            'LZ-02': (0.25, 0.75),
          }),
      ]);
      expect(gruppe.istAussagekraeftig, isTrue);
      expect(gruppe.ohneZuwachs, isEmpty);
      expect(gruppe.gateErfuellt, isTrue);
      expect(gruppe.bericht, contains('Zuwachs in allen'));
      expect(gruppe.bericht, contains('5 Lernende'));
    });

    test('unter fuenf Lernenden faellt das Gate — Einzelbeobachtung', () {
      final gruppe = Lerngruppe([
        for (var i = 0; i < 4; i++) person('L$i', {'LZ-01': (0, 1)}),
      ]);
      expect(gruppe.istAussagekraeftig, isFalse);
      expect(gruppe.gateErfuellt, isFalse);
      expect(gruppe.bericht, contains('fünf'));
    });

    test('ein Ziel ohne Zuwachs laesst das Gate fallen', () {
      final gruppe = Lerngruppe([
        for (var i = 0; i < 5; i++)
          person('L$i', {
            'LZ-01': (0, 1),
            'LZ-02': (0.5, 0.5), // steht still
          }),
      ]);
      expect(gruppe.gateErfuellt, isFalse);
      expect(gruppe.ohneZuwachs, ['LZ-02']);
      expect(gruppe.bericht, contains('kein Zuwachs in: LZ-02'));
    });

    test('der Zuwachs je Ziel ist der Mittelwert der Lernenden', () {
      final gruppe = Lerngruppe([
        person('A', {'LZ-01': (0, 1)}), // +1
        person('B', {'LZ-01': (0, 0.5)}), // +0.5
        person('C', {'LZ-01': (0, 0)}), // 0
      ]);
      expect(gruppe.zuwachsFuer('LZ-01'), closeTo(0.5, 0.001));
      // Ein Ziel, das niemand bearbeitet hat, wird NICHT behauptet.
      expect(gruppe.zuwachsFuer('LZ-99'), isNull);
      expect(gruppe.zuwachsJeLernziel.keys, ['LZ-01']);
    });

    test('ohne Lernende gibt es nichts zu messen', () {
      const gruppe = Lerngruppe([]);
      expect(gruppe.lernziele, isEmpty);
      expect(gruppe.gateErfuellt, isFalse);
      expect(gruppe.bericht, contains('Noch keine Lernenden'));
    });

    test('das Gate ist genau fuenf, nicht vier', () {
      expect(LerneffektRegler.mindestLernende, 5);
      expect(
        Lerngruppe([
          for (var i = 0; i < 4; i++) person('L$i', {'LZ-01': (0, 1)})
        ]).gateErfuellt,
        isFalse,
      );
      expect(
        Lerngruppe([
          for (var i = 0; i < 5; i++) person('L$i', {'LZ-01': (0, 1)})
        ]).gateErfuellt,
        isTrue,
      );
    });
  });

  group('LRN-12 — Spieler-Texte und Reinheit', () {
    test('der Bericht nennt Zuwachs und Messung, mit echten Umlauten', () {
      final e = person('Greta', {'LZ-01': (0, 1), 'LZ-02': (1, 1)});
      expect(e.bericht, contains('für Greta'));
      expect(e.bericht, contains('1 von 2 Lernzielen mit Zuwachs'));
      expect(e.bericht, contains('+50 %'));
      expect(e.bericht.contains('ae') || e.bericht.contains('oe'), isFalse,
          reason: 'Ersatzschreibungen im Anzeigetext: ${e.bericht}');
    });

    test('kein Random, kein DateTime in der Spiellogik (SIM-01)', () {
      final quelle = File('lib/core/lerneffekt.dart').readAsStringSync();
      expect(quelle.contains('Random('), isFalse);
      expect(quelle.contains('math.Random'), isFalse);
      expect(quelle.contains('DateTime.now'), isFalse);
    });
  });

  group('LRN-12 — der Abschluss-Report reicht die Messung durch', () {
    Firma firmaMitBuchungen() {
      final eng = EconomyEngine(const Balancing(), 10000, 90);
      eng.buche(1, 'Merge: Auth-Flow', 'size 3 * basis', 2500, LedgerArt.merge);
      eng.buche(2, 'Fixkosten Tag 2', '220 EUR/Tag', -220, LedgerArt.fixkosten);
      return Firma(
        'Testfirma',
        eng,
        projektart: Projektart.software,
        startKapital: 10000,
      );
    }

    test('der Report bindet Vor- und Nachtest an die Partie', () {
      final report = AbschlussReport.aus(firmaMitBuchungen());
      final vorher = ergebnis([frage('a', 'LZ-14')], {});
      final nachher = ergebnis([frage('b', 'LZ-14')], {'b'});
      final e = report.lerneffekt(vorher: vorher, nachher: nachher);
      expect(e.lernende, 'Testfirma',
          reason: 'ohne Namen faellt die Messung auf die Firma zurueck');
      expect(e.fuer('LZ-14')!.zuwachs, 1);
      expect(
        report
            .lerneffekt(vorher: vorher, nachher: nachher, lernende: 'Ida')
            .lernende,
        'Ida',
      );
    });
  });
}
