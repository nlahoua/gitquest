// Tests fuer #121 — Kennzahlen nicht aus Buchungstexten ableiten.
//
// DAS PROBLEM VORHER: Die Art einer Buchung wurde aus dem ANZEIGETEXT
// abgeleitet (`cause.startsWith('Huerde: ')`, `cause.contains('Fixkosten')`).
// Ein geaenderter Anzeigetext — z. B. eine umbenannte Huerde — aenderte damit
// still die Kennzahlen: die Huerden-Zaehlung, die Report-Gruppen, die
// Zeremonie-Bilanz.
//
// DIE LOESUNG: [LedgerArt] traegt die Bedeutung, `cause` nur die Anzeige.
// Diese Tests belegen, dass die Auswertung ALLEIN an der Kategorie haengt:
// sie buchen mit einem absichtlich "falschen" Anzeigetext und pruefen, dass
// die Zahlen trotzdem stimmen.
import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/abschluss.dart';
import 'package:gitquest/core/economy.dart';
import 'package:gitquest/core/firma.dart';
import 'package:gitquest/core/huerden.dart';

void main() {
  group('#121 Kategorie ist die Quelle, nicht der Text', () {
    test('eine Huerde mit beliebigem Anzeigetext zaehlt als Huerde', () {
      final eng = EconomyEngine();
      // Der Text sagt ABSICHTLICH nichts von "Huerde: " — die Kategorie tut es.
      eng.buche(3, 'völlig anderer Text 123', 'x', -500, LedgerArt.huerde);
      final f = Firma('X', eng);
      final r = AbschlussReport.aus(f);

      final titel = r.kosten.map((p) => p.titel).toList();
      expect(titel.contains('Hürden'), isTrue,
          reason: 'Der Report muss die Buchung an der KATEGORIE erkennen, '
              'nicht am Anzeigetext.');
    });

    test('ein geaenderter Anzeigetext aendert die Report-Gruppen NICHT', () {
      // Zweimal dieselbe Buchung — einmal mit "altem", einmal mit "neuem"
      // Anzeigetext. Die Gruppen und Betraege muessen identisch sein.
      final a = EconomyEngine();
      a.buche(3, 'Huerde: CI rot', 'x', -1800, LedgerArt.huerde);
      final b = EconomyEngine();
      b.buche(3, 'Ganz neuer Huerden-Text', 'x', -1800, LedgerArt.huerde);

      final ra = AbschlussReport.aus(Firma('X', a));
      final rb = AbschlussReport.aus(Firma('X', b));

      expect(
        ra.kosten.map((p) => '${p.titel}=${p.betrag}'),
        rb.kosten.map((p) => '${p.titel}=${p.betrag}'),
      );
    });

    test('ein geaenderter Anzeigetext aendert die Huerden-Zaehlung NICHT', () {
      // Der Titel kommt aus der eigenen Kennzahl der Engine, nicht aus dem
      // Buchungstext. Zwei verschiedene Texte, gleicher Titel.
      final eng = EconomyEngine();
      eng.s.ergaenzeHuerdenTitel('Wahre Huerde');
      eng.buche(3, 'irrefuehrender Text', 'x', -100, LedgerArt.huerde);
      final f = Firma('X', eng);
      expect(f.huerdenTitel, ['Wahre Huerde']);
    });

    test('Zeremonie-Zaehler haengen an der Kategorie', () {
      final eng = EconomyEngine();
      eng.buche(1, 'beliebiger Text A', 'x', -200, LedgerArt.zeremonie);
      eng.buche(2, 'beliebiger Text B', 'x', -200, LedgerArt.zeremonie);
      eng.buche(
          3, 'beliebiger Text C', 'x', -80, LedgerArt.zeremonieAusgelassen);
      final f = Firma('X', eng);
      expect(f.zeremonienGehalten, 2);
      expect(f.zeremonienUebersprungen, 1);
    });

    test('Ausgelassene Zeremonie landet in der richtigen Report-Gruppe', () {
      final eng = EconomyEngine();
      eng.buche(
          3, 'egal welcher Text', 'x', -80, LedgerArt.zeremonieAusgelassen);
      final r = AbschlussReport.aus(Firma('X', eng));
      expect(
        r.kosten.map((p) => p.titel).contains('Übersprungene Zeremonien'),
        isTrue,
      );
    });

    test('Fixkosten werden ueber die Kategorie gruppiert', () {
      final eng = EconomyEngine();
      eng.buche(1, 'Miete', 'x', -220, LedgerArt.fixkosten);
      eng.buche(2, 'Miete', 'x', -220, LedgerArt.fixkosten);
      final r = AbschlussReport.aus(Firma('X', eng));
      final fix = r.kosten.where((p) => p.titel == 'Fixkosten').toList();
      expect(fix, hasLength(1));
      expect(fix.first.betrag, closeTo(440, 0.01));
    });
  });

  group('#121 Kategorie wird beim Buchen tatsaechlich gesetzt', () {
    test('eine angewendete Huerde traegt die Kategorie huerde', () {
      final eng = EconomyEngine();
      // Huerde direkt anwenden (der uebliche Weg im Spiel).
      final h = HuerdenKatalogFuerTest.vageHuerde();
      eng.wendeHuerdeAn(h);
      final huerdenBuchungen =
          eng.ledger.where((b) => b.art == LedgerArt.huerde);
      expect(huerdenBuchungen, isNotEmpty);
      // Und die Zaehlung stimmt mit der Kategorie ueberein.
      expect(eng.s.huerdenTitel, isNotEmpty);
    });
  });
}

/// Kleine Bruecke, damit der Test keine Huerden-Interna braucht.
class HuerdenKatalogFuerTest {
  static Huerde vageHuerde() => HuerdenKatalog.baue(
        3,
        HuerdenArt.unklareSpezifikation,
        HuerdenSchwere.leicht,
      );
}
