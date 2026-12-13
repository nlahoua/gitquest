// LRN-06 (Review 5): Fehlvorstellungen gezielt auflösen.
//
// Der Test haelt vier Dinge fest:
//   1. Jede Ablenkung des Wissenschecks ist BENANNT — sonst koennte der Check
//      zwar sagen, dass etwas falsch war, aber nicht, WAS der Denkfehler war.
//   2. Jede benannte Fehlvorstellung wird auch WIRKLICH gebraucht (keine
//      Karteileiche) und gehoert zu einem existierenden Lernziel.
//   3. Die Aufloesung nennt die getippte UND die richtige Antwort — sie
//      widerspricht dem Spieler nicht, sie zeigt ihm seinen Fehler.
//   4. Eine unbekannte Ablenkung wird NICHT diagnostiziert: dann bleibt die
//      Korrektur beim Beleg der Frage (lieber der Beleg als eine Erfindung).
//
// Reine Werte — kein UI, kein Geraet, kein Random (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/fehlvorstellung.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/lernziele.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/wissenscheck.dart';

/// Ein kleiner, aber echter Spielverlauf fuer den Report (wie LRN-05).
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

/// Ein Verlauf, in dem der Umsatz den Aufwand DECKT (Deckungs-Frage: Ja).
List<WissensFrage> deckenderCheck() => WissenscheckKatalog.aus(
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

/// Ein Verlauf, in dem der Aufwand den Umsatz ÜBERSTEIGT (Deckungs-Frage:
/// Nein) — der einzige Weg, an die Verwechslung `deckung-behauptet` zu kommen.
List<WissensFrage> nichtDeckenderCheck() => WissenscheckKatalog.aus(
      umsatz: 800,
      aufwand: 2000,
      ergebnis: -1200,
      firmenwert: 400,
      geplanteTage: 40,
      tatsaechlicheTage: 55,
      huerden: 2,
      verloreneTage: 4,
      eigenkapital: 200,
      schulden: 1800,
      rueckstellungen: 300,
      kasse: 900,
    );

/// Alle Fehlvorstellungs-Kennungen, die die Fragen eines Checks vergeben.
Set<String> benannteIds(List<WissensFrage> fragen) => {
      for (final f in fragen)
        for (final id in f.fehlschluss.values) id,
    };

/// Die erste Frage zu einem Lernziel.
WissensFrage frageZu(List<WissensFrage> fragen, String lernziel) =>
    fragen.firstWhere((f) => f.lernziel == lernziel,
        orElse: () => throw StateError('Keine Frage zu $lernziel.'));

void main() {
  group('LRN-06 — jeder Denkfehler ist benannt', () {
    test('jede Ablenkung traegt eine Kennung (kein stummer Fehler)', () {
      for (final f in [...deckenderCheck(), ...nichtDeckenderCheck()]) {
        for (var i = 0; i < f.optionen.length; i++) {
          if (i == f.richtig) {
            // Die richtige Antwort ist kein Denkfehler.
            expect(f.fehlschluss.containsKey(i), isFalse,
                reason: '${f.id}: die richtige Option darf keinen '
                    'Fehlschluss tragen.');
            continue;
          }
          expect(f.fehlschluss.containsKey(i), isTrue,
              reason: '${f.id}: Ablenkung "${f.optionen[i]}" ist nicht '
                  'benannt — der Autor muesste Farbe bekennen.');
        }
      }
    });

    test('die Kennungen existieren im Katalog', () {
      for (final id in benannteIds(deckenderCheck())
          .union(benannteIds(nichtDeckenderCheck()))) {
        expect(FehlvorstellungsKatalog.nachId(id), isNotNull,
            reason: 'Unbekannte Fehlvorstellung "$id".');
      }
    });

    test('keine Karteileiche: jede Fehlvorstellung wird gebraucht', () {
      final gebraucht = benannteIds(deckenderCheck())
          .union(benannteIds(nichtDeckenderCheck()));
      for (final f in FehlvorstellungsKatalog.alle) {
        expect(gebraucht, contains(f.id),
            reason: '${f.id} wird von keiner Frage ausgeloest.');
      }
    });

    test('jede Fehlvorstellung gehoert zu einem existierenden Lernziel', () {
      final bekannt = {for (final z in LernzielKatalog.alle) z.id};
      for (final f in FehlvorstellungsKatalog.alle) {
        expect(bekannt, contains(f.lernziel),
            reason: '${f.id}: unbekanntes Lernziel ${f.lernziel}.');
        // Und das Lernziel der Fehlvorstellung passt zu den Fragen, die sie
        // ausloesen: die Kennung verweist auf denselben Bereich.
        expect(FehlvorstellungsKatalog.fuerLernziel(f.lernziel), contains(f));
      }
    });
  });

  group('LRN-06 — der Katalog ist keine Worthuelle', () {
    test('alle Felder sind echte Saetze, die Kennungen eindeutig', () {
      final ids = <String>{};
      for (final f in FehlvorstellungsKatalog.alle) {
        expect(ids.add(f.id), isTrue, reason: 'Doppelte Kennung ${f.id}.');
        expect(f.verwechslung.trim(), isNotEmpty);
        expect(f.annahme.length, greaterThan(15), reason: '${f.id}: annahme.');
        expect(f.korrektur.length, greaterThan(25),
            reason: '${f.id}: korrektur.');
        expect(f.regel.length, greaterThan(15), reason: '${f.id}: regel.');
        expect(f.gegenmassnahme.length, greaterThan(25),
            reason: '${f.id}: gegenmassnahme.');
        expect(f.lektion, contains(f.annahme));
        expect(f.lektion, contains(f.korrektur));
      }
    });
  });

  group('LRN-06 — die Aufloesung nennt den Fehler', () {
    test('falsch getippt: Korrektur nennt getippt UND richtig', () {
      final fragen = deckenderCheck();
      final frage = frageZu(fragen, 'LZ-14');
      final falsch = (frage.richtig + 1) % frage.optionen.length;

      final ergebnis = WissenscheckErgebnis()..beantworte(frage, falsch);
      final befunde = loeseFehlvorstellungenAuf(fragen, ergebnis);

      expect(befunde, hasLength(1));
      final b = befunde.single;
      expect(b.frage.id, frage.id);
      expect(b.getippt, frage.optionen[falsch]);
      expect(b.richtigText, frage.richtigeOption);
      expect(b.fehlvorstellung, isNotNull);
      expect(b.text, contains(b.getippt));
      expect(b.text, contains(b.richtigText));
      expect(b.text, contains(b.fehlvorstellung!.korrektur));
    });

    test('richtig getippt: nichts aufzuloesen', () {
      final fragen = deckenderCheck();
      final frage = frageZu(fragen, 'LZ-06');
      final ergebnis = WissenscheckErgebnis()..beantworte(frage, frage.richtig);
      expect(loeseFehlvorstellungenAuf(fragen, ergebnis), isEmpty);
    });

    test('unbeantwortet: kein Befund (nichts ist kein Fehler)', () {
      final fragen = deckenderCheck();
      expect(
          loeseFehlvorstellungenAuf(fragen, WissenscheckErgebnis()), isEmpty);
    });

    test('der Fehlschluss passt zur GETIPPTEN Ablenkung', () {
      final fragen = deckenderCheck();
      final frage = frageZu(fragen, 'LZ-06');
      // Der Spieler halt die Schulden fuer das Eigenkapital.
      final schuldenIndex = frage.optionen.indexOf('1.500 €');
      expect(schuldenIndex, greaterThanOrEqualTo(0));
      final ergebnis = WissenscheckErgebnis()..beantworte(frage, schuldenIndex);
      final b = loeseFehlvorstellungenAuf(fragen, ergebnis).single;
      expect(b.fehlvorstellung!.id, 'schulden-fuer-eigenkapital');
      expect(b.text, contains('Fremdkapital'));
    });

    test('Ergebnis-Frage: Umsatz zu tippen ist die Umsatz-Verwechslung', () {
      final fragen = deckenderCheck();
      final frage = frageZu(fragen, 'LZ-14');
      final umsatzIndex = frage.optionen.indexOf('2.500 €');
      final ergebnis = WissenscheckErgebnis()..beantworte(frage, umsatzIndex);
      final b = loeseFehlvorstellungenAuf(fragen, ergebnis).single;
      expect(b.fehlvorstellung!.id, 'umsatz-fuer-ergebnis');
      expect(b.text, contains('Gewinn'));
    });

    test('nicht gedeckt: Ja zu tippen behauptet die Deckung', () {
      final fragen = nichtDeckenderCheck();
      final frage = frageZu(fragen, 'LZ-09');
      expect(frage.richtigeOption, 'Nein');
      final jaIndex = frage.optionen.indexOf('Ja');
      final ergebnis = WissenscheckErgebnis()..beantworte(frage, jaIndex);
      final b = loeseFehlvorstellungenAuf(fragen, ergebnis).single;
      expect(b.fehlvorstellung!.id, 'deckung-behauptet');
    });
  });

  group('LRN-06 — nichts erfinden', () {
    test('unbenannte Ablenkung: Korrektur bleibt beim Beleg', () {
      // Eine Frage ohne Kennungen — wie eine kuenftige, noch nicht
      // kartierte Frage. Dann wird NICHT diagnostiziert.
      const frage = WissensFrage(
        id: 'probe',
        lernziel: 'LZ-14',
        kennzahl: Kennzahl.ergebnis,
        leitfrage: 'Leitfrage?',
        frage: 'Frage?',
        optionen: ['A', 'B'],
        richtig: 0,
        aufloesung: 'A war richtig, weil das Modell es sagt.',
        beleg: 'Ergebnis = Umsatz − Aufwand (Hauptbuch).',
      );
      final ergebnis = WissenscheckErgebnis()..beantworte(frage, 1);
      final b = loeseFehlvorstellungenAuf([frage], ergebnis).single;
      expect(b.fehlvorstellung, isNull);
      expect(b.text, contains(frage.beleg));
    });

    test('derselbe Verlauf ergibt dieselben Korrekturen', () {
      final a = deckenderCheck();
      final e1 = WissenscheckErgebnis();
      final e2 = WissenscheckErgebnis();
      for (final f in a) {
        final falsch = (f.richtig + 1) % f.optionen.length;
        e1.beantworte(f, falsch);
        e2.beantworte(f, falsch);
      }
      expect(
        [for (final b in loeseFehlvorstellungenAuf(a, e1)) b.text],
        [for (final b in loeseFehlvorstellungenAuf(a, e2)) b.text],
      );
    });

    test('der Text sagt es, wenn nichts aufzuloesen ist', () {
      expect(fehlvorstellungsText(const []), contains('Keine Fehlvorstellung'));
      final fragen = deckenderCheck();
      final frage = frageZu(fragen, 'LZ-14');
      final ergebnis = WissenscheckErgebnis()..beantworte(frage, frage.richtig);
      expect(fehlvorstellungsText(loeseFehlvorstellungenAuf(fragen, ergebnis)),
          contains('Keine Fehlvorstellung'));
    });
  });

  group('LRN-06 — der Report liefert die Korrekturen', () {
    test('der Abschluss-Report loest die Antworten der Partie auf', () {
      final report = AbschlussReport.aus(firmaMitBuchungen());
      final fragen = report.wissenscheck;
      final ergebnis = WissenscheckErgebnis();
      // Alles falsch beantworten — dann MUSS jede Frage eine Korrektur haben.
      for (final f in fragen) {
        ergebnis.beantworte(f, (f.richtig + 1) % f.optionen.length);
      }
      final befunde = report.lernkorrekturen(ergebnis);
      expect(befunde, hasLength(fragen.length));
      for (final b in befunde) {
        expect(b.fehlvorstellung, isNotNull,
            reason: '${b.frage.id}: keine Fehlvorstellung aufgeloest.');
        expect(b.text.trim(), isNotEmpty);
        expect(b.text, contains(b.getippt));
      }
    });
  });
}
