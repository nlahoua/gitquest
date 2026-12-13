// Tests fuer SIM-MC-01 — die Monte-Carlo-Simulation.
//
// Die Tests sichern die drei Aussagen des Graphen ab UND den Determinismus:
//   1. Ausgang: Sieg/Offen/Niederlage summieren sich auf die Laufzahl.
//   2. Endkapital: Perzentile sind geordnet, das Histogramm zaehlt alle.
//   3. Ueberleben: die Kurve startet bei 0 und ist monoton steigend.
//   4. Determinismus: gleiche Eingabe => gleiche Verteilung (SIM-01).
//
// Reiner Dart, keine Flutter-Abhaengigkeit.

import 'package:flutter_test/flutter_test.dart';
import 'package:gitquest/core/ki.dart';
import 'package:gitquest/core/monte_carlo.dart';
import 'package:gitquest/core/progression.dart';
import 'package:gitquest/core/projektart.dart';
import 'package:gitquest/core/vertrag.dart';

void main() {
  const szenario = SimSzenario('Test', projektTage: 30);

  group('Monte-Carlo — Determinismus (SIM-01)', () {
    test('gleiche Eingabe ergibt exakt gleiche Ergebnisse', () {
      final a = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.pragmatiker, laeufe: 20);
      final b = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.pragmatiker, laeufe: 20);
      expect(a.anzahl, b.anzahl);
      expect(a.siege, b.siege);
      expect(a.niederlagen, b.niederlagen);
      expect(a.kapitalMittel, b.kapitalMittel);
      expect(a.mittlereTage, b.mittlereTage);
    });

    test('verschiedene Spieler ergeben verschiedene Verteilungen', () {
      final rusher = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.rusher, laeufe: 30);
      final perfektionist = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.perfektionist, laeufe: 30);
      // Der Perfektionist raeumt auf, der Rusher nicht — mindestens die
      // Qualitaet muss sich unterscheiden. (Exakte Werte sind Balancing,
      // hier geht es nur um „die Policy wirkt".)
      final qRusher =
          rusher.laeufe.fold(0.0, (s, l) => s + l.qualitaet) / rusher.anzahl;
      final qPerf = perfektionist.laeufe.fold(0.0, (s, l) => s + l.qualitaet) /
          perfektionist.anzahl;
      expect(qPerf, greaterThan(qRusher));
    });
  });

  group('Monte-Carlo — Ausgang', () {
    test('die drei Ausgaenge summieren sich auf die Laufzahl', () {
      final e = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.gierig, laeufe: 40);
      expect(e.anzahl, 40);
      expect(e.siege + e.offen + e.niederlagen, e.anzahl);
      expect(e.siegAnteil + e.offenAnteil + e.niederlageAnteil,
          closeTo(1.0, 1e-9));
    });

    test('das Urteil passt zur Siegquote', () {
      // Unhaltbar: ein Szenario, das praktisch nie gewinnt (winziges Kapital
      // plus Schulden) — wir pruefen nur die Zuordnung der Textstufen.
      const verzweifelt = SimSzenario('Verzweifelt',
          startKapital: 3000,
          startQualitaet: 30,
          startReputation: 20,
          startBugs: 5,
          startDebt: 20000,
          projektTage: 30);
      final e = MonteCarlo.simuliere(
          szenario: verzweifelt, spieler: SimSpieler.zufall, laeufe: 30);
      final s = e.siegAnteil;
      final erwartet = s >= 0.8
          ? 'Robust'
          : s >= 0.5
              ? 'Solide'
              : s >= 0.25
                  ? 'Glueckssache'
                  : s >= 0.05
                      ? 'Riskant'
                      : 'Unhaltbar';
      expect(e.urteil, startsWith(erwartet));
    });
  });

  group('Monte-Carlo — Endkapital', () {
    test('Perzentile sind geordnet', () {
      final e = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.pragmatiker, laeufe: 50);
      expect(
          e.kapitalPerzentil(0.1), lessThanOrEqualTo(e.kapitalPerzentil(0.5)));
      expect(
          e.kapitalPerzentil(0.5), lessThanOrEqualTo(e.kapitalPerzentil(0.9)));
    });

    test('Histogramm zaehlt genau alle Laeufe', () {
      final e = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.gierig, laeufe: 60);
      final histo = e.histogramm(balken: 10);
      final summe = histo.fold<int>(0, (s, b) => s + b.anzahl);
      expect(histo.length, 10);
      expect(summe, e.anzahl);
    });

    test('Histogramm-Balken sind zusammenhaengend', () {
      final e = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.rusher, laeufe: 40);
      final histo = e.histogramm(balken: 8);
      for (var i = 1; i < histo.length; i++) {
        expect(histo[i].von, closeTo(histo[i - 1].bis, 1e-6));
      }
    });
  });

  group('Monte-Carlo — Ueberleben', () {
    test('die Kurve startet bei 0 und ist monoton steigend', () {
      final e = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.zufall, laeufe: 40);
      final k = e.ueberlebensKurve();
      expect(k.first, 0);
      for (var i = 1; i < k.length; i++) {
        expect(k[i], greaterThanOrEqualTo(k[i - 1]));
      }
      // Die Kurve endet beim Anteil der Insolvenzen.
      expect(k.last, closeTo(e.niederlageAnteil, 1e-9));
    });

    test('ohne Insolvenz bleibt die Kurve flach bei 0', () {
      // Traumstart: kein Lauf sollte insolvent werden.
      const traum = SimSzenario('Traum',
          startKapital: 60000, startQualitaet: 90, startReputation: 80);
      final e = MonteCarlo.simuliere(
          szenario: traum, spieler: SimSpieler.perfektionist, laeufe: 30);
      if (e.niederlagen == 0) {
        expect(e.ueberlebensKurve().every((x) => x == 0), isTrue);
      }
    });
  });

  group('Monte-Carlo — Fortschritt', () {
    test('der Fortschritt zaehlt von 1 bis gesamt', () {
      final gemeldet = <int>[];
      MonteCarlo.simuliere(
        szenario: szenario,
        spieler: SimSpieler.gierig,
        laeufe: 7,
        fortschritt: (fertig, gesamt) {
          expect(gesamt, 7);
          gemeldet.add(fertig);
        },
      );
      expect(gemeldet, [1, 2, 3, 4, 5, 6, 7]);
    });
  });

  group('SimErgebnis — Randfaelle', () {
    test('leeres Ergebnis liefert neutrale Werte ohne Absturz', () {
      final e = SimErgebnis(
        szenario: szenario,
        spieler: SimSpieler.gierig,
        laeufe: const [],
      );
      expect(e.anzahl, 0);
      expect(e.kapitalPerzentil(0.5), 0);
      expect(e.histogramm(), isEmpty);
      expect(e.ueberlebensKurve(), const [0]);
      expect(e.urteil, startsWith('Unhaltbar'));
    });
  });

  group('SimSzenario — SpielAusgang-Abgleich', () {
    test('Sieg-Laeufe haben den Ausgang sieg', () {
      final e = MonteCarlo.simuliere(
          szenario: const SimSzenario('Lang', projektTage: 90),
          spieler: SimSpieler.perfektionist,
          laeufe: 25);
      final siege = e.laeufe.where((l) => l.ausgang == SpielAusgang.sieg);
      expect(siege.length, e.siege);
    });
  });

  group('Monte-Carlo — schrittweise Rechnung (SIM-MC-02)', () {
    test('meldet Zwischenstaende, wachsend von ~block bis gesamt', () {
      final staende = <SimZwischenstand>[];
      MonteCarlo.simuliereSchrittweise(
        szenario: szenario,
        spieler: SimSpieler.pragmatiker,
        laeufe: 500,
        blockGroesse: 100,
        zwischenstand: staende.add,
      );
      // Erste Meldung erst nach dem ersten Block, letzte exakt am Ende.
      expect(staende.first.fertig, 100);
      expect(staende.last.fertig, 500);
      // Die Laufzahl waechst monoton.
      for (var i = 1; i < staende.length; i++) {
        expect(staende[i].fertig, greaterThan(staende[i - 1].fertig));
      }
      expect(staende.map((s) => s.gesamt).every((g) => g == 500), isTrue);
    });

    test('der letzte Zwischenstand ist identisch mit dem Endergebnis', () {
      SimZwischenstand? letzter;
      MonteCarlo.simuliereSchrittweise(
        szenario: szenario,
        spieler: SimSpieler.gierig,
        laeufe: 300,
        blockGroesse: 100,
        zwischenstand: (s) => letzter = s,
      );
      final direkt = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.gierig, laeufe: 300);
      expect(letzter, isNotNull);
      expect(letzter!.ergebnis.anzahl, 300);
      expect(letzter!.ergebnis.siege, direkt.siege);
      expect(letzter!.ergebnis.niederlagen, direkt.niederlagen);
    });

    test('ohne blockGroesse meldet es trotzdem am Ende', () {
      var letzteFertig = 0;
      MonteCarlo.simuliereSchrittweise(
        szenario: szenario,
        spieler: SimSpieler.zufall,
        laeufe: 250,
        zwischenstand: (s) => letzteFertig = s.fertig,
      );
      expect(letzteFertig, 250);
    });
  });

  group('SimErgebnis — neue Kennzahlen (SIM-MC-02)', () {
    final e = MonteCarlo.simuliere(
        szenario: const SimSzenario('Neu', projektTage: 40),
        spieler: SimSpieler.pragmatiker,
        laeufe: 60);

    test('Kapitalverlauf: drei gleich lange Baender', () {
      final v = e.kapitalVerlauf();
      expect(v.leer, isFalse);
      expect(v.mittel.length, v.p10.length);
      expect(v.mittel.length, v.p90.length);
      expect(v.p10.length, v.maxTag + 1);
    });

    test('Kapitalverlauf: p10 <= mittel <= p90 je Tag', () {
      final v = e.kapitalVerlauf();
      for (var t = 0; t < v.mittel.length; t++) {
        expect(v.p10[t], lessThanOrEqualTo(v.mittel[t] + 1e-6));
        expect(v.mittel[t], lessThanOrEqualTo(v.p90[t] + 1e-6));
      }
    });

    test('Bug-Quote liegt zwischen 0 und 1', () {
      expect(e.bugQuote, greaterThanOrEqualTo(0));
      expect(e.bugQuote, lessThanOrEqualTo(1));
    });

    test('Qualitaets-Perzentile sind geordnet', () {
      expect(e.qualitaetPerzentil(0.1),
          lessThanOrEqualTo(e.qualitaetPerzentil(0.9)));
    });

    test('Tages-Histogramm zaehlt genau alle Laeufe', () {
      final histo = e.tagesHistogramm(balken: 10);
      final summe = histo.fold<int>(0, (s, b) => s + b.anzahl);
      expect(summe, e.anzahl);
    });

    test('Fertig-Quote liegt zwischen 0 und 1', () {
      final q = e.fertigQuote(40);
      expect(q, greaterThanOrEqualTo(0));
      expect(q, lessThanOrEqualTo(1));
    });

    test('leeres Ergebnis: neue Kennzahlen stuerzen nicht ab', () {
      final leer = SimErgebnis(
        szenario: szenario,
        spieler: SimSpieler.gierig,
        laeufe: const [],
      );
      expect(leer.kapitalVerlauf().leer, isTrue);
      expect(leer.bugQuote, 0);
      expect(leer.tagesHistogramm(), isEmpty);
      expect(leer.fertigQuote(40), 0);
    });
  });

  group('SimErgebnis — Rendite (wirtschaftliche Kennzahl)', () {
    // Rendite = (Endkapital - Einsatz) / Einsatz, Einsatz = Startkapital.
    // Reine Ableitung: kein Zufall, kein neuer Spielzustand (SIM-01).

    test('Rendite eines Laufs: Gewinn ist positiv', () {
      // 15.000 Endkapital bei 10.000 Einsatz = +50 %.
      expect(SimErgebnis.renditeEinesLaufs(15000, 10000), closeTo(0.5, 1e-9));
    });

    test('Rendite eines Laufs: Verlust ist negativ', () {
      // 6.000 Endkapital bei 10.000 Einsatz = -40 %.
      expect(SimErgebnis.renditeEinesLaufs(6000, 10000), closeTo(-0.4, 1e-9));
    });

    test('Rendite = 0, wenn Endkapital == Einsatz', () {
      expect(SimErgebnis.renditeEinesLaufs(10000, 10000), 0);
    });

    test('Startkapital 0 oder negativ: kein sinnvoller Bezug -> 0', () {
      // Kein Absturz, keine Division durch null.
      expect(SimErgebnis.renditeEinesLaufs(5000, 0), 0);
      expect(SimErgebnis.renditeEinesLaufs(5000, -100), 0);
    });

    test('leeres Ergebnis: Rendite neutral 0 ohne Absturz', () {
      final leer = SimErgebnis(
        szenario: szenario,
        spieler: SimSpieler.gierig,
        laeufe: const [],
      );
      expect(leer.rendite, 0);
      expect(leer.renditeMittel, 0);
      expect(leer.renditePerzentil(0.1), 0);
      expect(leer.verlustAnteil, 0);
    });

    test('Perzentile sind geordnet (p10 <= p50 <= p90)', () {
      final e = MonteCarlo.simuliere(
          szenario: const SimSzenario('Rendite', projektTage: 60),
          spieler: SimSpieler.pragmatiker,
          laeufe: 60);
      expect(
          e.renditePerzentil(0.1), lessThanOrEqualTo(e.renditePerzentil(0.5)));
      expect(
          e.renditePerzentil(0.5), lessThanOrEqualTo(e.renditePerzentil(0.9)));
    });

    test('p50 der Rendite = rendite (Median)', () {
      final e = MonteCarlo.simuliere(
          szenario: const SimSzenario('Median', projektTage: 60),
          spieler: SimSpieler.gierig,
          laeufe: 50);
      expect(e.rendite, e.renditePerzentil(0.5));
    });

    test('Vorzeichen passt zum Kapital: ueber Einsatz -> positiv', () {
      // Ein Traumstart mit viel Kapital und gutem Team sollte im Median
      // ueber dem Einsatz landen. Wir pruefen nur die Kopplung der
      // Vorzeichen, keine Balancing-Werte.
      final e = MonteCarlo.simuliere(
          szenario: const SimSzenario('Traum',
              startKapital: 30000, startQualitaet: 90, startReputation: 80),
          spieler: SimSpieler.perfektionist,
          laeufe: 40);
      final p50Kapital = e.kapitalPerzentil(0.5);
      if (p50Kapital > e.szenario.startKapital) {
        expect(e.rendite, greaterThan(0));
      } else if (p50Kapital < e.szenario.startKapital) {
        expect(e.rendite, lessThan(0));
      }
    });

    test('Verlust-Anteil liegt zwischen 0 und 1', () {
      final e = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.zufall, laeufe: 40);
      expect(e.verlustAnteil, greaterThanOrEqualTo(0));
      expect(e.verlustAnteil, lessThanOrEqualTo(1));
    });

    test('Determinismus: gleiche Eingabe -> gleiche Rendite (SIM-01)', () {
      final a = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.pragmatiker, laeufe: 25);
      final b = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.pragmatiker, laeufe: 25);
      expect(a.rendite, b.rendite);
      expect(a.renditeMittel, b.renditeMittel);
      expect(a.verlustAnteil, b.verlustAnteil);
    });

    test('Rendite-Mittel und Median stammen aus denselben Laeufen', () {
      final e = MonteCarlo.simuliere(
          szenario: szenario, spieler: SimSpieler.gierig, laeufe: 30);
      // Unabhaengig nachgerechnet aus den Lauf-Kapitalen.
      final erwartet = [
        for (final l in e.laeufe)
          SimErgebnis.renditeEinesLaufs(l.kapital, e.szenario.startKapital)
      ];
      final mittel = erwartet.fold(0.0, (s, x) => s + x) / erwartet.length;
      expect(e.renditeMittel, closeTo(mittel, 1e-9));
    });
  });

  // -------------------------------------------------------------------------
  // KI-03: Die Simulation bildet den KI-Einsatz mit ab.
  //
  // WARUM DIESE TESTS: Die KI-Reifung und die Verstaerker-Wirkung hingen
  // bisher an closeDay, das im Sim-Pfad zwar lief, dem aber kein Abo und
  // keine Rollen gesetzt waren — die Reifung blieb deshalb bei 0. Diese
  // Tests halten fest, dass ein KI-Abo im Szenario WIRKLICH durchschlaegt,
  // dass der Verstaerker ohne Pruefer ehrlich 0 bleibt und dass der
  // Nullzustand (kein Abo) bitgleich zum Vorzustand ist.
  // -------------------------------------------------------------------------
  group('KI-03 — die Simulation spiegelt den KI-Einsatz', () {
    /// Ein Szenario mit KI-Abo und Rollen — die Vorlage der Tests.
    SimSzenario mitKi(KiAbo abo, {List<Rolle>? rollen}) => SimSzenario(
          'KI-Plan',
          projektTage: 40,
          ki: abo,
          teamRollen: rollen ?? RollenKatalog.startteam(Projektart.software),
        );

    test('ohne Abo sind die KI-Kennzahlen in JEDEM Lauf exakt 0', () {
      final e = MonteCarlo.simuliere(
          szenario: const SimSzenario('Ohne-KI', projektTage: 30),
          spieler: SimSpieler.pragmatiker,
          laeufe: 30);
      for (final l in e.laeufe) {
        expect(l.kiGeliefert, 0);
        expect(l.kiKosten, 0);
        expect(l.kiReifegrad, 0);
      }
    });

    test('Ersatz-Abo liefert Punkte: kiGeliefert > 0 im Lauf (KI-03)', () {
      final e = MonteCarlo.simuliere(
          szenario: mitKi(const KiAbo(KiAusrichtung.ersatz, 2)),
          spieler: SimSpieler.pragmatiker,
          laeufe: 20);
      // Jeder Lauf hat ueber die Projektzeit KI-Punkte gesammelt.
      expect(e.laeufe.every((l) => l.kiGeliefert > 0), isTrue);
      // Und es sind KI-Kosten aufgelaufen (das Abo laeuft).
      expect(e.laeufe.every((l) => l.kiKosten > 0), isTrue);
    });

    test('der Reifegrad steigt ueber die gelieferten KI-Punkte (KI-03)', () {
      // Ein hoeheres Abo liefert mehr Punkte UND reift schneller — der
      // Endreifegrad muss also ueber 0 liegen, sobald etwas geliefert wurde.
      final e = MonteCarlo.simuliere(
          szenario: mitKi(const KiAbo(KiAusrichtung.ersatz, 3)),
          spieler: SimSpieler.pragmatiker,
          laeufe: 20);
      expect(e.laeufe.any((l) => l.kiReifegrad > 0), isTrue);
      for (final l in e.laeufe) {
        expect(l.kiReifegrad, greaterThanOrEqualTo(0));
        expect(l.kiReifegrad, lessThanOrEqualTo(1));
      }
    });

    test('Verstaerker OHNE Review-Kraft liefert im Sim exakt 0 (KI-03)', () {
      // Genau die Mechanik, die NICHT aufgeweicht werden darf: ohne Pruefer
      // wirkt der Verstaerker nicht — auch in der Simulation nicht.
      final e = MonteCarlo.simuliere(
          szenario: mitKi(const KiAbo(KiAusrichtung.verstaerker, 2),
              rollen: [RollenKatalog.nachId('praktikant')]),
          spieler: SimSpieler.pragmatiker,
          laeufe: 15);
      expect(e.laeufe.every((l) => l.kiGeliefert == 0), isTrue);
      // Das Abo KOSTET trotzdem — das ist der raetselhafte Fall, den der
      // Teamwahl-Hinweis erklaert.
      expect(e.laeufe.every((l) => l.kiKosten > 0), isTrue);
    });

    test('Verstaerker MIT Review-Kraft liefert im Sim Punkte (KI-03)', () {
      final e = MonteCarlo.simuliere(
          szenario: mitKi(const KiAbo(KiAusrichtung.verstaerker, 2)),
          spieler: SimSpieler.pragmatiker,
          laeufe: 15);
      expect(e.laeufe.every((l) => l.kiGeliefert > 0), isTrue);
    });

    test('Determinismus: gleicher Plan + Seed -> gleiche KI-Kennzahlen', () {
      final e1 = MonteCarlo.simuliere(
          szenario: mitKi(const KiAbo(KiAusrichtung.ersatz, 2)),
          spieler: SimSpieler.pragmatiker,
          laeufe: 20);
      final e2 = MonteCarlo.simuliere(
          szenario: mitKi(const KiAbo(KiAusrichtung.ersatz, 2)),
          spieler: SimSpieler.pragmatiker,
          laeufe: 20);
      for (var i = 0; i < e1.laeufe.length; i++) {
        expect(e1.laeufe[i].kiGeliefert, e2.laeufe[i].kiGeliefert);
        expect(e1.laeufe[i].kiKosten, e2.laeufe[i].kiKosten);
        expect(e1.laeufe[i].kiReifegrad, e2.laeufe[i].kiReifegrad);
      }
    });

    test('KI-Leistung hebt den Durchsatz: mehr Punkte als ohne Abo (KI-03)',
        () {
      // Ein Ersatz-Abo liefert feste Zusatzleistung — der Endreifegrad zeigt
      // die Wirkung, und es gibt mehr gelieferte Punkte als ganz ohne KI.
      final ohne = MonteCarlo.simuliere(
          szenario: const SimSzenario('Ohne', projektTage: 40),
          spieler: SimSpieler.pragmatiker,
          laeufe: 10);
      final mit = MonteCarlo.simuliere(
          szenario: mitKi(const KiAbo(KiAusrichtung.ersatz, 2)),
          spieler: SimSpieler.pragmatiker,
          laeufe: 10);
      expect(ohne.laeufe.every((l) => l.kiGeliefert == 0), isTrue);
      expect(mit.laeufe.every((l) => l.kiGeliefert > 0), isTrue);
    });
  });
}
