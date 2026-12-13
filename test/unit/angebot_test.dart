// OEK-07 (Review 5): Das Angebot kalkulieren — als Vertrag.
//
// Der Test nagelt die RECHNUNG fest (Kosten, Preis, Deckung) und prueft die
// GROESSENORDNUNGEN (OEK-14): fuer das Software-Programm — die Basis der
// Simulation — muss der kalkulierte Preis eines fairen Angebots den
// Auftragswert des Kunden auf +/-20 % treffen. Sonst passt das Spiel nicht
// zu seinen eigenen Zahlen.
//
// Reine Logik — kein UI, kein Geraet (SIM-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/angebot.dart';
import 'package:gitquest/core/kunde.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vertrag.dart';

void main() {
  final softwareTeam = RollenKatalog.startteam(Projektart.software);

  group('OEK-07 — die Rechnung', () {
    test('Kosten = Team + Fixkosten ueber die Laufzeit', () {
      final a = Angebot.kalkuliere(
        team: softwareTeam,
        punkte: 100,
        art: Projektart.software,
      );
      expect(a.leistungProTag, closeTo(7.3, 0.001));
      expect(a.tage, closeTo(100 / 7.3, 0.001));
      expect(a.teamKosten, closeTo(a.teamKostenProTag * a.tage, 0.001));
      expect(a.fixkosten, closeTo(a.fixkostenProTag * a.tage, 0.001));
      expect(a.kosten, closeTo(a.teamKosten + a.fixkosten, 0.001));
    });

    test('Preis = Kosten x (1 + Marge), Deckung = Preis - Kosten', () {
      final a = Angebot.kalkuliere(
        team: softwareTeam,
        punkte: 100,
        art: Projektart.software,
        marge: 0.35,
      );
      expect(a.preis, closeTo(a.kosten * 1.35, 0.001));
      expect(a.deckung, closeTo(a.preis - a.kosten, 0.001));
      expect(a.deckung, greaterThan(0), reason: '35 % Marge deckt.');
    });

    test('hoehere Marge hebt nur den Preis, nie die Kosten', () {
      final niedrig = Angebot.kalkuliere(
          team: softwareTeam,
          punkte: 100,
          art: Projektart.software,
          marge: 0.1);
      final hoch = Angebot.kalkuliere(
          team: softwareTeam,
          punkte: 100,
          art: Projektart.software,
          marge: 0.6);
      expect(hoch.kosten, closeTo(niedrig.kosten, 0.001));
      expect(hoch.preis, greaterThan(niedrig.preis));
    });

    test('mehr Punkte kosten mehr (monoton)', () {
      final klein = Angebot.kalkuliere(
          team: softwareTeam, punkte: 50, art: Projektart.software);
      final gross = Angebot.kalkuliere(
          team: softwareTeam, punkte: 150, art: Projektart.software);
      expect(gross.kosten, greaterThan(klein.kosten));
      expect(gross.tage, greaterThan(klein.tage));
    });

    test('ohne Team keine endliche Dauer (unbrauchbares Angebot)', () {
      final a = Angebot.kalkuliere(
          team: const <Rolle>[], punkte: 100, art: Projektart.software);
      expect(a.tage, double.infinity);
    });

    test('Determinismus (SIM-01): gleiche Eingabe, gleiches Angebot', () {
      final a = Angebot.kalkuliere(
          team: softwareTeam, punkte: 137, art: Projektart.software);
      final b = Angebot.kalkuliere(
          team: softwareTeam, punkte: 137, art: Projektart.software);
      expect(a.preis, b.preis);
      expect(a.tage, b.tage);
    });

    test('die Marge zum Kundenwert zeigt, ob der Auftrag traegt', () {
      final a = Angebot.kalkuliere(
          team: softwareTeam, punkte: 100, art: Projektart.software);
      expect(a.margeGegebenAuftragswert(a.kosten * 2), closeTo(1.0, 0.001));
      expect(a.margeGegebenAuftragswert(a.kosten * 0.5), lessThan(0),
          reason: 'Ein Preis unter den Kosten traegt sich nicht.');
    });
  });

  group('OEK-14 — Groessenordnungen (Software-Programm)', () {
    test('Preis eines fairen Angebots trifft den Auftragswert +/-20 %', () {
      final auftrag = Kunde.fuer(Projektart.software, 90);
      final angebot = Angebot.ausAuftrag(
        auftrag: auftrag,
        team: softwareTeam,
        art: Projektart.software,
      );
      final kundenwert =
          Terminverhandlung.auftragsWert(Projektart.software, auftrag);
      final abweichung = (angebot.preis - kundenwert).abs() / kundenwert;
      expect(abweichung, lessThanOrEqualTo(0.20),
          reason: 'Kalkulierter Preis ${angebot.preis.toStringAsFixed(0)} EUR '
              'vs. Auftragswert ${kundenwert.toStringAsFixed(0)} EUR '
              '(Abweichung ${(abweichung * 100).toStringAsFixed(1)} %).');
    });

    test('das Software-Team deckt seine Kosten beim Kundenwert', () {
      final auftrag = Kunde.fuer(Projektart.software, 90);
      final angebot = Angebot.ausAuftrag(
        auftrag: auftrag,
        team: softwareTeam,
        art: Projektart.software,
      );
      final kundenwert =
          Terminverhandlung.auftragsWert(Projektart.software, auftrag);
      expect(angebot.kosten, lessThan(kundenwert),
          reason: 'Der Auftrag muss die Kosten decken.');
    });
  });
}
