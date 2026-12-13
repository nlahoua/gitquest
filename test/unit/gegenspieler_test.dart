// Tests fuer SD-05 — Rivale und Kunde als Gegenspieler (Review 3).
//
// Der Kern liegt in lib/core/gegenspieler.dart (reines Dart). Geprueft wird,
// dass Kundenlaune und Markt-Rennen DETERMINISTISCH sind und MESSBAR auf die
// Entscheidungen/Lage reagieren — genau das verlangt die Abnahme.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/gegenspieler.dart';
import 'package:gitquest/core/spiel_dynamik.dart';

void main() {
  group('Kundenlaune — Kernwert und Sprechblase', () {
    test('neutrale Lage ergibt den Startwert 50 (zufrieden)', () {
      final l = Kundenlaune.ausLage();
      expect(l.wert, 50);
      expect(l.stufe, LauneStufe.zufrieden);
      expect(l.wohlgesinnt, isTrue);
    });

    test('gute Entscheidungen heben die Laune, schlechte senken sie', () {
      final neutral = Kundenlaune.ausLage();
      final gut = Kundenlaune.ausLage(guteEntscheidungen: 4);
      final schlecht = Kundenlaune.ausLage(schlechteEntscheidungen: 4);
      expect(gut.wert, greaterThan(neutral.wert));
      expect(schlecht.wert, lessThan(neutral.wert));
      // Messbar: jede gute Wahl +6, jede schlechte -8.
      expect(gut.wert - neutral.wert, 24);
      expect(neutral.wert - schlecht.wert, 32);
    });

    test('gehaltene Zusagen heben, gerissene senken (Bruch wiegt schwerer)',
        () {
      final gehalten = Kundenlaune.ausLage(erfuellteZusagen: 2);
      final gerissen = Kundenlaune.ausLage(gerisseneZusagen: 2);
      expect(gehalten.wert, 74); // 50 + 2*12
      expect(gerissen.wert, 14); // 50 - 2*18
      // Der Bruch wiegt schwerer als der Erfolg: zwei gebrochene Zusagen
      // kosten (36) mehr, als zwei gehaltene bringen (24).
      final gewinn = gehalten.wert - 50;
      final verlust = 50 - gerissen.wert;
      expect(verlust, greaterThan(gewinn));
    });

    test('Verzug und Qualitaet bewegen die Laune', () {
      final puenktlich = Kundenlaune.ausLage(verzugTage: 0, qualitaet: 60);
      final verspaetet = Kundenlaune.ausLage(verzugTage: 20, qualitaet: 60);
      expect(verspaetet.wert, lessThan(puenktlich.wert));
      final guteQualitaet = Kundenlaune.ausLage(qualitaet: 90);
      final schlechteQualitaet = Kundenlaune.ausLage(qualitaet: 30);
      expect(guteQualitaet.wert, greaterThan(schlechteQualitaet.wert));
    });

    test('Schwellen bilden die vier Stufen sauber ab', () {
      expect(Kundenlaune.stufeFuer(80), LauneStufe.begeistert);
      expect(Kundenlaune.stufeFuer(60), LauneStufe.zufrieden);
      expect(Kundenlaune.stufeFuer(30), LauneStufe.ungeduldig);
      expect(Kundenlaune.stufeFuer(10), LauneStufe.veraergert);
    });

    test('der Wert bleibt in 0..100 geklemmt', () {
      final hoch = Kundenlaune.ausLage(guteEntscheidungen: 100);
      final tief = Kundenlaune.ausLage(schlechteEntscheidungen: 100);
      expect(hoch.wert, 100);
      expect(tief.wert, 0);
    });

    test('Determinismus: gleiche Lage => gleiche Laune UND gleiche Blase', () {
      final a = Kundenlaune.ausLage(guteEntscheidungen: 3, verzugTage: 5);
      final b = Kundenlaune.ausLage(guteEntscheidungen: 3, verzugTage: 5);
      expect(a.wert, b.wert);
      expect(a.sprechblase(), b.sprechblase());
      expect(a.sprechblase().isNotEmpty, isTrue);
    });

    test('mitDelta reagiert und bleibt im Rahmen', () {
      final l = Kundenlaune.start.mitDelta(40);
      expect(l.wert, greaterThan(Kundenlaune.start.wert));
      expect(Kundenlaune.start.mitDelta(999).wert, 100);
      expect(Kundenlaune.start.mitDelta(-999).wert, 0);
    });
  });

  group('14b Markt-Rennen — Rivale mit eigenem Release-Datum', () {
    final rennen = MarktRennen.standard(releaseTag: 80);

    test('der Rivale hat ein festes Release-Datum', () {
      expect(rennen.releaseTag, 80);
      expect(rennen.bonusNochZuHolen(79), isTrue);
      expect(rennen.bonusNochZuHolen(80), isFalse);
      expect(rennen.tageBisMarkt(75), 5);
      expect(rennen.tageBisMarkt(80), isNull);
    });

    test('wer ZUERST liefert, bekommt den Markt-Bonus', () {
      final frueh = rennen.auswerten(70);
      expect(frueh.spielerZuerst, isTrue);
      expect(frueh.bonusFuerSpieler, rennen.marktBonus);
      expect(frueh.vorsprungTage, 10);
    });

    test('wer spaeter liefert, verliert den Bonus', () {
      final spaet = rennen.auswerten(90);
      expect(spaet.spielerZuerst, isFalse);
      expect(spaet.bonusFuerSpieler, 0);
      expect(spaet.vorsprungTage, -10);
    });

    test('Gleichstand: der Rivale ist zuerst (echter Vorsprung noetig)', () {
      final gleich = rennen.auswerten(80);
      expect(gleich.spielerZuerst, isFalse);
      expect(gleich.bonusFuerSpieler, 0);
    });

    test('Balken-Anteil: Gleichstand 0.5, Vorsprung groesser', () {
      // Rivale bei Tag 10: 10000 + 200*10 = 12000.
      expect(rennen.balkenAnteil(spieler: 12000, tag: 10), closeTo(0.5, 0.001));
      expect(rennen.balkenAnteil(spieler: 20000, tag: 10), greaterThan(0.5));
      expect(rennen.balkenAnteil(spieler: 4000, tag: 10), lessThan(0.5));
    });

    test('Platzierung nutzt die Bestenliste des Dynamik-Kerns', () {
      expect(rennen.platzierung(spieler: 20000, tag: 10), 1);
      expect(rennen.platzierung(spieler: 4000, tag: 10), 2);
    });

    test('Determinismus: gleiche Lage => gleicher Hinweis', () {
      expect(rennen.marktHinweis(50), rennen.marktHinweis(50));
      expect(rennen.marktHinweis(50), contains('noch 30 Tage'));
      expect(rennen.marktHinweis(90), contains('Bonus ist weg'));
    });

    test('der Rivale waechst weiter linear (Kern bleibt unveraendert)', () {
      const r =
          Rivale(name: 'Rivale', startKapital: 10000, wachstumProTag: 200);
      expect(r.kapitalAn(0), 10000);
      expect(r.kapitalAn(5), 11000);
    });
  });
}
